pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property string regular: regularFont.status === FontLoader.Ready ? regularFont.name : ""
    readonly property string filled: filledFont.status === FontLoader.Ready ? filledFont.name : ""

    // Phosphor 2.1.2 subsets. The original license is in assets/fonts/phosphor.
    readonly property var glyphs: ({
        "wifi": 0xe4ea,
        "wifi_off": 0xe4f2,
        "bluetooth": 0xe0da,
        "bluetooth_disabled": 0xe0de,
        "volume_up": 0xe44a,
        "volume_mute": 0xe44e,
        "volume_off": 0xe45a,
        "brightness_6": 0xe472,
        "monitor": 0xe32e,
        "mic": 0xe326,
        "mic_off": 0xe328,
        "do_not_disturb_on": 0xe330,
        "music_note": 0xe340,
        "play_arrow": 0xe3d0,
        "pause": 0xe39e,
        "skip_previous": 0xe5a4,
        "skip_next": 0xe5a6,
        "search": 0xe30c,
        "bolt": 0xe2de,
        "tune": 0xe434,
        "build": 0xe5d4,
        "keep": 0xe3e2,
        "keep_off": 0xe3e4,
        "chevron_left": 0xe138,
        "chevron_right": 0xe13a,
        "notifications": 0xe0ce,
        "check": 0xe182,
        "close": 0xe4f6,
        "content_paste": 0xe198,
        "function": 0xe538,
        "apps": 0xe464,
        "keyboard_return": 0xe018,
        "monitoring": 0xe154,
        "info": 0xe2ce,
    })

    FontLoader { id: regularFont; source: "../assets/fonts/phosphor/regular.ttf" }
    FontLoader { id: filledFont; source: "../assets/fonts/phosphor/fill.ttf" }
}
