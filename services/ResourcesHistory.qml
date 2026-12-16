pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "../modules/dashboard/helpers/ResourceLogic.js" as Logic

// Rolling RAM / swap / CPU percentages for the drawer's sparklines. Always on, but it only
// re-reads two tiny /proc files every few seconds: no process is spawned.
Singleton {
    id: root

    readonly property int interval: 5000
    readonly property int maxPoints: 120

    // Percentages 0..100, oldest first.
    property var ram: []
    property var swap: []
    property var cpu: []
    // Latest values as fractions 0..1.
    property real ramFrac
    property real swapFrac
    property real usedKb
    property real totalKb
    property real swapUsedKb
    property real swapTotalKb
    property bool ready

    property var cpuPrev: null

    // Timeline extras, on the same 5 s clock so every series lines up by index.
    property var times: []
    property var temp: []
    property var awake: []
    property var rec: []
    // One point a minute for the last hour: averages of the 5 s samples.
    readonly property int hourPoints: 60
    property var hour: ({ times: [], ram: [], swap: [], cpu: [], temp: [], awake: [], rec: [] })
    property var bucket: []
    // { t, name, cpu }: which app was busiest when CPU spiked (at most one a minute).
    property var culprits: []
    property real lastSpikeMs: 0
    property bool spikePending

    signal sampled

    function sample(): void {
        memFile.reload();
        statFile.reload();
        const memText = memFile.text();
        const statText = statFile.text();
        if (!memText || !statText)
            return;
        const mem = Logic.parseMeminfo(memText);
        const cpuNow = Logic.parseCpuStat(statText);
        const ramF = Logic.fraction(mem.total_kb - mem.available_kb, mem.total_kb);
        const swapF = Logic.fraction(mem.swap_total_kb - mem.swap_free_kb, mem.swap_total_kb);
        usedKb = mem.total_kb - mem.available_kb;
        totalKb = mem.total_kb;
        swapUsedKb = mem.swap_total_kb - mem.swap_free_kb;
        swapTotalKb = mem.swap_total_kb;
        ramFrac = ramF;
        swapFrac = swapF;
        ram = Logic.ring(ram, ramF * 100, maxPoints);
        swap = Logic.ring(swap, swapF * 100, maxPoints);
        cpu = Logic.ring(cpu, Logic.cpuPercent(cpuPrev, cpuNow), maxPoints);
        cpuPrev = cpuNow;
        const now = Date.now();
        const cpuPct = cpu[cpu.length - 1];
        times = Logic.ring(times, now, maxPoints);
        temp = Logic.ring(temp, IslandHealth.temperature, maxPoints);
        awake = Logic.ring(awake, IdleInhibitor.enabled ? 1 : 0, maxPoints);
        rec = Logic.ring(rec, Recorder.running ? 1 : 0, maxPoints);
        addToHour({ t: now, ram: ramF * 100, swap: swapF * 100, cpu: cpuPct, temp: IslandHealth.temperature, awake: IdleInhibitor.enabled ? 1 : 0, rec: Recorder.running ? 1 : 0 });
        if (Logic.spikeDue(cpuPct, lastSpikeMs, now)) {
            lastSpikeMs = now;
            spikePending = true;
            Resources.refresh();
        }
        ready = true;
        sampled();
    }

    // Twelve 5 s samples make one minute point.
    function addToHour(p: var): void {
        const b = bucket.concat([p]);
        if (b.length < 12) {
            bucket = b;
            return;
        }
        bucket = [];
        const avg = k => Logic.mean(b.map(x => x[k]));
        const h = hour;
        hour = {
            times: Logic.ring(h.times, p.t, hourPoints),
            ram: Logic.ring(h.ram, avg("ram"), hourPoints),
            swap: Logic.ring(h.swap, avg("swap"), hourPoints),
            cpu: Logic.ring(h.cpu, Math.max.apply(null, b.map(x => x.cpu)), hourPoints),
            temp: Logic.ring(h.temp, avg("temp"), hourPoints),
            awake: Logic.ring(h.awake, b.some(x => x.awake) ? 1 : 0, hourPoints),
            rec: Logic.ring(h.rec, b.some(x => x.rec) ? 1 : 0, hourPoints)
        };
    }

    Connections {
        target: Resources
        function onGroupsChanged(): void {
            if (!root.spikePending)
                return;
            root.spikePending = false;
            const top = Logic.sortGroups(Resources.groups, "cpu")[0];
            if (top)
                root.culprits = root.culprits.concat([{ t: root.lastSpikeMs, name: top.name, cpu: Math.round(top.cpu_percent) }]).slice(-60);
        }
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
    }
    FileView {
        id: statFile
        path: "/proc/stat"
    }

    Timer {
        interval: root.interval
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }
}
