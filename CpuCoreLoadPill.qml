import QtQuick
import qs.Common
import qs.Widgets

/**
 * Bar visualization for per-core CPU load.
 *
 * Sizing: each core bar has a fixed slim width (coreBarWidth); the group background
 * width/height is computed as (cores × barWidth) + (spacing × (cores − 1)).
 *
 * Graph (optional):
 * - Horizontal Dank Bar: graph to the right; height matches core block, width = graphWidth setting.
 * - Vertical Dank Bar: graph below; width matches core block, height = graphWidth setting.
 */
Item {
    id: root

    required property var pluginRoot
    property bool isVerticalOrientation: false

    readonly property bool barsGrowHorizontally: isVerticalOrientation
    readonly property bool showGraph: pluginRoot.showUtilizationGraph()

    readonly property int coreCount: pluginRoot.coreCount
    readonly property real coreBarWidth: pluginRoot.coreBarWidth()
    readonly property real coreBarSpacing: pluginRoot.coreBarSpacing()

    readonly property real fillAxisMax: Math.max(14, pluginRoot.widgetThickness - Theme.spacingS)

    readonly property real distributionAxisSize: {
        const n = Math.max(1, coreCount);
        return n * coreBarWidth + Math.max(0, n - 1) * coreBarSpacing;
    }

    readonly property real sectionSpacing: Theme.spacingS

    // User setting: graph extent along the time axis (horizontal graph = width, vertical bar = height).
    readonly property real graphExtent: pluginRoot.graphWidth()

    readonly property real coresBlockWidth: barsGrowHorizontally ? fillAxisMax : distributionAxisSize
    readonly property real coresBlockHeight: barsGrowHorizontally ? distributionAxisSize : fillAxisMax

    // Graph dimensions: one axis from graphWidth setting, the other matches the core block.
    readonly property real graphLayoutWidth: barsGrowHorizontally ? coresBlockWidth : graphExtent
    readonly property real graphLayoutHeight: barsGrowHorizontally ? graphExtent : coresBlockHeight

    readonly property real contentWidth: showGraph
        ? (barsGrowHorizontally ? coresBlockWidth : coresBlockWidth + sectionSpacing + graphExtent)
        : coresBlockWidth

    readonly property real contentHeight: showGraph
        ? (barsGrowHorizontally ? coresBlockHeight + sectionSpacing + graphExtent : coresBlockHeight)
        : coresBlockHeight

    implicitWidth: contentWidth
    implicitHeight: contentHeight

    component CoreBar: Item {
        id: coreBar
        required property int coreIndex

        readonly property real loadPercent: pluginRoot.loadForCore(coreIndex)
        readonly property color fillColor: pluginRoot.colorForLoad(loadPercent)
        readonly property color trackColor: pluginRoot.trackColorFor(loadPercent)
        readonly property real fillFraction: loadPercent / 100
        readonly property real barFillLength: Math.max(0, root.fillAxisMax * fillFraction)

        width: root.barsGrowHorizontally ? root.fillAxisMax : root.coreBarWidth
        height: root.barsGrowHorizontally ? root.coreBarWidth : root.fillAxisMax

        Rectangle {
            id: track
            anchors.fill: parent
            radius: Math.min(width, height) / 2
            color: coreBar.trackColor
        }

        Rectangle {
            radius: track.radius
            color: coreBar.fillColor
            anchors.left: root.barsGrowHorizontally ? parent.left : undefined
            anchors.bottom: root.barsGrowHorizontally ? undefined : parent.bottom
            anchors.verticalCenter: root.barsGrowHorizontally ? parent.verticalCenter : undefined
            anchors.horizontalCenter: root.barsGrowHorizontally ? undefined : parent.horizontalCenter
            width: root.barsGrowHorizontally ? coreBar.barFillLength : parent.width
            height: root.barsGrowHorizontally ? parent.height : coreBar.barFillLength
        }
    }

    component CoresBackground: Rectangle {
        required property real bgWidth
        required property real bgHeight
        width: bgWidth
        height: bgHeight
        radius: Math.min(width, height) / 4
        color: Qt.rgba(Theme.surfaceVariant.r, Theme.surfaceVariant.g, Theme.surfaceVariant.b, 0.35)
        border.color: Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.45)
        border.width: 0
    }

    // Horizontal Dank Bar: cores row + graph on the right (graph height = core block height).
    Row {
        id: horizontalLayout
        visible: !root.barsGrowHorizontally
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.sectionSpacing
        width: root.contentWidth
        height: root.contentHeight

        Item {
            width: root.coresBlockWidth
            height: root.coresBlockHeight

            CoresBackground {
                anchors.fill: parent
                bgWidth: parent.width
                bgHeight: parent.height
            }

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.coreBarSpacing

                Repeater {
                    model: root.coreCount
                    delegate: CoreBar {
                        required property int index
                        coreIndex: index
                    }
                }
            }
        }

        CpuCoreLoadGraph {
            visible: root.showGraph
            pluginRoot: root.pluginRoot
            layoutWidth: root.graphLayoutWidth
            layoutHeight: root.graphLayoutHeight
        }
    }

    // Vertical Dank Bar: cores column + graph below (graph width = core block width).
    Column {
        id: verticalLayout
        visible: root.barsGrowHorizontally
        anchors.left: parent.left
        anchors.top: parent.top
        spacing: root.sectionSpacing
        width: root.contentWidth
        height: root.contentHeight

        Item {
            width: root.coresBlockWidth
            height: root.coresBlockHeight

            CoresBackground {
                anchors.fill: parent
                bgWidth: parent.width
                bgHeight: parent.height
            }

            Column {
                anchors.left: parent.left
                anchors.top: parent.top
                spacing: root.coreBarSpacing

                Repeater {
                    model: root.coreCount
                    delegate: CoreBar {
                        required property int index
                        coreIndex: index
                    }
                }
            }
        }

        CpuCoreLoadGraph {
            visible: root.showGraph
            pluginRoot: root.pluginRoot
            layoutWidth: root.graphLayoutWidth
            layoutHeight: root.graphLayoutHeight
        }
    }
}
