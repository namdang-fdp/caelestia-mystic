pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services

Variants {
    model: Screens.screens

    SwitcherWindow {
        required property ShellScreen modelData

        screen: modelData
    }
}
