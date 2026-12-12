import "../common"
import "../services"
import "./mim"
import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland

Scope {
    id: root

    required property var screen

    property string edge: "right"
    readonly property bool hubEnabled: (typeof MachineConfig !== 'undefined' && MachineConfig.mimHubEnabled !== undefined)
        ? MachineConfig.mimHubEnabled
        : true

    readonly property var petals: [
        { id: "bpmim",    label: "Preguntas",   sub: "BPMIM",   glyph: "\u{F0474}", accent: WalColors.color4, view: "bpmim" },
        { id: "students", label: "Estudiantes", sub: "EvMIM",   glyph: "\u{F0004}", accent: WalColors.color2, view: "students" },
        { id: "courses",  label: "Cursos",      sub: "Gráficas",glyph: "\u{F012A}", accent: WalColors.color5, view: "courses" },
        { id: "schedule", label: "Horario",     sub: "Semanal", glyph: "\u{F0150}", accent: WalColors.color3, view: "schedule" }
    ]

    readonly property color surfaceBase: Qt.lighter(WalColors.color0, 1.55)
    readonly property color surfaceRaised: Qt.lighter(WalColors.color0, 1.85)
    readonly property color surfaceItem: WalColors.withAlpha(Theme.text, 0.09)
    readonly property color surfaceItemHover: WalColors.withAlpha(Theme.accent, 0.22)

    readonly property bool isRight: edge !== "left"
    readonly property real startAngle: isRight ? (0.5 * Math.PI) : (-0.5 * Math.PI)
    readonly property real endAngle: isRight ? (1.5 * Math.PI) : (0.5 * Math.PI)

    property bool fanOpen: false
    property string activeView: ""
    property bool pinned: false
    property int hoveredPetal: -1

    property real fanProgress: fanOpen ? 1.0 : 0.0
    property real cardProgress: activeView !== "" ? 1.0 : 0.0

    readonly property bool inQuestionDetail: activeView === "bpmim" && MimProvider.selectedQuestion !== null
    readonly property bool inStudentDetail: activeView === "students" && MimProvider.selectedStudent !== null
    property real qDetailProgress: inQuestionDetail ? 1.0 : 0.0
    property real sDetailProgress: inStudentDetail ? 1.0 : 0.0
    property real answerProgress: MimProvider.showAnswer ? 1.0 : 0.0
    property real definitivasProgress: MimProvider.showDefinitivas ? 1.0 : 0.0

    property var petalHoverLevels: [0, 0, 0, 0]
    property var petalEnterLevels: [0, 0, 0, 0]

    readonly property real innerRadius: 64
    readonly property real outerRadius: 235
    readonly property real canvasWidth: 290
    readonly property real canvasHeight: 540

    Behavior on fanProgress {
        NumberAnimation { duration: root.fanOpen ? 440 : 240; easing.type: root.fanOpen ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.15 }
    }
    Behavior on cardProgress {
        NumberAnimation { duration: root.activeView !== "" ? 400 : 220; easing.type: root.activeView !== "" ? Easing.OutBack : Easing.InCubic; easing.overshoot: 1.06 }
    }
    Behavior on qDetailProgress {
        NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0] }
    }
    Behavior on sDetailProgress {
        NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0] }
    }
    Behavior on answerProgress { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    Behavior on definitivasProgress { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

    FrameAnimation {
        id: petalPhysics
        running: root.hubEnabled && (root.fanProgress > 0.002 || root.fanOpen)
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
                if (Math.abs(dh) > 0.002) { hArr[i] += dh * kHover; dirty = true; }
                else if (hArr[i] !== targetH) { hArr[i] = targetH; dirty = true; }

                const delayThreshold = i * 0.11;
                const rawStage = root.fanOpen
                    ? Math.max(0, Math.min(1, (root.fanProgress - delayThreshold) / Math.max(0.2, 1 - delayThreshold)))
                    : root.fanProgress;
                const de = rawStage - eArr[i];
                if (Math.abs(de) > 0.002) { eArr[i] += de * kEnter; dirty = true; }
                else if (eArr[i] !== rawStage) { eArr[i] = rawStage; dirty = true; }
            }

            if (dirty) {
                root.petalHoverLevels = hArr;
                root.petalEnterLevels = eArr;
                fanCanvas.requestPaint();
            }
        }
    }

    function openFan() {
        if (!root.hubEnabled || activeView !== "") return;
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
        if (p.view === "courses") coursesView.playBars();
        else if (p.view === "bpmim" || p.view === "students") Qt.callLater(() => searchInput.forceActiveFocus());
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

    Timer { id: dwellTimer; interval: 90; onTriggered: root.openFan() }
    Timer {
        id: closeTimer
        interval: 260
        onTriggered: {
            if (!root.pinned && !fanHover.hovered && !cardHover.hovered && !sensorMouse.containsMouse) {
                root.fanOpen = false;
                if (root.activeView !== "") root.closeAll();
            }
        }
    }

    PanelWindow {
        id: sensorWin
        screen: root.screen
        visible: root.hubEnabled
        implicitWidth: 12
        color: "transparent"
        exclusiveZone: -1
        WlrLayershell.namespace: "quickshell:mim-edge-sensor"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: !root.isRight
            right: root.isRight
        }

        MouseArea {
            id: sensorMouse
            width: parent.width
            height: 260
            anchors.verticalCenter: parent.verticalCenter
            hoverEnabled: true
            onEntered: { closeTimer.stop(); dwellTimer.start(); }
            onExited: { dwellTimer.stop(); closeTimer.start(); }
        }
    }

    PanelWindow {
        id: overlayWin
        screen: root.screen
        visible: root.hubEnabled && (root.fanProgress > 0.005 || root.cardProgress > 0.005)
        implicitWidth: 500
        color: "transparent"
        exclusiveZone: -1
        WlrLayershell.namespace: "quickshell:mim-radial-overlay"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.activeView !== "" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: !root.isRight
            right: root.isRight
        }

        Item {
            id: fanContainer
            readonly property real cx: root.isRight ? width : 0
            readonly property real cy: height / 2
            width: root.canvasWidth
            height: root.canvasHeight
            x: root.isRight ? parent.width - width : 0
            anchors.verticalCenter: parent.verticalCenter
            visible: root.fanProgress > 0.005
            opacity: Math.min(1, root.fanProgress * 1.35)

            Connections { target: root; function onFanProgressChanged() { fanCanvas.requestPaint(); } }

            Canvas {
                id: fanCanvas
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const p = root.fanProgress;
                    if (p <= 0.01) return;

                    const cx = fanContainer.cx;
                    const cy = fanContainer.cy;
                    const count = root.petals.length;
                    const totalSpan = root.endAngle - root.startAngle;
                    const baseGap = 0.035;
                    const sliceSpan = (totalSpan - baseGap * (count - 1)) / count;

                    ctx.save();
                    ctx.beginPath();
                    ctx.moveTo(cx, cy);
                    ctx.arc(cx, cy, root.outerRadius * p + 12, root.startAngle, root.endAngle, false);
                    ctx.closePath();
                    ctx.fillStyle = Qt.rgba(0, 0, 0, 0.28 * p);
                    ctx.fill();
                    ctx.restore();

                    for (let i = 0; i < count; i++) {
                        const petal = root.petals[i];
                        const h = root.petalHoverLevels[i] || 0;
                        const e = Math.max(0.01, root.petalEnterLevels[i] !== undefined ? root.petalEnterLevels[i] : p);
                        const expandA = 0.015 * h;
                        const a0 = Math.max(root.startAngle, root.startAngle + i * (sliceSpan + baseGap) - expandA);
                        const a1 = Math.min(root.endAngle, root.startAngle + i * (sliceSpan + baseGap) + sliceSpan + expandA);
                        const rIn = (root.innerRadius - 3 * h) * e;
                        const rOut = (root.outerRadius + 16 * h) * e;
                        const acc = Qt.color(petal.accent);
                        const fillBase = h > 0.05 ? root.surfaceRaised : root.surfaceBase;

                        ctx.save();
                        ctx.beginPath();
                        ctx.arc(cx, cy, rOut, a0, a1, false);
                        ctx.arc(cx, cy, Math.max(0, rIn), a1, a0, true);
                        ctx.closePath();
                        ctx.fillStyle = Qt.rgba(
                            Math.min(1, fillBase.r + acc.r * (0.08 + 0.22 * h)),
                            Math.min(1, fillBase.g + acc.g * (0.08 + 0.22 * h)),
                            Math.min(1, fillBase.b + acc.b * (0.08 + 0.22 * h)),
                            0.95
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
                    ctx.arc(cx, cy, Math.max(0, root.innerRadius * p - 5), root.startAngle, root.endAngle, false);
                    ctx.closePath();
                    ctx.fillStyle = Qt.rgba(root.surfaceRaised.r, root.surfaceRaised.g, root.surfaceRaised.b, 0.97);
                    ctx.fill();
                    ctx.lineWidth = 1.6;
                    ctx.strokeStyle = WalColors.withAlpha(Theme.accent, 0.65);
                    ctx.stroke();
                    ctx.restore();
                }
            }

            Text {
                readonly property real midA: (root.startAngle + root.endAngle) / 2
                readonly property real dist: (root.innerRadius * 0.52) * root.fanProgress
                readonly property real activeBoost: root.hoveredPetal >= 0 ? 1.16 : 1.0
                x: fanContainer.cx + Math.cos(midA) * dist - width / 2
                y: fanContainer.cy + Math.sin(midA) * dist - height / 2
                text: "\u{F0474}"
                color: root.hoveredPetal >= 0 ? root.petals[root.hoveredPetal].accent : Theme.accent
                font.family: Theme.font
                font.pixelSize: 22
                scale: root.fanProgress * activeBoost
                rotation: root.hoveredPetal >= 0 ? (root.hoveredPetal - 1.5) * 9 : 0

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

            Repeater {
                model: root.petals
                delegate: Item {
                    required property var modelData
                    required property int index
                    readonly property int count: root.petals.length
                    readonly property real totalSpan: root.endAngle - root.startAngle
                    readonly property real gap: 0.035
                    readonly property real sliceSpan: (totalSpan - gap * (count - 1)) / count
                    readonly property real midAngle: root.startAngle + index * (sliceSpan + gap) + sliceSpan / 2
                    readonly property real h: root.petalHoverLevels[index] || 0
                    readonly property real e: root.petalEnterLevels[index] !== undefined ? root.petalEnterLevels[index] : root.fanProgress
                    readonly property real targetR: ((root.innerRadius + root.outerRadius) * 0.52 + 12 * h) * e

                    x: fanContainer.cx + Math.cos(midAngle) * targetR - width / 2
                    y: fanContainer.cy + Math.sin(midAngle) * targetR - height / 2
                    width: 96; height: 62
                    opacity: Math.min(1, e * 1.4)
                    scale: (1.0 + 0.14 * h) * Math.min(1, e * 1.15)

                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.glyph; color: h > 0.25 ? modelData.accent : Theme.text; font.family: Theme.font; font.pixelSize: 23 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.label; color: Theme.text; font.family: Theme.fontUi; font.pixelSize: Theme.sizeSmall; font.bold: true }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.sub; color: modelData.accent; font.family: Theme.fontUi; font.pixelSize: Theme.sizeSmall - 2; font.bold: true }
                    }
                }
            }

            HoverHandler {
                id: fanHover
                onPointChanged: {
                    const dx = point.position.x - fanContainer.cx;
                    const dy = point.position.y - fanContainer.cy;
                    const r = Math.hypot(dx, dy);
                    if (r < root.innerRadius * 0.85 || r > root.outerRadius + 24) { root.hoveredPetal = -1; return; }
                    let ang = Math.atan2(dy, dx);
                    if (ang < -0.5 * Math.PI) ang += 2 * Math.PI;
                    const span = root.endAngle - root.startAngle;
                    const rel = ang - root.startAngle;
                    root.hoveredPetal = (rel >= 0 && rel <= span)
                        ? Math.min(root.petals.length - 1, Math.floor((rel / span) * root.petals.length))
                        : -1;
                }
                onHoveredChanged: { if (!hovered) { root.hoveredPetal = -1; closeTimer.start(); } else { closeTimer.stop(); } }
            }

            TapHandler {
                onTapped: { if (root.hoveredPetal >= 0 && root.hoveredPetal < root.petals.length) root.selectPetal(root.petals[root.hoveredPetal]); }
            }
        }

        Rectangle {
            id: detailCard
            width: 468
            height: Math.min(605, Math.max(270, cardCol.implicitHeight + 28))
            x: root.isRight ? parent.width - width - 14 : 14
            anchors.verticalCenter: parent.verticalCenter
            visible: root.cardProgress > 0.005
            opacity: Math.min(1, root.cardProgress * 1.25)
            scale: 0.88 + 0.12 * root.cardProgress
            radius: 0
            color: Qt.rgba(root.surfaceBase.r, root.surfaceBase.g, root.surfaceBase.b, 0.96)
            border.width: 1.5
            border.color: WalColors.withAlpha(Theme.accent, 0.55)

            Behavior on height { NumberAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0] } }

            HoverHandler { id: cardHover; onHoveredChanged: { if (!hovered) closeTimer.start(); else closeTimer.stop(); } }

            Column {
                id: cardCol
                x: 14; y: 14
                width: detailCard.width - 28
                spacing: 10

                Row {
                    width: parent.width; height: 30; spacing: 8

                    Rectangle {
                        width: 30; height: 30; radius: 0
                        color: radialBtnMouse.containsMouse ? WalColors.withAlpha(Theme.accent, 0.28) : root.surfaceItem
                        border.width: 1; border.color: WalColors.withAlpha(Theme.accent, 0.35)
                        Text { anchors.centerIn: parent; text: "\u{F0474}"; color: Theme.accent; font.family: Theme.font; font.pixelSize: Theme.sizeBody + 2 }
                        MouseArea { id: radialBtnMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.backToFan() }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 110
                        text: {
                            if (root.activeView === "bpmim") return "BPMIM · BANCO DE PREGUNTAS";
                            if (root.activeView === "students") return "EvMIM · ESTUDIANTES";
                            if (root.activeView === "schedule") return "HORARIO SEMANAL";
                            return "EvMIM · GRÁFICAS POR CURSO";
                        }
                        color: Theme.text; font.family: Theme.fontUi; font.pixelSize: Theme.sizeBody; font.bold: true; elide: Text.ElideRight
                    }

                    Rectangle {
                        width: 28; height: 28; radius: 0
                        color: root.pinned ? WalColors.withAlpha(Theme.accent, 0.28) : (pinM.containsMouse ? root.surfaceItem : "transparent")
                        Text { anchors.centerIn: parent; text: root.pinned ? "\u{F0403}" : "\u{F0931}"; color: root.pinned ? Theme.accent : Theme.textDim; font.family: Theme.font; font.pixelSize: Theme.sizeBody }
                        MouseArea { id: pinM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.pinned = !root.pinned }
                    }

                    Rectangle {
                        width: 28; height: 28; radius: 0
                        color: closeBtnMouse.containsMouse ? root.surfaceItem : "transparent"
                        Text { anchors.centerIn: parent; text: "\u{F0156}"; color: closeBtnMouse.containsMouse ? Theme.text : Theme.textDim; font.family: Theme.font; font.pixelSize: Theme.sizeBody }
                        MouseArea { id: closeBtnMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeAll() }
                    }
                }

                Rectangle {
                    readonly property real searchVis: root.activeView === "bpmim"
                        ? (1.0 - root.qDetailProgress)
                        : (root.activeView === "students" ? (1.0 - root.sDetailProgress) : 0.0)
                    visible: searchVis > 0.02
                    opacity: searchVis
                    width: parent.width
                    height: 38 * searchVis
                    clip: true; radius: 0
                    color: WalColors.withAlpha(Theme.text, searchInput.activeFocus ? 0.13 : 0.09)
                    border.width: 1; border.color: searchInput.activeFocus ? Theme.accent : WalColors.withAlpha(Theme.text, 0.14)

                    Row {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 8
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "\u{F0349}"; color: searchInput.activeFocus ? Theme.accent : Theme.textDim; font.family: Theme.font; font.pixelSize: Theme.sizeBody + 1 }
                        Item {
                            anchors.verticalCenter: parent.verticalCenter; width: parent.width - 32; height: parent.height
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: searchInput.text.length === 0
                                text: root.activeView === "bpmim" ? "Buscar enunciado, tema, curso o #etiqueta..." : "Buscar estudiante por nombre, código o curso..."
                                color: Theme.textDim; font.family: Theme.fontUi; font.pixelSize: Theme.sizeBody; elide: Text.ElideRight; width: parent.width
                            }
                            TextInput {
                                id: searchInput; anchors.verticalCenter: parent.verticalCenter; width: parent.width
                                color: Theme.text; selectionColor: WalColors.withAlpha(Theme.accent, 0.4); font.family: Theme.fontUi; font.pixelSize: Theme.sizeBody; clip: true
                                text: MimProvider.query; onTextChanged: MimProvider.query = text
                                Keys.onEscapePressed: { if (text.length > 0) text = ""; else root.closeAll(); }
                            }
                        }
                    }
                }

                BpmimView {
                    visible: root.activeView === "bpmim"
                    detailProgress: root.qDetailProgress
                    answerProgress: root.answerProgress
                    surfaceItem: root.surfaceItem
                    surfaceItemHover: root.surfaceItemHover
                    onRequestFocusSearch: Qt.callLater(() => searchInput.forceActiveFocus())
                }

                StudentsView {
                    visible: root.activeView === "students"
                    detailProgress: root.sDetailProgress
                    definitivasProgress: root.definitivasProgress
                    surfaceItem: root.surfaceItem
                    surfaceItemHover: root.surfaceItemHover
                    onRequestFocusSearch: Qt.callLater(() => searchInput.forceActiveFocus())
                }

                CoursesView {
                    id: coursesView
                    visible: root.activeView === "courses"
                    surfaceItem: root.surfaceItem
                    surfaceItemHover: root.surfaceItemHover
                }

                ScheduleView {
                    visible: root.activeView === "schedule"
                    surfaceItem: root.surfaceItem
                    surfaceRaised: root.surfaceRaised
                }
            }
        }
    }
}
