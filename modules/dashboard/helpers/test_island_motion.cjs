const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

const motion = {};
vm.createContext(motion);
vm.runInContext(fs.readFileSync(path.join(__dirname, 'IslandMotion.js'), 'utf8').replace(/^\.pragma library\s*/, ''), motion);

test('the page follows the gesture and resists at either edge', () => {
    assert.equal(motion.position(0, 420, false, false), 0);
    assert.ok(motion.position(100, 420, false, false) > motion.position(100, 420, true, false));
    assert.ok(motion.position(-100, 420, false, true) > motion.position(-100, 420, false, false));
});

test('a short drag settles while a long drag or flick advances one page', () => {
    assert.equal(motion.destination(-40, 0, 420), 0);
    assert.equal(motion.destination(-112, 0, 420), 1);
    assert.equal(motion.destination(-52, -0.65, 420), 1);
    assert.equal(motion.destination(52, 0.65, 420), -1);
});

test('small spikes and release velocity in the opposite direction do not flip pages', () => {
    assert.equal(motion.destination(8, 8, 420), 0);
    assert.equal(motion.destination(-55, 2, 420), 0);
    assert.equal(motion.destination(110, 2, 0), 0);
});
