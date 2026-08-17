# MTGO Tools Modern UI — Phase 2

This branch introduces a parallel PySide6/QML front-end. It does **not** replace `main.py` or remove the wxPython UI.

## Connected now

- Real `FORMAT_OPTIONS` from MTGO Tools
- Real archetype data through `MetagameService`
- Real deck lists through `MetagameRepository`
- Real deck parsing through `DeckParser`
- Real card-image cache/download path through the existing `image_service`
- Working navigation between the modern pages

Dashboard and Metagame already consume the live archetype feed. Deck Research is the first connected workflow. Builder, Matches, Opponents and Collection remain explicit placeholders for the next migration passes.

## Install

```powershell
cd C:\Users\leiza\MTGO_Tools
.\.venv\Scripts\python.exe -m pip install -r requirements-modern.txt
.\.venv\Scripts\python.exe modern.py
```

The legacy app remains available with:

```powershell
.\.venv\Scripts\python.exe main.py
```

## Development strategy

The modern UI is intentionally kept parallel to the legacy UI while backend services are reused. This lets us migrate screen by screen without destabilizing the existing application.
