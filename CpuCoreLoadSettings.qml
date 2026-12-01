import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Services
import qs.Widgets
import qs.DCommon.Widgets

/**
 * DMS configurator UI for the CPU Core Load plugin.
 */
PluginSettings {
    id: root

    pluginId: "cpuCoreLoad"

    readonly property var colorOptions: [
        { "label": "Widget Text", "value": "widgetText" },
        { "label": "Primary", "value": "primary" },
        { "label": "Primary Text", "value": "primaryText" },
        { "label": "Primary Container", "value": "primaryContainer" },
        { "label": "Secondary", "value": "secondary" },
        { "label": "Surface", "value": "surface" },
        { "label": "Surface Text", "value": "surfaceText" },
        { "label": "Surface Variant", "value": "surfaceVariant" },
        { "label": "Surface Variant Text", "value": "surfaceVariantText" },
        { "label": "Surface Tint", "value": "surfaceTint" },
        { "label": "Background", "value": "background" },
        { "label": "Background Text", "value": "backgroundText" },
        { "label": "Outline", "value": "outline" },
        { "label": "Surface Container", "value": "surfaceContainer" },
        { "label": "Surface Container High", "value": "surfaceContainerHigh" },
        { "label": "Surface Container Highest", "value": "surfaceContainerHighest" },
        { "label": "Error", "value": "error" },
        { "label": "Warning", "value": "warning" },
        { "label": "Info", "value": "info" },
        { "label": "Success", "value": "success" },
        { "label": "Custom", "value": "custom" }
    ]

    readonly property var updatePeriodOptions: [
        { "label": "250 ms", "value": "250" },
        { "label": "500 ms", "value": "500" },
        { "label": "1 second", "value": "1000" },
        { "label": "2 seconds", "value": "2000" },
        { "label": "3 seconds", "value": "3000" },
        { "label": "5 seconds", "value": "5000" }
    ]

    readonly property var graphHistoryOptions: [
        { "label": "15 seconds", "value": "15" },
        { "label": "30 seconds", "value": "30" },
        { "label": "1 minute", "value": "60" },
        { "label": "2 minutes", "value": "120" },
        { "label": "5 minutes", "value": "300" }
    ]

    function loadedValue(key, fallback) {
        const value = loadValue(key, fallback);
        return (value === undefined || value === null) ? fallback : value;
    }

    component SectionCard: StyledRect {
        id: card
        required property string title
        required property string description
        default property alias sectionContent: contentColumn.data

        width: parent.width
        height: contentColumn.implicitHeight + Theme.spacingL * 2
        radius: Theme.cornerRadius
        color: Theme.surfaceContainerHigh

        Column {
            id: contentColumn
            anchors.fill: parent
            anchors.margins: Theme.spacingL
            spacing: Theme.spacingM

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: card.title
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Medium
                    color: Theme.surfaceText
                }

                StyledText {
                    width: parent.width
                    text: card.description
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    component InlineToggleSetting: Row {
        id: inlineToggleSetting
        required property string settingKey
        required property string label
        property string description: ""
        property bool defaultValue: false
        property bool value: !!root.loadedValue(settingKey, defaultValue)

        function reloadValue() {
            value = !!root.loadedValue(settingKey, defaultValue);
        }

        Component.onCompleted: reloadValue()
        onSettingKeyChanged: reloadValue()

        width: parent.width
        spacing: Theme.spacingM

        Column {
            width: inlineToggleSetting.width - toggle.width - Theme.spacingM
            spacing: Theme.spacingXS
            anchors.verticalCenter: parent.verticalCenter

            StyledText {
                text: inlineToggleSetting.label
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                visible: inlineToggleSetting.description !== ""
                text: inlineToggleSetting.description
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                width: parent.width
                wrapMode: Text.WordWrap
            }
        }

        DToggle {
            id: toggle
            anchors.verticalCenter: parent.verticalCenter
            checked: inlineToggleSetting.value
            onToggled: isChecked => {
                inlineToggleSetting.value = isChecked;
                root.saveValue(inlineToggleSetting.settingKey, isChecked);
            }
        }
    }

    component InlineSelectionSetting: Column {
        id: inlineSelectionSetting
        required property string settingKey
        required property string label
        property string description: ""
        required property var options
        property string defaultValue: ""
        property string value: String(root.loadedValue(settingKey, defaultValue))

        function reloadValue() {
            value = String(root.loadedValue(settingKey, defaultValue));
        }

        Component.onCompleted: reloadValue()
        onSettingKeyChanged: reloadValue()

        width: parent.width
        spacing: Theme.spacingS

        function optionLabels() {
            const labels = [];
            for (let i = 0; i < options.length; i++)
                labels.push(options[i].label || options[i]);
            return labels;
        }

        function valueToLabelMap() {
            const map = {};
            for (let i = 0; i < options.length; i++) {
                const opt = options[i];
                if (typeof opt === "object")
                    map[opt.value] = opt.label;
                else
                    map[opt] = opt;
            }
            return map;
        }

        function labelToValueMap() {
            const map = {};
            for (let i = 0; i < options.length; i++) {
                const opt = options[i];
                if (typeof opt === "object")
                    map[opt.label] = opt.value;
                else
                    map[opt] = opt;
            }
            return map;
        }

        DDropdown {
            width: inlineSelectionSetting.width
            text: inlineSelectionSetting.label
            description: inlineSelectionSetting.description
            currentValue: inlineSelectionSetting.valueToLabelMap()[inlineSelectionSetting.value] || inlineSelectionSetting.value
            options: inlineSelectionSetting.optionLabels()
            onValueChanged: newValue => {
                const mappedValue = inlineSelectionSetting.labelToValueMap()[newValue] || newValue;
                inlineSelectionSetting.value = mappedValue;
                root.saveValue(inlineSelectionSetting.settingKey, mappedValue);
            }
        }
    }

    component InlineSliderSetting: Column {
        id: inlineSliderSetting
        required property string settingKey
        required property string label
        property string description: ""
        property int defaultValue: 0
        property int value: Number(root.loadedValue(settingKey, defaultValue))
        property int minimum: 0
        property int maximum: 100
        property string unit: ""

        function reloadValue() {
            value = Number(root.loadedValue(settingKey, defaultValue));
        }

        Component.onCompleted: reloadValue()
        onSettingKeyChanged: reloadValue()

        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: inlineSliderSetting.label
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        StyledText {
            visible: inlineSliderSetting.description !== ""
            text: inlineSliderSetting.description
            font.pixelSize: Theme.fontSizeSmall
            color: Theme.surfaceVariantText
            width: inlineSliderSetting.width
            wrapMode: Text.WordWrap
        }

        DSlider {
            width: inlineSliderSetting.width
            value: inlineSliderSetting.value
            minimum: inlineSliderSetting.minimum
            maximum: inlineSliderSetting.maximum
            unit: inlineSliderSetting.unit
            wheelEnabled: false
            thumbOutlineColor: Theme.surfaceContainerHighest
            onSliderValueChanged: newValue => {
                inlineSliderSetting.value = newValue;
                root.saveValue(inlineSliderSetting.settingKey, newValue);
            }
        }
    }

    component InlineColorSetting: Column {
        id: inlineColorSetting
        required property string settingKey
        required property string label
        property string description: ""
        property color defaultValue: Theme.primary
        property color value: root.loadedValue(settingKey, defaultValue)

        function reloadValue() {
            value = root.loadedValue(settingKey, defaultValue);
        }

        Component.onCompleted: reloadValue()
        onSettingKeyChanged: reloadValue()

        width: parent.width
        spacing: Theme.spacingS

        StyledText {
            text: inlineColorSetting.label
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
            color: Theme.surfaceText
        }

        Row {
            width: parent.width
            spacing: Theme.spacingS

            Rectangle {
                width: 100
                height: 36
                radius: Theme.cornerRadius
                color: inlineColorSetting.value
                border.color: Theme.outlineStrong
                border.width: 2

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (PopoutService && PopoutService.colorPickerModal) {
                            PopoutService.colorPickerModal.selectedColor = inlineColorSetting.value;
                            PopoutService.colorPickerModal.pickerTitle = inlineColorSetting.label;
                            PopoutService.colorPickerModal.onColorSelectedCallback = function (selectedColor) {
                                inlineColorSetting.value = selectedColor;
                                root.saveValue(inlineColorSetting.settingKey, selectedColor);
                            };
                            PopoutService.colorPickerModal.show();
                        }
                    }
                }
            }

            StyledText {
                text: inlineColorSetting.value.toString()
                font.pixelSize: Theme.fontSizeMedium
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    StyledText {
        width: parent.width
        text: "CPU Core Load"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Per-core CPU bars for the Dank Bar. Click the widget to open the process list sorted by CPU."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    SectionCard {
        title: "Layout"
        description: "Each core bar has a fixed width; the background size is computed from core count and spacing."

        InlineSliderSetting {
            settingKey: "coreBarWidth"
            label: "Core bar width"
            description: "Slim edge of each core bar (1–50 px). Total group size grows with more cores."
            defaultValue: 4
            minimum: 1
            maximum: 50
            unit: "px"
        }

        InlineSliderSetting {
            settingKey: "coreBarSpacing"
            label: "Spacing between bars"
            description: "Gap between adjacent core bars."
            defaultValue: 2
            minimum: 0
            maximum: 10
            unit: "px"
        }
    }

    SectionCard {
        title: "Utilization graph"
        description: "Optional horizontal CPU history (overall utilization, not per-core). Time flows left to right."

        InlineToggleSetting {
            id: graphToggle
            settingKey: "showUtilizationGraph"
            label: "Show utilization graph"
            description: "Display a rolling CPU usage chart beside or below the core bars."
            defaultValue: false
        }

        InlineSelectionSetting {
            visible: graphToggle.value
            settingKey: "graphHistorySeconds"
            label: "History duration"
            description: "How far back the graph reaches; sample count follows your update period."
            options: root.graphHistoryOptions
            defaultValue: "60"
        }

        InlineSliderSetting {
            visible: graphToggle.value
            settingKey: "graphWidth"
            label: "Graph width"
            description: "Length of the history along the time axis: beside the cores on a horizontal bar, or below them on a vertical bar. Height (horizontal bar) or width (vertical bar) matches the core block automatically."
            defaultValue: 80
            minimum: 20
            maximum: 300
            unit: "px"
        }

        InlineSelectionSetting {
            id: graphColorSetting
            visible: graphToggle.value
            settingKey: "graphColorKey"
            label: "Graph color"
            description: "Theme color for the utilization line and fill."
            options: root.colorOptions
            defaultValue: "primary"
        }

        InlineColorSetting {
            visible: graphToggle.value && graphColorSetting.value === "custom"
            settingKey: "graphCustomColor"
            label: "Custom graph color"
            defaultValue: Theme.primary
        }
    }

    SectionCard {
        title: "Update rate"
        description: "How often DgopService polls CPU stats while this widget is on the bar."

        InlineSelectionSetting {
            settingKey: "updatePeriodMs"
            label: "Update period"
            description: "Shorter intervals use more CPU; applies while the widget is visible."
            options: root.updatePeriodOptions
            defaultValue: "1000"
        }
    }

    SectionCard {
        title: "Colors"
        description: "Optional load-based coloring: 0–40% low, 40–80% mid, 80–100% high."

        InlineToggleSetting {
            id: colorCodingToggle
            settingKey: "useColorCoding"
            label: "Load-based color coding"
            description: "Tint each bar by its load tier instead of using one fixed color."
            defaultValue: true
        }

        InlineSelectionSetting {
            id: fixedColorSetting
            visible: !colorCodingToggle.value
            settingKey: "fixedColorKey"
            label: "Bar color"
            description: "Theme color used for every core when color coding is off."
            options: root.colorOptions
            defaultValue: "primary"
        }

        InlineColorSetting {
            visible: !colorCodingToggle.value && fixedColorSetting.value === "custom"
            settingKey: "fixedCustomColor"
            label: "Custom bar color"
            defaultValue: Theme.primary
        }

        InlineSelectionSetting {
            id: lowColorSetting
            visible: colorCodingToggle.value
            settingKey: "lowLoadColorKey"
            label: "Low load (0–40%)"
            description: "Color for lightly loaded cores."
            options: root.colorOptions
            defaultValue: "success"
        }

        InlineColorSetting {
            visible: colorCodingToggle.value && lowColorSetting.value === "custom"
            settingKey: "lowLoadCustomColor"
            label: "Custom low-load color"
            defaultValue: Theme.primary
        }

        InlineSelectionSetting {
            id: midColorSetting
            visible: colorCodingToggle.value
            settingKey: "midLoadColorKey"
            label: "Mid load (40–80%)"
            description: "Color for moderately loaded cores."
            options: root.colorOptions
            defaultValue: "warning"
        }

        InlineColorSetting {
            visible: colorCodingToggle.value && midColorSetting.value === "custom"
            settingKey: "midLoadCustomColor"
            label: "Custom mid-load color"
            defaultValue: Theme.warning
        }

        InlineSelectionSetting {
            id: highColorSetting
            visible: colorCodingToggle.value
            settingKey: "highLoadColorKey"
            label: "High load (80–100%)"
            description: "Color for heavily loaded cores."
            options: root.colorOptions
            defaultValue: "error"
        }

        InlineColorSetting {
            visible: colorCodingToggle.value && highColorSetting.value === "custom"
            settingKey: "highLoadCustomColor"
            label: "Custom high-load color"
            defaultValue: Theme.error
        }
    }
}
