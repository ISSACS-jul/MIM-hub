import "../common"
import "../services"
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    required property var screen

    // Esquina activa: "bottom-right" | "bottom-left" | "top-right" | "top-left"
    property string corner: "bottom-right"

    // =========================================================================
    // DEFINICIÓN MODULAR DE PÉTALOS
    // Para añadir más pétalos en el futuro, solo agrega un objeto a esta lista.
    // =========================================================================
    readonly property var petals: [
        {
            id: "bpmim",
            label: "Preguntas",
            sub: "BPMIM",
            glyph: "\u{F0474}",
            accent: WalColors.color4,
            view: "bpmim"
        },
        {
            id: "students",
            label: "Estudiantes",
            sub: "EvMIM",
            glyph: "\u{F0004}",
            accent: WalColors.color2,
            view: "students"
        },
        {
            id: "courses",
            label: "Cursos",
            sub: "Gráficas",
            glyph: "\u{F012A}",
            accent: WalColors.color5,
            view: "courses"
        }
    ]

    // Paleta de superficies luminosas basadas en WalColors
    readonly property color surfaceBase: Qt.lighter(WalColors.color0, 1.55)
    readonly property color surfaceRaised: Qt.lighter(WalColors.color0, 1.85)
    readonly property color surfaceItem: WalColors.withAlpha(Theme.text, 0.09)
    readonly property color surfaceItemHover: WalColors.withAlpha(Theme.accent, 0.22)

    readonly property bool isRight: corner.indexOf("right") !== -1
    readonly property bool isBottom: corner.indexOf("bottom") !== -1

    readonly property real startAngle: {
        if (isBottom && isRight) return Math.PI;          // 180° -> 270°
        if (isBottom && !isRight) return 1.5 * Math.PI;   // 270° -> 360°
        if (!isBottom && !isRight) return 0.0;            // 0°   -> 90°
        return 0.5 * Math.PI;                             // 90°  -> 180°
    }
    readonly property real endAngle: startAngle + Math.PI / 2

    property bool fanOpen: false
    property string activeView: ""   // "" | "bpmim" | "students" | "courses"
    property bool pinned: false
    property int hoveredPetal: -1

    // Progresos animados globales
    property real fanProgress: fanOpen ? 1.0 : 0.0
    property real cardProgress: activeView !== "" ? 1.0 : 0.0

    // Progresos animados internos
    readonly property bool inQuestionDetail: activeView === "bpmim" && MimProvider.selectedQuestion !== null
    readonly property bool inStudentDetail: activeView === "students" && MimProvider.selectedStudent !== null
    property real qDetailProgress: inQuestionDetail ? 1.0 : 0.0
    property real sDetailProgress: inStudentDetail ? 1.0 : 0.0
    property real answerProgress: MimProvider.showAnswer ? 1.0 : 0.0
    property real definitivasProgress: MimProvider.showDefinitivas ? 1.0 : 0.0

    property var petalHoverLevels: [0, 0, 0]
    property var petalEnterLevels: [0, 0, 0]

    readonly property real innerRadius: 68
    readonly property real outerRadius: 240
    readonly property real canvasSize: 316

    Behavior on fanProgress {
        NumberAnimation {
            duration: root.fanOpen ? 460 : 250
            easing.type: root.fanOpen ? Easing.OutBack : Easing.InCubic
            easing.overshoot: 1.22
        }
    }

    Behavior on cardProgress {
        NumberAnimation {
            duration: root.activeView !== "" ? 420 : 230
            easing.type: root.activeView !== "" ? Easing.OutBack : Easing.InCubic
            easing.overshoot: 1.06
        }
    }

    Behavior on qDetailProgress {
        NumberAnimation {
            duration: 320
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    Behavior on sDetailProgress {
        NumberAnimation {
            duration: 320
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    Behavior on answerProgress {
        NumberAnimation {
            duration: 280
            easing.type: Easing.OutCubic
        }
    }

    Behavior on definitivasProgress {
        NumberAnimation {
            duration: 280
            easing.type: Easing.OutCubic
        }
    }

    FrameAnimation {
        id: petalPhysics
        running: root.fanProgress > 0.002 || root.fanOpen
        onTriggered: {
            const n = root.petals.length;
            let hArr = root.petalHoverLevels.slice();
            let eArr = root.petalEnterLevels.slice();
            while (hArr.length < n) hArr.push(0);
            while (eArr.length < n) eArr.push(0);

            let dirty = false;
            const dt = Math.min(0.05, frameTime);
            const kHover = 1 - Math.exp(-dt * 18);
            const kEnter = 1 - Math.exp(-dt * 14);

            for (let i = 0; i < n; i++) {
                const targetH = (root.hoveredPetal === i && root.fanOpen) ? 1.0 : 0.0;
                const dh = targetH - hArr[i];
                if (Math.abs(dh) > 0.002) {
                    hArr[i] += dh * kHover;
                    dirty = true;
                } else if (hArr[i] !== targetH) {
                    hArr[i] = targetH;
                    dirty = true;
                }

                const delayThreshold = i * 0.14;
                const rawStage = root.fanOpen
                    ? Math.max(0, Math.min(1, (root.fanProgress - delayThreshold) / Math.max(0.2, 1 - delayThreshold)))
                    : root.fanProgress;
                const de = rawStage - eArr[i];
                if (Math.abs(de) > 0.002) {
                    eArr[i] += de * kEnter;
                    dirty = true;
                } else if (eArr[i] !== rawStage) {
                    eArr[i] = rawStage;
                    dirty = true;
                }
            }

            if (dirty) {
                root.petalHoverLevels = hArr;
                root.petalEnterLevels = eArr;
                fanCanvas.requestPaint();
            }
        }
    }

    function openFan() {
        if (activeView !== "")
            return;
        MimProvider.refresh();
        fanOpen = true;
    }

    function selectPetal(p) {
        hoveredPetal = -1;
        fanOpen = false;
        MimProvider.query = "";
        MimProvider.selectedQuestion = null;
        MimProvider.selectedStudent = null;
        MimProvider.selectedCourse = null;
        MimProvider.showAnswer = false;
        MimProvider.showDefinitivas = false;
        MimProvider.panelOpen = true;
        coursesView.expandedCatId = "";
        activeView = p.view;
        if (p.view === "courses") {
            coursesView.triggerBarAnimation();
        } else {
            Qt.callLater(() => searchInput.forceActiveFocus());
        }
    }

    function backToFan() {
        activeView = "";
        coursesView.chartReveal = 0.0;
        coursesView.expandedCatId = "";
        MimProvider.panelOpen = false;
        MimProvider.selectedQuestion = null;
        MimProvider.selectedStudent = null;
        MimProvider.showAnswer = false;
        MimProvider.showDefinitivas = false;
        fanOpen = true;
    }

    function closeAll() {
        fanOpen = false;
        activeView = "";
        pinned = false;
        hoveredPetal = -1;
        coursesView.chartReveal = 0.0;
        coursesView.expandedCatId = "";
        MimProvider.panelOpen = false;
        MimProvider.selectedQuestion = null;
        MimProvider.selectedStudent = null;
        MimProvider.showAnswer = false;
        MimProvider.showDefinitivas = false;
    }

    Timer {
        id: dwellTimer
        interval: 95
        onTriggered: root.openFan()
    }

    Timer {
        id: closeTimer
        interval: 260
        onTriggered: {
            if (!root.pinned && !fanHover.hovered && !cardHover.hovered && !sensorMouse.containsMouse) {
                root.fanOpen = false;
                if (root.activeView !== "")
                    root.closeAll();
            }
        }
    }

    // -------------------------------------------------------------------------
    // 1. SENSOR EN LA ESQUINA (100% INVISIBLE)
    // -------------------------------------------------------------------------
    PanelWindow {
        id: sensorWin
        screen: root.screen
        implicitWidth: 16
        implicitHeight: 16
        color: "transparent"
        exclusiveZone: -1
        WlrLayershell.namespace: "quickshell:mim-corner-sensor"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: !root.isBottom
            bottom: root.isBottom
            left: !root.isRight
            right: root.isRight
        }

        MouseArea {
            id: sensorMouse
            anchors.fill: parent
            hoverEnabled: true
            onEntered: {
                closeTimer.stop();
                dwellTimer.start();
            }
            onExited: {
                dwellTimer.stop();
                closeTimer.start();
            }
        }
    }

    // -------------------------------------------------------------------------
    // 2. VENTANA OVERLAY PARA EL ABANICO RADIAL Y LA TARJETA DE CONSULTA
    // -------------------------------------------------------------------------
    PanelWindow {
        id: overlayWin

        screen: root.screen
        visible: root.fanProgress > 0.005 || root.cardProgress > 0.005
        implicitWidth: 500
        implicitHeight: 640
        color: "transparent"
        exclusiveZone: -1
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.activeView !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: !root.isBottom
            bottom: root.isBottom
            left: !root.isRight
            right: root.isRight
        }

        // =====================================================================
        // A. ABANICO RADIAL CON FÍSICA POR PÉTALO
        // =====================================================================
        Item {
            id: fanContainer

            readonly property real cx: root.isRight ? width : 0
            readonly property real cy: root.isBottom ? height : 0

            width: root.canvasSize
            height: root.canvasSize
            x: root.isRight ? parent.width - width : 0
            y: root.isBottom ? parent.height - height : 0
            visible: root.fanProgress > 0.005
            opacity: Math.min(1, root.fanProgress * 1.35)

            Connections {
                target: root
                function onFanProgressChanged() { fanCanvas.requestPaint(); }
            }

            Canvas {
                id: fanCanvas
                anchors.fill: parent

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);

                    const p = root.fanProgress;
                    if (p <= 0.01)
                        return;

                    const cx = fanContainer.cx;
                    const cy = fanContainer.cy;
                    const count = root.petals.length;
                    const totalSpan = root.endAngle - root.startAngle;
                    const baseGap = 0.030;
                    const sliceSpan = (totalSpan - baseGap * (count - 1)) / count;

                    const rInBase = root.innerRadius * p;
                    const rOutBase = root.outerRadius * p;

                    ctx.save();
                    ctx.beginPath();
                    ctx.moveTo(cx, cy);
                    ctx.arc(cx, cy, rOutBase + 12, root.startAngle, root.endAngle, false);
                    ctx.closePath();
                    ctx.fillStyle = Qt.rgba(0, 0, 0, 0.28 * p);
                    ctx.fill();
                    ctx.restore();

                    const baseBg = root.surfaceBase;
                    const raisedBg = root.surfaceRaised;

                    for (let i = 0; i < count; i++) {
                        const petal = root.petals[i];
                        const h = root.petalHoverLevels[i] || 0;
                        const e = Math.max(0.01, root.petalEnterLevels[i] !== undefined ? root.petalEnterLevels[i] : p);

                        const expandA = 0.014 * h;
                        const a0 = Math.max(root.startAngle, root.startAngle + i * (sliceSpan + baseGap) - expandA);
                        const a1 = Math.min(root.endAngle, root.startAngle + i * (sliceSpan + baseGap) + sliceSpan + expandA);

                        const rIn = (root.innerRadius - 3 * h) * e;
                        const rOut = (root.outerRadius + 18 * h) * e;

                        ctx.save();
                        ctx.beginPath();
                        ctx.arc(cx, cy, rOut, a0, a1, false);
                        ctx.arc(cx, cy, Math.max(0, rIn), a1, a0, true);
                        ctx.closePath();

                        const acc = Qt.color(petal.accent);
                        const fillBase = h > 0.05 ? raisedBg : baseBg;
                        ctx.fillStyle = Qt.rgba(
                            Math.min(1, fillBase.r + acc.r * (0.08 + 0.22 * h)),
                            Math.min(1, fillBase.g + acc.g * (0.08 + 0.22 * h)),
                            Math.min(1, fillBase.b + acc.b * (0.08 + 0.22 * h)),
                            0.94
                        );
                        ctx.fill();

                        ctx.lineWidth = 1.4 + 1.4 * h;
                        ctx.strokeStyle = Qt.rgba(acc.r, acc.g, acc.b, 0.48 + 0.52 * h);
                        ctx.stroke();
                        ctx.restore();
                    }

                    ctx.save();
                    ctx.beginPath();
                    ctx.moveTo(cx, cy);
                    ctx.arc(cx, cy, Math.max(0, rInBase - 5), root.startAngle, root.endAngle, false);
                    ctx.closePath();
                    ctx.fillStyle = Qt.rgba(raisedBg.r, raisedBg.g, raisedBg.b, 0.97);
                    ctx.fill();
                    ctx.lineWidth = 1.6;
                    ctx.strokeStyle = WalColors.withAlpha(Theme.accent, 0.65);
                    ctx.stroke();
                    ctx.restore();
                }
            }

            // Icono central (Birrete)
            Text {
                readonly property real midA: (root.startAngle + root.endAngle) / 2
                readonly property real dist: (root.innerRadius * 0.52) * root.fanProgress
                readonly property real activeBoost: root.hoveredPetal >= 0 ? 1.15 : 1.0
                x: fanContainer.cx + Math.cos(midA) * dist - width / 2
                y: fanContainer.cy + Math.sin(midA) * dist - height / 2
                text: "\u{F0474}"
                color: root.hoveredPetal >= 0 ? root.petals[root.hoveredPetal].accent : Theme.accent
                font.family: Theme.font
                font.pixelSize: 22
                scale: root.fanProgress * activeBoost
                rotation: root.hoveredPetal >= 0 ? (root.hoveredPetal - 1) * 10 : 0

                Behavior on scale {
                    NumberAnimation { duration: 220; easing.type: Easing.OutBack }
                }
                Behavior on rotation {
                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                }
                Behavior on color {
                    ColorAnimation { duration: 180 }
                }
            }

            // Etiquetas e iconos posicionados polarmente
            Repeater {
                model: root.petals

                delegate: Item {
                    required property var modelData
                    required property int index

                    readonly property int count: root.petals.length
                    readonly property real totalSpan: root.endAngle - root.startAngle
                    readonly property real gap: 0.030
                    readonly property real sliceSpan: (totalSpan - gap * (count - 1)) / count
                    readonly property real midAngle: root.startAngle + index * (sliceSpan + gap) + sliceSpan / 2
                    readonly property real h: root.petalHoverLevels[index] || 0
                    readonly property real e: root.petalEnterLevels[index] !== undefined ? root.petalEnterLevels[index] : root.fanProgress
                    readonly property real targetR: ((root.innerRadius + root.outerRadius) * 0.51 + 13 * h) * e

                    x: fanContainer.cx + Math.cos(midAngle) * targetR - width / 2
                    y: fanContainer.cy + Math.sin(midAngle) * targetR - height / 2
                    width: 92
                    height: 60
                    opacity: Math.min(1, e * 1.4)
                    scale: (1.0 + 0.14 * h) * Math.min(1, e * 1.15)

                    Column {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.glyph
                            color: h > 0.25 ? modelData.accent : Theme.text
                            font.family: Theme.font
                            font.pixelSize: 23

                            Behavior on color {
                                ColorAnimation { duration: 150 }
                            }
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            color: Theme.text
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeSmall
                            font.bold: true
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.sub
                            color: modelData.accent
                            font.family: Theme.fontUi
                            font.pixelSize: Theme.sizeSmall - 2
                            font.bold: true
                        }
                    }
                }
            }

            HoverHandler {
                id: fanHover

                onPointChanged: {
                    const dx = point.position.x - fanContainer.cx;
                    const dy = point.position.y - fanContainer.cy;
                    const r = Math.hypot(dx, dy);

                    if (r < root.innerRadius * 0.85 || r > root.outerRadius + 26) {
                        root.hoveredPetal = -1;
                        return;
                    }

                    let ang = Math.atan2(dy, dx);
                    if (ang < 0)
                        ang += 2 * Math.PI;

                    const span = root.endAngle - root.startAngle;
                    let rel = ang - root.startAngle;
                    if (rel < 0)
                        rel += 2 * Math.PI;

                    if (rel >= 0 && rel <= span) {
                        const idx = Math.min(root.petals.length - 1, Math.floor((rel / span) * root.petals.length));
                        root.hoveredPetal = idx;
                    } else {
                        root.hoveredPetal = -1;
                    }
                }

                onHoveredChanged: {
                    if (!hovered) {
                        root.hoveredPetal = -1;
                        closeTimer.start();
                    } else {
                        closeTimer.stop();
                    }
                }
            }

            TapHandler {
                onTapped: {
                    if (root.hoveredPetal >= 0 && root.hoveredPetal < root.petals.length) {
                        root.selectPetal(root.petals[root.hoveredPetal]);
                    }
                }
            }
        }

        // =====================================================================
        // B. PANEL EXPANDIDO DE ESQUINAS RECTAS Y FONDO LUMINOSO
        // =====================================================================
        Rectangle {
            id: detailCard

            readonly property real cardW: 468
            readonly property real targetCardH: Math.min(605, Math.max(270, cardCol.implicitHeight + 28))

            width: cardW
            height: targetCardH
            x: root.isRight ? parent.width - width - 14 : 14
            y: root.isBottom ? parent.height - height - 14 : 14
            visible: root.cardProgress > 0.005
            opacity: Math.min(1, root.cardProgress * 1.25)
            scale: 0.86 + 0.14 * root.cardProgress
            transformOrigin: {
                if (root.isBottom && root.isRight) return Item.BottomRight;
                if (root.isBottom && !root.isRight) return Item.BottomLeft;
                if (!root.isBottom && !root.isRight) return Item.TopLeft;
                return Item.TopRight;
            }
            radius: 0
            color: Qt.rgba(root.surfaceBase.r, root.surfaceBase.g, root.surfaceBase.b, 0.96)
            border.width: 1.5
            border.color: WalColors.withAlpha(Theme.accent, 0.55)

            Behavior on height {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }

            HoverHandler {
                id: cardHover
                onHoveredChanged: {
                    if (!hovered)
                        closeTimer.start();
                    else
                        closeTimer.stop();
                }
            }

            Column {
                id: cardCol
                x: 14
                y: 14
                width: detailCard.width - 28
                spacing: 10

                // Cabecera
                Row {
                    width: parent.width
                    height: 30
                    spacing: 8

                    Rectangle {
                        width: 30
                        height: 30
                        radius: 0
                        color: radialBtnMouse.containsMouse ? WalColors.withAlpha(Theme.accent, 0.28) : root.surfaceItem
                        border.width: 1
                        border.color: WalColors.withAlpha(Theme.accent, 0.35)
                        scale: radialBtnMouse.pressed ? 0.92 : (radialBtnMouse.containsMouse ? 1.06 : 1.0)

                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: "\u{F0474}"
                            color: Theme.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.sizeBody + 2
                            rotation: radialBtnMouse.containsMouse ? -12 : 0
                            Behavior on rotation { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        }

                        MouseArea {
                            id: radialBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.backToFan()
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 110
                        text: {
                            if (root.activeView === "bpmim") return "BPMIM · BANCO DE PREGUNTAS";
                            if (root.activeView === "students") return "EvMIM · ESTUDIANTES";
                            return "EvMIM · GRÁFICAS POR CURSO";
                        }
                        color: Theme.text
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.sizeBody
                        font.bold: true
                        elide: Text.ElideRight
                    }

                    // Pin
                    Rectangle {
                        width: 28
                        height: 28
                        radius: 0
                        color: root.pinned ? WalColors.withAlpha(Theme.accent, 0.28) : (pinM.containsMouse ? root.surfaceItem : "transparent")
                        scale: pinM.pressed ? 0.9 : 1.0

                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: root.pinned ? "\u{F0403}" : "\u{F0931}"
                            color: root.pinned ? Theme.accent : Theme.textDim
                            font.family: Theme.font
                            font.pixelSize: Theme.sizeBody
                            rotation: root.pinned ? -25 : 0
                            Behavior on rotation { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        MouseArea {
                            id: pinM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pinned = !root.pinned
                        }
                    }

                    // Cerrar
                    Rectangle {
                        width: 28
                        height: 28
                        radius: 0
                        color: closeBtnMouse.containsMouse ? root.surfaceItem : "transparent"
                        scale: closeBtnMouse.pressed ? 0.9 : 1.0

                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                        Text {
                            anchors.centerIn: parent
                            text: "\u{F0156}"
                            color: closeBtnMouse.containsMouse ? Theme.text : Theme.textDim
                            font.family: Theme.font
                            font.pixelSize: Theme.sizeBody
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        MouseArea {
                            id: closeBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.closeAll()
                        }
                    }
                }

                // Buscador
                Rectangle {
                    readonly property real searchVis: root.activeView === "bpmim"
                        ? (1.0 - root.qDetailProgress)
                        : (root.activeView === "students" ? (1.0 - root.sDetailProgress) : 0.0)

                    visible: searchVis > 0.02
                    opacity: searchVis
                    width: parent.width
                    height: 38 * searchVis
                    clip: true
                    radius: 0
                    color: WalColors.withAlpha(Theme.text, searchInput.activeFocus ? 0.13 : 0.09)
                    border.width: 1
                    border.color: searchInput.activeFocus ? Theme.accent : WalColors.withAlpha(Theme.text, 0.14)

                    Behavior on color { ColorAnimation { duration: 160 } }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\u{F0349}"
                            color: searchInput.activeFocus ? Theme.accent : Theme.textDim
                            font.family: Theme.font
                            font.pixelSize: Theme.sizeBody + 1
                            Behavior on color { ColorAnimation { duration: 160 } }
                        }

                        Item {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 32
                            height: parent.height

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text.length === 0
                                text: root.activeView === "bpmim"
                                      ? "Buscar enunciado, tema, curso o #etiqueta..."
                                      : "Buscar estudiante por nombre, código o curso..."
                                color: Theme.textDim
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeBody
                                elide: Text.ElideRight
                                width: parent.width
                            }

                            TextInput {
                                id: searchInput
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                color: Theme.text
                                selectionColor: WalColors.withAlpha(Theme.accent, 0.4)
                                font.family: Theme.fontUi
                                font.pixelSize: Theme.sizeBody
                                clip: true
                                text: MimProvider.query
                                onTextChanged: MimProvider.query = text
                                Keys.onEscapePressed: {
                                    if (text.length > 0)
                                        text = "";
                                    else
                                        root.closeAll();
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // CONTENEDOR BPMIM (CON FÓRMULAS FORMATEADAS E IMÁGENES)
                // =============================================================
                Item {
                    visible: root.activeView === "bpmim"
                    width: parent.width
                    height: {
                        const hList = Math.min(440, Math.max(140, qListCol.implicitHeight));
                        const hDet = Math.min(485, Math.max(210, qDetCol.implicitHeight));
                        return hList * (1 - root.qDetailProgress) + hDet * root.qDetailProgress;
                    }
                    clip: true

                    // VISTA 1A: LISTA BPMIM
                    Flickable {
                        id: qListFlick
                        visible: root.qDetailProgress < 0.99
                        opacity: 1.0 - root.qDetailProgress
                        x: -28 * root.qDetailProgress
                        width: parent.width
                        height: parent.height
                        contentHeight: qListCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: qListCol
                            width: parent.width
                            spacing: 7

                            Repeater {
                                model: MimProvider.filteredQuestions

                                delegate: Rectangle {
                                    required property var modelData
                                    width: qListCol.width
                                    height: qItemCol.implicitHeight + 18
                                    radius: 0
                                    color: qItemMouse.containsMouse ? root.surfaceItemHover : root.surfaceItem
                                    border.width: 1
                                    border.color: qItemMouse.containsMouse ? WalColors.withAlpha(Theme.accent, 0.45) : WalColors.withAlpha(Theme.text, 0.08)
                                    scale: qItemMouse.pressed ? 0.98 : 1.0

                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                                    Column {
                                        id: qItemCol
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
                                        id: qItemMouse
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

                    // VISTA 1B: DETALLE DE PREGUNTA BPMIM
                    Flickable {
                        id: qDetFlick
                        visible: root.qDetailProgress > 0.01
                        opacity: root.qDetailProgress
                        x: 28 * (1.0 - root.qDetailProgress)
                        width: parent.width
                        height: parent.height
                        contentHeight: qDetCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: qDetCol
                            readonly property var q: MimProvider.selectedQuestion || ({})
                            width: parent.width
                            spacing: 10

                            Row {
                                width: parent.width
                                height: 32

                                Rectangle {
                                    width: bRow.implicitWidth + 18
                                    height: 32
                                    radius: 0
                                    color: bMouse.containsMouse ? root.surfaceItemHover : root.surfaceItem
                                    border.width: 1
                                    border.color: WalColors.withAlpha(Theme.text, 0.14)
                                    scale: bMouse.pressed ? 0.94 : 1.0

                                    Behavior on color { ColorAnimation { duration: 140 } }
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                                    Row {
                                        id: bRow
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Text {
                                            text: "\u{F004D}"
                                            color: Theme.text
                                            font.family: Theme.font
                                            font.pixelSize: Theme.sizeBody
                                        }
                                        Text {
                                            text: "Volver"
                                            color: Theme.text
                                            font.family: Theme.fontUi
                                            font.pixelSize: Theme.sizeBody
                                            font.bold: true
                                        }
                                    }

                                    MouseArea {
                                        id: bMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            MimProvider.selectedQuestion = null;
                                            MimProvider.showAnswer = false;
                                            Qt.callLater(() => searchInput.forceActiveFocus());
                                        }
                                    }
                                }

                                Item { width: parent.width - 220; height: 1 }

                                Rectangle {
                                    width: kRow.implicitWidth + 18
                                    height: 32
                                    radius: 0
                                    color: MimProvider.showAnswer
                                           ? WalColors.withAlpha(Theme.accent, 0.28)
                                           : (kMouse.containsMouse ? root.surfaceItemHover : root.surfaceItem)
                                    border.width: 1
                                    border.color: MimProvider.showAnswer ? Theme.accent : WalColors.withAlpha(Theme.text, 0.14)
                                    scale: kMouse.pressed ? 0.94 : 1.0

                                    Behavior on color { ColorAnimation { duration: 180 } }
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                                    Row {
                                        id: kRow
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
                                        id: kMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: MimProvider.showAnswer = !MimProvider.showAnswer
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                text: [qDetCol.q.course, qDetCol.q.topic, qDetCol.q.subtopic].filter(x => x).join(" · ")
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
                                color: root.surfaceItem
                                border.width: 1
                                border.color: WalColors.withAlpha(Theme.text, 0.1)

                                Column {
                                    id: promptCol
                                    x: 12
                                    y: 10
                                    width: parent.width - 24
                                    spacing: 10

                                    Text {
                                        id: pBodyTxt
                                        width: parent.width
                                        text: qDetCol.q.prompt || ""
                                        color: Theme.text
                                        font.family: Theme.fontUi
                                        font.pixelSize: Theme.sizeBody + 1
                                        lineHeight: 1.25
                                        wrapMode: Text.WordWrap
                                    }

                                    Rectangle {
                                        visible: (qDetCol.q.image || "") !== ""
                                        width: parent.width
                                        height: qDetImg.height + 8
                                        radius: 0
                                        color: WalColors.withAlpha(Theme.text, 0.05)
                                        border.width: 1
                                        border.color: WalColors.withAlpha(Theme.text, 0.1)

                                        Image {
                                            id: qDetImg
                                            x: 4
                                            y: 4
                                            width: parent.width - 8
                                            height: visible ? (paintedHeight > 0 ? Math.min(220, Math.max(90, paintedHeight)) : 150) : 0
                                            source: qDetCol.q.image || ""
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                            smooth: true
                                        }
                                    }
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 6
                                visible: (qDetCol.q.options || []).length > 0

                                Repeater {
                                    model: qDetCol.q.options || []

                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property real hitLevel: modelData.isCorrect ? root.answerProgress : 0.0
                                        width: qDetCol.width
                                        height: oRow.implicitHeight + 14
                                        radius: 0
                                        color: hitLevel > 0.3
                                               ? WalColors.withAlpha("#22c55e", 0.26 * hitLevel)
                                               : root.surfaceItem
                                        border.width: 1
                                        border.color: hitLevel > 0.3 ? "#22c55e" : WalColors.withAlpha(Theme.text, 0.08)
                                        scale: 1.0 + 0.015 * hitLevel

                                        Row {
                                            id: oRow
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
                                readonly property bool hasExp: (qDetCol.q.explanation || "") !== ""
                                visible: hasExp && root.answerProgress > 0.01
                                opacity: root.answerProgress
                                width: parent.width
                                height: hasExp ? (exTxt.implicitHeight + 18) * root.answerProgress : 0
                                clip: true
                                radius: 0
                                color: WalColors.withAlpha(Theme.accent, 0.16)
                                border.width: 1
                                border.color: WalColors.withAlpha(Theme.accent, 0.35)

                                Text {
                                    id: exTxt
                                    x: 12
                                    y: 9
                                    width: parent.width - 24
                                    text: "Justificación: " + (qDetCol.q.explanation || "")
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

                // =============================================================
                // CONTENEDOR ESTUDIANTES (PROMEDIOS POR PERIODO + ANUAL)
                // =============================================================
                Item {
                    visible: root.activeView === "students"
                    width: parent.width
                    height: {
                        const hList = Math.min(440, Math.max(140, stListCol.implicitHeight));
                        const hDet = stDetCol.implicitHeight;
                        return hList * (1 - root.sDetailProgress) + hDet * root.sDetailProgress;
                    }
                    clip: true

                    Flickable {
                        visible: root.sDetailProgress < 0.99
                        opacity: 1.0 - root.sDetailProgress
                        x: -28 * root.sDetailProgress
                        width: parent.width
                        height: parent.height
                        contentHeight: stListCol.implicitHeight
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: stListCol
                            width: parent.width
                            spacing: 6

                            Repeater {
                                model: MimProvider.filteredStudents

                                delegate: Rectangle {
                                    required property var modelData
                                    width: stListCol.width
                                    height: 46
                                    radius: 0
                                    color: sRowMouse.containsMouse ? root.surfaceItemHover : root.surfaceItem
                                    border.width: 1
                                    border.color: sRowMouse.containsMouse ? WalColors.withAlpha(Theme.accent, 0.45) : WalColors.withAlpha(Theme.text, 0.08)
                                    scale: sRowMouse.pressed ? 0.98 : 1.0

                                    Behavior on color { ColorAnimation { duration: 150 } }
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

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
                                            color: sRowMouse.containsMouse ? Theme.accent : Theme.textDim
                                            font.family: Theme.font
                                            font.pixelSize: Theme.sizeBody
                                            Behavior on color { ColorAnimation { duration: 150 } }
                                        }
                                    }

                                    MouseArea {
                                        id: sRowMouse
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

                    // VISTA 2B: FICHA ESTUDIANTE
                    Column {
                        id: stDetCol
                        visible: root.sDetailProgress > 0.01
                        opacity: root.sDetailProgress
                        x: 28 * (1.0 - root.sDetailProgress)
                        readonly property var st: MimProvider.selectedStudent || ({})
                        width: parent.width
                        spacing: 10

                        Row {
                            width: parent.width
                            height: 32

                            Rectangle {
                                width: sbRow.implicitWidth + 18
                                height: 32
                                radius: 0
                                color: sbMouse.containsMouse ? root.surfaceItemHover : root.surfaceItem
                                border.width: 1
                                border.color: WalColors.withAlpha(Theme.text, 0.14)
                                scale: sbMouse.pressed ? 0.94 : 1.0

                                Behavior on color { ColorAnimation { duration: 140 } }
                                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                                Row {
                                    id: sbRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: "\u{F004D}"
                                        color: Theme.text
                                        font.family: Theme.font
                                        font.pixelSize: Theme.sizeBody
                                    }
                                    Text {
                                        text: "Volver"
                                        color: Theme.text
                                        font.family: Theme.fontUi
                                        font.pixelSize: Theme.sizeBody
                                        font.bold: true
                                    }
                                }

                                MouseArea {
                                    id: sbMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        MimProvider.selectedStudent = null;
                                        MimProvider.showDefinitivas = false;
                                        Qt.callLater(() => searchInput.forceActiveFocus());
                                    }
                                }
                            }

                            Item { width: Math.max(8, parent.width - 268); height: 1 }

                            Rectangle {
                                width: dfRow.implicitWidth + 18
                                height: 32
                                radius: 0
                                color: MimProvider.showDefinitivas
                                       ? WalColors.withAlpha(Theme.accent, 0.28)
                                       : (dfMouse.containsMouse ? root.surfaceItemHover : root.surfaceItem)
                                border.width: 1
                                border.color: MimProvider.showDefinitivas ? Theme.accent : WalColors.withAlpha(Theme.text, 0.14)
                                scale: dfMouse.pressed ? 0.94 : 1.0

                                Behavior on color { ColorAnimation { duration: 180 } }
                                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                                Row {
                                    id: dfRow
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
                                    id: dfMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: MimProvider.showDefinitivas = !MimProvider.showDefinitivas
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: infoC.implicitHeight + 18
                            radius: 0
                            color: root.surfaceItem
                            border.width: 1
                            border.color: WalColors.withAlpha(Theme.text, 0.1)

                            Column {
                                id: infoC
                                x: 12
                                y: 9
                                width: parent.width - 24
                                spacing: 4

                                Text {
                                    width: parent.width
                                    text: stDetCol.st.nombre || ""
                                    color: Theme.text
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeBody + 2
                                    font.bold: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    text: "Código: " + (stDetCol.st.codigo || "—")
                                          + "  ·  Curso: " + (stDetCol.st.curso || "—")
                                          + "  ·  Notas: " + (stDetCol.st.totalNotas || 0)
                                          + ((stDetCol.st.recuperaciones || 0) > 0
                                             ? ("  ·  Recup: " + stDetCol.st.recuperaciones) : "")
                                    color: Theme.textDim
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeSmall
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: catC.implicitHeight + 18
                            radius: 0
                            color: root.surfaceItem
                            border.width: 1
                            border.color: WalColors.withAlpha(Theme.text, 0.1)

                            Column {
                                id: catC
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
                                    font.letterSpacing: 0.5
                                }

                                Repeater {
                                    model: (stDetCol.st.categorias) || []

                                    delegate: Row {
                                        required property var modelData
                                        width: catC.width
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

                        // Definitivas por cada periodo (P1..Pn) + Anual
                        Rectangle {
                            width: parent.width
                            height: defC.implicitHeight + 20
                            radius: 0
                            color: root.definitivasProgress > 0.3
                                   ? WalColors.withAlpha(Theme.accent, 0.2 * root.definitivasProgress)
                                   : root.surfaceItem
                            border.width: 1
                            border.color: root.definitivasProgress > 0.3 ? Theme.accent : WalColors.withAlpha(Theme.text, 0.1)

                            Column {
                                id: defC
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
                                    font.letterSpacing: 0.5
                                }

                                Row {
                                    width: parent.width
                                    spacing: 6

                                    // Celdas por periodo (P1, P2, P3, P4...)
                                    Repeater {
                                        model: (stDetCol.st.periodos) || []

                                        delegate: Rectangle {
                                            required property var modelData
                                            readonly property int countP: ((stDetCol.st.periodos) || []).length
                                            width: Math.max(54, (defC.width - 104 - Math.max(0, countP - 1) * 6) / Math.max(1, countP))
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
                                                    text: root.definitivasProgress > 0.45
                                                          ? (modelData.promedio !== null ? modelData.promedio.toFixed(1) : "—")
                                                          : "•••"
                                                    color: root.definitivasProgress > 0.45 ? Theme.text : Theme.textDim
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: Theme.sizeBody
                                                    font.bold: true
                                                }
                                            }
                                        }
                                    }

                                    // Celda destacada para Promedio Anual
                                    Rectangle {
                                        width: 98
                                        height: 44
                                        radius: 0
                                        color: root.definitivasProgress > 0.45
                                               ? WalColors.withAlpha(Theme.accent, 0.28)
                                               : WalColors.withAlpha(Theme.text, 0.1)
                                        border.width: 1
                                        border.color: root.definitivasProgress > 0.45 ? Theme.accent : WalColors.withAlpha(Theme.text, 0.14)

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
                                                text: root.definitivasProgress > 0.45
                                                      ? (stDetCol.st.promedioAnual !== null ? stDetCol.st.promedioAnual.toFixed(1) : "—")
                                                      : "•••"
                                                color: root.definitivasProgress > 0.45 ? Theme.accent : Theme.textDim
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

                // =============================================================
                // VISTA 3: GRÁFICAS DE CURSOS (BARRAS ANIMADAS + ACTIVIDADES)
                // =============================================================
                Column {
                    id: coursesView
                    visible: root.activeView === "courses"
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

                    function triggerBarAnimation() {
                        barAnim.stop();
                        chartReveal = 0.0;
                        barAnim.start();
                    }

                    NumberAnimation {
                        id: barAnim
                        target: coursesView
                        property: "chartReveal"
                        from: 0.0
                        to: 1.0
                        duration: 520
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                    }

                    width: parent.width
                    spacing: 10

                    Flow {
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: MimProvider.courses

                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool selected: (coursesView.activeCourse.id || "") === modelData.id
                                width: ccTxt.implicitWidth + 20
                                height: 32
                                radius: 0
                                color: selected
                                       ? WalColors.withAlpha(Theme.accent, 0.28)
                                       : (cPillMouse.containsMouse ? root.surfaceItemHover : root.surfaceItem)
                                border.width: 1
                                border.color: selected ? Theme.accent : WalColors.withAlpha(Theme.text, 0.12)
                                scale: cPillMouse.pressed ? 0.94 : (selected ? 1.03 : 1.0)

                                Behavior on color { ColorAnimation { duration: 180 } }
                                Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }

                                Text {
                                    id: ccTxt
                                    anchors.centerIn: parent
                                    text: modelData.nombre + " (" + modelData.estudiantes + ")"
                                    color: selected ? Theme.accent : Theme.text
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeSmall
                                    font.bold: true
                                    Behavior on color { ColorAnimation { duration: 160 } }
                                }

                                MouseArea {
                                    id: cPillMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        MimProvider.selectedCourse = modelData;
                                        coursesView.expandedCatId = "";
                                        coursesView.triggerBarAnimation();
                                    }
                                }
                            }
                        }
                    }

                    Flickable {
                        width: parent.width
                        height: Math.min(435, Math.max(130, bGraphBox.height))
                        contentHeight: bGraphBox.height
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Rectangle {
                            id: bGraphBox
                            width: parent.width
                            height: bGraphCol.implicitHeight + 22
                            radius: 0
                            color: root.surfaceItem
                            border.width: 1
                            border.color: WalColors.withAlpha(Theme.text, 0.1)

                            Column {
                                id: bGraphCol
                                x: 12
                                y: 11
                                width: parent.width - 24
                                spacing: 10

                                Row {
                                    width: parent.width
                                    Text {
                                        width: parent.width - 145
                                        text: "DESEMPEÑO POR CATEGORÍA · " + (coursesView.activeCourse.nombre || "")
                                        color: Theme.textDim
                                        font.family: Theme.fontUi
                                        font.pixelSize: Theme.sizeSmall - 1
                                        font.bold: true
                                        font.letterSpacing: 0.5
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
                                    visible: (coursesView.activeCourse.categorias || []).length === 0
                                    text: "Sin categorías o calificaciones registradas en este curso."
                                    color: Theme.textDim
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.sizeBody
                                }

                                Repeater {
                                    model: coursesView.activeCourse.categorias || []

                                    delegate: Rectangle {
                                        id: catBarCard
                                        required property var modelData
                                        readonly property real maxS: coursesView.scaleMax
                                        readonly property real ratio: Math.max(0, Math.min(1, (modelData.promedio || 0) / maxS))
                                        readonly property bool isExpanded: coursesView.expandedCatId === modelData.id
                                        readonly property var actList: modelData.actividades || []

                                        width: bGraphCol.width
                                        height: catBarInner.implicitHeight + 14
                                        radius: 0
                                        color: isExpanded
                                               ? WalColors.withAlpha(modelData.color || Theme.accent, 0.14)
                                               : (catBarMouse.containsMouse ? WalColors.withAlpha(Theme.text, 0.08) : WalColors.withAlpha(Theme.text, 0.04))
                                        border.width: 1
                                        border.color: isExpanded ? (modelData.color || Theme.accent) : WalColors.withAlpha(Theme.text, 0.08)

                                        Behavior on color { ColorAnimation { duration: 160 } }
                                        Behavior on height {
                                            NumberAnimation {
                                                duration: 240
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                            }
                                        }

                                        MouseArea {
                                            id: catBarMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                coursesView.expandedCatId = catBarCard.isExpanded ? "" : modelData.id;
                                            }
                                        }

                                        Column {
                                            id: catBarInner
                                            x: 10
                                            y: 7
                                            width: parent.width - 20
                                            spacing: 6

                                            Row {
                                                width: parent.width
                                                Text {
                                                    width: parent.width - 80
                                                    text: (catBarCard.isExpanded ? "▾ " : "▸ ") + modelData.nombre + " (" + modelData.peso + "%)"
                                                    color: Theme.text
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: Theme.sizeBody
                                                    font.bold: catBarCard.isExpanded
                                                    elide: Text.ElideRight
                                                }
                                                Text {
                                                    width: 80
                                                    horizontalAlignment: Text.AlignRight
                                                    text: modelData.hasData
                                                          ? (modelData.promedio * coursesView.chartReveal).toFixed(1)
                                                          : "—"
                                                    color: modelData.color || Theme.accent
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: Theme.sizeBody
                                                    font.bold: true
                                                }
                                            }

                                            // Barra principal animada
                                            Rectangle {
                                                width: parent.width
                                                height: 11
                                                radius: 0
                                                color: WalColors.withAlpha(Theme.text, 0.12)

                                                Rectangle {
                                                    width: parent.width * catBarCard.ratio * coursesView.chartReveal
                                                    height: parent.height
                                                    radius: 0
                                                    color: modelData.color || Theme.accent
                                                }
                                            }

                                            // Desglose por actividad al hacer clic en la barra
                                            Column {
                                                visible: catBarCard.isExpanded
                                                width: parent.width
                                                spacing: 6
                                                topPadding: 4

                                                Text {
                                                    visible: catBarCard.actList.length === 0
                                                    text: "No hay actividades registradas en esta categoría."
                                                    color: Theme.textDim
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: Theme.sizeSmall
                                                }

                                                Repeater {
                                                    model: catBarCard.actList

                                                    delegate: Column {
                                                        required property var modelData
                                                        readonly property real actRatio: modelData.promedio !== null
                                                            ? Math.max(0, Math.min(1, modelData.promedio / catBarCard.maxS))
                                                            : 0.0
                                                        width: catBarInner.width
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
                                                            radius: 0
                                                            color: WalColors.withAlpha(Theme.text, 0.1)

                                                            Rectangle {
                                                                width: parent.width * actRatio
                                                                height: parent.height
                                                                radius: 0
                                                                color: Qt.lighter(catBarCard.modelData.color || Theme.accent, 1.2)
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
            }
        }
    }
}
