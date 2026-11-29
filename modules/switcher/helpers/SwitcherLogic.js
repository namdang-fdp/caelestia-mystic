.pragma library

// Alt+Tab state machine. A quick tap (Alt released before a second Tab or the hold delay) is the old
// "focus the next window" action; holding Alt or tapping Tab again opens the app switcher.

function initial() {
    return { mode: "idle", dir: 1, index: 0, windowIndex: 0 };
}

function step(index, count, dir) {
    if (count <= 0) return 0;
    return ((index + dir) % count + count) % count;
}

// Index 0 is the app already in front, so the first move lands on its neighbour.
function firstIndex(count, dir) {
    return count <= 1 ? 0 : dir > 0 ? 1 : count - 1;
}

function tab(state, dir, count) {
    if (state.mode === "idle") return { mode: "pending", dir, index: 0, windowIndex: 0 };
    if (state.mode === "pending") return { mode: "open", dir, index: step(firstIndex(count, state.dir), count, dir), windowIndex: 0 };
    return { mode: "open", dir, index: step(state.index, count, dir), windowIndex: 0 };
}

// Alt is still down after the hold delay: show the switcher on the first neighbour.
function hold(state, count) {
    if (state.mode !== "pending") return state;
    return { mode: "open", dir: state.dir, index: firstIndex(count, state.dir), windowIndex: 0 };
}

// What happens when Alt goes up.
function release(state) {
    if (state.mode === "pending") return { state: initial(), effect: "quick", dir: state.dir };
    if (state.mode === "open") return { state: initial(), effect: "commit", dir: state.dir };
    return { state: initial(), effect: "none", dir: state.dir };
}

function move(state, delta, count) {
    if (state.mode !== "open") return state;
    return { mode: "open", dir: state.dir, index: step(state.index, count, delta), windowIndex: 0 };
}

function select(state, index) {
    if (state.mode !== "open") return state;
    return { mode: "open", dir: state.dir, index, windowIndex: 0 };
}

// Alt+` inside the switcher: next window of the selected app.
function nextWindow(state, windowCount, dir) {
    if (state.mode !== "open") return state;
    return { mode: "open", dir: state.dir, index: state.index, windowIndex: step(state.windowIndex, windowCount, dir) };
}

// Windows grouped by app, most recently used app first and each app's windows most recent first.
// `windows`: { address, appKey, title, workspace, history } where a lower history is more recent.
function groupApps(windows) {
    const sorted = windows.slice().sort((a, b) => a.history - b.history);
    const apps = [];
    for (const window of sorted) {
        let app = apps.find(a => a.key === window.appKey);
        if (!app) {
            app = { key: window.appKey, windows: [] };
            apps.push(app);
        }
        app.windows.push(window);
    }
    return apps;
}
