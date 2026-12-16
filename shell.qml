//@ pragma UseQApplication
//@ pragma Env QS_CRASHREPORT_URL=https://github.com/caelestia-dots/shell/issues/new?template=crash.yml
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma DefaultEnv QS_DROP_EXPENSIVE_FONTS=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma DefaultEnv QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import "modules"
import "modules/drawers"
import "modules/dock"
import "modules/switcher"
import "modules/background"
import "modules/areapicker"
import "modules/lock"
import "modules/monitorprofiles"
import "modules/musicshow"
import "modules/launcher" as Launcher
import QtQuick
import Quickshell
import qs.services

ShellRoot {
    id: root

    settings.watchFiles: false

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    GSFLoader {}
    // Restore the saved night light state at startup.
    Component.onCompleted: NightLight.init()

    Background {}
    Drawers {}
    Launcher.Spotlight {}
    Docks {}
    Switchers {}
    AreaPicker {}
    MonitorProfiles {}
    Lock {
        id: lock
    }

    MusicShowWindows {}
    ConfigToasts {}
    Shortcuts {}
    BatteryMonitor {}
    IdleMonitors {
        lock: lock
    }
}
