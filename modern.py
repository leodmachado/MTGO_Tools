#!/usr/bin/env python3
"""Modern PySide6/QML front-end for MTGO Tools.

Phase 2 wires the new UI to the existing MTGO Tools backend for:
- real format/archetype loading
- real deck selection/download/parsing
- real card-image cache + Scryfall-backed download path

The legacy wxPython entry point (main.py) remains untouched.
"""

from __future__ import annotations

import sys
import threading
from pathlib import Path
from typing import Any

from PySide6.QtCore import QObject, Property, QUrl, Signal, Slot
from PySide6.QtGui import QFont, QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

from repositories.metagame_repository import get_metagame_repository
from services.deck_service import DeckParser
from services.image_service.downloader import BulkImageDownloader, get_cache, get_card_image
from services.metagame_service import get_metagame_service
from utils.constants import FORMAT_OPTIONS


def _pct(value: Any) -> str:
    """Normalize an archetype percentage/share field for display."""
    if value is None:
        return ""
    if isinstance(value, (int, float)):
        return f"{value:.1f}%"
    text = str(value).strip()
    if not text:
        return ""
    return text if "%" in text else f"{text}%"


def _first(mapping: dict[str, Any], *keys: str, default: Any = None) -> Any:
    for key in keys:
        value = mapping.get(key)
        if value not in (None, ""):
            return value
    return default


class Backend(QObject):
    """Qt-safe bridge between QML and the existing Python backend."""

    busyChanged = Signal()
    statusTextChanged = Signal()
    currentFormatChanged = Signal()
    archetypesChanged = Signal()
    deckCardsChanged = Signal()
    sideboardCardsChanged = Signal()
    deckTitleChanged = Signal()
    deckSubtitleChanged = Signal()
    summaryChanged = Signal()

    _archetypesLoaded = Signal(object)
    _deckLoaded = Signal(object)
    _failure = Signal(str)
    _imagesUpdated = Signal(object, object)

    def __init__(self) -> None:
        super().__init__()
        self._busy = False
        self._status_text = "Ready"
        self._current_format = "Modern"
        self._archetypes: list[dict[str, Any]] = []
        self._raw_archetypes: list[dict[str, Any]] = []
        self._deck_cards: list[dict[str, Any]] = []
        self._sideboard_cards: list[dict[str, Any]] = []
        self._deck_title = "Choose an archetype"
        self._deck_subtitle = "Real MTGO Tools data will appear here."
        self._summary: dict[str, Any] = {
            "archetypeCount": 0,
            "deckCount": 0,
            "topName": "—",
            "topShare": "—",
        }
        self._request_generation = 0

        self._metagame_service = get_metagame_service()
        self._metagame_repo = get_metagame_repository()
        self._parser = DeckParser()

        self._archetypesLoaded.connect(self._apply_archetypes)
        self._deckLoaded.connect(self._apply_deck)
        self._failure.connect(self._apply_failure)
        self._imagesUpdated.connect(self._apply_images)

    @Property(bool, notify=busyChanged)
    def busy(self) -> bool:
        return self._busy

    @Property(str, notify=statusTextChanged)
    def statusText(self) -> str:
        return self._status_text

    @Property(str, notify=currentFormatChanged)
    def currentFormat(self) -> str:
        return self._current_format

    @Property("QVariantList", constant=True)
    def formats(self) -> list[str]:
        return list(FORMAT_OPTIONS)

    @Property("QVariantList", notify=archetypesChanged)
    def archetypes(self) -> list[dict[str, Any]]:
        return self._archetypes

    @Property("QVariantList", notify=deckCardsChanged)
    def deckCards(self) -> list[dict[str, Any]]:
        return self._deck_cards

    @Property("QVariantList", notify=sideboardCardsChanged)
    def sideboardCards(self) -> list[dict[str, Any]]:
        return self._sideboard_cards

    @Property(str, notify=deckTitleChanged)
    def deckTitle(self) -> str:
        return self._deck_title

    @Property(str, notify=deckSubtitleChanged)
    def deckSubtitle(self) -> str:
        return self._deck_subtitle

    @Property("QVariantMap", notify=summaryChanged)
    def summary(self) -> dict[str, Any]:
        return self._summary

    @Slot()
    def start(self) -> None:
        self.loadArchetypes(self._current_format)

    @Slot(str)
    def setFormat(self, mtg_format: str) -> None:
        mtg_format = (mtg_format or "").strip()
        if not mtg_format:
            return
        if mtg_format != self._current_format:
            self._current_format = mtg_format
            self.currentFormatChanged.emit()
        self.loadArchetypes(mtg_format)

    @Slot(str)
    def loadArchetypes(self, mtg_format: str) -> None:
        self._request_generation += 1
        generation = self._request_generation
        self._set_busy(True, f"Loading {mtg_format} archetypes…")
        self._deck_cards = []
        self._sideboard_cards = []
        self.deckCardsChanged.emit()
        self.sideboardCardsChanged.emit()
        self._set_deck_header("Choose an archetype", "Select a real archetype from the list.")

        def worker() -> None:
            try:
                raw = self._metagame_service.get_archetypes_for_format(mtg_format)
                self._archetypesLoaded.emit((generation, mtg_format, raw))
            except Exception as exc:  # pragma: no cover - integration path
                self._failure.emit(f"Could not load archetypes: {exc}")

        threading.Thread(target=worker, daemon=True, name="modern-archetypes").start()

    @Slot(int)
    def selectArchetype(self, index: int) -> None:
        if index < 0 or index >= len(self._raw_archetypes):
            return
        archetype = dict(self._raw_archetypes[index])
        name = str(archetype.get("name") or "Unknown archetype")
        self._request_generation += 1
        generation = self._request_generation
        self._set_busy(True, f"Loading {name} decks…")
        self._set_deck_header(name, "Loading the most recent deck…")

        def worker() -> None:
            try:
                decks = self._metagame_repo.get_decks_for_archetype(archetype)
                if not decks:
                    raise RuntimeError("No deck lists were found for this archetype.")
                deck = decks[0]
                content = self._metagame_repo.download_deck_content(deck)
                analyzed = self._parser.analyze_deck(content)
                payload = {
                    "generation": generation,
                    "archetype": archetype,
                    "deck": deck,
                    "analysis": analyzed,
                    "deckCount": len(decks),
                }
                self._deckLoaded.emit(payload)
            except Exception as exc:  # pragma: no cover - integration path
                self._failure.emit(f"Could not load {name}: {exc}")

        threading.Thread(target=worker, daemon=True, name="modern-deck").start()

    @Slot()
    def refresh(self) -> None:
        self.loadArchetypes(self._current_format)

    @Slot(object)
    def _apply_archetypes(self, payload: object) -> None:
        generation, mtg_format, raw = payload  # type: ignore[misc]
        if generation != self._request_generation or mtg_format != self._current_format:
            return
        raw = list(raw or [])
        self._raw_archetypes = raw

        mapped: list[dict[str, Any]] = []
        total_decks = 0
        for item in raw:
            name = str(item.get("name") or "Unknown")
            share = _first(item, "percentage", "share", "meta", "metagame", default="")
            deck_count = _first(item, "deck_count", "decks", "count", "recent_decks", default=0)
            try:
                deck_count_int = int(deck_count or 0)
            except (TypeError, ValueError):
                deck_count_int = 0
            total_decks += deck_count_int
            mapped.append(
                {
                    "name": name,
                    "share": _pct(share),
                    "deckCount": deck_count_int,
                    "href": str(item.get("href") or item.get("url") or ""),
                }
            )

        self._archetypes = mapped
        self.archetypesChanged.emit()

        top = mapped[0] if mapped else {}
        self._summary = {
            "archetypeCount": len(mapped),
            "deckCount": total_decks,
            "topName": top.get("name", "—"),
            "topShare": top.get("share") or "—",
        }
        self.summaryChanged.emit()
        self._set_busy(False, f"Loaded {len(mapped)} {mtg_format} archetypes")

        if raw:
            self.selectArchetype(0)

    @Slot(object)
    def _apply_deck(self, payload: object) -> None:
        data = dict(payload)  # type: ignore[arg-type]
        generation = int(data.get("generation", -1))
        if generation != self._request_generation:
            return

        archetype = dict(data["archetype"])
        deck = dict(data["deck"])
        analysis = dict(data["analysis"])
        deck_count = int(data.get("deckCount", 0))

        main = self._to_card_models(analysis.get("mainboard_cards", []))
        side = self._to_card_models(analysis.get("sideboard_cards", []))
        self._deck_cards = main
        self._sideboard_cards = side
        self.deckCardsChanged.emit()
        self.sideboardCardsChanged.emit()

        title = str(archetype.get("name") or deck.get("name") or "Deck")
        player = str(_first(deck, "player", "player_name", "name", default="")).strip()
        event = str(deck.get("event") or "").strip()
        date = str(deck.get("date") or "").strip()
        main_count = analysis.get("mainboard_count", 0)
        side_count = analysis.get("sideboard_count", 0)

        details = [f"{main_count:g} Main / {side_count:g} Sideboard", f"{deck_count} recent decks"]
        if player:
            details.append(player)
        if event:
            details.append(event)
        if date:
            details.append(date)
        self._set_deck_header(title, " • ".join(details))
        self._set_busy(False, f"Loaded {title}")

        cards_snapshot = [dict(item) for item in main]
        side_snapshot = [dict(item) for item in side]
        threading.Thread(
            target=self._hydrate_images,
            args=(generation, cards_snapshot, side_snapshot),
            daemon=True,
            name="modern-images",
        ).start()

    @Slot(object, object)
    def _apply_images(self, main: object, side: object) -> None:
        self._deck_cards = list(main)  # type: ignore[arg-type]
        self._sideboard_cards = list(side)  # type: ignore[arg-type]
        self.deckCardsChanged.emit()
        self.sideboardCardsChanged.emit()

    @Slot(str)
    def _apply_failure(self, message: str) -> None:
        self._set_busy(False, message)

    def _set_busy(self, value: bool, status: str | None = None) -> None:
        if self._busy != value:
            self._busy = value
            self.busyChanged.emit()
        if status is not None and self._status_text != status:
            self._status_text = status
            self.statusTextChanged.emit()

    def _set_deck_header(self, title: str, subtitle: str) -> None:
        if self._deck_title != title:
            self._deck_title = title
            self.deckTitleChanged.emit()
        if self._deck_subtitle != subtitle:
            self._deck_subtitle = subtitle
            self.deckSubtitleChanged.emit()

    @staticmethod
    def _to_card_models(entries: Any) -> list[dict[str, Any]]:
        result: list[dict[str, Any]] = []
        for name, count in entries or []:
            cached = get_card_image(str(name), "normal")
            image_url = QUrl.fromLocalFile(str(cached)).toString() if cached else ""
            result.append({"name": str(name), "copies": str(count), "image": image_url})
        return result

    def _hydrate_images(
        self,
        generation: int,
        main: list[dict[str, Any]],
        side: list[dict[str, Any]],
    ) -> None:
        cache = get_cache()
        downloader = BulkImageDownloader(cache)
        combined: list[tuple[str, int]] = [("main", i) for i in range(len(main))] + [
            ("side", i) for i in range(len(side))
        ]

        for zone, index in combined:
            if generation != self._request_generation:
                return
            target = main if zone == "main" else side
            item = target[index]
            if item.get("image"):
                continue
            name = str(item.get("name") or "")
            if not name:
                continue
            try:
                success, _message = downloader.download_card_image_by_name(name, size="normal")
                if success:
                    path = get_card_image(name, "normal")
                    if path:
                        item["image"] = QUrl.fromLocalFile(str(path)).toString()
                        self._imagesUpdated.emit([dict(x) for x in main], [dict(x) for x in side])
            except Exception:
                continue


def main() -> int:
    app = QGuiApplication(sys.argv)
    app.setApplicationName("MTGO Tools Modern")
    app.setOrganizationName("MTGO Tools")
    app.setFont(QFont("Segoe UI", 10))

    engine = QQmlApplicationEngine()
    backend = Backend()
    engine.rootContext().setContextProperty("backend", backend)

    qml_file = Path(__file__).resolve().parent / "ui_modern" / "Main.qml"
    engine.load(QUrl.fromLocalFile(str(qml_file)))
    if not engine.rootObjects():
        return 1

    backend.start()
    return app.exec()


if __name__ == "__main__":
    raise SystemExit(main())
