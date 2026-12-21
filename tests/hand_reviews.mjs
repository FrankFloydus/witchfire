// Run from the project root with node --test tests/hand_reviews.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import vm from 'node:vm';

const script = readFileSync(new URL('../tools/hand_axes/reviews.js', import.meta.url), 'utf8');
const env = vm.createContext({});
const create = vm.runInContext("'use strict';\n" + script + '\ncreateReviews', env);
const copy = value => JSON.parse(JSON.stringify(value));
const frames = ['Clasp','Push'].map((pose,i) => ({
  title:'Charge · ' + pose, time:i/4, duration:.25, marker:i ? 'Release' : '',
  hands:['left','right'].map(side => ({side, pose, matrix:[1,0,0,1], bones:{}}))
}));
const clips = [
  {id:'charge', title:'Charge', side:'both', frames},
  {id:'cast-left', title:'Cast', side:'left', frames:[{...frames[0], hands:[frames[0].hands[0]]}]}
];
const blank = {verdict:'pending', note:'', updatedAt:null};
const noAxes = {index:null, middle:null, thumb:null};
const blankDrawing = {...blank, axes:noAxes};
const blankGear = {...blank, fit:null};
const fit = {dx:12.25,dy:-3,angle:37,roll:-85.5,tilt:11,scale:1.125};
const sizes = {'Clasp-left':[96,64], 'Clasp-right':[64,96]};
const axesKey = 'the-hollow-choir/axes-v1/data';
function store() {
  const values = new Map([[axesKey,'existing axes']]);
  return {
    values,
    getItem:k => values.get(k) ?? null,
    setItem:(k,v) => values.set(k,v)
  };
}

test('round trip keeps whole reviews, frame zero, note-only entries and unreviewed animations', () => {
  const db = store(), model = create(clips, 'a', db);
  assert.equal(model.saved(), true);
  assert.deepEqual(copy(model.get('charge')), blank);
  model.set('charge', null, {verdict:'accept'});
  model.set('charge', null, {note:'Keep timing'});
  model.set('charge', 1, {verdict:'fix'});
  model.set('charge', 0, {note:'Solo qui\nLeft & right 🜁'});
  const data = copy(model.exportData());
  assert.equal(data.clips[0].verdict, 'accept');
  assert.equal(data.clips[0].note, 'Keep timing');
  assert.equal(data.clips[1].verdict, 'pending');
  assert.deepEqual(data.clips[1].frames, []);
  const [first, second] = data.clips[0].frames;
  assert.equal(first.index, 0);
  assert.equal(first.number, 1);
  assert.equal(first.verdict, 'pending');
  assert.equal(first.note, 'Solo qui\nLeft & right 🜁');
  assert.deepEqual(first.hands, [{side:'left',pose:'Clasp'}, {side:'right',pose:'Clasp'}]);
  assert.equal(second.time, .25);
  assert.equal(second.marker, 'Release');
  assert.equal(second.number, 2);
  assert.equal(second.verdict, 'fix');
  assert.equal(new Date(second.updatedAt).toISOString(), second.updatedAt);
  assert.deepEqual(copy(create(clips, 'a', db).exportData()), data);
  const target = create(clips, 'a', store());
  target.importData(data);
  assert.deepEqual(copy(target.exportData()), data);
  assert.equal(db.values.get(axesKey), 'existing axes');
  assert.equal(db.values.size, 2);
  // Exposed objects are snapshots, never writable handles to live decisions.
  data.clips[0].frames[0].hands[0].pose = 'Injected';
  target.get('charge', 0).note = 'Injected';
  target.exportData().clips[0].frames[0].hands[0].pose = 'Injected';
  assert.deepEqual(copy(target.exportData()), copy(model.exportData()));
  model.set('charge', 0, {note:''});
  model.set('charge', 1, {verdict:'pending'});
  assert.deepEqual(copy(create(clips, 'a', db).exportData()).clips[0].frames, []);
});

test('sparse imports retain local decisions except for matching annotated targets', () => {
  const db = store(), target = create(clips, 'a', db);
  target.set('charge', null, {note:'Keep'});
  target.set('charge', 0, {verdict:'accept'});
  target.set('charge', 1, {note:'Old'});
  target.set('cast-left', null, {verdict:'fix'});
  const source = create(clips, 'a', store());
  source.set('charge', 1, {note:'New'});
  const data = copy(source.exportData());
  data.clips.pop();
  target.importData(data);
  const restored = create(clips, 'a', db);
  assert.equal(restored.get('charge').note, 'Keep');
  assert.equal(restored.get('charge', 0).verdict, 'accept');
  assert.equal(restored.get('charge', 1).note, 'New');
  assert.equal(restored.get('cast-left').verdict, 'fix');
});

test('wrong version, invalid shape, identity changes and duplicates fail atomically', () => {
  const db = store(), target = create(clips, 'a', db);
  target.set('charge', null, {note:'Safe'});
  const source = create(clips, 'a', store());
  source.set('charge', null, {note:'Must not leak'});
  source.set('charge', 0, {verdict:'accept'});
  source.set('charge', 1, {note:'Check'});
  const before = copy(target.exportData()), persisted = [...db.values];
  for (const bad of [false,null,{},[],{clips:[]},'data']) assert.throws(() => target.importData(bad));
  for (const mutate of [
    d => d.schema = 'the-hollow-choir/axes-v1', d => d.version = 'b',
    d => d.clips.push(d.clips[0]), d => d.clips[1].id = '__proto__',
    d => d.clips[1].title = 'Jump', d => d.clips[1].side = 'right',
    d => d.clips[1].frameCount++, d => d.clips[1].frames = null,
    d => d.clips[1].verdict = 'unknown', d => d.clips[1].note = {},
    (d, f) => d.clips[0].frames.push(f), (d, f) => f.index = null,
    (d, f) => f.index = '1', (d, f) => f.index = 3, (d, f) => f.number++,
    (d, f) => f.title = 'Wrong', (d, f) => f.marker = '', (d, f) => f.time++,
    (d, f) => f.duration++, (d, f) => f.note = [], (d, f) => f.verdict = 'no',
    (d, f) => f.updatedAt = 'today', (d, f) => f.hands.reverse(), (d, f) => f.hands.pop(),
    (d, f) => f.hands[0].pose = 'Other'
  ]) {
    const data = copy(source.exportData());
    mutate(data, data.clips[0].frames[1]);
    assert.throws(() => target.importData(data), String(mutate));
    assert.deepEqual(copy(target.exportData()), before);
    assert.deepEqual([...db.values], persisted);
  }
  for (const i of [-1, 2, NaN, 0.5, '0', false]) {
    assert.throws(() => target.set('charge', i, {note:'No'}));
  }
  for (const patch of [null,{verdict:'maybe'},{side:'right'},{note:3}])
    assert.throws(() => target.set('charge', null, patch));
  assert.deepEqual(copy(target.exportData()), before);
});

test('IDs cannot collide with object keys, frame suffixes or other versions', () => {
  const db = store();
  const ids = ['constructor','__proto__','charge','charge:0','toString'];
  const list = ids.map(id => ({...clips[0], id}));
  assert.throws(() => create([...list,list[0]], 1, db));
  const model = create(list, 1, db);
  for (const id of ids) model.set(id, null, {note:id});
  model.set('charge', 0, {note:'frame'});
  assert.deepEqual(copy(create(list, '1', db).get('charge')), blank);
  const restored = create(list, 1, db);
  assert.equal(restored.get('charge', 0).note, 'frame');
  for (const id of ids) assert.equal(restored.get(id).note,id);
});

test('one drawing review spans both animations while hand sides and frame notes stay independent', () => {
  const db = store(), model = create(clips, 'a', db);
  const keyOf = ({side,pose}) => pose + '-' + side;
  const first = keyOf(clips[0].frames[0].hands[0]);
  const other = keyOf(clips[1].frames[0].hands[0]);
  model.setDrawing(first, {note:'Adjust thumb'});
  assert.equal(model.getDrawing(other).note, 'Adjust thumb');
  model.setDrawing(other, {verdict:'fix'});
  assert.equal(model.getDrawing(first).verdict, 'fix');
  assert.deepEqual(copy(model.getDrawing('Clasp-right')), blankDrawing);
  const snapshot = copy(model.exportData());
  assert.equal(snapshot.drawings.length, 4);
  assert.equal(snapshot.drawings.filter(d => d.note === 'Adjust thumb').length, 1);
  assert(snapshot.clips.every(c => !c.frames.length && c.verdict === 'pending'));
  model.set('cast-left', 0, {note:'Timing'});
  const loaded = create(clips, 'a', db);
  assert.equal(loaded.getDrawing(first).note, 'Adjust thumb');
  assert.equal(loaded.get('cast-left', 0).note, 'Timing');
  assert.throws(() => loaded.setDrawing('Clasp-both', {note:'Bad hand'}));
  assert.throws(() => loaded.getDrawing('__proto__'));
  assert.throws(() => loaded.setDrawing(first, {verdict:'bad'}));
  loaded.setDrawing(first, {note:'',verdict:'pending'});
  assert.deepEqual(copy(loaded.getDrawing(other)), blankDrawing);
  assert.equal(loaded.get('cast-left', 0).note, 'Timing');
});

test('legacy v1 storage and imported clips keep existing animation and drawing work', () => {
  const db = store(), source = create(clips, 'a', db);
  source.set('charge', 0, {note:'Keep timing'});
  const legacy = copy(source.exportData());
  delete legacy.drawings;
  const key = [...db.values.keys()].find(k => k !== axesKey);
  db.values.set(key, JSON.stringify(legacy));
  const restored = create(clips, 'a', db);
  assert(restored.saved());
  assert.equal(restored.get('charge', 0).note, 'Keep timing');
  assert.deepEqual(copy(restored.getDrawing('Clasp-left')), blankDrawing);
  restored.setDrawing('Push-right', {note:'Keep painting'});
  restored.importData(legacy);
  const shared = create(clips, 'a', store());
  shared.setDrawing('Clasp-left', {verdict:'accept'});
  restored.importData(copy(shared.exportData()));
  const result = create(clips, 'a', db);
  assert.equal(result.getDrawing('Push-right').note, 'Keep painting');
  assert.equal(result.getDrawing('Clasp-left').verdict, 'accept');
  assert.equal(result.get('charge', 0).note, 'Keep timing');
  assert.equal(db.values.get(axesKey), 'existing axes');
});

test('invalid or duplicate drawings reject all staged clip, frame and drawing changes', () => {
  const db = store(), target = create(clips, 'a', db);
  target.setDrawing('Clasp-left', {note:'Safe'});
  const source = create(clips, 'a', store());
  source.set('charge', null, {note:'Clip'});
  source.set('charge', 0, {note:'Frame'});
  source.setDrawing('Clasp-left', {note:'Drawing'});
  const before = copy(target.exportData()), persisted = [...db.values];
  for (const change of [
    d => d.drawings = null, d => d.drawings = {}, d => d.drawings.push(null),
    d => d.drawings.push(d.drawings[0]), d => d.drawings[1].id = 'bad-right',
    d => d.drawings[1].side = 'left', d => d.drawings[1].pose = 'Push',
    d => d.drawings[1].verdict = 'unknown', d => d.drawings[1].note = []
  ]) {
    const data = copy(source.exportData());
    change(data);
    assert.throws(() => target.importData(data));
    assert.deepEqual(copy(target.exportData()), before);
    assert.deepEqual([...db.values], persisted);
  }
});

test('axes alone persist once per drawing, with detached endpoints and explicit clearing', () => {
  const db = store(), target = create(clips, 'a', db, sizes);
  const id = 'Clasp-left';
  const axes = {index:{from:[0,0],to:[96,64]},middle:null,thumb:'occluded'};
  const expected = copy(axes);
  target.setDrawing(id, {axes});
  axes.index.from[0] = 10;
  target.getDrawing(id).axes.index.to[1] = -1;
  target.exportData().drawings[0].axes.index.from[1] = 10;
  assert.deepEqual(copy(target.getDrawing(id).axes), expected);
  assert.deepEqual(copy(target.getDrawing('Clasp-right')), blankDrawing);
  const snapshot = copy(target.exportData());
  assert.deepEqual(snapshot.drawings[0].axes, expected);
  assert(snapshot.drawings[0].updatedAt);
  assert(snapshot.clips.every(c => !c.frames.length));
  const restored = create(clips, 'a', db, sizes);
  assert.deepEqual(copy(restored.exportData()), snapshot);
  restored.setDrawing(id, {note:'Keep lines'});
  assert.deepEqual(copy(restored.getDrawing(id).axes), expected);
  restored.setDrawing(id, {axes:noAxes});
  assert.equal(restored.getDrawing(id).note, 'Keep lines');
  restored.setDrawing(id, {note:''});
  assert.deepEqual(copy(create(clips, 'a', db, sizes).getDrawing(id)), blankDrawing);
  restored.setDrawing(id, {axes:{...noAxes,thumb:'occluded'}});
  assert.equal(create(clips, 'a', db, sizes).getDrawing(id).axes.thumb, 'occluded');
});

test('v1 reviews lacking axes and partial tracings merge without deleting existing work', () => {
  const id = 'Clasp-left', db = store(), target = create(clips, 'a', db, sizes);
  const source = create(clips, 'a', store(), sizes);
  const line = {from:[13.5,50],to:[25.75,3]};
  target.setDrawing(id, {note:'Keep',verdict:'fix',axes:{...noAxes,index:line}});
  const before = copy(target.exportData());
  target.importData(copy(source.exportData()));
  assert.deepEqual(copy(target.exportData()), before);
  source.setDrawing(id, {axes:{...noAxes,thumb:line}});
  const partial = copy(source.exportData());
  target.importData(partial);
  partial.drawings[0].axes.thumb.to[0] = 0;
  const expected = {index:line, middle:null, thumb:line};
  const got = target.getDrawing(id);
  assert.deepEqual(copy(got.axes), expected);
  assert.equal(got.note,'Keep');
  assert.equal(got.verdict,'fix');
  source.setDrawing(id, {note:'Older review', axes:noAxes});
  const legacy = copy(source.exportData());
  for (const row of legacy.drawings) delete row.axes;
  target.importData(legacy);
  const restored = create(clips, 'a', db, sizes).getDrawing(id);
  assert.deepEqual(copy(restored.axes), expected);
  assert.equal(restored.note,'Older review');
  assert.equal(restored.verdict,'fix');
});

test('invalid lines or native bounds reject the edit and the entire import', () => {
  const db = store(), target = create(clips, 'a', db, sizes);
  target.setDrawing('Clasp-left', {note:'Safe'});
  const source = create(clips, 'a', store());
  source.set('charge', null, {note:'Clip'});
  source.setDrawing('Clasp-left', {axes:{...noAxes,middle:'occluded'}});
  source.setDrawing('Clasp-right', {note:'Incoming'});
  const before = copy(target.exportData()), persisted = [...db.values];
  const axis = (from,to=[0,0]) => ({...noAxes,index:{from,to}});
  for (const axes of [
    null, {}, [], {...noAxes,extra:null}, {index:null,middle:null,pinky:null},
    {...noAxes,index:'hidden'}, {...noAxes,index:1}, axis([0,0]), axis([0,0,1]),
    axis([5]), axis(['5',1]), axis([NaN,2]), axis([2,Infinity]), axis([0,-1]),
    axis([0,2],[-1,0]), axis([64.01,2]), axis([2,5],[2,96.01])
  ]) {
    assert.throws(() => target.setDrawing('Clasp-right', {axes}));
    const data = copy(source.exportData());
    data.drawings[1].axes = axes;
    assert.throws(() => target.importData(data));
    assert.deepEqual(copy(target.exportData()), before);
    assert.deepEqual([...db.values], persisted);
  }
  assert.throws(() => target.set('charge', 0, {axes:noAxes}));
});

test('sleeves stay independent of the cuff across reload, prior settings and review import', () => {
  const id='Clasp-left',db=store(), old={id:'prior'}, current={id:'current',priorSettings:old.id};
  const earlier=create(clips,'a',db,{},old);
  earlier.setGear(id,'cuff',{fit,verdict:'fix',note:'Leave sleeve fixed'});
  const draft=create(clips,'a',db,{},current);
  assert.deepEqual(copy(draft.getGear(id,'cuff').fit),fit);
  draft.setGear(id,'ragged',{fit:{...fit,dx:1},note:'Violet'});
  draft.setGear(id,'vespers',{fit:{...fit,dx:2},verdict:'accept'});
  const snapshot=copy(create(clips,'a',db,{},current).exportData());
  const merged=create(clips,'a',store(),{},current);
  merged.importData(snapshot);
  assert.equal(merged.getGear(id,'ragged').fit.dx,1);
  assert.equal(merged.getGear(id,'vespers').fit.dx,2);
  assert.deepEqual(copy(merged.getGear(id,'cuff')),copy(earlier.getGear(id,'cuff')));
  assert.deepEqual(copy(merged.getGear('Clasp-right','ragged')),blankGear);
});

test('adding the loot catalog keeps earlier sleeve fits, jewelry and review notes', () => {
  const db=store(),id='Clasp-left',prior={id:'four-wide'},revision={id:'loot',fourWide:prior.id};
  const old=create(clips,'a',db,{},prior);
  old.setGear(id,'moth',{fit,verdict:'accept',note:'Keep original fit'});
  old.setGear(id,'middle',{fit,verdict:'fix',note:'Check roll'});
  const draft=create(clips,'a',db,{},revision);
  const imported=create(clips,'a',store(),{},revision);
  imported.importData(copy(old.exportData()));
  for(const slot of ['moth','middle']){
    assert.deepEqual(copy(draft.getGear(id,slot)),copy(old.getGear(id,slot)));
    assert.deepEqual(copy(imported.getGear(id,slot)),copy(old.getGear(id,slot)));
  }
  for(const slot of ['pelt','ossuary','orrery']){
    assert.deepEqual(copy(draft.getGear(id,slot)),blankGear);
    draft.setGear(id,slot,{fit,note:slot});
    assert.equal(create(clips,'a',db,{},revision).getGear(id,slot).note,slot);
  }
});

// Test the browser's dynamic catalog without canvas, generated sprites or user storage.
const outfits={
  rings:[{id:'iron'},{id:'iron2',baseId:'iron'}],
  cuffs:[{id:'cuff'},{id:'manacle'}],
  robes:['ragged','vespers','raven','shroud','choir','moth','pelt','ossuary','orrery',
    ...Array.from({length:125},(_,i)=>'vest'+(i+1))].map(id=>({id}))
};
const withOutfits=vm.runInNewContext(script+'\ncreateReviews',{lootCatalog:outfits});
const outfitRevision={id:'expanded',firstLoot:'first-loot',fourWide:'four-wide'};
const wardrobing=db=>withOutfits(clips,'same',db,sizes,outfitRevision);

test('model edits stay separate from the shared slots across first-loot and four-wide upgrades',()=>{
  const db=store(), id='Clasp-left';
  const wide=create(clips,'same',db,sizes,{id:outfitRevision.fourWide});
  wide.setGear(id,'index',{fit,verdict:'fix',note:'Earlier'});
  const first=create(clips,'same',db,sizes,{id:outfitRevision.firstLoot});
  first.set('charge',0,{note:'Motion'});
  first.setDrawing(id,{verdict:'accept',axes:{...noAxes,thumb:'occluded'}});
  first.setGear(id,'index',{fit,verdict:'accept',note:'Shared'});
  first.setGear(id,'cuff',{fit,verdict:'fix'});
  first.setGear(id,'pelt',{fit,verdict:'fix',note:'Hem'});
  const old=copy(first.exportData());
  delete old.modelFits;
  const [key]=[...db.values.keys()].filter(k=>k.endsWith('/'+outfitRevision.firstLoot));
  db.setItem(key,JSON.stringify(old));
  const archived=[...db.values], now=wardrobing(db);
  assert.deepEqual(copy(now.exportData().drawings),old.drawings);
  assert.equal(now.get('charge',0).note,'Motion');
  for(const slot of ['index@iron','middle@iron','thumb@iron','cuff@manacle','vest125'])
    assert.deepEqual(copy(now.getGear(id,slot)),blankGear);
  now.setGear(id,'index@iron',{fit:{...fit,dx:1},note:'Only index',verdict:'fix'});
  now.setGear(id,'thumb@iron',{fit:{...fit,dx:2},verdict:'accept'});
  now.setGear(id,'middle@iron2',{fit:{...fit,dx:3}});
  now.setGear(id,'cuff@manacle',{note:'Lower'});
  now.setGear(id,'vest125',{fit:{...fit,dx:4},verdict:'accept'});
  now.setModelFit('iron',{...fit,dx:5});
  now.setModelFit('vest125',{...fit,dx:6});
  now.importData(old);
  const updated=wardrobing(db);
  assert.deepEqual(copy(updated.getGear(id,'index')),copy(first.getGear(id,'index')));
  assert.deepEqual(copy(updated.getGear(id,'cuff')),copy(first.getGear(id,'cuff')));
  assert.deepEqual(copy(updated.getGear('Clasp-right','thumb@iron')),blankGear);
  assert.deepEqual(copy(updated.getGear(id,'index@iron2')),blankGear);
  assert.equal(updated.getGear(id,'index@iron').fit.dx,1);
  assert.equal(updated.getGear(id,'thumb@iron').fit.dx,2);
  assert.equal(updated.getGear(id,'middle@iron2').fit.dx,3);
  assert.equal(updated.getGear(id,'cuff@manacle').note,'Lower');
  assert.equal(updated.getGear(id,'vest125').fit.dx,4);
  assert.equal(updated.getModelFit('iron').dx,5);
  assert.equal(updated.getModelFit('iron2'),null);
  assert.equal(updated.getModelFit('vest125').dx,6);
  for(const [k,v] of archived)assert.equal(db.getItem(k),v);
  const imported=wardrobing(store());
  imported.importData(copy(updated.exportData()));
  assert.deepEqual(copy(imported.exportData()),copy(updated.exportData()));
});

test('global fits round trip as sparse, detached offsets over 30 drawings and 134 robe designs',()=>{
  const timeline=[{id:'poses',title:'Poses',side:'both',frames:Array.from({length:15},(_,i)=>({
    title:'Pose '+i,time:i,duration:1,hands:['left','right'].map(side=>({side,pose:'pose'+i}))
  }))}];
  const db=store(), open=storage=>withOutfits(timeline,'test',storage,{},outfitRevision);
  const now=open(db), change=copy(fit);
  for(const {id} of outfits.robes)assert.deepEqual(copy(now.getGear('pose0-left',id)),blankGear);
  for(const {id} of now.exportData().drawings)now.setGear(id,'index@iron',{note:id});
  now.setModelFit('iron',change);
  now.setModelFit('manacle',{...fit,angle:-75});
  now.setModelFit('vest1',{...fit,scale:.8});
  change.roll=200;
  now.getModelFit('iron').dx=100;
  now.exportData().modelFits.iron.scale=2;
  const snapshot=copy(now.exportData());
  assert.deepEqual(snapshot.modelFits,{iron:fit,manacle:{...fit,angle:-75},vest1:{...fit,scale:.8}});
  assert.equal(snapshot.drawings.length,30);
  for(const row of snapshot.drawings){
    assert.deepEqual(Object.keys(row.gear),['index@iron']);
    assert.equal(row.gear['index@iron'].note,row.id);
    assert.equal(row.gear['index@iron'].fit,null);
  }
  const other=store(), imported=open(other);
  imported.setModelFit('vest125',fit);
  imported.importData(snapshot);
  snapshot.modelFits.iron.angle=80;
  assert.deepEqual(copy(imported.getModelFit('iron')),fit);
  assert.deepEqual(copy(open(other).getModelFit('vest125')),fit);
  now.setModelFit('iron',null);
  const cleared=open(db);
  assert.equal(cleared.getModelFit('iron'),null);
  assert.equal('iron' in cleared.exportData().modelFits,false);
  assert.equal(cleared.getModelFit('manacle').angle,-75);
  assert.deepEqual(copy(cleared.exportData().drawings),snapshot.drawings);
});

test('sleeve width and height are sparse, independent, and neutral imports keep old JSON unchanged',()=>{
  const db=store(), m=wardrobing(db), id='Clasp-right';
  m.setGear(id,'vest125',{note:'Keep sleeve',verdict:'accept',fit});
  m.setModelFit('vest125',fit);
  const old=copy(m.exportData()), neutral=copy(old);
  const row=neutral.drawings.find(r=>r.id===id);
  Object.assign(row.gear.vest125.fit,{scaleX:1,scaleY:1});
  neutral.modelFits.vest125.scaleX=1;
  const imported=wardrobing(store());
  imported.importData(neutral);
  assert.deepEqual(copy(imported.exportData()),old);
  m.setGear(id,'vest125',{fit:{...fit,scaleX:.5,scaleY:1}});
  m.setGear('Clasp-left','ragged',{fit:{...fit,scaleY:2}});
  m.setModelFit('vest125',{...fit,scaleX:2,scaleY:.5});
  m.setModelFit('ragged',{...fit,scaleX:1,scaleY:1.75});
  const saved=copy(m.exportData()), resumed=wardrobing(db);
  assert.deepEqual(copy(resumed.getGear(id,'vest125').fit),{...fit,scaleX:.5});
  assert.equal(resumed.getGear(id,'vest125').note,'Keep sleeve');
  assert.deepEqual(copy(resumed.getGear('Clasp-left','ragged').fit),{...fit,scaleY:2});
  assert.deepEqual(copy(resumed.getModelFit('vest125')),{...fit,scaleX:2,scaleY:.5});
  assert.deepEqual(copy(resumed.getModelFit('ragged')),{...fit,scaleY:1.75});
  imported.importData(saved);
  assert.deepEqual(copy(imported.exportData()),saved);
});

test('invalid sleeve dimensions and any dimensions on jewelry reject atomically',()=>{
  const db=store(), m=wardrobing(db), id='Clasp-left';
  m.setGear(id,'raven',{fit});
  const saved=copy(m.exportData()), original=[...db.values];
  const incoming=wardrobing(store());
  incoming.setGear(id,'raven',{fit,note:'Must not leak'});
  incoming.setGear(id,'cuff@manacle',{fit});
  for(const field of ['scaleX','scaleY']){
    for(const n of [undefined,null,true,'1',.499999,2.01,Infinity,NaN]){
      const bad={...fit,[field]:n};
      assert.throws(()=>m.setGear(id,'raven',{fit:bad}));
      assert.throws(()=>m.setModelFit('vest1',bad));
      const data=copy(incoming.exportData());
      assert.throws(()=>m.importData({...data,modelFits:{ragged:bad}}));
      data.drawings[0].gear.raven.fit=bad;
      assert.throws(()=>m.importData(data));
    }
    for(const n of [1,1.3]){
      const bad={...fit,[field]:n};
      for(const slot of ['index','cuff','middle@iron','cuff@manacle'])
        assert.throws(()=>m.setGear(id,slot,{fit:bad}));
      for(const model of ['iron','manacle'])assert.throws(()=>m.setModelFit(model,bad));
      const data=copy(incoming.exportData());
      assert.throws(()=>m.importData({...data,modelFits:{iron:bad}}));
      data.drawings[0].gear['cuff@manacle'].fit=bad;
      assert.throws(()=>m.importData(data));
      assert.throws(()=>m.applyMirror([{id,slot:'index@iron',before:null,fit:bad}]));
    }
  }
  assert.deepEqual(copy(m.exportData()),saved);
  assert.deepEqual([...db.values],original);
});

test('sleeve-only axis changes mirror, reject stale previews and keep later manual edits on undo',()=>{
  const db=store(), m=wardrobing(db), id='Clasp-left',slot='raven';
  const narrow={...fit,scaleX:.72}, tall={...fit,scaleY:1.32};
  m.setGear(id,slot,{fit:narrow,note:'Keep trim'});
  const start=copy(m.exportData());
  assert.throws(()=>m.applyMirror([{id,slot,before:fit,fit:tall}]),/changed/);
  assert.equal(m.applyMirror([{id,slot,before:narrow,fit:{...narrow,scaleY:1}}]),0);
  assert.equal(m.applyMirror([{id,slot,before:narrow,fit:tall}]),1);
  const next=wardrobing(db);
  assert.deepEqual(copy(next.getGear(id,slot).fit),tall);
  assert.deepEqual(copy(next.mirrorUndo()),{count:1,skipped:0});
  assert.deepEqual(copy(next.exportData()),start);
  next.applyMirror([{id,slot,before:narrow,fit:tall}]);
  next.setGear(id,slot,{fit:{...tall,scaleX:1.02}});
  const fresh=wardrobing(db);
  assert.deepEqual(copy(fresh.mirrorUndo()),{count:0,skipped:1});
  assert.deepEqual(copy(fresh.getGear(id,slot).fit),{...tall,scaleX:1.02});
});

test('six-value ring history coexists with packed sleeve scales across reload and undo',()=>{
  const db=store(), m=wardrobing(db), id='Clasp-left', ring='index@iron';
  m.setGear(id,'raven',{fit:{...fit,scaleX:1.25}});
  const start=copy(m.exportData());
  m.setGear(id,ring,{fit});
  const key=[...db.values.keys()].find(k=>k!==axesKey);
  const legacy=copy(m.exportData());
  legacy._mirrorUndo=[{action:'propagate',fits:[[12.25,-3,37,-85.5,11,1.125]],rows:[[id,ring,null,0,0]]}];
  db.setItem(key,JSON.stringify(legacy));
  const old=wardrobing(db);
  assert.equal(old.applyPropagation([
    {id,slot:'raven',before:{...fit,scaleX:1.25},fit:{...fit,scaleY:.86}},
    {id,slot:'vest1',before:null,fit:{...fit,scaleX:.75,scaleY:2}}
  ]),2);
  const next=wardrobing(db);
  assert.equal(next.mirrorDepth(),2);
  assert.deepEqual(copy(next.mirrorUndo()),{count:2,skipped:0});
  assert.deepEqual(JSON.parse(db.getItem(key)),legacy);
  assert.deepEqual(copy(next.mirrorUndo()),{count:1,skipped:0});
  assert.deepEqual(copy(next.exportData()),start);
});

test('invalid catalog combinations and malformed model offsets reject the entire import',()=>{
  const db=store(), id='Clasp-left', current=wardrobing(db);
  current.setModelFit('iron',fit);
  current.setGear(id,'middle@iron',{note:'Keep',verdict:'accept'});
  const before=copy(current.exportData()), persisted=[...db.values];
  const incoming=wardrobing(store());
  incoming.set('charge',0,{note:'Must not leak'});
  incoming.setGear(id,'cuff@manacle',{note:'Must not leak'});
  incoming.setModelFit('iron',{...fit,scale:2});
  for(const name of ['unknown','index@iron','middle','__proto__','constructor']){
    assert.throws(()=>current.getModelFit(name));
    assert.throws(()=>current.setModelFit(name,fit));
    const bad=copy(incoming.exportData());
    bad.modelFits={...bad.modelFits,[name]:fit};
    assert.throws(()=>current.importData(bad));
  }
  for(const slot of ['cuff@iron','index@manacle','index@vest1','vest1@iron','index@','iron','vest126','index@iron@iron']){
    assert.throws(()=>current.getGear(id,slot));
    assert.throws(()=>current.setGear(id,slot,{fit}));
    const bad=copy(incoming.exportData());
    bad.drawings[0].gear[slot]=bad.drawings[0].gear['cuff@manacle'];
    assert.throws(()=>current.importData(bad));
  }
  for(const invalid of [undefined,[],false,{}, {...fit,x:3},{...fit,scale:0},{...fit,tilt:Infinity},{...fit,roll:361}]){
    assert.throws(()=>current.setModelFit('manacle',invalid));
    const bad=copy(incoming.exportData());
    bad.modelFits.manacle=invalid;
    assert.throws(()=>current.importData(bad));
  }
  for(const modelFits of [null,[],true,42,'iron'])
    assert.throws(()=>current.importData({...incoming.exportData(),modelFits}));
  assert.deepEqual(copy(current.exportData()),before);
  assert.deepEqual([...db.values],persisted);
});

// Run the actual placement actions without a canvas or real browser storage.
function placementTools(model){
  const source=['gear','mirror','gear-editor'].map(name=>
    readFileSync(new URL('../tools/hand_axes/'+name+'.js',import.meta.url),'utf8')).join('\n');
  const designs=items=>items.map(({id})=>({id,baseId:id,rarity:'base',name:id}));
  const styles={index:'iron',middle:'iron',thumb:'iron',cuff:'cuff'};
  let robe='none';
  return vm.runInNewContext(source+`
    displayGear=updatePositionTools=updateGearEditor=invalidateGear=()=>{};
    ({copyPosition,pastePosition,canPaste,choosePiece,selectDesign,setFitScope,cuffLayer,saveCuffLayer,saveCuffPair,
      effective:()=>combinedFit(drawingId,piece)})
  `,{
    model, drawingId:'Clasp-left', trialNames:outfits.robes.slice(2).map(d=>d.id),
    lootRings:designs(outfits.rings),lootCuffs:designs(outfits.cuffs),lootRobes:designs(outfits.robes),
    gear:{style:(side,piece)=>styles[piece],setStyle(side,piece,value){styles[piece]=value;return true},active:()=>true,set(){},
      setRobe(value){robe=value},robe:()=>robe},
    tracing:{cancel(){}},flash(){},showDrawingStatus(){},reportSave(){}
  });
}

test('cuff layer follows the robe with sparse global and local overrides',()=>{
  const db=store(), now=wardrobing(db), left='Clasp-left', right='Clasp-right';
  const old=copy(now.exportData()), ui=placementTools(now);
  assert.equal('modelCuffLayers' in old,false);
  assert.ok(old.drawings.every(row=>!('cuffLayers' in row)));
  assert.equal(ui.cuffLayer(left,'vest1'),1);
  ui.choosePiece('vest1');
  ui.setFitScope(true);
  ui.saveCuffLayer(-1);
  ui.choosePiece('cuff');
  ui.saveCuffLayer(1);
  assert.equal(ui.cuffLayer(left,'vest1'),1);
  assert.equal(ui.cuffLayer(right,'vest1'),-1);
  assert.equal(ui.cuffLayer(right,'vest2'),1);
  assert.equal(ui.cuffLayer(left,'none'),1);
  const saved=copy(wardrobing(db).exportData());
  assert.deepEqual(saved.modelCuffLayers,{vest1:-1});
  assert.deepEqual(saved.drawings.find(r=>r.id===left).cuffLayers,{vest1:1});
  assert.equal(saved.drawings.filter(r=>'cuffLayers' in r).length,1);
  const target=wardrobing(store());
  target.importData(saved);
  target.importData(old);
  assert.deepEqual(copy(target.exportData()),saved);
  target.setCuffLayer(left,'vest1',null);
  assert.equal(placementTools(target).cuffLayer(left,'vest1'),-1);
  target.setCuffLayer(null,'vest1',null);
  assert.deepEqual(copy(target.exportData()),old);
});

test('invalid cuff layers are rejected atomically in both scopes',()=>{
  const db=store(), now=wardrobing(db), left='Clasp-left';
  now.setCuffLayer(null,'ragged',-1);
  const before=copy(now.exportData()),persisted=[...db.values];
  assert.throws(()=>now.setCuffLayer('Unknown','ragged',1));
  assert.throws(()=>now.setCuffLayer(left,'iron',1));
  assert.throws(()=>now.setCuffLayer(null,'ragged',0));
  for(const bad of [[],null,1,{iron:1},{vest126:1},{ragged:0},{ragged:'1'},{ragged:null}]){
    const incoming=wardrobing(store());
    incoming.setDrawing(left,{note:'Must not leak'});
    incoming.setCuffLayer(null,'ragged',1);
    const data=copy(incoming.exportData());
    assert.throws(()=>now.importData({...data,modelCuffLayers:bad}));
    data.drawings[0].cuffLayers=bad;
    assert.throws(()=>now.importData(data));
  }
  assert.deepEqual(copy(now.exportData()),before);
  assert.deepEqual([...db.values],persisted);
});

test('cuff pair order round trips per sleeve, bracelet and hand without changing inherited defaults',()=>{
  const db=store(), now=wardrobing(db), left='Clasp-left', right='Clasp-right';
  now.setCuffLayer(null,'vest1',1);
  now.setCuffLayer(left,'vest1',-1);
  now.setGear(left,'cuff@manacle',{fit,note:'Keep',verdict:'fix'});
  const old=copy(now.exportData());
  assert.equal('modelCuffPairs' in old,false);
  assert.ok(old.drawings.every(row=>!('cuffPairs' in row)));
  now.setCuffPair(null,'vest1','manacle',-1);
  now.setCuffPair(left,'vest1','manacle',1);
  now.setCuffPair(left,'vest1','cuff',-1);
  now.setCuffPair(left,'vest125','manacle',-1);
  const snapshot=now.exportData();
  snapshot.modelCuffPairs['vest1@manacle']=1;
  snapshot.drawings[0].cuffPairs['vest1@manacle']=-1;
  assert.equal(now.getCuffPair(null,'vest1','manacle'),-1);
  assert.equal(now.getCuffPair(left,'vest1','manacle'),1);
  assert.equal(now.getCuffPair(right,'vest1','manacle'),null);
  assert.equal(now.getCuffPair(left,'vest2','manacle'),null);
  const saved=copy(wardrobing(db).exportData());
  assert.deepEqual(saved.modelCuffPairs,{'vest1@manacle':-1});
  assert.equal(saved.drawings.filter(row=>row.cuffPairs).length,1);
  assert.deepEqual(saved.drawings[0].cuffPairs,{'vest1@manacle':1,'vest1@cuff':-1,'vest125@manacle':-1});
  const target=wardrobing(store());
  target.importData(saved);
  target.importData(old);
  assert.deepEqual(copy(target.exportData()),saved);
  target.setCuffPair(null,'vest1','manacle',null);
  target.setCuffPair(left,'vest1','manacle',null);
  target.setCuffPair(left,'vest1','cuff',null);
  target.setCuffPair(left,'vest125','manacle',null);
  assert.deepEqual(copy(target.exportData()),old);
});

test('pair controls override robe defaults, Auto inherits, and copying the sleeve leaves exceptions in place',()=>{
  const model=wardrobing(store()),ui=placementTools(model),left='Clasp-left',right='Clasp-right';
  ui.choosePiece('vest1');
  ui.setFitScope(true);
  ui.saveCuffLayer(1);
  ui.setFitScope(false);
  ui.saveCuffLayer(-1);
  ui.choosePiece('cuff');
  ui.selectDesign('manacle');
  ui.setFitScope(true);
  ui.saveCuffPair(1);
  assert.equal(ui.cuffLayer(left,'vest1'),1);
  ui.setFitScope(false);
  ui.saveCuffPair(-1);
  assert.equal(ui.cuffLayer(left,'vest1'),-1);
  assert.equal(ui.cuffLayer(right,'vest1'),1);
  ui.saveCuffPair(null);
  assert.equal(model.getCuffPair(left,'vest1','manacle'),null);
  assert.equal(ui.cuffLayer(left,'vest1'),1);
  ui.selectDesign('cuff');
  assert.equal(ui.cuffLayer(left,'vest1'),-1);
  ui.selectDesign('manacle');
  // The sleeve is set to Below while this particular cuff is Above.
  ui.choosePiece('vest1');
  ui.copyPosition();
  model.setCuffPair(left,'vest2','cuff',1);
  ui.selectDesign('vest2');
  ui.pastePosition();
  assert.equal(model.getCuffLayer(left,'vest2'),-1);
  assert.equal(model.getCuffPair(left,'vest2','manacle'),null);
  assert.equal(model.getCuffPair(null,'vest2','manacle'),null);
  assert.equal(model.getCuffPair(left,'vest2','cuff'),1);
  ui.selectDesign('vest1');
  ui.setFitScope(true);
  ui.saveCuffPair(null);
  assert.equal(model.getCuffPair(null,'vest1','manacle'),null);
  assert.equal(ui.cuffLayer(left,'vest1'),-1);
  assert.equal(ui.cuffLayer(right,'vest1'),1);
});

test('invalid cuff pair scopes, keys and values reject the whole review',()=>{
  const db=store(), now=wardrobing(db), left='Clasp-left';
  now.setCuffPair(null,'vest1','manacle',1);
  const before=copy(now.exportData()),persisted=[...db.values];
  assert.throws(()=>now.setCuffPair('Unknown','vest1','manacle',1));
  assert.throws(()=>now.setCuffPair(null,'vest1','iron',null));
  assert.throws(()=>now.setCuffPair(left,'iron','manacle',1));
  assert.throws(()=>now.setCuffPair(left,'vest1','cuff',false));
  const incoming=wardrobing(store());
  incoming.setDrawing(left,{note:'Must not leak'});
  incoming.setCuffPair(null,'vest1','manacle',-1);
  incoming.setCuffLayer(null,'vest1',-1);
  const invalidKeys=['vest126@cuff','iron@manacle','vest1@iron','vest1','@cuff','vest1@','vest1@cuff@','vest1@cuff@manacle'];
  const invalidValues=[0,2,'1',true,{},null];
  for(const bad of [[],null,1,...invalidKeys.map(k=>({[k]:1})),...invalidValues.map(v=>({'vest1@cuff':v}))]){
    const data=copy(incoming.exportData());
    assert.throws(()=>now.importData({...data,modelCuffPairs:bad}));
    data.drawings.at(-1).cuffPairs=bad;
    assert.throws(()=>now.importData(data));
  }
  assert.deepEqual(copy(now.exportData()),before);
  assert.deepEqual([...db.values],persisted);
});

test('the atlas retains pair order from a review and from a previous bake, including global-only edits',()=>{
  const script=readFileSync(new URL('../tools/hand_axes/gear-atlas.js',import.meta.url),'utf8');
  const source=wardrobing(store()),ids=source.exportData().drawings.map(row=>row.id);
  // Empty slots isolate the manifest from the browser's rasterizer.
  const bake=input=>copy(vm.runInNewContext(script,{
    ids,model:wardrobing(store()),artRevision:outfitRevision.id,artKey:{},version:'same',
    gear:{outfit:()=>({palettes:[]}),restore(){}},vigil:{frames:[]},ossuary:{frames:[]},publicCatalog:()=>({}),robeNames:[],designIndex:new Map(),
    surface:()=>({getContext:()=>({canvas:{}}),toDataURL:()=>'data:image/png;base64,AA=='}),
    drawingSizes:Object.fromEntries(ids.map(id=>[id,[1,1]])),
    fittings:Object.fromEntries(ids.map(id=>[id,{order:[]}]))
  })(input).manifest);
  source.setCuffPair(null,'vest1','manacle',-1);
  const global=bake({review:source.exportData()});
  assert.deepEqual(global.modelCuffPairs,{'vest1@manacle':-1});
  assert.deepEqual(global.corrections,{});
  assert.deepEqual(bake({previous:global}),global);
  source.setCuffPair('Clasp-left','vest1','manacle',1);
  source.setCuffLayer('Clasp-left','vest1',-1);
  const local=bake({review:source.exportData()});
  assert.deepEqual(local.corrections,{'Clasp-left':{cuffLayers:{vest1:-1},cuffPairs:{'vest1@manacle':1}}});
  assert.deepEqual(bake({previous:local}),local);
  source.setModelFit('vest1',{...fit,scaleY:.75});
  source.setGear('Clasp-left','vest1',{fit:{...fit,scaleX:1.6}});
  const sized=bake({review:source.exportData()});
  assert.equal(sized.modelFits.vest1.scaleY,.75);
  assert.equal(sized.corrections['Clasp-left'].gear.vest1.scaleX,1.6);
  assert.deepEqual(bake({previous:sized}),sized);
});

test('copy position compensates global fits, keeps destination notes and stays reusable within scope and type',()=>{
  const model=wardrobing(store()),ui=placementTools(model),id='Clasp-left';
  model.setGear(id,'middle',{fit});
  model.setModelFit('iron',{...fit,scale:.75});
  const target={...fit,dx:-5,scale:.5};
  model.setModelFit('iron2',target);
  model.setGear(id,'middle@iron2',{note:'Keep',verdict:'fix'});
  const source=copy(ui.effective());
  ui.copyPosition();
  ui.selectDesign('iron2');
  ui.pastePosition();
  assert.deepEqual(copy(ui.effective()),source);
  assert.equal(model.getGear(id,'middle@iron2').note,'Keep');
  assert.equal(model.getGear(id,'middle@iron2').verdict,'fix');
  assert.deepEqual(copy(model.getModelFit('iron2')),target);
  ui.setFitScope(true);
  assert.equal(ui.canPaste(),false);
  ui.choosePiece('cuff');
  assert.equal(ui.canPaste(),false);
  ui.selectDesign('manacle');
  model.setGear(id,'cuff@manacle',{fit});
  ui.copyPosition();
  ui.selectDesign('cuff');
  ui.pastePosition();
  assert.deepEqual(copy(model.getGear(id,'cuff@cuff').fit),fit);
  ui.choosePiece('ragged');
  model.setModelFit('ragged',fit);
  ui.setFitScope(true);
  ui.saveCuffLayer(-1);
  ui.copyPosition();
  for(const robe of ['vest1','vest2','vest125']){
    ui.selectDesign(robe);
    assert.equal(ui.canPaste(),true);
    ui.pastePosition();
    assert.deepEqual(copy(model.getModelFit(robe)),fit);
    assert.equal(model.getCuffLayer(null,robe),-1);
    assert.equal(model.getGear(id,robe).fit,null);
  }
});

test('one mirror write covers multiple models and drawings, with exact undo across reloads',()=>{
  const db=store(), model=wardrobing(db), id='Clasp-right';
  model.setGear(id,'middle@iron',{fit,note:'Leave stone',verdict:'accept'});
  model.setGear(id,'cuff@manacle',{note:'Review wrist',verdict:'fix'});
  model.setGear(id,'middle',{fit});
  model.setModelFit('iron',{...fit,scale:.8});
  model.setCuffLayer(id,'raven',-1);
  model.setCuffPair(id,'raven','manacle',1);
  model.setDrawing(id,{verdict:'accept'});
  model.set('cast-left',0,{note:'Original'});
  const before=copy(model.exportData()), starting=[...db.values];
  const set=db.setItem;
  let writes=0;
  db.setItem=(key,value)=>{writes++;set(key,value)};
  const changes=[
    {id,slot:'middle@iron',before:copy(fit),fit:{...fit,roll:43}},
    {id,slot:'cuff@manacle',before:null,fit:{...fit,angle:18}},
    {id:'Push-left',slot:'raven',before:null,fit:{...fit,dx:1}}
  ];
  assert.equal(model.applyMirror(changes),3);
  assert.equal(writes,1);
  assert.equal(db.values.size,starting.length);
  changes[0].before.angle=-22;
  changes[0].fit.roll=-40;
  const active=copy(model.exportData());
  assert.equal('_mirrorUndo' in active,false);
  for(const slot of ['middle@iron','cuff@manacle']){
    const saved=before.drawings.find(r=>r.id===id).gear[slot];
    assert.deepEqual(copy(model.getGear(id,slot)),{...saved,fit:slot==='middle@iron'?{...fit,roll:43}:{...fit,angle:18}});
  }
  const resumed=wardrobing(db);
  assert.equal(resumed.mirrorDepth(),1);
  assert.deepEqual(copy(resumed.exportData()),active);
  assert.deepEqual(copy(resumed.mirrorUndo()),{count:3,skipped:0});
  assert.equal(writes,2);
  assert.deepEqual(copy(resumed.exportData()),before);
  assert.deepEqual([...db.values],starting);
  assert.equal(wardrobing(db).mirrorDepth(),0);
  assert.deepEqual(copy(resumed.mirrorUndo()),{count:0,skipped:0});
  assert.equal(writes,2);
});

test('a later refit protects the target across groups, but notes and votes still allow undo',()=>{
  const db=store(), m=wardrobing(db), id='Clasp-right', slot='middle@iron';
  m.applyMirror([{id,slot,before:null,fit}]);
  const revised={...fit,angle:60};
  m.applyMirror([{id,slot,before:fit,fit:revised},
    {id,slot:'vest1',before:null,fit},{id,slot:'thumb@iron',before:null,fit}]);
  m.setGear(id,slot,{fit});
  m.setGear(id,slot,{fit:revised});
  m.setGear(id,'vest1',{note:'Keep sleeve note',verdict:'fix'});
  m.setGear(id,'thumb@iron',{fit:null});
  const sleeve=copy(m.getGear(id,'vest1')),manual=copy(m.getGear(id,slot));
  m.set('charge',0,{note:'Unrelated'});
  m.setCuffLayer(id,'vest1',1);
  const resumed=wardrobing(db);
  assert.deepEqual(copy(resumed.mirrorUndo()),{count:1,skipped:2});
  assert.deepEqual(copy(resumed.getGear(id,slot)),manual);
  assert.deepEqual(copy(resumed.getGear(id,'vest1')),{...sleeve,fit:null});
  assert.deepEqual(copy(resumed.getGear(id,'thumb@iron')),blankGear);
  assert.equal(resumed.get('charge',0).note,'Unrelated');
  assert.equal(resumed.getCuffLayer(id,'vest1'),1);
  assert.deepEqual(copy(wardrobing(db).mirrorUndo()),{count:0,skipped:1});
  assert.equal(wardrobing(db).mirrorDepth(),0);
});

test('mirror history is bounded, reloadable and private, and only a valid import clears it',()=>{
  const db=store(), model=wardrobing(db), id='Push-left',slot='raven';
  const snap=i=>({...fit,dx:i});
  for(let i=1;i<=14;i++){
    assert.equal(model.applyMirror([{id,slot,before:i===1?null:snap(i-1),fit:snap(i)}]),1);
  }
  assert.equal(model.mirrorDepth(),12);
  const [key]=[...db.values.keys()].filter(k=>k!==axesKey);
  const original=JSON.parse(db.getItem(key));
  for(let i=14;i>2;i--){
    const m=wardrobing(db);
    assert.equal(m.mirrorDepth(),i-2);
    assert.deepEqual(copy(m.mirrorUndo()),{count:1,skipped:0});
    assert.deepEqual(copy(m.getGear(id,slot).fit),snap(i-1));
  }
  assert.equal(wardrobing(db).mirrorDepth(),0);
  db.setItem(key,JSON.stringify(original));
  const current=wardrobing(db);
  assert.throws(()=>current.importData({...original,drawings:[{id:'Bogus'}]}));
  assert.equal(current.mirrorDepth(),12);
  current.importData(original);
  assert.equal(current.mirrorDepth(),0);
  assert.equal(wardrobing(db).mirrorDepth(),0);
  db.setItem(key,JSON.stringify({...original,_mirrorUndo:[[{id,slot:'unknown'}]]}));
  const clean=wardrobing(db);
  assert.equal(clean.mirrorDepth(),0);
  assert.deepEqual(copy(clean.exportData()),copy(current.exportData()));
});

test('duplicate, stale, unqualified and malformed mirror edits never partially apply',()=>{
  const db=store(), m=wardrobing(db), id='Push-left', slot='vest1';
  const first={id,slot,before:null,fit}, other={...first,slot:'index@iron'};
  m.applyMirror([first]);
  const snapshot=copy(m.exportData()),stored=[...db.values];
  assert.equal(m.applyMirror([]),0);
  assert.equal(m.applyMirror([{...first,before:fit}]),0);
  const valid={...other,id:'Clasp-left'};
  for(const bad of [null,valid,first,{...first,before:{...fit,scale:2}},{...other,slot:'index'},
    {...other,slot:'cuff'},{...other,slot:'index@manacle'},{...other,id:'Unknown'},
    {...other,before:undefined},{...other,fit:null},{...other,fit:{...fit,angle:Infinity}},
    {...other,fit:{...fit,scale:0}}]){
    assert.throws(()=>m.applyMirror([valid,bad]));
  }
  assert.deepEqual(copy(m.exportData()),snapshot);
  assert.deepEqual([...db.values],stored);
  assert.equal(m.mirrorDepth(),1);
});

test('mirror apply, undo and import reject failed storage and stale tabs without partial writes',()=>{
  const db=store(), m=wardrobing(db), id='Push-left', slot='vest1';
  const first={id,slot,before:null,fit}, second={...first,id:'Push-right'};
  const incoming=wardrobing(store());
  incoming.setGear(id,slot,{fit:{...fit,dx:5},note:'Must not leak'});
  incoming.setCuffLayer(id,slot,1);
  m.applyMirror([first]);
  const before=copy(m.exportData());
  const reject=pattern=>{
    const stored=[...db.values];
    assert.throws(()=>m.applyMirror([second]),pattern);
    assert.throws(()=>m.applyPropagation([second]),pattern);
    assert.throws(()=>m.mirrorUndo(),pattern);
    assert.throws(()=>m.importData(incoming.exportData()),pattern);
    assert.equal(m.mirrorDepth(),1);
    assert.deepEqual(copy(m.exportData()),before);
    assert.deepEqual([...db.values],stored);
  };
  const {setItem,getItem}=db;
  db.setItem=()=>{throw Error('QuotaExceededError')};
  reject(/save/);
  db.setItem=setItem;
  db.getItem=()=>{throw Error('Blocked')};
  reject(/storage/);
  db.getItem=getItem;
  wardrobing(db).set('charge',0,{note:'Other tab'});
  reject(/another tab/);
  const live=wardrobing(db);
  assert.deepEqual(copy(live.mirrorUndo()),{count:1,skipped:0});
  assert.equal(live.get('charge',0).note,'Other tab');
});

test('legacy mirror arrays and propagated fits share one chronological undo stack after reload',()=>{
  const db=store(), initial=wardrobing(db), id='Clasp-right', slot='middle@iron';
  const second={...fit,dx:-3}, third={...fit,angle:-122};
  initial.setGear(id,slot,{fit,note:'Keep',verdict:'accept'});
  const key=[...db.values.keys()].find(k=>k!==axesKey);
  const legacy=copy(initial.exportData());
  legacy._mirrorUndo=[[{id,slot,before:null,fit}]];
  db.setItem(key,JSON.stringify(legacy));
  const m=wardrobing(db);
  assert.equal(m.lastFitAction(),'mirror');
  assert.equal(m.applyPropagation([{id,slot,before:fit,fit:second}]),1);
  assert.equal(m.lastFitAction(),'propagate');
  assert.equal(m.applyMirror([{id,slot,before:second,fit:second}]),0);
  assert.equal(m.lastFitAction(),'propagate');
  assert.equal(m.applyMirror([{id,slot,before:second,fit:third}]),1);
  const loaded=wardrobing(db);
  assert.equal(loaded.lastFitAction(),'mirror');
  assert.equal(loaded.mirrorDepth(),3);
  assert.deepEqual(copy(loaded.mirrorUndo()),{count:1,skipped:0});
  const next=wardrobing(db);
  assert.equal(next.lastFitAction(),'propagate');
  assert.deepEqual(copy(next.getGear(id,slot).fit),second);
  assert.deepEqual(copy(next.mirrorUndo()),{count:1,skipped:0});
  assert.deepEqual(JSON.parse(db.getItem(key)),legacy);
  assert.equal(next.lastFitAction(),'mirror');
  assert.deepEqual(copy(next.mirrorUndo()),{count:1,skipped:0});
  assert.equal(next.lastFitAction(),null);
  assert.equal(next.getGear(id,slot).fit,null);
  assert.equal(next.getGear(id,slot).note,'Keep');
  assert.equal(next.getGear(id,slot).verdict,'accept');
});

test('Mirror and Propagate share a single 12-action limit and imports clear both',()=>{
  const db=store(), m=wardrobing(db), id='Push-left', slot='middle@iron';
  let before=null;
  for(let i=1;i<=14;i++){
    const change={id,slot,before,fit:{...fit,dx:i}};
    if(i%2)m.applyMirror([change]);
    else m.applyPropagation([change]);
    before=change.fit;
  }
  const loaded=wardrobing(db);
  assert.equal(loaded.mirrorDepth(),12);
  const raw=[...db.values].find(([key])=>key!==axesKey);
  for(let i=14;i>2;i--){
    assert.equal(loaded.lastFitAction(),i%2?'mirror':'propagate');
    assert.deepEqual(copy(loaded.mirrorUndo()),{count:1,skipped:0});
  }
  assert.equal(loaded.lastFitAction(),null);
  assert.equal(loaded.getGear(id,slot).fit.dx,2);
  db.setItem(...raw);
  const restored=wardrobing(db);
  restored.importData(restored.exportData());
  assert.equal(restored.mirrorDepth(),0);
  assert.equal(wardrobing(db).lastFitAction(),null);
});

test('manual refits protect both action types, and rejected propagations never consume history',()=>{
  const db=store(), m=wardrobing(db), id='Push-left', slot='index@iron';
  const a={id,slot,fit,before:null},b={id,slot:'index@iron2',fit,before:null};
  m.applyMirror([a]);
  const before=copy(m.exportData()), persisted=[...db.values];
  for(const bad of [a,b,{...b,slot:'index'},{...b,slot:'thumb@iron',fit:null}])
    assert.throws(()=>m.applyPropagation([b,bad]));
  assert.deepEqual(copy(m.exportData()),before);
  assert.deepEqual([...db.values],persisted);
  assert.equal(m.applyPropagation([b,{...a,before:fit,fit:{...fit,dx:1}}]),2);
  m.setGear(id,slot,{fit});
  m.setGear(id,slot,{fit:{...fit,dx:1}});
  m.setGear(id,b.slot,{note:'Later note',verdict:'fix'});
  const resumed=wardrobing(db);
  assert.deepEqual(copy(resumed.mirrorUndo()),{count:1,skipped:1});
  assert.equal(resumed.getGear(id,b.slot).note,'Later note');
  assert.equal(resumed.getGear(id,b.slot).fit,null);
  assert.deepEqual(copy(resumed.mirrorUndo()),{count:0,skipped:1});
  assert.equal(resumed.getGear(id,slot).fit.dx,1);
  assert.equal(resumed.lastFitAction(),null);
});

test('one propagation handles 15 poses × 80 rings and undoes exactly after reload',()=>{
  const rings=Array.from({length:80},(_,i)=>({id:'ring'+i}));
  const frames=Array.from({length:15},(_,i)=>({title:'Pose '+i,time:i,duration:1,
    hands:[{side:'left',pose:'pose'+i}]}));
  const create=vm.runInNewContext(script+'\ncreateReviews',{lootCatalog:{...outfits,rings}});
  const db=store(), open=()=>create([{id:'poses',title:'Poses',side:'left',frames}],'batch',db,{},outfitRevision);
  const m=open();
  m.setGear('pose4-left','index@ring6',{fit,note:'Six'});
  const start=copy(m.exportData()), changes=start.drawings.flatMap(({id},i)=>rings.map(r=>{
    const slot='index@'+r.id;
    return {id,slot,before:m.getGear(id,slot).fit,fit:{...fit,dx:i+.125,angle:i*.71645213}};
  }));
  assert.equal(m.applyPropagation(changes),1200);
  const key=[...db.values.keys()].find(k=>k!==axesKey);
  const raw=JSON.parse(db.getItem(key));
  assert.ok(JSON.stringify(raw._mirrorUndo).length < JSON.stringify(changes).length/2);
  assert.equal('_mirrorUndo' in m.exportData(),false);
  const resumed=open();
  assert.equal(resumed.lastFitAction(),'propagate');
  assert.equal(resumed.mirrorDepth(),1);
  assert.deepEqual(copy(resumed.exportData()),copy(m.exportData()));
  assert.deepEqual(copy(resumed.mirrorUndo()),{count:1200,skipped:0});
  assert.deepEqual(copy(open().exportData()),start);
});

test('four independent item reviews, sparse export and isolated fit snapshots', () => {
  const id = 'Clasp-left', db = store(), target = create(clips, 'a', db);
  assert.deepEqual(copy(target.getGear(id, 'index')), blankGear);
  assert.deepEqual(copy(target.exportData().drawings[0].gear), {});
  const change = copy(fit);
  target.setGear(id, 'index', {fit:change});
  change.dx = 100;
  target.getGear(id, 'index').fit.dy = 300;
  target.exportData().drawings[0].gear.index.fit.roll = 110;
  assert.deepEqual(copy(target.getGear(id, 'index').fit), fit);
  assert.deepEqual(copy(target.getGear('Clasp-right', 'index')), blankGear);
  assert.deepEqual(copy(target.getDrawing(id)), blankDrawing);
  target.setGear(id, 'middle', {verdict:'accept'});
  target.setGear(id, 'thumb', {note:'Adjust angle'});
  target.setGear(id, 'cuff', {note:'Lower', fit});
  target.setGear(id, 'cuff', {verdict:'fix'});
  const data = copy(target.exportData()), gear = data.drawings[0].gear;
  assert.deepEqual(Object.keys(gear), ['index','middle','thumb','cuff']);
  assert.equal(gear.index.verdict, 'pending');
  assert(gear.index.updatedAt);
  assert.equal(gear.middle.fit, null);
  assert.equal(gear.thumb.note, 'Adjust angle');
  assert.equal(gear.cuff.note, 'Lower');
  assert.equal(gear.cuff.verdict, 'fix');
  assert.deepEqual(gear.cuff.fit, fit);
  assert(data.clips.every(c => !c.frames.length));
  const restored = create(clips, 'a', db);
  assert.deepEqual(copy(restored.exportData()), data);
  restored.setGear(id, 'index', {fit:null});
  restored.setGear(id, 'cuff', {fit:null});
  const reset = create(clips, 'a', db);
  assert.deepEqual(copy(reset.getGear(id, 'index')), blankGear);
  assert.deepEqual(Object.keys(reset.exportData().drawings[0].gear), ['middle','thumb','cuff']);
  assert.equal(reset.getGear(id, 'cuff').fit, null);
  assert.equal(reset.getGear(id, 'cuff').note, 'Lower');
  assert.equal(reset.getGear(id, 'cuff').verdict, 'fix');
});

test('files and local storage from before gear keep all notes, axes and unrelated slots', () => {
  const id = 'Clasp-left', db = store(), source = create(clips, 'a', db);
  source.setDrawing(id, {note:'Painting', axes:{...noAxes,thumb:'occluded'}});
  source.set('charge', 0, {note:'Motion'});
  const legacy = copy(source.exportData());
  for (const row of legacy.drawings) delete row.gear;
  const key = [...db.values.keys()].find(k => k !== axesKey);
  db.values.set(key, JSON.stringify(legacy));
  const restored = create(clips, 'a', db);
  assert(restored.saved());
  assert.equal(restored.getDrawing(id).note, 'Painting');
  assert.equal(restored.getDrawing(id).axes.thumb, 'occluded');
  assert.equal(restored.get('charge', 0).note, 'Motion');
  assert.deepEqual(copy(restored.getGear(id, 'index')), blankGear);
  restored.setGear(id, 'middle', {note:'Keep'});
  restored.setGear(id, 'index', {note:'Replace'});
  restored.importData(legacy);
  const other = create(clips, 'a', store());
  other.setGear(id, 'index', {note:'Imported', fit});
  const file = copy(other.exportData());
  file.drawings[0].gear.middle = copy(blankGear);
  restored.importData(file);
  file.drawings[0].gear.index.fit.dx = 999;
  assert.deepEqual(copy(restored.getGear(id, 'index').fit), fit);
  const result = create(clips, 'a', db);
  assert.equal(result.getGear(id, 'middle').note, 'Keep');
  assert.equal(result.getGear(id, 'index').note, 'Imported');
  assert.equal(result.getDrawing(id).axes.thumb, 'occluded');
  assert.equal(result.get('charge', 0).note, 'Motion');
  assert.equal(db.values.get(axesKey), 'existing axes');
});

test('fit limits are inclusive and invalid updates or imports fail atomically', () => {
  const id = 'Clasp-left', db = store(), target = create(clips, 'a', db);
  const low = {dx:-1024,dy:-1024,angle:-360,roll:-360,tilt:-180,scale:.25};
  const high = {dx:1024,dy:1024,angle:360,roll:360,tilt:180,scale:3};
  target.setGear(id, 'thumb', {fit:low});
  target.setGear(id, 'index', {fit:high});
  assert.deepEqual(copy(target.getGear(id, 'thumb').fit), low);
  assert.deepEqual(copy(target.getGear(id, 'index').fit), high);
  const source = create(clips, 'a', store());
  source.set('charge', 0, {note:'Frame'});
  source.setDrawing(id, {note:'Painting'});
  source.setGear(id, 'thumb', {note:'Other slot'});
  source.setGear('Clasp-right', 'cuff', {fit});
  const before = copy(target.exportData()), persisted = [...db.values];
  function reject(change) {
    const data = copy(source.exportData());
    change(data.drawings[1]);
    assert.throws(() => target.importData(data));
    assert.deepEqual(copy(target.exportData()), before);
    assert.deepEqual([...db.values], persisted);
  }
  for (const slot of ['ring','__proto__','constructor',null]) {
    assert.throws(() => target.setGear(id, slot, {fit}));
    assert.throws(() => target.getGear(id, slot));
    reject(row => row.gear = {[slot]:row.gear.cuff});
  }
  assert.throws(() => target.setGear('bad', 'index', {fit}));
  assert.throws(() => target.setGear(id, 'index', {axes:noAxes}));
  assert.throws(() => target.setDrawing(id, {fit}));
  assert.throws(() => target.set('charge', null, {fit}));
  for (const bad of [false,null,[],1]) {
    reject(row => row.gear = bad);
    reject(row => row.gear.cuff = bad);
  }
  reject(row => row.gear.cuff.verdict = 'bad');
  reject(row => row.gear.cuff.note = 7);
  reject(row => row.gear.cuff.updatedAt = null);
  const invalid = [undefined, 1, [], {}, {...fit, extra:1}];
  for (const field of Object.keys(fit)) {
    const partial = {...fit};
    delete partial[field];
    invalid.push(partial);
    for (const n of [low[field]-.01, high[field]+.01, NaN, Infinity, '1', null])
      invalid.push({...fit,[field]:n});
  }
  for (const bad of invalid) {
    assert.throws(() => target.setGear(id, 'thumb', {fit:bad}));
    reject(row => row.gear.cuff.fit = bad);
  }
});

test('unavailable storage, corrupt autosave and failed writes leave in-memory work exportable', () => {
  Object.defineProperty(env, 'localStorage', {get() { throw Error('Blocked'); }});
  const offline = create(clips, 'a');
  offline.set('charge', null, {note:'Offline'});
  assert.equal(offline.saved(), false);
  assert.equal(offline.exportData().clips[0].note, 'Offline');
  const db = store(), write = db.setItem;
  db.setItem = () => { throw Error('Full'); };
  const full = create(clips, 'a', db);
  full.importData(offline.exportData());
  assert.equal(full.saved(), false);
  assert.equal(full.get('charge').note, 'Offline');
  db.setItem = write;
  full.set('charge', 0, {verdict:'accept'});
  assert.equal(full.saved(), true);
  assert.deepEqual(copy(create(clips, 'a', db).exportData()), copy(full.exportData()));
  const key = [...db.values.keys()].find(k => k !== axesKey);
  db.values.set(key, '{');
  const recovered = create(clips, 'a', db);
  assert.equal(recovered.saved(), false);
  assert.deepEqual(copy(recovered.get('charge')), blank);
  assert.equal(db.values.get(key), '{');
});

test('migrating older art preserves annotations and the old snapshot, excluding stale axes and placements', ()=>{
  const db=store(), old=create(clips,'same',db,sizes);
  const line={from:[10,24],to:[30,9]};
  for(const id of Object.keys(sizes))old.setDrawing(id,{axes:{...noAxes,index:line},note:'Palm'});
  old.setGear('Clasp-left','middle',{note:'More silver',fit});
  old.set('charge',1,{note:'Nails'});
  const revision={id:'open-palm',replaced:['Clasp-left']};
  const now=create(clips,'same',db,sizes,revision);
  assert.equal(now.getDrawing('Clasp-left').axes.index,null);
  assert.equal(now.getDrawing('Clasp-left').note,'Palm');
  assert.equal(now.getGear('Clasp-left','middle').fit,null);
  assert.equal(now.getGear('Clasp-left','middle').note,'More silver');
  assert.deepEqual(copy(now.getDrawing('Clasp-right').axes.index),line);
  assert.equal(now.get('charge',1).note,'Nails');
  now.setGear('Clasp-left','middle',{fit});
  now.setDrawing('Clasp-left',{axes:{...noAxes,thumb:'occluded'}});
  const restored=create(clips,'same',db,sizes,revision);
  assert.deepEqual(copy(restored.getGear('Clasp-left','middle').fit),fit);
  assert.equal(restored.getDrawing('Clasp-left').axes.thumb,'occluded');
  assert.deepEqual(copy(create(clips,'same',db,sizes).exportData()),copy(old.exportData()));
  restored.importData(old.exportData());
  assert.equal(restored.getDrawing('Clasp-left').axes.index,null);
});

test('a note-only merge never resets a local fit or vote',()=>{
  const local=create(clips,'same',store()), incoming=create(clips,'same',store());
  local.setGear('Clasp-left','thumb',{fit,verdict:'fix',note:'Old'});
  incoming.setGear('Clasp-left','thumb',{note:'New'});
  local.importData(incoming.exportData());
  const rec=local.getGear('Clasp-left','thumb');
  assert.equal(rec.note,'New');
  assert.equal(rec.verdict,'fix');
  assert.deepEqual(copy(rec.fit),fit);
});

test('Undertow keeps compatible registrations and only carries text across replaced poses', () => {
  const sides=['left','right'], numbers=[3,4,70,71];
  const version='painted-forearms-v1-6df5f5bc900a', previous='undertow-v2-gear-b61b998a358d';
  const repainted=sides.flatMap(s=>['turn_edge-'+s,'turn_palm-'+s]);
  const revision={id:'new-undertow',previous,repainted,replaced:[...repainted,'palm_open-left']};
  const timeline=old=>sides.map(side=>({
    id:'undertow-'+side, title:'Undertow', side,
    frames:Array.from({length:72},(_,i)=>{
      const changed=numbers.includes(i+1);
      const pose=changed?(old?'turn_back':'grasp_reach'):
        ({0:'grasp_reach',4:'turn_edge',5:'turn_palm',6:'palm_open'}[i]||'rest');
      const phase=i<40?'Turn':'Recover';
      const title=phase+' · '+(changed?(old?'Turn Back':'Grasp Reach'):pose);
      return {title, time:i/20, duration:.05, marker:i===2?'Turn':'', hands:[{side,pose}]};
    })
  }));
  const db=store(), current=timeline(false);
  const old=create(timeline(true),version,db,{}, {id:previous});
  const axes={...noAxes,thumb:{from:[0,0],to:[90,76]}};
  const bounds={};
  for(const side of sides){
    const id='undertow-'+side;
    old.set(id,null,{verdict:'accept',note:side==='left'?'Look again':''});
    for(const n of numbers) old.set(id,n-1,{verdict:'accept',note:n===71?'':'Note '+n});
    old.set(id,4,{verdict:'accept',note:'Edge'});
    old.set(id,5,{verdict:'fix'});
    old.set(id,6,{verdict:'accept',note:'Open'});
    for(const pose of ['turn_back','grasp_reach','turn_edge','turn_palm','palm_open','rest']){
      const key=pose+'-'+side;
      if(repainted.includes(key))bounds[key]=[40,50];
      old.setDrawing(key,{axes,verdict:'accept',note:key});
      old.setGear(key,'cuff',{fit,verdict:'fix',note:key});
    }
  }
  const previousSnapshot=copy(old.exportData()), archived=[...db.values];
  const load=()=>create(current,version,db,bounds,revision);
  const now=load();
  assert(now.saved());
  assert.deepEqual([...db.values],archived);
  assert.equal(now.exportData().drawings.length,10);
  for(const side of sides){
    const id='undertow-'+side;
    assert.equal(now.get(id).verdict,'pending');
    assert.equal(now.get(id).note,side==='left'?'Look again':'');
    for(const n of numbers){
      assert.equal(now.get(id,n-1).verdict,'pending');
      assert.equal(now.get(id,n-1).note,n===71?'':'Note '+n);
    }
    assert.equal(now.get(id,4).verdict,'pending');
    assert.equal(now.get(id,4).note,'Edge');
    assert.deepEqual(copy(now.get(id,5)),blank);
    assert.equal(now.get(id,6).verdict,'accept');
    assert.throws(()=>now.getDrawing('turn_back-'+side));
    for(const pose of ['rest','palm_open','grasp_reach']){
      const key=pose+'-'+side;
      assert.deepEqual(copy(now.getDrawing(key)),copy(old.getDrawing(key)));
      assert.deepEqual(copy(now.getGear(key,'cuff')),copy(old.getGear(key,'cuff')));
    }
  }
  for(const key of repainted){
    const drawing=now.getDrawing(key), gear=now.getGear(key,'cuff');
    assert.equal(drawing.note,key);
    assert.equal(drawing.verdict,'pending');
    assert.deepEqual(copy(drawing.axes),noAxes);
    assert.equal(gear.note,key);
    assert.equal(gear.verdict,'pending');
    assert.equal(gear.fit,null);
  }
  now.set('undertow-left',2,{verdict:'fix'});
  now.setGear('turn_palm-left','cuff',{fit,verdict:'accept'});
  now.importData(previousSnapshot);
  assert.equal(load().get('undertow-left',2).verdict,'fix');
  assert.deepEqual(copy(load().getGear('turn_palm-left','cuff').fit),fit);
  assert.equal(load().getGear('turn_palm-left','cuff').verdict,'accept');
  for(const [key,value] of archived)assert.equal(db.values.get(key),value);

  const v1=copy(previousSnapshot);
  delete v1.artRevision;
  const fresh=create(current,version,store(),bounds,revision);
  fresh.importData(v1);
  assert.equal(fresh.get('undertow-right',69).note,'Note 70');
  assert.equal(fresh.get('undertow-right',69).verdict,'pending');
  assert.equal(fresh.getGear('palm_open-left','cuff').fit,null);
  assert.deepEqual(copy(fresh.getGear('rest-left','cuff').fit),fit);
  const before=copy(fresh.exportData());
  for(const change of [
    frame=>frame.title='Wrong',frame=>frame.hands[0].side='right',frame=>frame.time++,
    frame=>frame.marker='Wrong',frame=>frame.number=5,frame=>frame.hands[0].pose='other'
  ]){
    const bad=copy(v1);
    change(bad.clips[0].frames[0]);
    assert.throws(()=>fresh.importData(bad));
  }
  assert.throws(()=>fresh.importData({...previousSnapshot,artRevision:revision.id}));
  assert.deepEqual(copy(fresh.exportData()),before);
});

test('Undertow holds the registered palm without inheriting the retired paintings or motion verdicts', () => {
  const sides=['left','right'], version='painted-forearms-v1-6df5f5bc900a';
  const previous='undertow-v2-gear-b61b998a358d', approvedTurn='undertow-v2-gear-bec70cacf079';
  const repainted=sides.flatMap(s=>['turn_edge-'+s,'turn_palm-'+s]);
  const revision={id:'registered-palm',motion:'new-motion',previous,approvedTurn,repainted,replaced:repainted};
  const open=n=>n>=10&&n<=54, curl=n=>[55,56,65].includes(n), turn=n=>[3,4,70,71].includes(n);
  const frame=(side,pose,n)=>({
    hands:[{side,pose}],time:(n-1)/24,duration:1/24,marker:n===17?'Hold':'',
    title:'Hold · '+pose.replaceAll('_',' ').replace(/\b\w/g,c=>c.toUpperCase())
  });
  const timeline=stage=>sides.flatMap(side=>[
    {id:'undertow-'+side,title:'Undertow',side,frames:Array.from({length:75},(_,i)=>{
      const n=i+1;
      if(turn(n))return frame(side,stage==='old'?'turn_back':'grasp_reach',n);
      if(stage!=='current'&&(open(n)||curl(n)))return frame(side,open(n)?'palm_open':'palm_curl',n);
      const pose=n<3||n>=72?'rest':n<7||n>=68?'turn_edge':
        [57,58,64].includes(n)?'palm_closing':n>=59&&n<=63?'palm_closed':'turn_palm';
      return frame(side,pose,n);
    })},
    {id:'other-'+side,title:'Other',side,
      frames:['rest','clasp','push','channel','grasp_reach','grasp_curl','grasp_squeeze','grasp_crush']
        .map((pose,i)=>frame(side,pose,i+1))}
  ]);
  const current=timeline('current'), db=store(), load=()=>create(current,version,db,{},revision);
  const seed=(stage,rev)=>{
    const source=create(timeline(stage),version,db,{},rev);
    for (const side of sides) {
      source.set('other-'+side,null,{verdict:'accept',note:stage});
      source.set('undertow-'+side,null,{verdict:'accept',note:stage+' '+side});
      for (let n=1;n<=75;n++)
        source.set('undertow-'+side,n-1,{verdict:'accept',note:n===56?'':stage+' '+n});
    }
    for(const {id} of source.exportData().drawings){
      source.setDrawing(id,{verdict:'accept',note:stage+' '+id,axes:{...noAxes,index:'occluded'}});
      for(const slot of ['index','middle','thumb','cuff'])
        source.setGear(id,slot,{verdict:'fix',fit,note:stage+' '+id+' '+slot});
    }
    return copy(source.exportData());
  };
  const legacy=seed('old',null);
  assert.equal(load().get('undertow-left',9).note,'old 10');
  const earliest=seed('old',{id:previous});
  assert.equal(load().get('undertow-left',9).note,'old 10');
  assert.equal(load().getGear('turn_palm-left','cuff').fit,null);
  const approved=seed('approved',{id:approvedTurn});
  const archive=[...db.values], now=load();
  assert.equal(now.saved(),true);
  assert.deepEqual([...db.values],archive);
  const migrated=copy(now.exportData());
  assert.equal(migrated.drawings.length,24);
  assert.equal(migrated.drawings.flatMap(d=>Object.values(d.gear)).length,96);
  assert.equal(migrated.motionRevision,revision.motion);
  for(const d of migrated.drawings)
    assert.deepEqual(d,approved.drawings.find(previous=>previous.id===d.id));
  for(const side of sides){
    const id='undertow-'+side;
    assert.equal(now.get(id).verdict,'pending');
    assert.equal(now.get(id).note,'approved '+side);
    assert.equal(now.get('other-'+side).verdict,'accept');
    for(let n=1;n<=75;n++){
      const entry=now.get(id,n-1);
      assert.equal(entry.note,n===56?'':'approved '+n);
      assert.equal(entry.verdict,open(n)||curl(n)?'pending':'accept');
    }
    assert.deepEqual(copy(now.get(id,55)),blank);
  }
  for(const snapshot of [legacy,earliest,approved]){
    const target=create(current,version,store(),{},revision);
    target.importData(snapshot);
    assert.equal(target.get('undertow-right',16).note,snapshot.artRevision===approvedTurn?'approved 17':'old 17');
    assert.equal(target.get('undertow-right',16).verdict,'pending');
    assert.equal(target.get('undertow-right',2).verdict,snapshot.artRevision===approvedTurn?'accept':'pending');
    assert.equal(target.get('undertow-right',6).verdict,snapshot.artRevision===approvedTurn?'accept':'pending');
    assert.equal(target.get('undertow-right').verdict,'pending');
  }
  now.set('undertow-left',null,{verdict:'fix'});
  now.set('undertow-left',9,{verdict:'accept'});
  now.importData(approved);
  assert.equal(load().get('undertow-left').verdict,'fix');
  assert.equal(load().get('undertow-left',9).verdict,'accept');
  for(const [key,value] of archive)assert.equal(db.values.get(key),value);
  const before=copy(now.exportData());
  for(const change of [
    f=>f.marker='Wrong',f=>f.time++,f=>f.duration++,f=>f.title='Wrong',
    f=>f.hands[0].side='right',f=>f.hands[0].pose='palm_curl',
    f=>{f.hands[0].pose='turn_palm';f.title='Hold · Turn Palm'}
  ]){
    const bad=copy(approved);
    change(bad.clips[0].frames[16]);
    assert.throws(()=>now.importData(bad));
    assert.deepEqual(copy(now.exportData()),before);
  }
});

// Small deterministic clips keep this migration independent of the exported HTML.
const previousVersion = 'painted-forearms-v1-6df5f5bc900a';
const appended = ['left','right'].map((side,i)=>({
  id:'single-'+side, title:'Single', side,
  frames:frames.map(f=>({...f,hands:[f.hands[i]]}))
}));
const expanded = [...clips, ...appended];
const compatible = {id:'same-art',previousVersion,motion:'more-motion',ink:'current-ink'};

test('appending single casts saves a separate complete snapshot and never revives cleared annotations',()=>{
  const db=store(), original=create(clips,previousVersion,db,sizes,{id:compatible.id,motion:'old'});
  original.set('charge',null,{verdict:'accept',note:'Keep timing'});
  original.set('charge',1,{verdict:'fix',note:'Release'});
  original.setDrawing('Clasp-left',{verdict:'accept',axes:{...noAxes,index:'occluded'}});
  original.setGear('Clasp-left','middle',{verdict:'fix',fit,note:'Raise'});
  const data=copy(original.exportData()), archive=[...db.values];
  const load=()=>create(expanded,'new',db,sizes,compatible);
  const current=load(), result=copy(current.exportData());
  assert(current.saved());
  assert.deepEqual(result.clips.slice(0,clips.length),data.clips);
  assert.deepEqual(result.drawings,data.drawings);
  assert.equal(result.version,'new');
  assert.equal(result.motionRevision,compatible.motion);
  for(const clip of appended){
    assert.deepEqual(copy(current.get(clip.id)),blank);
    assert.deepEqual(copy(current.get(clip.id,0)),blank);
  }
  assert.equal(db.values.size,archive.length+1);
  assert.deepEqual(JSON.parse(db.getItem(data.schema+'/"new"/'+compatible.id)),result);
  current.set('charge',1,{verdict:'pending',note:''});
  current.set('single-right',0,{verdict:'accept'});
  assert.deepEqual(copy(load().get('charge',1)),blank);
  current.importData(data);
  assert.deepEqual(copy(load().get('charge',1)),copy(original.get('charge',1)));
  assert.equal(load().get('single-right',0).verdict,'accept');
  for(const [key,value] of archive)assert.equal(db.getItem(key),value);
});

test('old-version import is opt-in and rejects appended IDs, wrong poses and malformed data atomically',()=>{
  const old=create(clips,previousVersion,store(),sizes,{id:compatible.id});
  old.set('charge',1,{verdict:'fix'});
  old.setGear('Clasp-left','index',{fit});
  const data=copy(old.exportData());
  const db=store(), target=create(expanded,'new',db,sizes,compatible);
  target.set('charge',1,{note:'Original'});
  const safe=copy(target.exportData()), archive=[...db.values];
  for(const previousVersion of [null,undefined,'','other']){
    const blocked=create(expanded,'new',store(),sizes,{...compatible,previousVersion});
    assert.throws(()=>blocked.importData(data),/different animation version/);
  }
  for(const mutate of [
    d=>d.clips.push(safe.clips.at(-2)),
    d=>d.clips.push(safe.clips.at(-1)),
    d=>d.clips[0].frames[0].hands[0].pose='other',
    d=>d.drawings[0].gear.index.fit.scale=0,
    d=>d.version='other', d=>delete d.version
  ]){
    const bad=copy(data);
    mutate(bad);
    assert.throws(()=>target.importData(bad));
    assert.deepEqual(copy(target.exportData()),safe);
    assert.deepEqual([...db.values],archive);
  }
});

test('previous-version lookup follows artwork priority, checks stored identity and tolerates a full disk',()=>{
  const db=store(), revision={...compatible,previous:'early',approvedTurn:'approved'};
  const v1=create(clips,previousVersion,db,sizes);
  v1.set('charge',0,{note:'Earliest'});
  const source=create(clips,previousVersion,db,sizes,{id:'approved'});
  source.set('charge',0,{note:'Approved'});
  source.setGear('Clasp-left','thumb',{fit});
  const archive=[...db.values];
  const load=()=>create(expanded,'new',db,sizes,revision);
  const save=db.setItem;
  db.setItem=()=>{throw Error('Disk full')};
  const offline=load();
  assert.equal(offline.saved(),false);
  assert.equal(offline.get('charge',0).note,'Approved');
  assert.deepEqual(copy(offline.getGear('Clasp-left','thumb').fit),fit);
  db.setItem=save;
  const [key,value]=archive.at(-1);
  db.setItem(key,JSON.stringify({...JSON.parse(value),version:'new'}));
  const corrupt=load();
  assert.equal(corrupt.saved(),false);
  assert.deepEqual(copy(corrupt.get('charge',0)),blank);
  assert.equal(db.values.size,archive.length);
  db.setItem(key,value);
  assert.equal(load().get('charge',0).note,'Approved');
  for(const [k,v] of archive)assert.equal(db.getItem(k),v);
});

// Preserve the catalog boundaries even with sparse reviews. The poses shared
// by the old casts and the new spells don't make their motion notes equivalent.
const old16 = [
  'idle-both','idle-left','idle-right','charge','cast-left','cast-right',
  'sustained-left','sustained-right','grasp-left','grasp-right','undertow-left',
  'undertow-right','walk','run','jump','sustained-both'
].map(id=>{
  const side=id.endsWith('-left')?'left':id.endsWith('-right')?'right':'both';
  return {id,title:id,side,frames:frames.map(f=>({...f,
    hands:f.hands.filter(hand=>side==='both'||hand.side===side)}))};
});
const old18 = [...old16,...appended];
const withInvocation = [...old18,...appended.map(c=>({...c,id:'invocation-'+c.side,title:'Invocation'}))];
const milestone18 = 'painted-forearms-v1-singles', milestone20 = 'painted-forearms-v1-invocations';
const verified = {id:compatible.id,previousVersion:milestone18,compatibleTimelines:{
  [milestone18]:old18.map(c=>c.id),[previousVersion]:old16.map(c=>c.id)
}};
const withHistory = db=>create(withInvocation,milestone20,db,sizes,verified);

test('20 clips migrate the most recent 18-clip snapshot, including singles and explicit removals',()=>{
  const db=store(), first=create(old16,previousVersion,db,sizes,{id:verified.id});
  first.set('jump',1,{verdict:'fix',note:'Out of date'});
  first.setDrawing('Clasp-left',{note:'Delete'});
  first.setGear('Clasp-right','cuff',{fit});
  const singles=create(old18,milestone18,db,sizes,compatible);
  singles.set('jump',1,{verdict:'pending',note:''});
  singles.setDrawing('Clasp-left',{note:''});
  singles.setGear('Clasp-right','cuff',{fit:null});
  singles.set('single-left',null,{verdict:'accept',note:'Good'});
  singles.set('single-right',0,{verdict:'fix',note:'Thumb'});
  singles.setGear('Clasp-left','index',{fit,verdict:'accept'});
  const archive=[...db.values], latest=copy(singles.exportData());
  const current=withHistory(db), migrated=copy(current.exportData());
  assert(current.saved());
  assert.equal(migrated.clips.length,20);
  assert.deepEqual(migrated.clips.slice(0,18),latest.clips);
  assert.deepEqual(migrated.drawings,latest.drawings);
  assert.deepEqual(copy(current.get('jump',1)),blank);
  assert.deepEqual(copy(current.getDrawing('Clasp-left')),blankDrawing);
  assert.deepEqual(copy(current.getGear('Clasp-right','cuff')),blankGear);
  for(const id of ['invocation-left','invocation-right']){
    assert.deepEqual(copy(current.get(id)),blank);
    assert.deepEqual(copy(current.get(id,0)),blank);
  }
  assert.equal(db.values.size,archive.length+1);
  current.set('single-right',0,{note:'',verdict:'pending'});
  current.set('invocation-right',0,{note:'New gesture'});
  const restored=withHistory(db);
  assert.deepEqual(copy(restored.get('single-right',0)),blank);
  assert.equal(restored.get('invocation-right',0).note,'New gesture');
  for(const [key,value] of archive)assert.equal(db.getItem(key),value);
});

test('16 clips migrate directly to 20 without an intermediate save and old imports leave newer IDs alone',()=>{
  const db=store(), old=create(old16,previousVersion,db,sizes,{id:verified.id});
  old.set('cast-right',0,{verdict:'accept'});
  old.setDrawing('Push-left',{axes:{...noAxes,thumb:'occluded'}});
  old.setGear('Clasp-left','index',{note:'Shorter',fit});
  const before=copy(old.exportData()), keys=[...db.values.keys()];
  const current=withHistory(db);
  assert.deepEqual(copy(current.exportData().clips.slice(0,16)),before.clips);
  assert.deepEqual(copy(current.exportData().drawings),before.drawings);
  assert.equal(db.values.size,keys.length+1);
  assert(![...db.values.keys()].some(k=>k.includes(milestone18)));
  for(const clip of withInvocation.slice(16))assert.deepEqual(copy(current.get(clip.id)),blank);
  current.set('invocation-left',null,{verdict:'fix'});
  const mid=create(old18,milestone18,store(),sizes,compatible);
  mid.set('single-right',1,{note:'Right hand'});
  current.importData(copy(mid.exportData()));
  current.importData(before);
  const restored=withHistory(db);
  assert.equal(restored.get('invocation-left').verdict,'fix');
  assert.equal(restored.get('single-right',1).note,'Right hand');
});

test('earlier review files cannot include later motions even when their frames are valid',()=>{
  const db=store(), target=withHistory(db);
  target.set('cast-left',0,{note:'Preserve'});
  const safe=copy(target.exportData()), archive=[...db.values];
  for(const [version,list] of [[previousVersion,old16],[milestone18,old18]]){
    const old=create(list,version,store(),sizes,{id:verified.id});
    old.set('cast-left',0,{note:'Must not leak'});
    for(const clip of withInvocation.slice(list.length)){
      const incoming=withHistory(store());
      incoming.set(clip.id,0,{verdict:'accept'});
      const data=copy(old.exportData());
      data.clips.push(copy(incoming.exportData().clips.find(c=>c.id===clip.id)));
      assert.throws(()=>target.importData(data),/Unknown animation/);
      assert.deepEqual(copy(target.exportData()),safe);
      assert.deepEqual([...db.values],archive);
    }
    const blocked=create(withInvocation,milestone20,store(),sizes,{...verified,compatibleTimelines:{}});
    assert.throws(()=>blocked.importData(old.exportData()),/different animation version/);
  }
});

// Original Invocation identity at each one-based boundary. Use synthetic times
// shared by all revisions to keep the test independent of the local export.
const initialInvocation = 'painted-forearms-v1-2806c28e2e27';
const spreadInvocation = 'painted-forearms-v1-c38911d9f7bf';
const continuousVersion = 'painted-forearms-v1-7949ce98d850';
const originalPhases = [
  [1,'Rest'],[4,'Turn · Grasp Reach'],[6,'Turn · Turn Edge'],[8,'Scoop · Turn Palm'],
  [13,'Cup · Palm Closing'],[17,'Invoke · Turn Palm'],[19,'Lift · Turn Palm'],
  [27,'Spread · Turn Palm'],[32,'Recoil · Turn Palm'],[37,'Recover · Turn Palm'],
  [46,'Recover · Turn Edge'],[48,'Recover · Grasp Reach'],[50,'Recover · Rest']
];
function invocationCatalog(stage) {
  const others=copy(old18);
  // Palm Closing remains a valid drawing for Undertow.
  for(const c of others.filter(c=>c.id.startsWith('undertow-')))c.frames[0].hands[0].pose='palm_closing';
  for(const c of others.filter(c=>c.id.startsWith('grasp-')))c.frames[0].hands[0].pose='grasp_reach';
  return [...others,...['left','right'].map(side=>({
    id:'invocation-'+side,side,title:'Invocation',
    frames:Array.from({length:55},(_,i)=>{
      const n=i+1;
      let title=originalPhases.findLast(([start])=>start<=n)[1];
      let marker=({4:'Turn',8:'Scoop',13:'Cup',17:'Invoke',19:'Lift',27:'Spread',32:'Recoil',37:'Recover'})[n]||'';
      if(stage!=='original' && n>=13 && n<=16){title='Dip · Turn Palm';marker=n===13?'Dip':''}
      if(stage==='lift' && (n===4||n===5))title='Turn · Rest';
      if(stage==='lift' && (n===48||n===49))title='Recover · Rest';
      if(stage==='spread'){
        if(n===25||n===26)title='Lift · Palm Spread';
        if(n>=27 && n<=31)title='Palm Spread';
        if(n===32||n===33)title='Recoil · Palm Spread';
      }
      const pose=title.split(' · ').at(-1).toLowerCase().replaceAll(' ','_');
      return {time:i*.03,duration:.03,marker,title,hands:[{pose,side}]};
    })
  }))];
}
const firstInvocation=invocationCatalog('original'), openInvocation=invocationCatalog('spread');
const openRevision={...verified,previousVersion:initialInvocation,replacedInvocation:initialInvocation,
  compatibleTimelines:{[initialInvocation]:firstInvocation.map(c=>c.id),...verified.compatibleTimelines}};
const openLibrary=db=>create(openInvocation,spreadInvocation,db,sizes,openRevision);

test('revised Invocation carries only text for both clips and all 110 frames, preserving shared art',()=>{
  const db=store(), old=create(firstInvocation,initialInvocation,db,sizes,verified);
  old.set('single-left',null,{verdict:'accept',note:'Keep single'});
  old.set('undertow-right',0,{verdict:'fix',note:'Existing palm'});
  for(const side of ['left','right']){
    const id='invocation-'+side;
    old.set(id,null,{verdict:'accept',note:side==='left'?'Open fingers':''});
    for(let i=0;i<55;i++)old.set(id,i,{verdict:i%2?'accept':'fix',note:i===13?'':side+' '+i});
    old.setDrawing('palm_closing-'+side,{verdict:'fix',axes:{...noAxes,thumb:'occluded'}});
    old.setGear('turn_palm-'+side,'cuff',{verdict:'accept',fit,note:side});
  }
  const snapshot=copy(old.exportData()), archive=[...db.values];
  const target=openLibrary(db), data=copy(target.exportData());
  assert(target.saved());
  assert.deepEqual(data.clips.slice(0,18),snapshot.clips.slice(0,18));
  for(const drawing of snapshot.drawings)
    assert.deepEqual(data.drawings.find(d=>d.id===drawing.id),drawing);
  for(const side of ['left','right']){
    const id='invocation-'+side;
    assert.deepEqual(copy(target.getDrawing('palm_spread-'+side)),blankDrawing);
    assert.deepEqual(copy(target.getGear('palm_spread-'+side,'cuff')),blankGear);
    assert.equal(target.get(id).note,old.get(id).note);
    assert.equal(target.get(id).verdict,'pending');
    for(let i=0;i<55;i++){
      assert.equal(target.get(id,i).verdict,'pending');
      assert.equal(target.get(id,i).note,old.get(id,i).note);
    }
    assert.deepEqual(copy(target.get(id,13)),blank);
    const marked=data.clips.find(c=>c.id===id).frames;
    assert.equal(marked.length,54);
    assert.equal(marked.find(f=>f.number===13).marker,'Dip');
    assert.equal(marked.find(f=>f.number===27).hands[0].pose,'palm_spread');
  }
  assert.deepEqual(copy(openLibrary(db).exportData()),data);
  target.set('invocation-left',null,{verdict:'fix'});
  target.set('invocation-right',26,{verdict:'accept'});
  target.importData(snapshot);
  const reopened=openLibrary(db);
  assert.equal(reopened.get('invocation-left').verdict,'fix');
  assert.equal(reopened.get('invocation-right',26).verdict,'accept');
  for(const [key,value] of archive)assert.equal(db.getItem(key),value);
});

test('the open library accepts all three previous releases but rejects new drawings and false frame identities',()=>{
  const db=store(), target=openLibrary(db);
  for(const [n,version] of [[16,previousVersion],[18,milestone18],[20,initialInvocation]]){
    const legacy=create(firstInvocation.slice(0,n),version,store(),sizes,{id:verified.id});
    legacy.set('jump',0,{verdict:'fix',note:version});
    if(n===20)legacy.set('invocation-left',12,{note:'Cup'});
    const original=copy(legacy.exportData());
    target.importData(original);
    assert.equal(target.get('jump',0).note,version);
    const safe=copy(target.exportData()), archive=[...db.values];
    const mutations=['left','right'].map(side=>d=>{
      d.drawings.push(safe.drawings.find(row=>row.id==='palm_spread-'+side));
    });
    if(n===20)for(const edit of [
      f=>f.title='Dip · Turn Palm',f=>f.time++,f=>f.duration++,f=>f.marker='Dip',
      f=>f.hands[0].side='right',f=>f.hands[0].pose='palm_spread',f=>f.number=42
    ])mutations.push(d=>edit(d.clips.find(c=>c.id==='invocation-left').frames[0]));
    for(const mutate of mutations){
      const bad=copy(original);
      bad.clips.find(c=>c.id==='jump').frames[0].note='Must not leak';
      mutate(bad);
      assert.throws(()=>target.importData(bad));
      assert.deepEqual(copy(target.exportData()),safe);
      assert.deepEqual([...db.values],archive);
    }
  }
});

const continuousInvocation=invocationCatalog('continuous');
const continuousRevision={...openRevision,previousVersion:spreadInvocation,retiredSpread:spreadInvocation,
  compatibleTimelines:{[spreadInvocation]:openInvocation.map(c=>c.id),...openRevision.compatibleTimelines}};
const continuousLibrary=db=>create(continuousInvocation,continuousVersion,db,sizes,continuousRevision);

test('continuous Invocation keeps frame notes and archives only the retired spread painting and its gear',()=>{
  const db=store(), old=openLibrary(db);
  old.set('single-left',0,{note:'Original',verdict:'accept'});
  old.setDrawing('turn_palm-left',{note:'Shared',verdict:'accept',axes:{...noAxes,index:'occluded'}});
  old.setGear('turn_palm-left','thumb',{note:'Correct ring',fit,verdict:'accept'});
  for(const side of ['left','right']){
    const id='invocation-'+side;
    old.set(id,null,{verdict:'fix',note:'Keep '+side});
    for(let i=0;i<55;i++)old.set(id,i,{verdict:'accept',note:i===27?'':side+' '+i});
    old.setDrawing('palm_spread-'+side,{verdict:'fix',note:'Retired',axes:{...noAxes,thumb:'occluded'}});
    old.setGear('palm_spread-'+side,'thumb',{fit:{...fit,dx:91},verdict:'fix',note:'Wrong thumb'});
  }
  const archive=[...db.values], snapshot=copy(old.exportData());
  const current=continuousLibrary(db), data=copy(current.exportData());
  assert(current.saved());
  assert.deepEqual(data.clips.slice(0,18),snapshot.clips.slice(0,18));
  assert.deepEqual(data.drawings,snapshot.drawings.filter(d=>d.pose!=='palm_spread'));
  assert.deepEqual(copy(current.getGear('turn_palm-right','thumb')),blankGear);
  for(const side of ['left','right']){
    const id='invocation-'+side;
    assert.throws(()=>current.getDrawing('palm_spread-'+side));
    assert.equal(current.get(id).note,'Keep '+side);
    assert.equal(current.get(id).verdict,'pending');
    for(let i=0;i<55;i++){
      assert.equal(current.get(id,i).verdict,'pending');
      assert.equal(current.get(id,i).note,old.get(id,i).note);
    }
    assert.deepEqual(copy(current.get(id,27)),blank);
    const marked=data.clips.find(c=>c.id===id).frames;
    assert.equal(marked.length,54);
    assert.equal(marked.find(f=>f.number===27).title,'Spread · Turn Palm');
    assert(marked.filter(f=>f.number>=8&&f.number<=45).every(f=>f.hands[0].pose==='turn_palm'));
  }
  current.set('invocation-left',null,{verdict:'accept'});
  current.set('invocation-right',26,{verdict:'fix'});
  current.importData(snapshot);
  const reopened=continuousLibrary(db);
  assert.equal(reopened.get('invocation-left').verdict,'accept');
  assert.equal(reopened.get('invocation-right',26).verdict,'fix');
  assert.deepEqual(copy(reopened.exportData().drawings),data.drawings);
  for(const [key,value] of archive)assert.equal(db.getItem(key),value);
});

test('only the spread release may reference its paintings, with the original title, hand and timing',()=>{
  const db=store(), current=continuousLibrary(db), spread=openLibrary(store());
  spread.set('invocation-left',26,{note:'Spread'});
  spread.setGear('palm_spread-left','thumb',{fit});
  const data=copy(spread.exportData()), before=copy(current.exportData()), saved=[...db.values];
  const painting=d=>d.drawings.find(row=>row.id==='palm_spread-left');
  const sample=d=>d.clips.find(row=>row.id==='invocation-left').frames[0];
  for(const mutate of [
    d=>sample(d).time++, d=>sample(d).marker='Lift', d=>sample(d).title='Spread · Turn Palm',
    d=>sample(d).hands[0].pose='turn_palm',d=>painting(d).side='right',
    d=>painting(d).gear.thumb.fit.dx=5000, d=>d.drawings.push(painting(d))
  ]){
    const bad=copy(data);
    mutate(bad);
    assert.throws(()=>current.importData(bad));
  }
  for(const version of [previousVersion,milestone18,initialInvocation,before.version])
    assert.throws(()=>current.importData({...data,version,clips:[],drawings:[painting(data)]}));
  assert.deepEqual(copy(current.exportData()),before);
  assert.deepEqual([...db.values],saved);
});

test('continuous palm reads older 16, 18 and original 20 snapshots directly and prefers the latest',()=>{
  const db=store();
  for(const [n,version] of [[16,previousVersion],[18,milestone18],[20,initialInvocation]]){
    const old=create(firstInvocation.slice(0,n),version,db,sizes,{id:verified.id});
    old.set('jump',1,{verdict:'accept',note:version});
    if(n===20)old.set('invocation-right',12,{note:'From Cup',verdict:'fix'});
    const separate=store();
    for(const [key,value] of db.values)separate.setItem(key,value);
    const migrated=continuousLibrary(separate);
    assert.equal(migrated.get('jump',1).note,version);
    assert.equal(migrated.get('jump',1).verdict,'accept');
    if(n===20){
      assert.equal(migrated.get('invocation-right',12).note,'From Cup');
      assert.equal(migrated.get('invocation-right',12).verdict,'pending');
    }
  }
  const spread=openLibrary(db);
  spread.set('jump',1,{note:'',verdict:'pending'});
  spread.set('invocation-right',12,{note:'From Dip',verdict:'accept'});
  const migrated=continuousLibrary(db);
  assert.deepEqual(copy(migrated.get('jump',1)),blank);
  assert.equal(migrated.get('invocation-right',12).note,'From Dip');
  assert.equal(migrated.get('invocation-right',12).verdict,'pending');
});

const liftedInvocation=invocationCatalog('lift');
const liftRevision={...continuousRevision,previousVersion:continuousVersion,previousInvocation:continuousVersion,
  compatibleTimelines:{[continuousVersion]:continuousInvocation.map(c=>c.id),...continuousRevision.compatibleTimelines}};
const liftLibrary=db=>create(liftedInvocation,'lift',db,sizes,liftRevision);

test('Invocation lift migrates all prior releases without moving any drawing or ring onto Rest',()=>{
  const db=store();
  for(const [version,list] of [
    [previousVersion,firstInvocation.slice(0,16)], [milestone18,firstInvocation.slice(0,18)],
    [initialInvocation,firstInvocation], [spreadInvocation,openInvocation], [continuousVersion,continuousInvocation]
  ]){
    const old=create(list,version,db,sizes,{id:verified.id});
    old.set('jump',1,{verdict:'accept',note:version});
    for(const side of ['left','right']){
      const drawing='grasp_reach-'+side;
      old.setDrawing(drawing,{verdict:'fix',note:'Fingers',axes:{...noAxes,thumb:'occluded'}});
      old.setGear(drawing,'thumb',{fit,verdict:'accept'});
      if(list.length!==20)continue;
      const id='invocation-'+side;
      old.set(id,null,{verdict:'fix',note:version});
      for(let i=0;i<55;i++)old.set(id,i,{verdict:'accept',note:side+' '+(i+1)});
    }
    const archive=[...db.values], separate=store();
    for(const [key,value] of archive)separate.setItem(key,value);
    const now=liftLibrary(separate), saved=copy(now.exportData());
    assert(now.saved());
    assert.equal(now.get('jump',1).note,version);
    assert.equal(now.get('jump',1).verdict,'accept');
    for(const side of ['left','right']){
      const drawing='grasp_reach-'+side;
      assert.deepEqual(copy(now.getDrawing(drawing)),copy(old.getDrawing(drawing)));
      assert.deepEqual(copy(now.getGear(drawing,'thumb')),copy(old.getGear(drawing,'thumb')));
      assert.deepEqual(copy(now.getDrawing('rest-'+side)),blankDrawing);
      assert.deepEqual(copy(now.getGear('rest-'+side,'thumb')),blankGear);
      const clip=saved.clips.find(c=>c.id==='invocation-'+side);
      assert.equal(clip.verdict,'pending');
      assert.equal(clip.note,list.length===20?version:'');
      assert.equal(clip.frames.length,list.length===20?55:0);
      for(const f of clip.frames){
        assert.equal(f.verdict,'pending');
        assert.equal(f.note,side+' '+f.number);
        if([4,5,48,49].includes(f.number)){
          assert.equal(f.title,f.number<6?'Turn · Rest':'Recover · Rest');
          assert.deepEqual(f.hands,[{side,pose:'rest'}]);
          assert.equal(f.marker,f.number===4?'Turn':'');
        }
      }
    }
    assert.deepEqual(copy(liftLibrary(separate).exportData()),saved);
    for(const [key,value] of archive)assert.equal(separate.getItem(key),value);
  }
});

test('Invocation lift validates the original transition and preserves fresh votes on reimport',()=>{
  const prior=continuousLibrary(store()), db=store(), current=liftLibrary(db);
  prior.set('invocation-right',null,{verdict:'fix',note:'Raise wrist'});
  prior.set('invocation-right',47,{verdict:'accept',note:'Thumb'});
  current.set('invocation-right',null,{verdict:'accept'});
  current.set('invocation-right',47,{verdict:'fix'});
  const snapshot=copy(prior.exportData());
  current.importData(snapshot);
  const restored=liftLibrary(db);
  assert.equal(restored.get('invocation-right').verdict,'accept');
  assert.equal(restored.get('invocation-right').note,'Raise wrist');
  assert.equal(restored.get('invocation-right',47).verdict,'fix');
  assert.equal(restored.get('invocation-right',47).note,'Thumb');
  const before=copy(current.exportData()), persisted=[...db.values];
  for(const edit of [f=>f.title='Recover · Rest',f=>f.hands[0].pose='rest',f=>f.marker='Recover',f=>f.time++]){
    const bad=copy(snapshot), clip=bad.clips.find(c=>c.id==='invocation-right');
    clip.note='Must not leak';
    edit(clip.frames[0]);
    assert.throws(()=>current.importData(bad),/Frame 48/);
    assert.deepEqual(copy(current.exportData()),before);
    assert.deepEqual([...db.values],persisted);
  }
});

const firstSnap='painted-forearms-v1-57f072d54650';
const registeredSnap='painted-forearms-v1-ca9961ca311e';
const beforeSnap='painted-forearms-v1-2dc8d3da5422';
const snapClips=['left','right'].map(side=>({
  id:'snap-'+side,title:'Snap',side,
  frames:Array.from({length:22},(_,i)=>{
    const pose=i<3 || i>=17?'rest':i<11?'snap_press':'snap_strike';
    const marker=({3:'Press',8:'Tension',11:'Snap',13:'Recoil',17:'Recover'})[i] || '';
    return {title:pose,time:i*.04,duration:.04,marker,hands:[{side,pose}]};
  })
}));
const snapLibrary=[...liftedInvocation,...snapClips];
const snapRevision={...liftRevision,previousSnap:firstSnap,registeredSnap,previousVersion:registeredSnap,
  compatibleTimelines:{[registeredSnap]:snapLibrary.map(c=>c.id),[firstSnap]:snapLibrary.map(c=>c.id),
    [beforeSnap]:liftedInvocation.map(c=>c.id),
    ...liftRevision.compatibleTimelines}};
const revisedSnap=db=>create(snapLibrary,'corrected-snap',db,
  {...sizes,'snap_strike-left':[40,40],'snap_strike-right':[40,40]},snapRevision);

test('only the two Snap decisions and Strike samples, drawings and fits require new review',()=>{
  const db=store(), old=create(snapLibrary,firstSnap,db,sizes,{id:snapRevision.id});
  old.set('invocation-left',12,{verdict:'accept',note:'Dip'});
  const axes={...noAxes,thumb:{from:[3,3],to:[80,60]}};
  for(const {id,side,frames} of snapClips){
    old.set(id,null,{verdict:'fix',note:id});
    frames.forEach((f,i)=>old.set(id,i,{verdict:'accept',note:id+' '+i}));
    for(const pose of ['rest','snap_press','snap_strike']){
      const drawing=pose+'-'+side;
      old.setDrawing(drawing,{verdict:'accept',axes,note:drawing});
      old.setGear(drawing,'thumb',{fit,verdict:'fix',note:'Adjust '+drawing});
      old.setGear(drawing,'cuff',{fit,verdict:'accept'});
    }
  }
  const archive=[...db.values], now=revisedSnap(db);
  assert(now.saved());
  assert.deepEqual(copy(now.get('invocation-left',12)),copy(old.get('invocation-left',12)));
  for(const {id,side,frames} of snapClips){
    assert.deepEqual(copy(now.get(id)),{...old.get(id),verdict:'pending'});
    frames.forEach((frame,i)=>{
      const vote=frame.hands[0].pose==='snap_strike'?'pending':'accept';
      assert.deepEqual(copy(now.get(id,i)),{...old.get(id,i),verdict:vote});
    });
    for(const pose of ['rest','snap_press']){
      const drawing=pose+'-'+side;
      assert.deepEqual(copy(now.getDrawing(drawing)),copy(old.getDrawing(drawing)));
      for(const slot of ['thumb','cuff'])
        assert.deepEqual(copy(now.getGear(drawing,slot)),copy(old.getGear(drawing,slot)));
    }
    const strike='snap_strike-'+side;
    assert.deepEqual(copy(now.getDrawing(strike)),{...old.getDrawing(strike),verdict:'pending',axes:noAxes});
    assert.deepEqual(copy(now.getGear(strike,'thumb')),{...old.getGear(strike,'thumb'),verdict:'pending',fit:null});
    assert.deepEqual(copy(now.getGear(strike,'cuff')),blankGear);
  }
  assert.deepEqual(copy(revisedSnap(db).exportData()),copy(now.exportData()));
  for(const [key,value] of archive)assert.equal(db.getItem(key),value);

  const strike='snap_strike-left', freshAxes={...noAxes,index:'occluded'}, freshFit={...fit,dx:1};
  now.set('snap-left',null,{verdict:'accept'});
  now.set('snap-left',11,{verdict:'fix'});
  now.setDrawing(strike,{axes:freshAxes,verdict:'fix'});
  now.setGear(strike,'thumb',{fit:freshFit,verdict:'accept'});
  now.importData(copy(old.exportData()));
  const restored=revisedSnap(db);
  assert.equal(restored.get('snap-left').verdict,'accept');
  assert.equal(restored.get('snap-left',11).verdict,'fix');
  assert.deepEqual(copy(restored.getDrawing(strike)).axes,freshAxes);
  assert.equal(restored.getDrawing(strike).verdict,'fix');
  assert.deepEqual(copy(restored.getGear(strike,'thumb')).fit,freshFit);
  assert.equal(restored.getGear(strike,'thumb').verdict,'accept');
});

test('Snap artwork with matching registration keeps gear, traces and notes but reopens Strike votes',()=>{
  const db=store();
  const early=create(snapLibrary,firstSnap,db,sizes,{id:snapRevision.id});
  early.set('jump',1,{verdict:'fix',note:'Archived only'});
  const prior=create(snapLibrary,registeredSnap,db,sizes,{id:snapRevision.id});
  const axes={index:{from:[1,3],to:[15,22]},middle:'occluded',thumb:null};
  for(const {id,side,frames} of snapClips){
    prior.set(id,null,{verdict:'accept',note:id});
    frames.forEach((f,i)=>prior.set(id,i,{verdict:'fix',note:id+' '+i}));
    const strike='snap_strike-'+side;
    prior.setDrawing(strike,{axes,note:strike,verdict:'fix'});
    prior.setGear(strike,'index',{fit,verdict:'accept',note:'Ring'});
    prior.setGear(strike,'cuff',{fit:{...fit,dx:9}});
    prior.setGear(strike,'middle',{verdict:'fix',note:'Hidden finger'});
    prior.setDrawing('snap_press-'+side,{verdict:'accept',note:'Press'});
  }
  const archive=[...db.values], snapshot=copy(prior.exportData()), now=revisedSnap(db);
  assert(now.saved());
  assert.deepEqual(copy(now.get('jump',1)),blank);
  for(const {id,side,frames} of snapClips){
    assert.deepEqual(copy(now.get(id)),{...prior.get(id),verdict:'pending'});
    frames.forEach((f,i)=>{
      const verdict=f.hands[0].pose==='snap_strike'?'pending':'fix';
      assert.deepEqual(copy(now.get(id,i)),{...prior.get(id,i),verdict});
    });
    const strike='snap_strike-'+side;
    assert.deepEqual(copy(now.getDrawing(strike)),{...copy(prior.getDrawing(strike)),verdict:'pending'});
    assert.deepEqual(copy(now.getDrawing('snap_press-'+side)),copy(prior.getDrawing('snap_press-'+side)));
    for(const slot of ['index','middle','thumb','cuff'])
      assert.deepEqual(copy(now.getGear(strike,slot)),copy(prior.getGear(strike,slot)));
  }
  const imported=revisedSnap(store());
  imported.importData(snapshot);
  assert.deepEqual(copy(imported.exportData()),copy(now.exportData()));
  now.set('snap-left',12,{verdict:'accept'});
  now.setDrawing('snap_strike-left',{verdict:'accept'});
  now.importData(snapshot);
  const reopened=revisedSnap(db);
  assert.equal(reopened.get('snap-left',12).verdict,'accept');
  assert.equal(reopened.getDrawing('snap_strike-left').verdict,'accept');
  for(const [key,value] of archive)assert.equal(db.getItem(key),value);
});

test('adding Ward preserves every pre-Ward decision and never accepts Ward reviews under older keys',()=>{
  const release='painted-forearms-v1-488a2834a747';
  const wards=['left','right'].map(side=>({id:'ward-'+side,side,title:'Ward',frames:[
    {time:0,duration:.1,title:'Raise',marker:'Raise',hands:[{side,pose:'rest'}]},
    {time:.1,duration:.1,title:'Ward',marker:'Ward',hands:[{side,pose:'turn_palm'}]}
  ]}));
  const current=[...snapLibrary,...wards];
  const revision={...snapRevision,compatibleTimelines:{
    [release]:snapLibrary.map(c=>c.id),...snapRevision.compatibleTimelines
  }};
  const open=db=>create(current,'with-ward',db,sizes,revision);
  const db=store(), old=create(snapLibrary,release,db,sizes,snapRevision);
  for(const {id,frames} of snapLibrary){
    old.set(id,null,{verdict:'accept',note:id});
    old.set(id,frames.length-1,{verdict:'fix',note:'Last '+id});
  }
  for(const {id} of old.exportData().drawings){
    old.setDrawing(id,{verdict:'accept',note:id,axes:{...noAxes,index:'occluded'}});
    old.setGear(id,'thumb',{fit,verdict:'fix',note:'Thumb '+id});
  }
  const archive=[...db.values], snapshot=copy(old.exportData());
  const now=open(db), saved=copy(now.exportData());
  assert(now.saved());
  assert.equal(saved.clips.length,24);
  assert.deepEqual(saved.clips.filter(c=>!c.id.startsWith('ward-')),snapshot.clips);
  assert.deepEqual(saved.drawings,snapshot.drawings);
  for(const {id} of wards){
    assert.deepEqual(copy(now.get(id)),blank);
    assert.deepEqual(copy(now.get(id,1)),blank);
  }
  const imported=open(store());
  imported.importData(snapshot);
  assert.deepEqual(copy(imported.exportData()),saved);
  now.set('ward-right',1,{verdict:'accept',note:'Ward only'});
  const annotated=copy(now.exportData());
  for(const version of Object.keys(revision.compatibleTimelines)){
    const forged={...snapshot,version,clips:[annotated.clips.find(c=>c.id==='ward-right')]};
    assert.throws(()=>now.importData(forged),/Unknown animation/);
  }
  assert.deepEqual(copy(open(db).exportData()),annotated);
  for(const [key,value] of archive)assert.equal(db.getItem(key),value);
});

test('the Ward seal keeps Push notes, reopens just the two Ward motions and starts with clean drawings',()=>{
  const previousWard='painted-forearms-v1-c408f7d4b8d2';
  const shared=copy(snapLibrary);
  for(const clip of shared.filter(c=>/^sustained-(left|right)$/.test(c.id)))
    clip.frames[1].hands[0].pose='push';
  function library(guard){
    return [...shared,...['left','right'].map(side=>{
      let phase='';
      const frames=Array.from({length:57},(_,i)=>{
        const marker=({4:'Raise',10:'Ward',14:'Hold',44:'Lower',53:'Recover'})[i+1]||'';
        if(marker)phase=marker;
        const pose=i<3||i>=52?'rest':guard?'ward_seal':'push';
        const name={rest:'Rest',push:'Push',ward_seal:'Ward Seal'}[pose];
        const title=!phase||name.endsWith(phase)?name:phase+' · '+name;
        return {time:i/30,duration:1/30,title,marker,hands:[{side,pose}]};
      });
      return {id:'ward-'+side,title:'Ward',side,frames};
    })];
  }
  const before=library(false), current=library(true), db=store();
  const revision={...snapRevision,previousWard,compatibleTimelines:{
    [previousWard]:before.map(c=>c.id),...snapRevision.compatibleTimelines
  }};
  const open=storage=>create(current,'sealed-ward',storage,sizes,revision);
  const old=create(before,previousWard,db,sizes,{id:revision.id});
  for(const {id,frames} of before){
    old.set(id,null,{verdict:'fix',note:id});
    if(id.startsWith('ward-'))
      frames.forEach((f,i)=>old.set(id,i,{verdict:'accept',note:id+' #'+(i+1)}));
    else old.set(id,0,{verdict:'accept',note:'Stable'});
  }
  for(const {id} of old.exportData().drawings){
    old.setDrawing(id,{verdict:'accept',note:id,axes:{...noAxes,thumb:'occluded'}});
    old.setGear(id,'index',{verdict:'fix',fit,note:'Band'});
  }
  const snapshot=copy(old.exportData()), archive=[...db.values], now=open(db);
  const migrated=copy(now.exportData());
  assert(now.saved());
  assert.deepEqual(migrated.clips.slice(0,22),snapshot.clips.slice(0,22));
  assert.deepEqual(migrated.drawings.filter(d=>!d.pose.startsWith('ward_')),snapshot.drawings);
  for(const {id,frames,side} of current.slice(22)){
    assert.deepEqual(copy(now.get(id)),{...old.get(id),verdict:'pending'});
    frames.forEach((f,i)=>assert.deepEqual(copy(now.get(id,i)),{...old.get(id,i),verdict:'pending'}));
    assert.deepEqual(copy(now.getDrawing('ward_seal-'+side)),blankDrawing);
    assert.deepEqual(copy(now.getGear('ward_seal-'+side,'index')),blankGear);
  }
  const imported=open(store());
  imported.importData(snapshot);
  assert.deepEqual(copy(imported.exportData()),migrated);
  now.set('ward-left',null,{verdict:'accept'});
  now.set('ward-left',9,{verdict:'fix'});
  now.importData(snapshot);
  assert.equal(open(db).get('ward-left').verdict,'accept');
  assert.equal(open(db).get('ward-left',9).verdict,'fix');
  for(const [key,value] of archive)assert.equal(db.getItem(key),value);
  const safe=copy(now.exportData()), forged=copy(snapshot);
  forged.drawings.push(migrated.drawings.find(d=>d.pose==='ward_seal'));
  assert.throws(()=>now.importData(forged),/Drawing does not match/);
  for(const change of [f=>f.title='Ward · Ward Seal',f=>f.hands[0].pose='ward_seal',f=>f.time++,f=>f.marker='']){
    const bad=copy(snapshot);
    bad.clips[0].note='Must not leak';
    change(bad.clips.find(c=>c.id==='ward-left').frames[9]);
    assert.throws(()=>now.importData(bad),/Frame 10/);
  }
  assert.deepEqual(copy(open(db).exportData()),safe);
});

// A repaint is not a new game clock. Old annotations and equipment still
// identify the same pose and frame, but approvals belong to the old art.
test('painted rig maps every old finger axis once and retains notes, settings and undo',()=>{
  const read=name=>readFileSync(new URL('../tools/hand_axes/'+name,import.meta.url),'utf8');
  const priorFits=JSON.parse(read('prior-fits.json')), fittings=JSON.parse(read('pose-fits.json'));
  const all=Object.keys(fittings);
  const drawingSizes=Object.fromEntries(all.map(id=>[id,[1254,1254]]));
  const map=vm.runInNewContext(read('pose-source.js')+'\nreprojectAxes',{priorFits,fittings,drawingSizes});
  assert.equal(all.length,30);
  function axes(source,id){
    return Object.fromEntries(['index','middle','thumb'].map(name=>{
      const {from,to}=source[id][name];
      return [name,{from,to}];
    }));
  }
  for(const id of all){
    const remapped=map(id,axes(priorFits,id)), expected=axes(fittings,id);
    for(const f of Object.keys(expected))for(const end of ['from','to'])for(let i=0;i<2;i++)
      assert.ok(Math.abs(remapped[f][end][i]-expected[f][end][i])<.00001,id+' '+f);
  }
  const id='rest-left', slot='middle@iron', db=store();
  const c=[{id:'walk',title:'Walk',side:'both',frames:[{...frames[0],hands:['left','right'].map(side=>({pose:'rest',side}))}]}];
  const previousPaint='undertow-v2-gear-ede1c69ade68';
  const revision={id:'painted-rig-v1',previousPaint,reprojectAxes:map};
  const next=()=>withOutfits(c,'same',db,drawingSizes,revision);
  const old=withOutfits(c,'same',db,{}, {id:previousPaint});
  old.set('walk',null,{verdict:'accept',note:'Pace'});
  old.set('walk',0,{verdict:'accept',note:'Timing'});
  old.setDrawing(id,{verdict:'accept',note:'Ring seat',axes:{...axes(priorFits,id),index:'occluded'}});
  old.setGear(id,slot,{verdict:'accept',note:'Keep',fit});
  old.setCuffPair(id,'raven','manacle',-1);
  old.setModelFit('iron',fit);
  old.applyMirror([{id,slot:'cuff@manacle',before:null,fit}]);
  const backup=[...db.values], current=next();
  assert.ok(current.saved());
  assert.equal(current.get('walk').verdict,'pending');
  assert.equal(current.get('walk',0).verdict,'pending');
  assert.equal(current.get('walk',0).note,'Timing');
  assert.equal(current.getDrawing(id).verdict,'pending');
  assert.equal(current.getGear(id,slot).verdict,'pending');
  assert.equal(current.getGear(id,slot).note,'Keep');
  assert.equal(current.getDrawing(id).axes.index,'occluded');
  assert.deepEqual(copy(current.getDrawing(id).axes.thumb),axes(fittings,id).thumb);
  assert.deepEqual(copy(current.getModelFit('iron')),fit);
  assert.deepEqual(copy(current.getGear(id,slot).fit),fit);
  assert.equal(current.getCuffPair(id,'raven','manacle'),-1);
  current.set('walk',0,{verdict:'fix'});
  const fresh=next();
  assert.deepEqual(copy(fresh.getDrawing(id).axes),copy(current.getDrawing(id).axes));
  assert.deepEqual(copy(fresh.mirrorUndo()),{count:1,skipped:0});
  assert.equal(fresh.getGear(id,'cuff@manacle').fit,null);
  fresh.importData(copy(old.exportData()));
  assert.equal(fresh.get('walk',0).verdict,'fix');
  for(const [key,value] of backup)assert.equal(db.values.get(key),value);
});
