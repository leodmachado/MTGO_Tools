import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    width: 1480
    height: 920
    minimumWidth: 1120
    minimumHeight: 720
    visible: true
    title: "MTGO Tools — Modern UI"
    color: "#0D1016"

    property color bg: "#0D1016"
    property color surface: "#141922"
    property color surface2: "#1A202B"
    property color surface3: "#202735"
    property color border: "#2B3444"
    property color text: "#F4F6FA"
    property color textMuted: "#97A2B5"
    property color accent: "#4B8DFF"
    property color accentSoft: "#20375F"
    property color success: "#49C78E"
    property color warning: "#E3AD54"
    property int navIndex: 2

    font.family: "Segoe UI"

    ListModel {
        id: navModel
        ListElement { icon: "◉"; label: "Dashboard" }
        ListElement { icon: "◇"; label: "Metagame" }
        ListElement { icon: "♠"; label: "Deck Research" }
        ListElement { icon: "✦"; label: "Deck Builder" }
        ListElement { icon: "⚔"; label: "Matches" }
        ListElement { icon: "◎"; label: "Opponents" }
        ListElement { icon: "▣"; label: "Collection" }
    }

    function sectionName(index) {
        return navModel.get(index).label
    }

    component Panel: Rectangle {
        radius: 14
        color: root.surface
        border.width: 1
        border.color: root.border
    }

    component SoftButton: Rectangle {
        id: button
        property string label: "Button"
        property string icon: ""
        property bool primary: false
        signal clicked()
        implicitHeight: 40
        implicitWidth: buttonText.implicitWidth + 36 + (icon === "" ? 0 : 18)
        radius: 9
        color: buttonMouse.containsMouse ? (primary ? "#5B99FF" : root.surface3)
                                         : (primary ? root.accent : root.surface2)
        border.width: primary ? 0 : 1
        border.color: root.border
        Behavior on color { ColorAnimation { duration: 110 } }
        Row {
            anchors.centerIn: parent
            spacing: 8
            Text { visible: button.icon !== ""; text: button.icon; color: root.text; font.pixelSize: 13 }
            Text { id: buttonText; text: button.label; color: root.text; font.pixelSize: 13; font.weight: Font.DemiBold }
        }
        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    component StatCard: Panel {
        property string metricLabel: "Metric"
        property string metricValue: "—"
        property string note: ""
        Layout.fillWidth: true
        Layout.preferredHeight: 104
        Column {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 7
            Text { text: parent.parent.metricLabel; color: root.textMuted; font.pixelSize: 12 }
            Row {
                spacing: 10
                Text { text: parent.parent.metricValue; color: root.text; font.pixelSize: 25; font.weight: Font.DemiBold }
                Text { anchors.verticalCenter: parent.children[0].verticalCenter; text: parent.parent.note; color: root.success; font.pixelSize: 10 }
            }
        }
    }

    component CardTile: Rectangle {
        id: cardTile
        required property var cardData
        width: 138
        height: 196
        radius: 11
        color: root.surface2
        border.width: 1
        border.color: tileMouse.containsMouse ? "#4A6FA8" : root.border
        clip: true

        Image {
            id: art
            anchors.fill: parent
            source: cardTile.cardData.image || ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: status === Image.Ready
        }

        Rectangle {
            anchors.fill: parent
            visible: !art.visible
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#293345" }
                GradientStop { position: 0.5; color: "#1C2330" }
                GradientStop { position: 1.0; color: "#111720" }
            }
            Column {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 10
                spacing: 4
                Text {
                    width: parent.width
                    text: cardTile.cardData.name || "Card"
                    color: root.text
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
                Text { text: "Loading artwork…"; color: root.textMuted; font.pixelSize: 9 }
            }
        }

        Rectangle {
            width: 28; height: 28; radius: 14
            anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 7
            color: "#E9EEF7"
            Text { anchors.centerIn: parent; text: cardTile.cardData.copies || "1"; color: "#172033"; font.pixelSize: 11; font.weight: Font.Bold }
        }

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 42
            color: "#D90D1118"
            visible: art.visible
            Text {
                anchors.fill: parent
                anchors.margins: 7
                text: cardTile.cardData.name || ""
                color: "white"
                font.pixelSize: 10
                font.weight: Font.DemiBold
                verticalAlignment: Text.AlignVCenter
                elide: Text.ElideRight
            }
        }

        MouseArea { id: tileMouse; anchors.fill: parent; hoverEnabled: true }
    }

    component PlaceholderPage: Item {
        property string pageTitle: "Module"
        property string pageText: "This module is waiting for backend migration."
        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 650)
            spacing: 12
            Text { width: parent.width; text: pageTitle; color: root.text; font.pixelSize: 30; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter }
            Text { width: parent.width; text: pageText; color: root.textMuted; font.pixelSize: 14; wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.preferredWidth: 224
            Layout.fillHeight: true
            color: "#10141C"

            Rectangle { anchors.right: parent.right; width: 1; height: parent.height; color: root.border; opacity: 0.65 }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 72
                    Row {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 11
                        Rectangle {
                            width: 36; height: 36; radius: 10
                            gradient: Gradient {
                                GradientStop { position: 0; color: "#65A2FF" }
                                GradientStop { position: 1; color: "#6C57E8" }
                            }
                            Text { anchors.centerIn: parent; text: "M"; color: "white"; font.pixelSize: 17; font.weight: Font.Bold }
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1
                            Text { text: "MTGO TOOLS"; color: root.text; font.pixelSize: 14; font.weight: Font.Bold; font.letterSpacing: 0.6 }
                            Text { text: "Modern workspace"; color: root.textMuted; font.pixelSize: 10 }
                        }
                    }
                }

                Repeater {
                    model: navModel
                    delegate: Rectangle {
                        required property int index
                        required property string icon
                        required property string label
                        Layout.fillWidth: true
                        Layout.preferredHeight: 43
                        radius: 10
                        property bool active: root.navIndex === index
                        color: active ? root.accentSoft : (navMouse.containsMouse ? root.surface2 : "transparent")
                        border.width: active ? 1 : 0
                        border.color: active ? "#385B93" : "transparent"
                        Behavior on color { ColorAnimation { duration: 110 } }
                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 13
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 12
                            Text { text: icon; color: parent.parent.active ? "#79ABFF" : root.textMuted; font.pixelSize: 16; width: 20; horizontalAlignment: Text.AlignHCenter }
                            Text { text: label; color: parent.parent.active ? root.text : root.textMuted; font.pixelSize: 13; font.weight: parent.parent.active ? Font.DemiBold : Font.Medium }
                        }
                        MouseArea {
                            id: navMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.navIndex = index
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Panel {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 72
                    color: "#121923"
                    Row {
                        anchors.fill: parent
                        anchors.margins: 11
                        spacing: 10
                        Rectangle { width: 9; height: 9; radius: 5; color: backend.busy ? root.warning : root.success; anchors.verticalCenter: parent.verticalCenter }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Text { text: backend.busy ? "MTGO Tools busy" : "MTGO connected"; color: root.text; font.pixelSize: 11; font.weight: Font.DemiBold }
                            Text { text: backend.statusText; color: root.textMuted; font.pixelSize: 8; width: 150; elide: Text.ElideRight }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 43
                    radius: 9
                    color: settingsMouse.containsMouse ? root.surface2 : "transparent"
                    Row {
                        anchors.left: parent.left; anchors.leftMargin: 13; anchors.verticalCenter: parent.verticalCenter; spacing: 12
                        Text { text: "⚙"; color: root.textMuted; font.pixelSize: 15; width: 20; horizontalAlignment: Text.AlignHCenter }
                        Text { text: "Settings"; color: root.textMuted; font.pixelSize: 13 }
                    }
                    MouseArea { id: settingsMouse; anchors.fill: parent; hoverEnabled: true }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 108
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 26
                        anchors.rightMargin: 26
                        spacing: 16
                        Column {
                            Layout.fillWidth: true
                            spacing: 4
                            Text { text: root.sectionName(root.navIndex); color: root.text; font.pixelSize: 27; font.weight: Font.DemiBold }
                            Text { text: "Research, compare and prepare your next MTGO match."; color: root.textMuted; font.pixelSize: 12 }
                        }
                        SoftButton { label: "Refresh"; icon: "↻"; onClicked: backend.refresh() }
                    }
                }

                StackLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    currentIndex: root.navIndex

                    Item {
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 26
                            anchors.rightMargin: 26
                            anchors.bottomMargin: 24
                            spacing: 14
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12
                                StatCard { metricLabel: "Archetypes"; metricValue: backend.summary.archetypeCount || "0"; note: backend.currentFormat }
                                StatCard { metricLabel: "Decks indexed"; metricValue: backend.summary.deckCount || "0"; note: "live backend" }
                                StatCard { metricLabel: "Top archetype"; metricValue: backend.summary.topName || "—"; note: backend.summary.topShare || "" }
                            }
                            Panel {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Text { text: "Connected dashboard"; color: root.text; font.pixelSize: 24; font.weight: Font.DemiBold }
                                    Text { text: "The summary above is already fed by the existing MTGO Tools metagame service."; color: root.textMuted; font.pixelSize: 12 }
                                }
                            }
                        }
                    }

                    Item {
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 26
                            anchors.rightMargin: 26
                            anchors.bottomMargin: 24
                            spacing: 16
                            Panel {
                                Layout.preferredWidth: 390
                                Layout.fillHeight: true
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 10
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: backend.currentFormat + " archetypes"; color: root.text; font.pixelSize: 17; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                        Text { text: backend.archetypes.length + " found"; color: root.textMuted; font.pixelSize: 10 }
                                    }
                                    ListView {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        clip: true
                                        spacing: 5
                                        model: backend.archetypes
                                        delegate: Rectangle {
                                            width: ListView.view.width
                                            height: 58
                                            radius: 9
                                            color: metaMouse.containsMouse ? root.surface3 : "transparent"
                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.margins: 10
                                                Column {
                                                    Layout.fillWidth: true
                                                    Text { text: modelData.name; color: root.text; font.pixelSize: 12; font.weight: Font.DemiBold }
                                                    Text { text: modelData.deckCount > 0 ? modelData.deckCount + " decks" : ""; color: root.textMuted; font.pixelSize: 9 }
                                                }
                                                Text { text: modelData.share || ""; color: "#7FACFF"; font.pixelSize: 11; font.weight: Font.DemiBold }
                                            }
                                            MouseArea {
                                                id: metaMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: { backend.selectArchetype(index); root.navIndex = 2 }
                                            }
                                        }
                                    }
                                }
                            }
                            Panel {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 8
                                    Text { text: backend.summary.topName || "Metagame"; color: root.text; font.pixelSize: 30; font.weight: Font.DemiBold }
                                    Text { text: "Top share: " + (backend.summary.topShare || "—"); color: root.textMuted; font.pixelSize: 14 }
                                    Text { text: "Trend charts will plug into the existing stats service next."; color: root.textMuted; font.pixelSize: 12 }
                                }
                            }
                        }
                    }

                    Item {
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 26
                            anchors.rightMargin: 26
                            anchors.bottomMargin: 24
                            spacing: 14

                            Panel {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 62
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 11
                                    spacing: 10
                                    Text { text: "Format"; color: root.textMuted; font.pixelSize: 11 }
                                    ComboBox {
                                        model: backend.formats
                                        currentIndex: 0
                                        onActivated: backend.setFormat(currentText)
                                        implicitWidth: 160
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text { text: backend.statusText; color: root.textMuted; font.pixelSize: 10 }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 16

                                Panel {
                                    Layout.preferredWidth: 315
                                    Layout.fillHeight: true
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 14
                                        spacing: 9
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Archetypes"; color: root.text; font.pixelSize: 16; font.weight: Font.DemiBold; Layout.fillWidth: true }
                                            Text { text: backend.archetypes.length + " found"; color: root.textMuted; font.pixelSize: 10 }
                                        }
                                        ListView {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            clip: true
                                            spacing: 5
                                            model: backend.archetypes
                                            delegate: Rectangle {
                                                width: ListView.view.width
                                                height: 58
                                                radius: 9
                                                color: archMouse.containsMouse ? root.surface3 : "transparent"
                                                border.width: archMouse.containsMouse ? 1 : 0
                                                border.color: "#355A90"
                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.margins: 10
                                                    Column {
                                                        Layout.fillWidth: true
                                                        spacing: 2
                                                        Text { width: parent.width; text: modelData.name; color: root.text; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideRight }
                                                        Text { text: modelData.deckCount > 0 ? modelData.deckCount + " recent decks" : "Select to load decks"; color: root.textMuted; font.pixelSize: 9 }
                                                    }
                                                    Text { text: modelData.share || ""; color: "#78A8FF"; font.pixelSize: 10; font.weight: Font.DemiBold }
                                                }
                                                MouseArea {
                                                    id: archMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: backend.selectArchetype(index)
                                                }
                                            }
                                        }
                                    }
                                }

                                Panel {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 14
                                        spacing: 10
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Column {
                                                Layout.fillWidth: true
                                                spacing: 2
                                                Text { text: backend.deckTitle; color: root.text; font.pixelSize: 18; font.weight: Font.DemiBold }
                                                Text { width: parent.width; text: backend.deckSubtitle; color: root.textMuted; font.pixelSize: 10; elide: Text.ElideRight }
                                            }
                                        }
                                        ScrollView {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            clip: true
                                            contentWidth: availableWidth
                                            Grid {
                                                width: parent.width
                                                columns: Math.max(1, Math.floor(width / 150))
                                                columnSpacing: 10
                                                rowSpacing: 10
                                                Repeater { model: backend.deckCards; delegate: CardTile { cardData: modelData } }
                                            }
                                        }
                                        Rectangle { Layout.fillWidth: true; height: 1; color: root.border }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            Text { text: "Sideboard"; color: root.text; font.pixelSize: 13; font.weight: Font.DemiBold }
                                            Text { text: backend.sideboardCards.length + " unique cards"; color: root.textMuted; font.pixelSize: 10 }
                                            Item { Layout.fillWidth: true }
                                        }
                                        ScrollView {
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: backend.sideboardCards.length > 0 ? 215 : 38
                                            contentHeight: 196
                                            ScrollBar.vertical.policy: ScrollBar.AlwaysOff
                                            Row {
                                                spacing: 10
                                                Repeater { model: backend.sideboardCards; delegate: CardTile { cardData: modelData } }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    PlaceholderPage { pageTitle: "Deck Builder"; pageText: "The modern shell is ready. Next we will connect the existing card search, mana filters, deck editing and save/load workflow." }
                    PlaceholderPage { pageTitle: "Matches"; pageText: "The existing GameLog and match-history services will be reused here rather than rewritten." }
                    PlaceholderPage { pageTitle: "Opponents"; pageText: "The current opponent tracker and MTGO detection logic will plug into this page in a later migration pass." }
                    PlaceholderPage { pageTitle: "Collection"; pageText: "The .NET MTGO Bridge and collection service stay in the existing backend; this page will consume them after Deck Research is stable." }
                }
            }
        }
    }
}
