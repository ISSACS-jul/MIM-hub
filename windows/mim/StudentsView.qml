import "../../common"
import "../../services"
import QtQuick

Item {
    id: view

    required property real detailProgress
    required property real definitivasProgress
    required property color surfaceItem
    required property color surfaceItemHover

    signal requestFocusSearch()

    width: parent ? parent.width : 440
    height: {
        const hList = Math.min(440, Math.max(140, listCol.implicitHeight));
        const hDet = detCol.implicitHeight;
        return hList * (1 - detailProgress) + hDet * detailProgress;
    }
    clip: true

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
            spacing: 6

            Repeater {
                model: MimProvider.filteredStudents

                delegate: Rectangle {
                    required property var modelData
                    width: listCol.width
                    height: 46
                    radius: 0
                    color: rowMouse.containsMouse ? view.surfaceItemHover : view.surfaceItem
                    border.width: 1
                    border.color: rowMouse.containsMouse ? WalColors.withAlpha(Theme.accent, 0.45) : WalColors.withAlpha(Theme.text, 0.08)

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.nombre
                            color: Theme.text
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeBody
                            font.bold: true
                            elide: Text.ElideRight
                            width: parent.width - 110
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 50
                            height: 24
                            radius: 0
                            color: WalColors.withAlpha(Theme.accent, 0.22)
                            Text {
                                anchors.centerIn: parent
                                text: modelData.curso
                                color: Theme.accent
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeSmall
                                font.bold: true
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u{F0142}"
                            color: rowMouse.containsMouse ? Theme.accent : Theme.textDim
                            font.family: Theme.font
                            font.pixelSize: Theme.sizeBody
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            MimProvider.showDefinitivas = false;
                            MimProvider.selectedStudent = modelData;
                        }
                    }
                }
            }
        }
    }

    Column {
        id: detCol
        visible: view.detailProgress > 0.01
        opacity: view.detailProgress
        x: 28 * (1.0 - view.detailProgress)
        readonly property var st: MimProvider.selectedStudent || ({})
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
                        MimProvider.selectedStudent = null;
                        MimProvider.showDefinitivas = false;
                        view.requestFocusSearch();
                    }
                }
            }

            Item { width: Math.max(8, parent.width - 268); height: 1 }

            Rectangle {
                width: defBtnRow.implicitWidth + 18
                height: 32
                radius: 0
                color: MimProvider.showDefinitivas ? WalColors.withAlpha(Theme.accent, 0.28) : (defMouse.containsMouse ? view.surfaceItemHover : view.surfaceItem)
                border.width: 1
                border.color: MimProvider.showDefinitivas ? Theme.accent : WalColors.withAlpha(Theme.text, 0.14)

                Row {
                    id: defBtnRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text {
                        text: MimProvider.showDefinitivas ? "\u{F0209}" : "\u{F0208}"
                        color: MimProvider.showDefinitivas ? Theme.accent : Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.sizeBody
                    }
                    Text {
                        text: MimProvider.showDefinitivas ? "Ocultar definitivas" : "Mostrar definitivas"
                        color: MimProvider.showDefinitivas ? Theme.accent : Theme.text
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeSmall
                        font.bold: true
                    }
                }

                MouseArea {
                    id: defMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MimProvider.showDefinitivas = !MimProvider.showDefinitivas
                }
            }
        }

        Rectangle {
            width: parent.width
            height: infoCol.implicitHeight + 18
            radius: 0
            color: view.surfaceItem
            border.width: 1
            border.color: WalColors.withAlpha(Theme.text, 0.1)

            Column {
                id: infoCol
                x: 12
                y: 9
                width: parent.width - 24
                spacing: 4

                Text {
                    width: parent.width
                    text: detCol.st.nombre || ""
                    color: Theme.text
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeBody + 2
                    font.bold: true
                    elide: Text.ElideRight
                }
                Text {
                    text: "Código: " + (detCol.st.codigo || "—")
                          + "  ·  Curso: " + (detCol.st.curso || "—")
                          + "  ·  Notas: " + (detCol.st.totalNotas || 0)
                    color: Theme.textDim
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall
                }
            }
        }

        Rectangle {
            width: parent.width
            height: catCol.implicitHeight + 18
            radius: 0
            color: view.surfaceItem
            border.width: 1
            border.color: WalColors.withAlpha(Theme.text, 0.1)

            Column {
                id: catCol
                x: 12
                y: 9
                width: parent.width - 24
                spacing: 8

                Text {
                    text: "PROMEDIOS POR CATEGORÍA"
                    color: Theme.textDim
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall - 1
                    font.bold: true
                }

                Repeater {
                    model: (detCol.st.categorias) || []

                    delegate: Row {
                        required property var modelData
                        width: catCol.width
                        spacing: 8

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 9
                            height: 9
                            radius: 0
                            color: modelData.color || Theme.accent
                        }
                        Text {
                            width: parent.width - 84
                            text: modelData.nombre + " (" + modelData.peso + "%)"
                            color: Theme.text
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeBody
                            elide: Text.ElideRight
                        }
                        Text {
                            width: 56
                            horizontalAlignment: Text.AlignRight
                            text: modelData.promedio !== null ? modelData.promedio.toFixed(1) : "—"
                            color: Theme.accent
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeBody
                            font.bold: true
                        }
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: defCol.implicitHeight + 20
            radius: 0
            color: view.definitivasProgress > 0.3 ? WalColors.withAlpha(Theme.accent, 0.2 * view.definitivasProgress) : view.surfaceItem
            border.width: 1
            border.color: view.definitivasProgress > 0.3 ? Theme.accent : WalColors.withAlpha(Theme.text, 0.1)

            Column {
                id: defCol
                x: 12
                y: 10
                width: parent.width - 24
                spacing: 9

                Text {
                    text: "DEFINITIVAS POR PERIODO Y ANUAL"
                    color: Theme.textDim
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall - 1
                    font.bold: true
                }

                Row {
                    width: parent.width
                    spacing: 6

                    Repeater {
                        model: (detCol.st.periodos) || []

                        delegate: Rectangle {
                            required property var modelData
                            readonly property int countP: ((detCol.st.periodos) || []).length
                            width: Math.max(54, (defCol.width - 104 - Math.max(0, countP - 1) * 6) / Math.max(1, countP))
                            height: 44
                            radius: 0
                            color: WalColors.withAlpha(Theme.text, 0.08)
                            border.width: 1
                            border.color: WalColors.withAlpha(Theme.text, 0.1)

                            Column {
                                anchors.centerIn: parent
                                spacing: 2
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "P" + modelData.periodo
                                    color: Theme.textDim
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeSmall - 1
                                    font.bold: true
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: view.definitivasProgress > 0.45
                                          ? (modelData.promedio !== null ? modelData.promedio.toFixed(1) : "—")
                                          : "•••"
                                    color: view.definitivasProgress > 0.45 ? Theme.text : Theme.textDim
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeBody
                                    font.bold: true
                                }
                            }
                        }
                    }

                    Rectangle {
                        width: 98
                        height: 44
                        radius: 0
                        color: view.definitivasProgress > 0.45 ? WalColors.withAlpha(Theme.accent, 0.28) : WalColors.withAlpha(Theme.text, 0.1)
                        border.width: 1
                        border.color: view.definitivasProgress > 0.45 ? Theme.accent : WalColors.withAlpha(Theme.text, 0.14)

                        Column {
                            anchors.centerIn: parent
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "ANUAL"
                                color: Theme.accent
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeSmall - 1
                                font.bold: true
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: view.definitivasProgress > 0.45
                                      ? (detCol.st.promedioAnual !== null ? detCol.st.promedioAnual.toFixed(1) : "—")
                                      : "•••"
                                color: view.definitivasProgress > 0.45 ? Theme.accent : Theme.textDim
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeBody + 1
                                font.bold: true
                            }
                        }
                    }
                }
            }
        }
    }
}
