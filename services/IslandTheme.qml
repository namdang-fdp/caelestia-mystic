pragma Singleton

import QtQuick
import Quickshell
import qs.services

Singleton {
    readonly property string fontFamily: geist.status === FontLoader.Ready ? geist.name : "sans-serif"

    FontLoader {
        id: geist
        source: "../assets/fonts/geist/Geist-Variable.ttf"
    }

    readonly property QtObject utilities: QtObject {
        readonly property color card: ShellGlass.enabled ? Colours.light ? "#80e3f2f0" : "#70213241" : "#222225"
        readonly property color edge: ShellGlass.enabled ? Colours.light ? "#387196a0" : "#437fa9b7" : "transparent"
        readonly property color chip: ShellGlass.enabled ? Colours.light ? "#705e8291" : "#675b8399" : "#323236"
        readonly property color accent: ShellGlass.enabled ? "#a2d8cf" : "#0a84ff"
        readonly property color onAccent: ShellGlass.enabled ? "#142d31" : "white"
        readonly property color secondary: ShellGlass.enabled && Colours.light ? "#28424a" : "#d9e8ec"
    }

    // iOS-style materials after Nusa: a pure black surface, translucent white
    // fills and type, and one blue accent. Colour is reserved for content.
    readonly property QtObject palette: QtObject {
        readonly property color m3surfaceContainer: "#000000"
        readonly property color m3surfaceContainerLow: ShellGlass.enabled ? "#19ffffff" : "#222225"
        readonly property color m3surfaceContainerHigh: ShellGlass.enabled ? "#28ffffff" : "#313135"
        readonly property color m3surfaceContainerHighest: ShellGlass.enabled ? "#38ffffff" : "#434347"
        readonly property color m3onSurface: "#ffffff"
        readonly property color m3onSurfaceVariant: ShellGlass.enabled ? "#e6ffffff" : "#b8ebebf5"
        readonly property color m3outline: "#70ebebf5"
        readonly property color m3outlineVariant: ShellGlass.enabled ? "#37ffffff" : "#3a3a3c"
        readonly property color m3primary: "#ffffff"
        readonly property color m3onPrimary: "#000000"
        readonly property color m3secondary: "#d9ffffff"
        readonly property color m3tertiary: "#0a84ff"
        readonly property color m3error: "#ff453a"
        // Island-specific roles shared by cards, switches and sliders.
        readonly property color accent: "#0a84ff"
        readonly property color card: m3surfaceContainerLow
        readonly property color cardHover: ShellGlass.enabled ? m3surfaceContainerHigh : "#323236"
        readonly property color cardBorder: ShellGlass.enabled ? ShellGlass.rim : "#14ffffff"
        readonly property color chip: cardHover
        readonly property color chipActive: "#0a84ff"
        readonly property color chipActiveText: "#ffffff"
        readonly property color track: m3surfaceContainerHighest
        readonly property color trackFill: "#ffffff"
        readonly property color trackDisabled: "#48484a"
        readonly property color trackFillText: "#000000"
        readonly property color divider: "#454549"
        readonly property color handle: "#48484a"
        readonly property color focus: "#0a84ff"
        readonly property color success: "#30d158"
        readonly property color successSoft: "#30d158"
        readonly property color warning: "#ff9f0a"
        readonly property color switchOff: "#39393d"
        readonly property color awake: "#64d2ff"
        // Apple system colours, used to give each feature its own tint.
        readonly property color blue: "#0a84ff"
        readonly property color green: "#30d158"
        readonly property color orange: "#ff9f0a"
        readonly property color yellow: "#ffd60a"
        readonly property color red: "#ff453a"
        readonly property color pink: "#ff375f"
        readonly property color purple: "#bf5af2"
        readonly property color indigo: "#5e5ce6"
        readonly property color teal: "#64d2ff"
        // The idle companion's eyes and their soft blue glow.
        readonly property color eyes: "#ffffff"
        readonly property color eyesGlow: "#78beff"
    }
}
