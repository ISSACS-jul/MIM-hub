import "../../common"
import "../../services"
import QtQuick

Column {
    id: view

    required property color surfaceItem
    required property color surfaceItemHover

    readonly property var activeCourse: MimProvider.selectedCourse || (MimProvider.courses.length > 0 ? MimProvider.courses[0] : ({}))
    property real chartReveal: 0.0
    property string expandedCatId: ""

    readonly property real scaleMax: {
        const cfgMax = Number(MimProvider.config.notaMaxima || MimProvider.config.maxNota || 0);
        if (cfgMax > 0) return cfgMax;
        const cats = activeCourse.categorias || [];
        let top = 0;
        for (let i = 0; i < cats.length; i++) {
            if ((cats[i].promedio || 0) > top) top = cats[i].promedio;
        }
        if (top <= 5.0) return 5.0;
        if (top <= 10.0) return 10.0;
        return 50.0;
    }

    function playBars() {
        barAnim.stop();
        chartReveal = 0.0;
        barAnim.start();
    }

    NumberAnimation {
        id: barAnim
        target: view
        property: "chartReveal"
        from: 0.0
        to: 1.0
        duration: 500
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
    }

    width: parent ? parent.width : 440
    spacing: 10

    Flow {
        width: parent.width
        spacing: 6

        Repeater {
            model: MimProvider.courses

            delegate: Rectangle {
                required property var modelData
                readonly property bool selected: (view.activeCourse.id || "") === modelData.id
                width: pillTxt.implicitWidth + 20
                height: 32
                radius: 0
                color: selected ? WalColors.withAlpha(Theme.accent, 0.28) : (pillMouse.containsMouse ? view.surfaceItemHover : view.surfaceItem)
                border.width: 1
                border.color: selected ? Theme.accent : WalColors.withAlpha(Theme.text, 0.12)

                Text {
                    id: pillTxt
                    anchors.centerIn: parent
                    text: modelData.nombre + " (" + modelData.estudiantes + ")"
                    color: selected ? Theme.accent : Theme.text
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeSmall
                    font.bold: true
                }

                MouseArea {
                    id: pillMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        MimProvider.selectedCourse = modelData;
                        view.expandedCatId = "";
                        view.playBars();
                    }
                }
            }
        }
    }

    Flickable {
        width: parent.width
        height: Math.min(435, Math.max(130, box.height))
        contentHeight: box.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Rectangle {
            id: box
            width: parent.width
            height: col.implicitHeight + 22
            radius: 0
            color: view.surfaceItem
            border.width: 1
            border.color: WalColors.withAlpha(Theme.text, 0.1)

            Column {
                id: col
                x: 12
                y: 11
                width: parent.width - 24
                spacing: 10

                Row {
                    width: parent.width
                    Text {
                        width: parent.width - 145
                        text: "DESEMPEÑO POR CATEGORÍA · " + (view.activeCourse.nombre || "")
                        color: Theme.textDim
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeSmall - 1
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Text {
                        width: 145
                        horizontalAlignment: Text.AlignRight
                        text: "Clic en barra = actividades"
                        color: Theme.textFaint
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeSmall - 2
                    }
                }

                Text {
                    visible: (view.activeCourse.categorias || []).length === 0
                    text: "Sin categorías o calificaciones registradas en este curso."
                    color: Theme.textDim
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.sizeBody
                }

                Repeater {
                    model: view.activeCourse.categorias || []

                    delegate: Rectangle {
                        id: barCard
                        required property var modelData
                        readonly property real ratio: Math.max(0, Math.min(1, (modelData.promedio || 0) / view.scaleMax))
                        readonly property bool expanded: view.expandedCatId === modelData.id
                        readonly property var acts: modelData.actividades || []

                        width: col.width
                        height: barInner.implicitHeight + 14
                        radius: 0
                        color: expanded ? WalColors.withAlpha(modelData.color || Theme.accent, 0.14) : WalColors.withAlpha(Theme.text, 0.04)
                        border.width: 1
                        border.color: expanded ? (modelData.color || Theme.accent) : WalColors.withAlpha(Theme.text, 0.08)

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.expandedCatId = barCard.expanded ? "" : modelData.id
                        }

                        Column {
                            id: barInner
                            x: 10
                            y: 7
                            width: parent.width - 20
                            spacing: 6

                            Row {
                                width: parent.width
                                Text {
                                    width: parent.width - 80
                                    text: (barCard.expanded ? "▾ " : "▸ ") + modelData.nombre + " (" + modelData.peso + "%)"
                                    color: Theme.text
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeBody
                                    font.bold: barCard.expanded
                                    elide: Text.ElideRight
                                }
                                Text {
                                    width: 80
                                    horizontalAlignment: Text.AlignRight
                                    text: modelData.hasData ? (modelData.promedio * view.chartReveal).toFixed(1) : "—"
                                    color: modelData.color || Theme.accent
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeBody
                                    font.bold: true
                                }
                            }

                            Rectangle {
                                width: parent.width
                                height: 11
                                color: WalColors.withAlpha(Theme.text, 0.12)
                                Rectangle {
                                    width: parent.width * barCard.ratio * view.chartReveal
                                    height: parent.height
                                    color: modelData.color || Theme.accent
                                }
                            }

                            Column {
                                visible: barCard.expanded
                                width: parent.width
                                spacing: 6
                                topPadding: 4

                                Repeater {
                                    model: barCard.acts

                                    delegate: Column {
                                        required property var modelData
                                        readonly property real aRatio: modelData.promedio !== null
                                            ? Math.max(0, Math.min(1, modelData.promedio / view.scaleMax))
                                            : 0.0
                                        width: barInner.width
                                        spacing: 3

                                        Row {
                                            width: parent.width
                                            Text {
                                                width: parent.width - 70
                                                text: "P" + modelData.periodo + " · " + modelData.nombre
                                                color: Theme.textDim
                                                font.family: Theme.fontUi
                                                font.pixelSize: Theme.sizeSmall
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                width: 70
                                                horizontalAlignment: Text.AlignRight
                                                text: modelData.promedio !== null ? modelData.promedio.toFixed(1) : "—"
                                                color: Theme.text
                                                font.family: Theme.fontUi
                                                font.pixelSize: Theme.sizeSmall
                                                font.bold: true
                                            }
                                        }

                                        Rectangle {
                                            width: parent.width
                                            height: 6
                                            color: WalColors.withAlpha(Theme.text, 0.1)
                                            Rectangle {
                                                width: parent.width * aRatio
                                                height: parent.height
                                                color: Qt.lighter(barCard.modelData.color || Theme.accent, 1.2)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
