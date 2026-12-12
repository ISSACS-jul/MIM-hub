import "../../common"
import "../../services"
import QtQuick

Item {
    id: view

    required property real detailProgress
    required property real answerProgress
    required property color surfaceItem
    required property color surfaceItemHover

    signal requestFocusSearch()

    width: parent ? parent.width : 440
    height: {
        const hList = Math.min(440, Math.max(140, listCol.implicitHeight));
        const hDet = Math.min(485, Math.max(210, detCol.implicitHeight));
        return hList * (1 - detailProgress) + hDet * detailProgress;
    }
    clip: true

    // Lista de preguntas
    Flickable {
        visible: view.detailProgress < 0.99
        opacity: 1.0 - view.detailProgress
        x: -28 * view.detailProgress
        width: parent.width
        height: parent.height
        contentHeight: listCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: listCol
            width: parent.width
            spacing: 7

            Repeater {
                model: MimProvider.filteredQuestions

                delegate: Rectangle {
                    required property var modelData
                    width: listCol.width
                    height: itemCol.implicitHeight + 18
                    radius: 0
                    color: itemMouse.containsMouse ? view.surfaceItemHover : view.surfaceItem
                    border.width: 1
                    border.color: itemMouse.containsMouse
                        ? WalColors.withAlpha(Theme.accent, 0.45)
                        : WalColors.withAlpha(Theme.text, 0.08)
                    scale: itemMouse.pressed ? 0.98 : 1.0

                    Behavior on color { ColorAnimation { duration: 150 } }
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                    Column {
                        id: itemCol
                        x: 12
                        y: 9
                        width: parent.width - 24
                        spacing: 4

                        Row {
                            width: parent.width
                            spacing: 6

                            Text {
                                text: modelData.course || "General"
                                color: Theme.accent
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeSmall
                                font.bold: true
                            }
                            Text {
                                visible: modelData.topic !== ""
                                text: "· " + modelData.topic
                                color: Theme.textDim
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeSmall
                                elide: Text.ElideRight
                                width: Math.max(40, parent.width - 195)
                            }
                            Text {
                                visible: (modelData.image || "") !== ""
                                text: "\u{F02E9}"
                                color: Theme.accent
                                font.family: Theme.font
                                font.pixelSize: Theme.sizeSmall
                            }
                            Text {
                                text: modelData.difficulty
                                color: Theme.textDim
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeSmall
                            }
                        }

                        Text {
                            width: parent.width
                            text: modelData.preview
                            color: Theme.text
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeBody
                            maximumLineCount: 2
                            wrapMode: Text.WordWrap
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            MimProvider.showAnswer = false;
                            MimProvider.selectedQuestion = modelData;
                        }
                    }
                }
            }
        }
    }

    // Detalle de pregunta
    Flickable {
        visible: view.detailProgress > 0.01
        opacity: view.detailProgress
        x: 28 * (1.0 - view.detailProgress)
        width: parent.width
        height: parent.height
        contentHeight: detCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: detCol
            readonly property var q: MimProvider.selectedQuestion || ({})
            width: parent.width
            spacing: 10

            Row {
                width: parent.width
                height: 32

                Rectangle {
                    width: backRow.implicitWidth + 18
                    height: 32
                    radius: 0
                    color: backMouse.containsMouse ? view.surfaceItemHover : view.surfaceItem
                    border.width: 1
                    border.color: WalColors.withAlpha(Theme.text, 0.14)

                    Row {
                        id: backRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: "\u{F004D}"; color: Theme.text; font.family: Theme.font; font.pixelSize: Theme.sizeBody }
                        Text { text: "Volver"; color: Theme.text; font.family: Theme.fontUi; font.pixelSize: Theme.sizeBody; font.bold: true }
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            MimProvider.selectedQuestion = null;
                            MimProvider.showAnswer = false;
                            view.requestFocusSearch();
                        }
                    }
                }

                Item { width: parent.width - 220; height: 1 }

                Rectangle {
                    width: keyRow.implicitWidth + 18
                    height: 32
                    radius: 0
                    color: MimProvider.showAnswer ? WalColors.withAlpha(Theme.accent, 0.28) : (keyMouse.containsMouse ? view.surfaceItemHover : view.surfaceItem)
                    border.width: 1
                    border.color: MimProvider.showAnswer ? Theme.accent : WalColors.withAlpha(Theme.text, 0.14)

                    Row {
                        id: keyRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text {
                            text: MimProvider.showAnswer ? "\u{F0209}" : "\u{F0208}"
                            color: MimProvider.showAnswer ? Theme.accent : Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.sizeBody
                        }
                        Text {
                            text: MimProvider.showAnswer ? "Ocultar clave" : "Ver clave"
                            color: MimProvider.showAnswer ? Theme.accent : Theme.text
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeBody
                            font.bold: true
                        }
                    }

                    MouseArea {
                        id: keyMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MimProvider.showAnswer = !MimProvider.showAnswer
                    }
                }
            }

            Text {
                width: parent.width
                text: [detCol.q.course, detCol.q.topic, detCol.q.subtopic].filter(x => x).join(" · ")
                color: Theme.accent
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeSmall
                font.bold: true
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: promptCol.implicitHeight + 20
                radius: 0
                color: view.surfaceItem
                border.width: 1
                border.color: WalColors.withAlpha(Theme.text, 0.1)

                Column {
                    id: promptCol
                    x: 12
                    y: 10
                    width: parent.width - 24
                    spacing: 10

                    Text {
                        width: parent.width
                        text: detCol.q.prompt || ""
                        color: Theme.text
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeBody + 1
                        lineHeight: 1.25
                        wrapMode: Text.WordWrap
                    }

                    Image {
                        visible: (detCol.q.image || "") !== ""
                        source: detCol.q.image || ""
                        width: parent.width
                        height: visible ? (paintedHeight > 0 ? Math.min(220, Math.max(90, paintedHeight)) : 150) : 0
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        smooth: true
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 6
                visible: (detCol.q.options || []).length > 0

                Repeater {
                    model: detCol.q.options || []

                    delegate: Rectangle {
                        required property var modelData
                        readonly property real hitLevel: modelData.isCorrect ? view.answerProgress : 0.0
                        width: detCol.width
                        height: optRow.implicitHeight + 14
                        radius: 0
                        color: hitLevel > 0.3 ? WalColors.withAlpha("#22c55e", 0.26 * hitLevel) : view.surfaceItem
                        border.width: 1
                        border.color: hitLevel > 0.3 ? "#22c55e" : WalColors.withAlpha(Theme.text, 0.08)

                        Row {
                            id: optRow
                            x: 12
                            y: 7
                            width: parent.width - 24
                            spacing: 8

                            Text {
                                text: modelData.letter + "."
                                color: hitLevel > 0.4 ? "#4ade80" : Theme.accent
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeBody
                                font.bold: true
                            }
                            Text {
                                width: parent.width - 28
                                text: modelData.text
                                color: Theme.text
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeBody
                                lineHeight: 1.2
                                wrapMode: Text.WordWrap
                            }
                        }
                    }
                }
            }

            Rectangle {
                readonly property bool hasExp: (detCol.q.explanation || "") !== ""
                visible: hasExp && view.answerProgress > 0.01
                opacity: view.answerProgress
                width: parent.width
                height: hasExp ? (expTxt.implicitHeight + 18) * view.answerProgress : 0
                clip: true
                radius: 0
                color: WalColors.withAlpha(Theme.accent, 0.16)
                border.width: 1
                border.color: WalColors.withAlpha(Theme.accent, 0.35)

                Text {
                    id: expTxt
                    x: 12
                    y: 9
                    width: parent.width - 24
                    text: "Justificación: " + (detCol.q.explanation || "")
                    color: Theme.text
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall
                    lineHeight: 1.2
                    wrapMode: Text.WordWrap
                }
            }
        }
    }
}
