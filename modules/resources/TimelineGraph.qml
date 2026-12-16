import QtQuick
import QtQuick.Layouts
import qs.services
import "../dashboard/helpers/ResourceLogic.js" as Logic

// One shared timeline: RAM, CPU and swap lines over 0..100 %, then the awake and recording bands
// and a heat strip for temperature. Hover (or drag) to read any moment and who caused a spike.
Item {
    id: root

    // { times, ram, cpu, swap, temp, awake, rec }: parallel arrays, oldest first.
    property var series: ({ times: [], ram: [], cpu: [], swap: [], temp: [], awake: [], rec: [] })
    property var culprits: []
    // How far from a point a spike may be and still count as its cause.
    property real culpritWindowMs: 30000
    readonly property int count: (series.times || []).length
    property int hoverIdx: -1

    readonly property real plotTop: 10
    readonly property real plotHeight: canvas.height - 64
    readonly property real bandAwakeY: canvas.height - 46
    readonly property real bandRecY: canvas.height - 32
    readonly property real heatY: canvas.height - 16

    function xAt(i: int): real {
        return count < 2 ? canvas.width : i * canvas.width / (count - 1);
    }
    function yAt(v: real): real {
        return plotTop + plotHeight - Math.max(0, Math.min(100, Number.isFinite(v) ? v : 0)) / 100 * plotHeight;
    }
    function clock(ms: real): string {
        return ms > 0 ? Qt.formatTime(new Date(ms), "HH:mm") : "";
    }

    implicitHeight: 196

    onSeriesChanged: canvas.requestPaint()
    onCulpritsChanged: canvas.requestPaint()
    onHoverIdxChanged: canvas.requestPaint()

    Rectangle {
        anchors.fill: canvas
        anchors.margins: -10
        anchors.bottomMargin: -26
        radius: 20
        color: ResourcesTheme.card
    }

    Canvas {
        id: canvas

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        height: parent.height - 36

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        Connections {
            target: Colours
            function onPaletteChanged(): void {
                canvas.requestPaint();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const s = root.series;
            const n = root.count;
            const w = width;

            // Quarter gridlines.
            ctx.strokeStyle = ResourcesTheme.separator;
            ctx.lineWidth = 1;
            for (const f of [0.25, 0.5, 0.75]) {
                const y = Math.round(root.plotTop + root.plotHeight * f) + 0.5;
                ctx.beginPath();
                ctx.moveTo(0, y);
                ctx.lineTo(w, y);
                ctx.stroke();
            }

            function line(values, colour, width, dash) {
                if (n < 2)
                    return;
                ctx.save();
                ctx.strokeStyle = colour;
                ctx.lineWidth = width;
                ctx.lineJoin = "round";
                ctx.lineCap = "round";
                if (dash)
                    ctx.setLineDash(dash);
                ctx.beginPath();
                values.forEach((v, i) => i === 0 ? ctx.moveTo(root.xAt(i), root.yAt(v)) : ctx.lineTo(root.xAt(i), root.yAt(v)));
                ctx.stroke();
                ctx.restore();
            }
            // Quietest first so RAM, the headline, sits on top.
            line(s.swap || [], Qt.alpha(ResourcesTheme.textDim, 0.7), 1.2, [3, 4]);
            line(s.cpu || [], Qt.alpha(ResourcesTheme.textDim, 0.55), 1.2, null);
            if (n >= 2) {
                // A faint wash under RAM gives the graph some body without colour.
                const fill = ctx.createLinearGradient(0, root.plotTop, 0, root.plotTop + root.plotHeight);
                fill.addColorStop(0, Qt.alpha(ResourcesTheme.text, 0.14));
                fill.addColorStop(1, Qt.alpha(ResourcesTheme.text, 0));
                ctx.beginPath();
                ctx.moveTo(0, root.plotTop + root.plotHeight);
                (s.ram || []).forEach((v, i) => ctx.lineTo(root.xAt(i), root.yAt(v)));
                ctx.lineTo(root.xAt(n - 1), root.plotTop + root.plotHeight);
                ctx.closePath();
                ctx.fillStyle = fill;
                ctx.fill();
            }
            line(s.ram || [], ResourcesTheme.text, 1.8, null);

            // Bands: where keep-awake and the recorder were on.
            function band(y, flags, colour) {
                ctx.fillStyle = ResourcesTheme.track;
                ctx.beginPath();
                ctx.roundedRect(0, y, w, 8, 4, 4);
                ctx.fill();
                ctx.fillStyle = colour;
                for (const seg of Logic.segments(flags)) {
                    const x0 = root.xAt(seg.from);
                    const x1 = Math.max(x0 + 8, root.xAt(seg.to - 1));
                    ctx.beginPath();
                    ctx.roundedRect(x0, y, x1 - x0, 8, 4, 4);
                    ctx.fill();
                }
            }
            band(root.bandAwakeY, s.awake || [], ResourcesTheme.accent);
            band(root.bandRecY, s.rec || [], ResourcesTheme.text);

            // Heat strip: brighter is hotter.
            ctx.fillStyle = ResourcesTheme.track;
            ctx.beginPath();
            ctx.roundedRect(0, root.heatY, w, 6, 3, 3);
            ctx.fill();
            const temps = s.temp || [];
            const step = n > 1 ? w / (n - 1) : w;
            temps.forEach((t, i) => {
                const h = Logic.heat(t);
                if (h <= 0)
                    return;
                ctx.fillStyle = Qt.alpha(h > 0.8 ? ResourcesTheme.hot : ResourcesTheme.text, 0.15 + h * 0.75);
                ctx.fillRect(Math.max(0, root.xAt(i) - step / 2), root.heatY, step + 0.5, 6);
            });

            // Spike markers along the top.
            const t0 = (s.times || [])[0];
            const t1 = (s.times || [])[n - 1];
            if (n >= 2 && t1 > t0) {
                ctx.fillStyle = ResourcesTheme.accent;
                for (const c of root.culprits) {
                    if (c.t < t0 || c.t > t1)
                        continue;
                    const x = (c.t - t0) / (t1 - t0) * w;
                    ctx.beginPath();
                    ctx.arc(x, 3, 2.5, 0, Math.PI * 2);
                    ctx.fill();
                }
            }

            // Hover: a hairline and a dot on each line.
            const i = root.hoverIdx;
            if (i >= 0 && i < n) {
                const x = Math.round(root.xAt(i)) + 0.5;
                ctx.strokeStyle = ResourcesTheme.accent;
                ctx.lineWidth = 1;
                ctx.beginPath();
                ctx.moveTo(x, 0);
                ctx.lineTo(x, root.heatY + 6);
                ctx.stroke();
                for (const [v, c] of [[(s.ram || [])[i], ResourcesTheme.text], [(s.cpu || [])[i], ResourcesTheme.textDim]]) {
                    ctx.fillStyle = c;
                    ctx.beginPath();
                    ctx.arc(x, root.yAt(v), 3.5, 0, Math.PI * 2);
                    ctx.fill();
                }
            }
        }

        MouseArea {
            id: hoverArea

            anchors.fill: parent
            hoverEnabled: true
            onPositionChanged: mouse => root.hoverIdx = Logic.hoverIndex(mouse.x, width, root.count)
            onPressed: mouse => root.hoverIdx = Logic.hoverIndex(mouse.x, width, root.count)
            onExited: root.hoverIdx = -1
        }
    }

    // Band captions, inside the track, quiet.
    Text {
        x: canvas.x + 6
        y: canvas.y + root.bandAwakeY - 1
        text: "awake"
        visible: root.hoverIdx < 0
        color: ResourcesTheme.textTertiary
        font.family: ResourcesTheme.uiFont
        font.pixelSize: 8
    }
    Text {
        x: canvas.x + 6
        y: canvas.y + root.bandRecY - 1
        text: "rec"
        visible: root.hoverIdx < 0
        color: ResourcesTheme.textTertiary
        font.family: ResourcesTheme.uiFont
        font.pixelSize: 8
    }

    RowLayout {
        anchors.left: canvas.left
        anchors.right: canvas.right
        anchors.top: canvas.bottom
        anchors.topMargin: 6

        Text {
            text: root.clock((root.series.times || [])[0])
            color: ResourcesTheme.textTertiary
            font.family: ResourcesTheme.uiFont
            font.pixelSize: 11
            font.features: ({"tnum": 1})
        }
        Item {
            Layout.fillWidth: true
        }
        Text {
            text: "now"
            color: ResourcesTheme.textTertiary
            font.family: ResourcesTheme.uiFont
            font.pixelSize: 11
        }
    }

    // Tooltip for the hovered moment.
    Rectangle {
        id: tip

        readonly property int i: root.hoverIdx
        readonly property var culprit: i >= 0 ? Logic.culpritNear(root.culprits, (root.series.times || [])[i], root.culpritWindowMs) : null
        readonly property real anchorX: canvas.x + root.xAt(Math.max(0, i))

        visible: i >= 0 && i < root.count
        x: Math.max(0, Math.min(root.width - width, anchorX + (anchorX > root.width / 2 ? -width - 12 : 12)))
        y: canvas.y + 4
        width: tipCol.implicitWidth + 20
        height: tipCol.implicitHeight + 14
        radius: 12
        color: ResourcesTheme.track
        border.color: ResourcesTheme.border

        Column {
            id: tipCol

            anchors.centerIn: parent
            spacing: 2

            Text {
                text: tip.visible ? root.clock(root.series.times[tip.i]) + "  ·  RAM " + Math.round(root.series.ram[tip.i]) + "%  ·  CPU " + Math.round(root.series.cpu[tip.i]) + "%" : ""
                color: ResourcesTheme.text
                font.family: ResourcesTheme.uiFont
                font.pixelSize: 12
                font.features: ({"tnum": 1})
            }
            Text {
                readonly property real t: tip.visible ? root.series.temp[tip.i] : -1
                visible: text !== ""
                text: tip.culprit ? tip.culprit.name + " · " + tip.culprit.cpu + "% CPU" : t > 0 ? Math.round(t) + "°C" : ""
                color: tip.culprit ? ResourcesTheme.accent : ResourcesTheme.textDim
                font.family: ResourcesTheme.uiFont
                font.pixelSize: 11
            }
        }
    }
}
