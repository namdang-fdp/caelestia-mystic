pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import Caelestia.Services
import qs.services

Item {
    id: root
    property bool running
    implicitWidth: 34
    implicitHeight: 24
    // Release the shared provider while paused, muted or hidden.
    // The shared Cava input is the whole sink. Use the eligible streams' peak
    // while Mechvibes is connected so its clicks cannot move the Island bars.
    ServiceRef { service: root.running && !IslandAudio.hasMechvibesStream ? Audio.cava : null }
    Row {
        anchors.centerIn: parent
        spacing: 2
        Repeater {
            model: 6
            Rectangle {
                required property int index
                readonly property real level: IslandAudio.hasMechvibesStream
                    ? IslandAudio.playbackPeak * (1 - Math.abs(index - 2.5) * 0.24)
                    : Audio.cava.values[Math.floor(index * Audio.cava.values.length / 6)] ?? 0
                readonly property real amplitude: root.running ? Math.max(0, Math.min(1, level)) : 0
                width: 4
                height: 3 + amplitude * 21
                anchors.verticalCenter: parent.verticalCenter
                radius: 2
                color: IslandTheme.palette.m3primary
                Behavior on height { NumberAnimation { duration: 75 * Tokens.anim.durations.scale; easing.type: Easing.OutQuad } }
            }
        }
    }
}
