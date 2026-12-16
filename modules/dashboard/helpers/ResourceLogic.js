.pragma library

// Decisions behind the left-edge resources drawer: severity colours, sorting,
// formatting, the Claude/Codex rows, and when the pointer should open it.

const WARM = { ram: 0.70, cpu: 0.70, swap: Infinity };
const HOT = { ram: 0.85, cpu: 0.90, swap: 0.5 };

function severity(kind, value) {
    if (!Number.isFinite(value) || !(kind in HOT)) return "ok";
    if (value >= HOT[kind]) return "hot";
    return value >= WARM[kind] ? "warm" : "ok";
}

function fraction(used, total) {
    return total > 0 ? used / total : 0;
}

function sortGroups(groups, key) {
    const field = key === "cpu" ? "cpu_percent" : "ram_kb";
    return Array.from(groups || []).sort((a, b) => b[field] - a[field] || String(a.name).localeCompare(String(b.name)));
}

function formatKb(kb) {
    if (kb < 1024) return Math.round(kb) + " kB";
    if (kb < 1048576) return Math.round(kb / 1024) + " MB";
    return (kb / 1048576).toFixed(1) + " GB";
}

function formatAge(seconds) {
    if (seconds < 60) return Math.floor(seconds) + "s";
    if (seconds < 3600) return Math.floor(seconds / 60) + "m";
    if (seconds < 86400) return Math.floor(seconds / 3600) + "h";
    return Math.floor(seconds / 86400) + "d";
}

function baseName(path) {
    return String(path || "").split("/").filter(Boolean).pop() || "";
}

// Rows for the Agents section. A Claude process is joined to its hook session
// by pid, else by cwd only when no other process shares that cwd, so two
// processes in one folder never borrow each other's state.
function agentRows(claude, sessions, groups, now) {
    const at = now === undefined ? Date.now() : now;
    const procs = Array.from(claude || []);
    const all = Array.from(sessions || []);
    const claudeSessions = all.filter(s => s.agent === "claude");
    const rows = procs.map(p => {
        let session = p.pid > 0 ? claudeSessions.find(s => s.pid === p.pid) : undefined;
        if (!session && procs.filter(q => q.cwd === p.cwd).length === 1) {
            const free = claudeSessions.filter(s => s.cwd === p.cwd && !procs.some(q => q.pid === s.pid));
            if (free.length === 1) session = free[0];
        }
        return {
            kind: "claude", label: p.project || baseName(p.cwd) || "claude",
            state: session ? session.state : "idle", age_s: p.age_s, ram_kb: p.ram_kb,
            orphan: !!p.orphan, aggregate: false, pid: p.pid, start: p.start || 0,
        };
    });
    for (const s of all.filter(x => x.agent === "codex")) {
        rows.push({
            kind: "codex", label: s.project || baseName(s.cwd) || "codex", state: s.state,
            age_s: Math.max(0, Math.round((at - Number(s.updated) * 1000) / 1000)),
            ram_kb: 0, orphan: false, aggregate: false, pid: 0, start: 0,
        });
    }
    const codex = Array.from(groups || []).find(g => g.name === "Codex");
    if (codex) {
        rows.push({ kind: "codex", label: "Codex", state: "", age_s: 0, ram_kb: codex.ram_kb, orphan: false, aggregate: true, pid: 0, start: 0 });
    }
    return rows;
}

// True only for a plain pointer in the bottom-left corner strip (the mirror of the utilities corner):
// never with a button held (dragging past the corner) or in fullscreen.
function cornerActive(p) {
    if (p.pressed || p.fullscreen) return false;
    return p.x <= p.zoneWidth && p.y >= p.height - p.zoneHeight;
}

function inPanel(x, y, left, width, top, height, slack) {
    return x >= left - slack && x <= left + width + slack && y >= top - slack && y <= top + height + slack;
}

// ---- v2: history, alerts, attention, confirmation -------------------------

function kbField(text, key) {
    const m = new RegExp("^" + key + ":\\s+(\\d+)", "m").exec(String(text || ""));
    return m ? parseInt(m[1], 10) : 0;
}

function parseMeminfo(text) {
    return {
        total_kb: kbField(text, "MemTotal"), available_kb: kbField(text, "MemAvailable"),
        swap_total_kb: kbField(text, "SwapTotal"), swap_free_kb: kbField(text, "SwapFree"),
    };
}

// First "cpu" line of /proc/stat. idle counts idle + iowait.
function parseCpuStat(text) {
    const line = String(text || "").split("\n").find(l => /^cpu\s/.test(l));
    if (!line) return { total: 0, idle: 0 };
    const p = line.trim().split(/\s+/).slice(1, 9).map(Number);
    if (p.length < 5 || p.some(n => !Number.isFinite(n))) return { total: 0, idle: 0 };
    return { total: p.reduce((a, b) => a + b, 0), idle: p[3] + p[4] };
}

function cpuPercent(prev, cur) {
    if (!prev || !cur) return 0;
    const dt = cur.total - prev.total;
    if (!(dt > 0)) return 0;
    return Math.max(0, Math.min(100, (1 - (cur.idle - prev.idle) / dt) * 100));
}

function ring(list, value, max) {
    const v = Number.isFinite(value) ? value : 0;
    return Array.from(list || []).concat([v]).slice(-max);
}

function sparkPoints(values, width, height, ceiling, floor) {
    const list = Array.from(values || []);
    const low = floor > 0 ? floor : 0;
    const span = (ceiling > low ? ceiling : 100) - low;
    return list.map((v, i) => {
        const f = Math.max(0, Math.min(1, ((Number.isFinite(v) ? v : 0) - low) / span));
        return { x: list.length === 1 ? width : i * (width / (list.length - 1)), y: height - f * height };
    });
}

const ALERT = { ram: 0.85, swap: 0.5, need: 3, cooldownMs: 30 * 60 * 1000 };

// A kind alerts after `need` consecutive hot samples, then stays quiet for the cooldown.
// At most one kind fires per call (RAM first); the other waits for the next sample.
function alertStep(state, sample, nowMs) {
    const next = {};
    const hot = { ram: sample.ramFrac >= ALERT.ram, swap: sample.swapFrac >= ALERT.swap };
    for (const kind of ["ram", "swap"]) {
        const prev = (state && state[kind]) || { streak: 0, last: null };
        next[kind] = { streak: hot[kind] ? prev.streak + 1 : 0, last: prev.last };
    }
    let fire = null;
    for (const kind of ["ram", "swap"]) {
        const s = next[kind];
        if (s.streak >= ALERT.need && (s.last === null || nowMs - s.last >= ALERT.cooldownMs)) {
            s.last = nowMs;
            fire = kind;
            break;
        }
    }
    return { state: next, fire: fire };
}

function alertText(kind, fraction, topGroup) {
    const percent = Math.round(fraction * 100) + "% in use";
    return {
        title: kind === "ram" ? "Memory is high" : "Swap is high",
        body: percent + (topGroup ? ". Biggest: " + topGroup + "." : "."),
    };
}

// The one thing the Overview banner should point at, or null when all is well.
function attention(fracs, rows) {
    const hot = fracs.ram >= 0.85;
    const warm = !hot && (fracs.ram >= 0.70 || fracs.swap >= 0.5);
    if (!hot && !warm) return null;
    const idle = Array.from(rows || []).filter(r => r.kind === "claude" && (r.state === "idle" || r.state === ""));
    const held = idle.reduce((sum, r) => sum + r.ram_kb, 0);
    const base = hot ? "Memory is high" : (fracs.ram >= 0.70 ? "Memory is getting full" : "Swap is under pressure");
    if (held >= 200 * 1024) {
        return { level: hot ? "hot" : "warm", tab: "agents", text: base + " — " + idle.length + " idle agent sessions use " + formatKb(held) };
    }
    return { level: hot ? "hot" : "warm", tab: "processes", text: base };
}

// Two-step confirmation: the first click arms a key for windowMs, the second fires.
function confirmClick(armed, key, nowMs, windowMs) {
    if (armed && armed.key === key && nowMs < armed.until) return { fire: true, armed: null };
    return { fire: false, armed: { key: key, until: nowMs + windowMs } };
}

function orphanTargets(claude) {
    return Array.from(claude || []).filter(p => p.orphan).map(p => ({ pid: p.pid, start: p.start }));
}

const PROTECTED = ["Hyprland", "hyprland", "quickshell", "qs", "systemd", "pipewire", "pipewire-pulse", "wireplumber", "dbus-daemon", "dbus-broker", "Xwayland"];

function isProtected(name) {
    return PROTECTED.indexOf(String(name)) >= 0;
}

// Bytes per second as a short human string.
function formatRate(bytesPerSec) {
    if (!(bytesPerSec > 0)) return "0 B/s";
    const unit = (value, name) => (value >= 100 ? Math.round(value) : value.toFixed(1)) + " " + name;
    if (bytesPerSec < 1024) return Math.round(bytesPerSec) + " B/s";
    if (bytesPerSec < 1048576) return unit(bytesPerSec / 1024, "KB/s");
    if (bytesPerSec < 1073741824) return unit(bytesPerSec / 1048576, "MB/s");
    return unit(bytesPerSec / 1073741824, "GB/s");
}

// A y-range that fits the data: padded, at least minSpan wide, never outside 0..hardMax.
// Lets a steady series still show its small movements.
function autoRange(values, minSpan, hardMax) {
    const list = Array.from(values || []).filter(Number.isFinite);
    if (list.length === 0) return { floor: 0, ceiling: hardMax };
    let lo = Math.min.apply(null, list);
    let hi = Math.max.apply(null, list);
    if (hi - lo < minSpan) {
        const mid = (lo + hi) / 2;
        lo = mid - minSpan / 2;
        hi = mid + minSpan / 2;
    }
    const pad = (hi - lo) * 0.15;
    let floor = Math.max(0, lo - pad);
    let ceiling = Math.min(hardMax, hi + pad);
    if (ceiling - floor < minSpan) {
        if (floor + minSpan <= hardMax) ceiling = floor + minSpan;
        else floor = Math.max(0, ceiling - minSpan);
    }
    return { floor: floor, ceiling: ceiling };
}

function pressureLabel(fraction) {
    if (!Number.isFinite(fraction) || fraction < 0.70) return "Normal";
    return fraction < 0.85 ? "Elevated" : "High";
}

// --- Timeline (the drawer's overview): small pure helpers behind the shared graph. ---

function mean(list) {
    const v = Array.from(list || []).filter(Number.isFinite);
    return v.length ? v.reduce((a, b) => a + b, 0) / v.length : 0;
}

// [0,1,1,0,1] -> [{from:1,to:3},{from:4,to:5}]: where a band (awake, recording) was on.
function segments(flags) {
    const out = [];
    let start = -1;
    const list = Array.from(flags || []);
    list.forEach((f, i) => {
        if (f && start < 0) start = i;
        if (!f && start >= 0) { out.push({ from: start, to: i }); start = -1; }
    });
    if (start >= 0) out.push({ from: start, to: list.length });
    return out;
}

// Ask who is burning the CPU at most once a minute, and only when it is busy.
function spikeDue(cpu, lastMs, nowMs) {
    return cpu >= 60 && nowMs - lastMs >= 60000;
}

// Temperature as a 0..1 intensity for the heat strip.
function heat(celsius) {
    if (!Number.isFinite(celsius) || celsius < 0) return 0;
    return Math.max(0, Math.min(1, (celsius - 45) / 45));
}

function hoverIndex(x, width, count) {
    if (count < 1 || !(width > 0)) return -1;
    return Math.max(0, Math.min(count - 1, Math.round(x / width * (count - 1))));
}

function verdict(ramFrac, swapFrac, cpu) {
    if (severity("ram", ramFrac) === "hot") return "Memory is tight";
    if (severity("swap", swapFrac) === "hot") return "Swap is high";
    if (severity("cpu", cpu / 100) === "hot") return "CPU is busy";
    return "All good";
}

function culpritNear(list, t, windowMs) {
    let best = null;
    for (const c of Array.from(list || []))
        if (Math.abs(c.t - t) <= windowMs && (!best || Math.abs(c.t - t) < Math.abs(best.t - t))) best = c;
    return best;
}
