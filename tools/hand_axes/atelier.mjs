// Package the painted Bare library and its optional equipment for Hand Atelier.
// The old axis viewer has its own packager and untouched storage namespace.
import fs from 'node:fs';
import { retroBundle } from './retro-build.mjs';
import { gameProfile } from './game-video.mjs';
import { createHash } from 'node:crypto';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(here, '../..');
const lib = path.join(root, 'lab/hand_library');
const out = path.join(root, 'proof/hand_axes');
const read = f => fs.readFileSync(f, 'utf8');
const digest = data => createHash('sha256').update(data).digest('hex');
// The old timeline namespace identifies the samples and their review IDs.
// Only the new 15 paintings feed the live renderer.
const manifest = {version:'painted-forearms-v1'};
const input = JSON.parse(read(path.join(out,'clips.json')));
const rig = JSON.parse(read(path.join(lib,'painted_rig/poses.json')));
if(rig.side!=='left'||rig.frames.length!==15||String(rig.size)!=='1254,1254')throw Error('Incorrect painted rig manifest');
const assets = {}, drawingSizes = {}, unused = new Set();
for (const {pose,file,sha256} of rig.frames) {
  if(!/^[a-z_]+$/.test(pose) || path.basename(file)!==file || !file.endsWith('_L.png') || assets[pose+'-left'])
    throw Error('Invalid pose '+pose);
  const png = fs.readFileSync(path.join(lib,'painted_rig',file));
  const size = [png.readUInt32BE(16),png.readUInt32BE(20)];
  if(digest(png)!==sha256 || String(size)!==String(rig.size) || png[25]!==6)
    throw Error('Wrong hand artwork, size or alpha '+file);
  const uri='data:image/png;base64,'+png.toString('base64');
  for(const side of ['left','right']){
    const id=pose+'-'+side;
    assets[id]=uri;
    drawingSizes[id]=size;
    unused.add(id);
  }
}
// Signature metadata for old releases. None of their artwork is loaded.
const revised = ['turn_edge','turn_palm','palm_closed'].flatMap(p=>['left','right'].map(side=>({id:p+'-'+side})));
const snap=JSON.parse(read(path.join(lib,'snap/snap.json'))).frames;
const ward=JSON.parse(read(path.join(lib,'ward/ward.json'))).frames;
const slots=['cuff','middle','index','thumb'];
const fits=JSON.parse(read(path.join(here,'pose-fits.json')));
const priorFits=JSON.parse(read(path.join(here,'prior-fits.json')));
if (Object.keys(fits).length!==30) throw Error('Expected 30 sets of fittings');
for(const [id,size] of Object.entries(drawingSizes)){
  const row=fits[id];
  if(row?.order && row.order.slice().sort().join()!==slots.slice().sort().join())throw Error('Invalid slot order '+id);
  for(const name of slots){
    const f=row?.[name];
    const valid=p=>Array.isArray(p)&&p.length===2&&p.every((v,i)=>Number.isFinite(v)&&v>=0&&v<=size[i]);
    if(!f || !valid(f.from)||!valid(f.to)||String(f.from)===String(f.to)||
       ![f.roll,f.tilt,f.t,f.radius].every(Number.isFinite)||f.t<0||f.t>1||f.radius<=0||
       typeof f.hidden!=='boolean'||(f.clip&&(!f.clip.every(valid)||f.clip.length<3))) throw Error('Bad fit '+id+' '+name);
  }
}
const ornaments = Object.fromEntries(['domani','vesper','rings','cuffs','ringmore','cuffmore','ringLegendA','ringLegendB','cuffLegendA'].map(name=>[name,
  'data:image/png;base64,'+fs.readFileSync(path.join(root,'lab/ring/art',name+'.png')).toString('base64')]));
const robeSources = Object.fromEntries(['ragged','vespers'].map(name=>[name,
  'data:image/png;base64,'+fs.readFileSync(path.join(root,'lab/robes/art',name+'.png')).toString('base64')]));
const wideSources = Object.fromEntries(['raven','shroud','choir','moth','pelt'].map(name=>[name,
  'data:image/png;base64,'+fs.readFileSync(path.join(root,'lab/robes/wide',name+'.png')).toString('base64')]));
const vestSources = Object.fromEntries(['linen','hide','ash','braid','veil','hunt','quill','choircloth','penance','ritual','briar','brocade','relic','legendA','legendB','legendC','legendD','legendE','legendF','legendG','legendH','legendI'].map(name=>[name,
  'data:image/png;base64,'+fs.readFileSync(path.join(root,'lab/robes/wide/sheets',name.startsWith('legend')?'':'native',name+'.png')).toString('base64')]));
const order = ['idle-both','idle-left','idle-right','charge','cast-left','cast-right',
  'single-left','single-right','sustained-left','sustained-right',
  'grasp-left','grasp-right','undertow-left','undertow-right','invocation-left','invocation-right',
  'snap-left','snap-right','ward-left','ward-right','walk','run','jump','sustained-both'];
const clips = input.slice().sort((a,b)=>order.indexOf(a.id)-order.indexOf(b.id));
if (clips.length!==order.length || clips.some((c,i)=>c.id!==order[i])) throw Error('Unexpected animation list.');
// Reviews identify named drawings at fixed times. Wrist positions may be
// retuned without invalidating those identities. Keep the compatible key
// for the existing timeline, and give any changes to its times a new key.
const timeline = clips.map(c=>[c.id,c.side,c.title,c.frames.map(f=>
  [f.time,f.duration,f.marker,f.title,f.hands.map(h=>[h.side,h.pose])])]);
const signatureWithSnap = rows => digest(JSON.stringify([rows,snap])).slice(0,12);
const signature = digest(JSON.stringify([timeline,snap,ward])).slice(0,12);
const version = manifest.version + '-' + signature;
// Recover reviews newest first. Only include a release if its own subset
// of clip IDs, markers, paintings and timestamps still matches exactly.
const compatibleTimelines = {};
function includeRelease(rows, expected, published=expected) {
  if (digest(JSON.stringify(rows)).slice(0,12)!==expected) return null;
  const key = manifest.version + '-' + published;
  compatibleTimelines[key] = rows.map(([id])=>id);
  return key;
}
// Match the old open-hand release only if both Ward clocks, every shared
// timeline and the Snap registrations still match their published signature.
const pushWard=timeline.map(row=>{
  const [id,side,name,frames]=row;
  if(!id.startsWith('ward-'))return row;
  let phase='';
  return [id,side,name,frames.map(([t,d,marker])=>{
    if(marker)phase=marker;
    const pose=phase && phase!=='Recover'?'Push':'Rest';
    return [t,d,marker,phase ? phase+' · '+pose : pose,[[side,pose.toLowerCase()]]];
  })];
});
const previousWard=signatureWithSnap(pushWard)==='c408f7d4b8d2'
  ? includeRelease(pushWard,'1fd4667ee5a5','c408f7d4b8d2') : null;
const beforeWard=timeline.filter(([id])=>!id.startsWith('ward-'));
if (signatureWithSnap(beforeWard)==='488a2834a747')
  includeRelease(beforeWard,'4d41e2f1e2a8','488a2834a747');
// In the second Snap release only the two Strike images differ. Verify Press
// and all four registrations before keeping its traces and equipment edits.
const snapRegistration = snap.map(({id,sha256,...slots})=>
  [id,id.startsWith('snap_strike-')?null:sha256,slots]);
const registeredSnap = digest(JSON.stringify(snapRegistration)).startsWith('98ca26d4fa59')
  ? includeRelease(beforeWard,'4d41e2f1e2a8','ca9961ca311e') : null;
// The first release also changed the Strike registration. Only notes carry over.
const previousSnap=includeRelease(beforeWard,'4d41e2f1e2a8','57f072d54650');
const beforeSnap=beforeWard.filter(([id])=>!id.startsWith('snap-'));
includeRelease(beforeSnap,'2dc8d3da5422');
// v1–3 inserted Grasp Reach going into and out of the turn. Reconstruct
// the four entries solely to validate the signatures of older reviews.
const withReach = beforeSnap.map(row=>{
  const [id,side,name,frames]=row;
  if (!id.startsWith('invocation-')) return row;
  return [id,side,name,frames.map((frame,i)=>{
    if (![4,5,48,49].includes(i+1)) return frame;
    const [t,d,marker,title,hands]=frame;
    if (hands[0][1]!=='rest' || !title.endsWith(' · Rest')) throw Error('Re-export '+id+' #'+(i+1));
    return [t,d,marker,title.replace(' · Rest',' · Grasp Reach'),[[side,'grasp_reach']]];
  })];
});
const previousInvocation = includeRelease(withReach,'7949ce98d850');
// v2 has the same clock, with Palm Spread at #25–33. Only import notes
// on that exact timeline. The retired drawings and their fits stay in v2.
const retiredSpread = includeRelease(withReach,'7949ce98d850','c38911d9f7bf');
// v1 used Cup in place of Dip.
const firstInvocation = withReach.map(row=>{
  const [id,side,name,frames]=row;
  if (!id.startsWith('invocation-')) return row;
  return [id,side,name,frames.map(([t,d,marker,title,hands])=>{
    if (t>=.36 && t<.485) return [t,d,marker?'Cup':'','Cup · Palm Closing',[[side,'palm_closing']]];
    return [t,d,marker,title,hands];
  })];
});
const replacedInvocation = includeRelease(firstInvocation,'2806c28e2e27');
const previousTimeline = beforeSnap.filter(([id])=>!id.startsWith('invocation-'));
const previousVersion = includeRelease(previousTimeline,'1032104c59c9');
includeRelease(previousTimeline.filter(([id])=>!id.startsWith('single-')),'fede1b03bf6b','6df5f5bc900a');
const motionRevision = digest(JSON.stringify(clips)).slice(0,12);
const substitutions = [];
for (const side of ['left','right']) {
  const clip = clips.find(c=>c.id==='undertow-'+side);
  for (const [i,frame] of clip.frames.entries()) {
    const [hand]=frame.hands;
    const lifted=(frame.time>=.15 && frame.time<1.759) || (frame.time>=1.99 && frame.time<2.055);
    if (frame.hands.length!==1 || hand.side!==side || Object.keys(hand.bones).length ||
        (lifted && hand.pose!=='turn_palm')) throw Error('Invalid Bare painting for '+clip.id+' #'+(i+1));
  }
  for (const number of [3,4,70,71]) {
    const frame = clip.frames[number-1];
    if (frame.hands.length!==1 || frame.hands[0].pose!=='grasp_reach' || frame.hands[0].side!==side ||
        !frame.title.endsWith('Grasp Reach')) throw Error('Re-export Bare motion for '+clip.id+' #'+number);
    substitutions.push([clip.id,number,frame.hands[0].pose]);
  }
}
const vigilSource='data:image/png;base64,'+fs.readFileSync(path.join(root,'lab/robes/wide/adder-eye.png')).toString('base64');
const artRevision = rig.version;
let nFrames = 0;
for (const clip of clips) {
  if (!clip.frames.length) throw Error(clip.id);
  let stop = 0;
  for (const f of clip.frames) {
    if (!(f.duration>0) || Math.abs(f.time-stop)>.0001 ||
        f.hands.map(h=>h.side).sort().join()!==(clip.side==='both'?'left,right':clip.side)) throw Error('Invalid timeline ' + clip.id);
    stop = f.time + f.duration;
    for (const h of f.hands) {
      const key=h.pose+'-'+h.side;
      if (!assets[key] || h.matrix.length!==6 || !h.matrix.every(Number.isFinite) ||
          !Object.values(h.bones).every(Number.isFinite)) throw Error('Invalid frame ' + key);
      unused.delete(key);
    }
    nFrames++;
  }
}
if (unused.size || Object.keys(assets).length!==30) throw Error('Missing artwork ' + [...unused].join());
const code = n => read(path.join(here,n));
const gameFrames=JSON.parse(read(path.join(out,'game-preview.json')));
const gameClips=clips.filter(c=>!['idle-left','idle-right'].includes(c.id))
  .map(c=>gameFrames.find(g=>g.id===c.id));
if(gameClips.length!==22||gameClips.some(c=>!c?.frames.length||c.side!==clips.find(s=>s.id===c.id).side||c.frames.some(f=>
  f.hands.map(h=>h.side).join(',')!=='left,right' ||
  f.hands.some(h=>!Number.isFinite(h.stance)||!assets[h.pose+'-'+h.side]))))
  throw Error('Run tools/hand_axes/game_preview.gd to refresh paired samples.');
const handRanges={};
for(const name of ['Height','Angle','Spacing']){
  const section=read(path.join(root,'game/ui/hud/UI_HandSettings.tscn')).split('[node name="'+name+'"')[1].split('[node')[0];
  handRanges[name.toLowerCase()]=['min_value','max_value'].map(k=>Number(section.split(k+' = ')[1].split('\n')[0]));
}
const previewData={profile:gameProfile(root),handRanges,clips:gameClips};
// The older ink paths are tied to the old silhouettes. Respect the new
// painted lines and apply only the edge-aware pass to unlit contours.
const ink = Object.fromEntries(Object.keys(assets).map(id=>[id,[]]));
const contours=code('shadow-ink.js').replaceAll('\r\n','\n');
const poseSource=code('pose-source.js').replaceAll('\r\n','\n');
const inkRevision=digest(JSON.stringify(rig.frames.map(f=>f.sha256))+contours+poseSource).slice(0,12);
const leftImages=Object.fromEntries(Object.entries(assets).filter(([id])=>id.endsWith('-left')));
// The original 19 views stay behind an explicit archive link. The same
// origin lets an existing file:// user recover the original tracing key.
const archive = path.join(out,'HandAxes.html');
const legacy = fs.existsSync(archive) ? read(archive) : '';
const bundle = ['"use strict";', 'const clips = '+JSON.stringify(clips)+';', 'const version = '+JSON.stringify(version)+';',
  'const motionRevision = '+JSON.stringify(motionRevision)+';',
  'const previousVersion = '+JSON.stringify(previousVersion)+';',
  'const previousWard = '+JSON.stringify(previousWard)+';',
  'const registeredSnap = '+JSON.stringify(registeredSnap)+';',
  'const previousSnap = '+JSON.stringify(previousSnap)+';',
  'const previousInvocation = '+JSON.stringify(previousInvocation)+';',
  'const retiredSpread = '+JSON.stringify(retiredSpread)+';',
  'const replacedInvocation = '+JSON.stringify(replacedInvocation)+';',
  'const compatibleTimelines = '+JSON.stringify(compatibleTimelines)+';',
  'const ink = '+JSON.stringify(ink)+';', 'const inkRevision = '+JSON.stringify(inkRevision)+';',
  'const legacy = '+JSON.stringify(legacy).replaceAll('<','\\u003c')+';', 'const leftImages = '+JSON.stringify(leftImages)+';',
  "const sprites={}; for(const [id,png] of Object.entries(leftImages)){sprites[id]=png;sprites[id.replace(/-left$/,'-right')]=png;}",
  'const priorFits = '+JSON.stringify(priorFits)+';',poseSource,
  'const drawingSizes = '+JSON.stringify(drawingSizes)+';',
  'const revisedDrawings = '+JSON.stringify(revised.map(f=>f.id))+';',
  'const fittings = '+JSON.stringify(fits)+';', 'const ornaments = '+JSON.stringify(ornaments)+';', 'const artRevision = '+JSON.stringify(artRevision)+';',
  'const robeSources = '+JSON.stringify(robeSources)+';',
  'const vestSources = '+JSON.stringify(vestSources)+';',code('vestments.js'),code('settings.js'),
  'const wideSources = '+JSON.stringify(wideSources)+';',code('robe-seams.js'),code('wide-cloth.js'),code('sleeve-finish.js'),code('sleeve-roll.js'),code('metalwork.js'),
  code('ring-legends.js'),code('cuff-legends.js'),
  code('reviews.js'),contours,code('painting.js'),retroBundle(root,out),code('retro.js'),code('retro-panel.js'),
  'const vigilSource = '+JSON.stringify(vigilSource)+';',code('vigil.js'),code('ossuary.js'),
  'const previewData = '+JSON.stringify(previewData).replaceAll('<','\\u003c')+';',
  code('sleeves.js'),code('cloth-motion.js'),
  'const bloodShader='+JSON.stringify(read(path.join(root,'game/characters/witch/atelier/paint/SHD_Blood.gdshaderinc')))+';',code('blood.js'),code('jewel-motion.js'),code('relics.js'),code('gear.js'),code('propagate.js'),code('mirror.js'),code('gear-editor.js'),code('tracing.js'),code('drawings.js'),code('game-preview.js'),code('atelier.js')].join('\n');
const font = fs.readFileSync(path.join(root,'game/ui/fonts/FNT_CinzelSemiBold.ttf')).toString('base64');
const license = read(path.join(root,'game/ui/fonts/Cinzel-OFL.txt'));
const html = code('atelier.html')
  .replace('/*STYLE*/',()=>code('atelier.css').replace('CINZEL_FONT',font)+'\n'+code('gear-tools.css'))
  .replace('<!--PAYLOAD-->',()=>'<script>\n'+bundle+'\n</script>')
  .replace('<!--LICENSE-->',()=>'<!-- Cinzel SemiBold\n'+license+'\n-->');
fs.writeFileSync(path.join(out,process.argv.includes('--preview')?'Atelier-preview.html':'Atelier.html'),html);
console.log(clips.length+' clips / '+nFrames+' frames / '+Object.keys(assets).length+' cels / '+Object.keys(fits).length*slots.length+' fittings / '+artRevision+' / '+version+' / motion '+motionRevision+' / ink '+inkRevision+' / '+(html.length/1048576).toFixed(1)+' MiB');
