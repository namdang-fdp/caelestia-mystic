const test=require('node:test'),assert=require('node:assert/strict'),fs=require('fs'),path=require('path'),vm=require('vm');
const l={};vm.createContext(l);
vm.runInContext(fs.readFileSync(path.join(__dirname,'SwitcherLogic.js'),'utf8').replace(/^\.pragma library\s*/,'').trim(),l);
test('a quick tap is the old focus-next action',()=>{
 let s=l.tab(l.initial(),1,4); assert.equal(s.mode,'pending');
 const r=l.release(s); assert.equal(r.effect,'quick'); assert.equal(r.state.mode,'idle');
});
test('holding Alt past the delay opens the switcher on the neighbour',()=>{
 let s=l.tab(l.initial(),1,4); s=l.hold(s,4);
 assert.equal(s.mode,'open'); assert.equal(s.index,1);
 assert.equal(l.release(s).effect,'commit');
});
test('a second Tab opens it one further along',()=>{
 let s=l.tab(l.tab(l.initial(),1,4),1,4); assert.equal(s.mode,'open'); assert.equal(s.index,2);
 s=l.tab(s,1,4); assert.equal(s.index,3); s=l.tab(s,1,4); assert.equal(s.index,0);
});
test('Shift+Tab walks backwards from the end',()=>{
 let s=l.hold(l.tab(l.initial(),-1,4),4); assert.equal(s.index,3);
 s=l.tab(s,-1,4); assert.equal(s.index,2);
});
test('with a single app there is nowhere to go',()=>{
 let s=l.hold(l.tab(l.initial(),1,1),1); assert.equal(s.index,0);
 s=l.tab(s,1,1); assert.equal(s.index,0);
});
test('release without a press does nothing; hold only acts while pending',()=>{
 assert.equal(l.release(l.initial()).effect,'none');
 assert.equal(l.hold(l.initial(),3).mode,'idle');
 const open=l.hold(l.tab(l.initial(),1,3),3); assert.equal(l.hold(open,3).index,open.index);
});
test('arrows move and wrap; selecting jumps; a new move resets the window',()=>{
 let s=l.hold(l.tab(l.initial(),1,3),3);
 s=l.nextWindow(s,3,1); assert.equal(s.windowIndex,1);
 s=l.move(s,1,3); assert.equal(s.index,2); assert.equal(s.windowIndex,0);
 s=l.move(s,1,3); assert.equal(s.index,0);
 s=l.select(s,2); assert.equal(s.index,2);
 assert.equal(l.move(l.initial(),1,3).mode,'idle');
});
test('apps are grouped by key in most-recent-first order',()=>{
 const apps=l.groupApps([
  {address:'a',appKey:'zen',history:2},{address:'b',appKey:'foot',history:0},
  {address:'c',appKey:'zen',history:1},{address:'d',appKey:'code',history:3}]);
 assert.deepEqual(Array.from(apps.map(a=>a.key)),['foot','zen','code']);
 assert.deepEqual(Array.from(apps[1].windows.map(w=>w.address)),['c','a']);
});
