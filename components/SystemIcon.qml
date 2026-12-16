import QtQuick
import Caelestia.Config
import qs.services

StyledText {
    id: root

    property string symbol
    property real fill
    property font fontStyle: Tokens.font.icon.small
    readonly property bool useFill: fill >= 0.5 && symbol !== "wifi" && symbol !== "wifi_off"
    readonly property string family: useFill ? SystemSymbols.filled : SystemSymbols.regular
    readonly property bool themed: ShellGlass.enabled && !!family && Number.isInteger(SystemSymbols.glyphs[symbol])

    text: themed ? String.fromCharCode(SystemSymbols.glyphs[symbol]) : symbol
    font: themed ? Qt.font({ family: root.family, pointSize: root.fontStyle.pointSize })
        : Tokens.font.icon.size(fontStyle.pointSize).weight(fontStyle.weight).vaxes(fontStyle.variableAxes)
            .fill(fill.toFixed(1)).grade(Colours.light ? 0 : -25).build()

    TextMetrics {
        id: glyphMetrics
        font: root.font
        text: root.themed ? root.text : ""
        renderType: root.renderType
    }

    // Center the visible glyph while keeping the font's spacing in layouts.
    transform: Translate {
        readonly property rect bounds: glyphMetrics.tightBoundingRect
        x: root.themed ? (root.contentWidth - bounds.width) / 2 - bounds.x : 0
        y: root.themed ? (root.height - bounds.height) / 2 - root.baselineOffset - bounds.y : 0
    }
}
