import "../../common"
import "../../services"
import QtQuick

Column {
    id: view

    required property color surfaceItem
    required property color surfaceRaised

    readonly property var dayNames: ["Lun", "Mar", "Mié", "Jue", "Vie", "Sáb"]
    readonly property int todayNum: {
        const d = new Date().getDay();
        return d === 0 ? 7 : d;
    }
    property int selectedDay: todayNum >= 1 && todayNum <= 6 ? todayNum : 1
    property bool addingBlock: false

    readonly property string nowHHMM: {
        const now = new Date();
        return String(now.getHours()).padStart(2, "0") + ":" + String(now.getMinutes()).padStart(2, "0");
    }

    readonly property var currentBlock: {
        for (let i = 0; i < MimProvider.schedule.length; i++) {
            const b = MimProvider.schedule[i];
            if (b.day === todayNum && b.start <= nowHHMM && nowHHMM < b.end)
                return b;
        }
        return null;
    }

    readonly property var nextBlock: {
        for (let i = 0; i < MimProvider.schedule.length; i++) {
            const b = MimProvider.schedule[i];
            if (b.day === todayNum && b.start > nowHHMM)
                return b;
        }
        return null;
    }

    readonly property var dayBlocks: MimProvider.schedule.filter(b => b.day === view.selectedDay)

    width: parent ? parent.width : 440
    spacing: 9

    // Estado actual o siguiente clase
    Rectangle {
        width: parent.width
        height: nowCol.implicitHeight + 16
        radius: 0
        color: view.currentBlock ? WalColors.withAlpha(Theme.accent, 0.2) : view.surfaceItem
        border.width: 1
        border.color: view.currentBlock ? Theme.accent : WalColors.withAlpha(Theme.text, 0.12)

        Column {
            id: nowCol
            x: 11
            y: 8
            width: parent.width - 22
            spacing: 3

            Text {
                text: view.currentBlock
                      ? ("EN CURSO · " + view.currentBlock.start + " - " + view.currentBlock.end)
                      : ("SIN CLASE EN CURSO (" + view.nowHHMM + ")")
                color: view.currentBlock ? Theme.accent : Theme.textDim
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeSmall - 1
                font.bold: true
            }
            Text {
                width: parent.width
                text: view.currentBlock
                      ? ((view.currentBlock.course ? view.currentBlock.course + " · " : "") + view.currentBlock.subject + (view.currentBlock.room ? " (" + view.currentBlock.room + ")" : ""))
                      : (view.nextBlock
                         ? ("Siguiente hoy: " + view.nextBlock.start + " · " + (view.nextBlock.course ? view.nextBlock.course + " " : "") + view.nextBlock.subject)
                         : "No hay más clases programadas hoy.")
                color: Theme.text
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeBody
                font.bold: true
                elide: Text.ElideRight
            }
        }
    }

    // Días + botón + Clase
    Row {
        width: parent.width
        spacing: 4

        Repeater {
            model: 6

            delegate: Rectangle {
                required property int index
                readonly property int dVal: index + 1
                readonly property bool sel: view.selectedDay === dVal
                width: Math.floor((view.width - 86) / 6)
                height: 28
                radius: 0
                color: sel ? WalColors.withAlpha(Theme.accent, 0.28) : view.surfaceItem
                border.width: 1
                border.color: sel ? Theme.accent : WalColors.withAlpha(Theme.text, 0.1)

                Text {
                    anchors.centerIn: parent
                    text: view.dayNames[index] + (dVal === view.todayNum ? "•" : "")
                    color: sel ? Theme.accent : Theme.text
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall - 1
                    font.bold: true
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: view.selectedDay = dVal
                }
            }
        }

        Rectangle {
            width: 66
            height: 28
            radius: 0
            color: view.addingBlock ? WalColors.withAlpha(Theme.accent, 0.3) : view.surfaceItem
            border.width: 1
            border.color: Theme.accent

            Text {
                anchors.centerIn: parent
                text: view.addingBlock ? "Cerrar" : "+ Clase"
                color: Theme.accent
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeSmall
                font.bold: true
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: view.addingBlock = !view.addingBlock
            }
        }
    }

    // Constructor de bloque
    Rectangle {
        visible: view.addingBlock
        width: parent.width
        height: formCol.implicitHeight + 16
        radius: 0
        color: view.surfaceRaised
        border.width: 1
        border.color: WalColors.withAlpha(Theme.accent, 0.45)

        Column {
            id: formCol
            x: 10
            y: 8
            width: parent.width - 20
            spacing: 6

            Row {
                width: parent.width
                spacing: 6

                Rectangle {
                    width: 78; height: 28; color: view.surfaceItem; border.width: 1; border.color: WalColors.withAlpha(Theme.text, 0.18)
                    TextInput { id: inStart; anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.family: Theme.fontUi; font.pixelSize: Theme.sizeSmall; text: "07:00" }
                }
                Rectangle {
                    width: 78; height: 28; color: view.surfaceItem; border.width: 1; border.color: WalColors.withAlpha(Theme.text, 0.18)
                    TextInput { id: inEnd; anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.family: Theme.fontUi; font.pixelSize: Theme.sizeSmall; text: "08:00" }
                }
                Rectangle {
                    width: parent.width - 168; height: 28; color: view.surfaceItem; border.width: 1; border.color: WalColors.withAlpha(Theme.text, 0.18)
                    TextInput { id: inCourse; anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.family: Theme.fontUi; font.pixelSize: Theme.sizeSmall; text: "10°" }
                }
            }

            Row {
                width: parent.width
                spacing: 6

                Rectangle {
                    width: parent.width - 144; height: 28; color: view.surfaceItem; border.width: 1; border.color: WalColors.withAlpha(Theme.text, 0.18)
                    TextInput { id: inSubj; anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.family: Theme.fontUi; font.pixelSize: Theme.sizeSmall; text: "" }
                }
                Rectangle {
                    width: 68; height: 28; color: view.surfaceItem; border.width: 1; border.color: WalColors.withAlpha(Theme.text, 0.18)
                    TextInput { id: inRoom; anchors.fill: parent; anchors.margins: 6; color: Theme.text; font.family: Theme.fontUi; font.pixelSize: Theme.sizeSmall; text: "Aula" }
                }
                Rectangle {
                    width: 64; height: 28; color: WalColors.withAlpha(Theme.accent, 0.28); border.width: 1; border.color: Theme.accent
                    Text { anchors.centerIn: parent; text: "Guardar"; color: Theme.accent; font.family: Theme.fontUi; font.pixelSize: Theme.sizeSmall; font.bold: true }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (inSubj.text.trim() !== "") {
                                MimProvider.addScheduleBlock(view.selectedDay, inStart.text, inEnd.text, inCourse.text, inSubj.text, inRoom.text);
                                inSubj.text = "";
                                view.addingBlock = false;
                            }
                        }
                    }
                }
            }
        }
    }

    // Bloques del día
    Flickable {
        width: parent.width
        height: Math.min(340, Math.max(120, dayCol.implicitHeight))
        contentHeight: dayCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: dayCol
            width: parent.width
            spacing: 6

            Text {
                visible: view.dayBlocks.length === 0
                text: "Sin clases registradas para este día. Pulsa '+ Clase' para añadir."
                color: Theme.textDim
                font.family: Theme.fontUi
                font.pixelSize: Theme.sizeBody
            }

            Repeater {
                model: view.dayBlocks

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool isNow: view.selectedDay === view.todayNum && modelData.start <= view.nowHHMM && view.nowHHMM < modelData.end
                    width: dayCol.width
                    height: 46
                    radius: 0
                    color: isNow ? WalColors.withAlpha(Theme.accent, 0.22) : view.surfaceItem
                    border.width: 1
                    border.color: isNow ? Theme.accent : WalColors.withAlpha(Theme.text, 0.1)

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 82
                            text: modelData.start + "-" + modelData.end
                            color: isNow ? Theme.accent : Theme.textDim
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeSmall
                            font.bold: true
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 122
                            spacing: 1

                            Text {
                                width: parent.width
                                text: (modelData.course ? modelData.course + " · " : "") + modelData.subject
                                color: Theme.text
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeBody
                                font.bold: true
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: modelData.room !== ""
                                text: modelData.room
                                color: Theme.textDim
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeSmall - 1
                            }
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 24; height: 24; color: "transparent"
                            Text { anchors.centerIn: parent; text: "\u{F0156}"; color: Theme.textDim; font.family: Theme.font; font.pixelSize: Theme.sizeSmall }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: MimProvider.removeScheduleBlock(modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
