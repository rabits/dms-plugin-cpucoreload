import QtQuick
import Quickshell
import qs.Common
import qs.Modules.Plugins
import qs.Services
import qs.Widgets

/**
 * Dank Bar plugin entry point.
 * Subscribes to DgopService for per-core CPU samples and opens the process list on click.
 */
PluginComponent {
    id: root

    pluginId: "cpuCoreLoad"
    layerNamespacePlugin: "cpu-core-load"

    // Saved so we can restore DgopService timing when the widget is removed.
    property int _savedDgopUpdateInterval: -1

    pillClickAction: () => {
        openProcessList();
    }

    /** Read a plugin setting with a fallback when unset. */
    function pluginValue(key, fallback) {
        return pluginData[key] !== undefined ? pluginData[key] : fallback;
    }

    /** Slim width of each core bar along the distribution axis (px). */
    function coreBarWidth() {
        return Math.max(1, Math.min(50, Number(pluginValue("coreBarWidth", 4))));
    }

    /** Gap between adjacent core bars (px). */
    function coreBarSpacing() {
        return Math.max(0, Math.min(10, Number(pluginValue("coreBarSpacing", 2))));
    }

    function showUtilizationGraph() {
        return pluginValue("showUtilizationGraph", false);
    }

    /** How many seconds of CPU history the graph displays. */
    function graphHistorySeconds() {
        return Number(pluginValue("graphHistorySeconds", 60));
    }

    /**
     * Configurable extent of the graph along the time axis (px).
     * Perpendicular axis is filled automatically to match the core bar block.
     */
    function graphWidth() {
        return Math.max(20, Number(pluginValue("graphWidth", 80)));
    }

    function graphColorKey() {
        return String(pluginValue("graphColorKey", "primary"));
    }

    function graphLineColor() {
        return themeColorFromKey(
            graphColorKey(),
            parseColorString(pluginValue("graphCustomColor", Theme.primary.toString()), Theme.primary),
            Theme.primary
        );
    }

    /**
     * Number of utilization samples to retain (derived from history duration / poll rate).
     */
    function utilizationHistoryCapacity() {
        const seconds = Math.max(5, graphHistorySeconds());
        const ms = Math.max(250, updatePeriodMs());
        return Math.max(2, Math.ceil(seconds * 1000 / ms));
    }

    /** Rolling overall CPU % for the optional utilization graph. */
    property var utilizationHistory: []

    /** Whether load tiers (0–40 / 40–80 / 80–100) change bar color. */
    function useColorCoding() {
        return pluginValue("useColorCoding", true);
    }

    /** Dgop poll interval in milliseconds while this widget is active. */
    function updatePeriodMs() {
        return Number(pluginValue("updatePeriodMs", 1000));
    }

    function lowThreshold() {
        return 40;
    }

    function highThreshold() {
        return 80;
    }

    /**
     * Per-core loads shown in the UI.
     * Mirrors DgopService.perCoreCpuUsage; kept as a property for future display throttling.
     */
    readonly property var coreLoads: DgopService.perCoreCpuUsage || []

    readonly property int coreCount: {
        const loads = coreLoads;
        if (loads && loads.length > 0)
            return loads.length;
        return Math.max(1, DgopService.cpuCores || 1);
    }

    /** Normalize a raw core sample to 0–100 percent. */
    function normalizeLoad(raw) {
        let value = Number(raw);
        if (isNaN(value))
            return 0;
        // dgop may return either 0–1 or 0–100
        if (value > 0 && value <= 1)
            value *= 100;
        return Math.max(0, Math.min(100, value));
    }

    function loadForCore(index) {
        const loads = coreLoads;
        if (!loads || index < 0 || index >= loads.length)
            return 0;
        return normalizeLoad(loads[index]);
    }

    function parseColorString(value, fallback) {
        if (value && value.r !== undefined && value.g !== undefined && value.b !== undefined)
            return value;
        if (typeof value !== "string" || value.trim().length === 0)
            return fallback;
        try {
            return Qt.color(value.trim());
        } catch (error) {
            return fallback;
        }
    }

    /** Map DMS theme color keys to QColor values. */
    function themeColorFromKey(key, customColor, fallback) {
        switch (key) {
        case "primary":
            return Theme.primary;
        case "primaryText":
            return Theme.primaryText;
        case "primaryContainer":
            return Theme.primaryContainer;
        case "secondary":
            return Theme.secondary;
        case "surface":
            return Theme.surface;
        case "surfaceText":
            return Theme.surfaceText;
        case "surfaceVariant":
            return Theme.surfaceVariant;
        case "surfaceVariantText":
            return Theme.surfaceVariantText;
        case "surfaceTint":
            return Theme.surfaceTint;
        case "background":
            return Theme.background;
        case "backgroundText":
            return Theme.backgroundText;
        case "outline":
            return Theme.outline;
        case "surfaceContainer":
            return Theme.surfaceContainer;
        case "surfaceContainerHigh":
            return Theme.surfaceContainerHigh;
        case "surfaceContainerHighest":
            return Theme.surfaceContainerHighest;
        case "error":
            return Theme.error;
        case "warning":
            return Theme.warning;
        case "info":
            return Theme.info;
        case "success":
            return Theme.success !== undefined ? Theme.success : Theme.primary;
        case "custom":
            return customColor;
        case "widgetText":
            return Theme.widgetTextColor;
        default:
            return fallback;
        }
    }

    /**
     * Bar fill color for a given load percent.
     * Fixed color when color-coding is off; tiered colors when on.
     */
    function colorForLoad(loadPercent) {
        if (!useColorCoding()) {
            return themeColorFromKey(
                String(pluginValue("fixedColorKey", "primary")),
                parseColorString(pluginValue("fixedCustomColor", Theme.primary.toString()), Theme.primary),
                Theme.primary
            );
        }

        if (loadPercent >= highThreshold()) {
            return themeColorFromKey(
                String(pluginValue("highLoadColorKey", "error")),
                parseColorString(pluginValue("highLoadCustomColor", Theme.error.toString()), Theme.error),
                Theme.error
            );
        }
        if (loadPercent >= lowThreshold()) {
            return themeColorFromKey(
                String(pluginValue("midLoadColorKey", "warning")),
                parseColorString(pluginValue("midLoadCustomColor", Theme.warning.toString()), Theme.warning),
                Theme.warning
            );
        }
        return themeColorFromKey(
            String(pluginValue("lowLoadColorKey", "success")),
            parseColorString(pluginValue("lowLoadCustomColor", Theme.primary.toString()), Theme.primary),
            Theme.primary
        );
    }

    function trackColorFor(loadPercent) {
        const fill = colorForLoad(loadPercent);
        return Qt.rgba(fill.r, fill.g, fill.b, 0.2);
    }

    /** Append one overall CPU sample; trim to the configured time window. */
    function appendUtilizationSample() {
        if (!showUtilizationGraph())
            return;

        const sample = normalizeLoad(DgopService.cpuUsage);
        const maxSamples = utilizationHistoryCapacity();
        const next = utilizationHistory.slice();
        next.push(sample);
        while (next.length > maxSamples)
            next.shift();
        utilizationHistory = next;
    }

    function resetUtilizationHistory() {
        utilizationHistory = [];
    }

    function applyDgopSubscriptions() {
        DgopService.addRef(["cpu", "processes"]);
        applyUpdatePeriod();
    }

    function cleanupDgopSubscriptions() {
        DgopService.removeRef(["cpu", "processes"]);
        restoreUpdatePeriod();
    }

    /** Apply user-selected poll interval to the shared DgopService timer. */
    function applyUpdatePeriod() {
        const ms = Math.max(250, updatePeriodMs());
        if (_savedDgopUpdateInterval < 0)
            _savedDgopUpdateInterval = DgopService.updateInterval;
        DgopService.updateInterval = ms;
    }

    function restoreUpdatePeriod() {
        if (_savedDgopUpdateInterval >= 0) {
            DgopService.updateInterval = _savedDgopUpdateInterval;
            _savedDgopUpdateInterval = -1;
        }
    }

    /** Open DMS process list popout sorted by CPU (same flow as stock CPU monitor). */
    function openProcessList() {
        DgopService.setSortBy("cpu");

        if (!PopoutService.processListPopoutLoader) {
            PopoutService.toggleProcessListModal();
            return;
        }

        PopoutService.processListPopoutLoader.active = true;
        Qt.callLater(() => {
            const popout = PopoutService.processListPopout || PopoutService.processListPopoutLoader.item;
            if (!popout)
                return;

            const currentScreen = root.parentScreen || Screen;
            const barPosition = root.axis?.edge === "left" ? 2 : (root.axis?.edge === "right" ? 3 : (root.axis?.edge === "top" ? 0 : 1));
            const globalPos = root.mapToItem(null, 0, 0);
            const pos = SettingsData.getPopupTriggerPosition(globalPos, currentScreen, root.barThickness, root.width, root.barSpacing, barPosition, root.barConfig);
            if (popout.setBarContext)
                popout.setBarContext(barPosition, root.barConfig?.bottomGap ?? 0);
            if (popout.setTriggerPosition) {
                popout.setTriggerPosition(pos.x, pos.y, pos.width, root.section, currentScreen, barPosition, root.barThickness, root.barSpacing, root.barConfig);
            }

            PopoutManager.requestPopout(popout, undefined, "cpu-core-load-processes");
        });
    }

    onPluginDataChanged: {
        if (_savedDgopUpdateInterval >= 0)
            applyUpdatePeriod();
        if (showUtilizationGraph()) {
            trimUtilizationHistory();
            if (utilizationHistory.length === 0)
                appendUtilizationSample();
        } else {
            resetUtilizationHistory();
        }
    }

    function trimUtilizationHistory() {
        const maxSamples = utilizationHistoryCapacity();
        if (utilizationHistory.length <= maxSamples)
            return;
        utilizationHistory = utilizationHistory.slice(utilizationHistory.length - maxSamples);
    }

    // Sample graph on each Dgop poll (per-core data updates even when total % is unchanged).
    Connections {
        target: DgopService
        function onPerCoreCpuUsageChanged() {
            root.appendUtilizationSample();
        }
    }

    Component.onCompleted: {
        applyDgopSubscriptions();
        if (showUtilizationGraph())
            appendUtilizationSample();
    }
    Component.onDestruction: {
        cleanupDgopSubscriptions();
        resetUtilizationHistory();
    }

    horizontalBarPill: Component {
        CpuCoreLoadPill {
            pluginRoot: root
            isVerticalOrientation: false
        }
    }

    verticalBarPill: Component {
        CpuCoreLoadPill {
            pluginRoot: root
            isVerticalOrientation: true
        }
    }
}
