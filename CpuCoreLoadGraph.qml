import QtQuick
import qs.Common

/**
 * Horizontal CPU utilization history graph (time flows left → right).
 * Orientation is independent of the Dank Bar edge.
 */
Item {
    id: root

    required property var pluginRoot

    readonly property var history: pluginRoot.utilizationHistory
    readonly property int capacity: pluginRoot.utilizationHistoryCapacity()
    readonly property color lineColor: pluginRoot.graphLineColor()
    readonly property color fillColor: Qt.rgba(lineColor.r, lineColor.g, lineColor.b, 0.22)

    // Set by CpuCoreLoadPill: extent along time axis + auto-filled cross axis.
    property real layoutWidth: 1
    property real layoutHeight: 1

    implicitWidth: layoutWidth
    implicitHeight: layoutHeight
    width: layoutWidth
    height: layoutHeight

    Canvas {
        id: canvas
        anchors.fill: parent
        antialiasing: true
        renderStrategy: Canvas.Cooperative

        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        Connections {
            target: root.pluginRoot
            function onUtilizationHistoryChanged() {
                canvas.requestPaint();
            }
        }

        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.clearRect(0, 0, width, height);

            const hist = root.history;
            if (!hist || hist.length < 2)
                return;

            const maxVal = 100;
            const slotCount = Math.max(2, root.capacity);
            const xStep = width / (slotCount - 1);

            // Filled area under the line
            ctx.fillStyle = root.fillColor;
            ctx.beginPath();
            ctx.moveTo(0, height);
            for (let i = 0; i < hist.length; i++) {
                const x = xStep * i;
                const y = height - (hist[i] / maxVal) * height;
                ctx.lineTo(x, y);
            }
            ctx.lineTo(xStep * (hist.length - 1), height);
            ctx.closePath();
            ctx.fill();

            // Utilization line
            ctx.strokeStyle = root.lineColor;
            ctx.lineWidth = Math.max(1, Math.round(height * 0.08));
            ctx.lineJoin = "round";
            ctx.lineCap = "round";
            ctx.beginPath();
            for (let j = 0; j < hist.length; j++) {
                const px = xStep * j;
                const py = height - (hist[j] / maxVal) * height;
                if (j === 0)
                    ctx.moveTo(px, py);
                else
                    ctx.lineTo(px, py);
            }
            ctx.stroke();
        }
    }
}
