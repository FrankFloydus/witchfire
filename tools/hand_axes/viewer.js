// The cursor is in CSS pixels. Persist points in the original cel's coordinates,
// regardless of zoom, device pixel ratio, crop, or the PNG export magnification.
const $ = id => document.getElementById(id);
const pad = $('pad');
const ctx = pad.getContext('2d', {alpha:false});
const fingers = ['index', 'middle', 'thumb'];
const colors = {index:'#61e7d4', middle:'#ffca69', thumb:'#ef96d9'};
const buttons = Array.from(document.querySelectorAll('[data-finger]'));
const schema = 'the-hollow-choir/axes-v1';
const key = schema + '/' + [...new Set(poses.map(p => p.sha256))].join('-');
const round = value => Math.round(value * 100) / 100;
const clamp = (x, a, b) => Math.min(b, Math.max(a, x));
const label = i => String(i+1).padStart(2, '0');
const undo = [];
const data = poses.map(() => ({index:null, middle:null, thumb:null}));
const option = poses.map((p,i) => {
  const opt = new Option('', i);
  $('pose').add(opt);
  return opt;
});
let pose = 0, finger = 'index', art = null, drag = null, space = false, lines = true;
let w = 1, h = 1, scale = 1, zoom = 1, x = 0, y = 0;
const current = () => data[pose];
const crop = () => poses[pose].crop;
const pending = () => fingers.find(f => current()[f] === null);
const status = text => { $('status').textContent = text; };

function snapshot() {
  return {
    schema, active:poses[pose].id,
    coordinates:'Native pixels from full cel top left, x right and y down. Each segment goes from the base knuckle to the first bend. Null means pending. Occluded means intentionally skipped.',
    mirrorRule:'Only for mirror=true, the opposite hand uses x = rect[2] - x in continuous cel coordinates. Keep the y coordinate.',
    poses:poses.map((p,i) => ({...p, axes:data[i]}))
  };
}

function persist() {
  try {
    localStorage.setItem(key, JSON.stringify(snapshot()));
    status('Saved locally');
  } catch {
    status('Use Export JSON to save');
  }
}

// Only replace work after validating the entire import, including source identity.
function unpack(record) {
  if (record.schema !== schema || record.poses?.length !== poses.length) throw Error();
  const values = poses.map((p,i) => {
    const row = record.poses[i];
    if (p.id !== row.id || p.sha256 !== row.sha256 || p.side !== row.side ||
        p.mirror !== row.mirror || JSON.stringify(row.rect) !== JSON.stringify(p.rect)) throw Error();
    const [cx,cy,cw,ch] = p.crop;
    const valid = pt => Array.isArray(pt) && pt.length === 2 && pt.every(Number.isFinite) &&
      pt[0]>=cx && pt[0]<=cx+cw && pt[1]>=cy && pt[1]<=cy+ch;
    const checked = {};
    for (const f of fingers) {
      const line = row.axes[f];
      if (line === null || line === 'occluded') checked[f] = line;
      else if (valid(line.from) && valid(line.to) &&
               (line.from[0] !== line.to[0] || line.from[1] !== line.to[1]))
        checked[f] = {from:line.from, to:line.to};
      else throw Error();
    }
    return checked;
  });
  return {values, i:Math.max(0, poses.findIndex(p => p.id === record.active))};
}

function update() {
  let total = 0;
  poses.forEach((p,i) => {
    const n = fingers.filter(f => data[i][f] !== null).length;
    total += n;
    option[i].textContent = label(i) + '  ' + p.title + ' · ' + (p.side === 'left' ? 'L' : 'R') +
      (n === 3 ? '  ✓' : n ? '  ' + n + '/3' : '');
  });
  $('pose').value = pose;
  $('progress').textContent = label(pose) + ' / ' + poses.length;
  $('side').textContent = poses[pose].mirror ? 'Right hand · shared with left' :
    poses[pose].side === 'left' ? 'Left hand' : 'Right hand';
  $('count').textContent = total + ' / ' + (poses.length*3) + ' marked';
  $('prev').disabled = pose === 0;
  $('next').disabled = pose === poses.length-1;
  $('clear').disabled = current()[finger] === null;
  $('undo').disabled = !undo.length;
  $('guides').textContent = lines ? 'Hide lines' : 'Show lines';
  $('hidden').disabled = current()[finger] === 'occluded';
  for (const b of buttons) {
    const f = b.dataset.finger, value = current()[f];
    b.setAttribute('aria-pressed',String(f === finger));
    b.dataset.state = value === 'occluded' ? 'hidden' : value ? 'done' : 'empty';
  }
  draw();
}

function point(native) {
  return [x + (native[0]-crop()[0])*scale, y + (native[1]-crop()[1])*scale];
}

function nativePoint(screen) {
  const [a,b,c,d] = crop();
  return [round(a+clamp((screen[0]-x)/scale,0,c)), round(b+clamp((screen[1]-y)/scale,0,d))];
}

function segment(line,f) {
  const start = point(line.from), end = point(line.to);
  ctx.lineCap = 'round';
  for (const border of [true,false]) {
    ctx.strokeStyle = ctx.fillStyle = border ? '#120e1be6' : colors[f];
    ctx.lineWidth = border ? 5 : 2.5;
    ctx.beginPath();
    ctx.moveTo(...start); ctx.lineTo(...end); ctx.stroke();
    for (const pt of [start,end]) {
      ctx.beginPath();
      ctx.arc(...pt, (pt === start ? 4 : 2.5) + Number(border)*1.3, 0, Math.PI*2);
      ctx.fill();
    }
  }
}

function draw() {
  ctx.fillStyle = '#211e28';
  ctx.fillRect(0,0,w,h);
  if (!art) return;
  ctx.drawImage(art,x,y,crop()[2]*scale,crop()[3]*scale);
  if (!lines) return;
  for (const f of fingers) {
    const a = drag?.f === f ? drag.line : current()[f];
    if (a?.from) segment(a,f);
  }
}

function frame(z, dx, dy) {
  const cw = crop()[2], ch = crop()[3];
  zoom = clamp(z,1,8);
  scale = zoom * Math.min(w/cw,h/ch);
  const limit = (v, span) => span >= 0 ? span/2 : clamp(v,span,0);
  x = limit(dx, w-cw*scale);
  y = limit(dy, h-ch*scale);
  $('zoom').textContent = Math.round(100*zoom)+'%';
  $('minus').disabled = zoom === 1;
  $('plus').disabled = zoom === 8;
  draw();
}
function magnify(factor, cx=w/2, cy=h/2) {
  if (drag) return;
  const ratio = clamp(zoom*factor,1,8)/zoom;
  frame(zoom*ratio,cx-(cx-x)*ratio,cy-(cy-y)*ratio);
}
function cancel() {
  drag = null;
  pad.style.cursor = space ? 'grab' : 'crosshair';
  draw();
}
function go(i) {
  cancel();
  pose = clamp(i,0,poses.length-1);
  finger = pending() || 'index';
  const picture = new Image();
  art = null;
  picture.onload = () => {
    if (pose !== i) return;
    if (picture.width !== crop()[2] || picture.height !== crop()[3]) {
      status('Image size mismatch');
      return;
    }
    art = picture;
    draw();
  };
  picture.onerror = () => status('Image unavailable');
  picture.src = images[pose];
  frame(1,0,0);
  update();
}
function resize() {
  cancel();
  const rect = $('stage').getBoundingClientRect();
  const dpr = devicePixelRatio || 1;
  w = Math.max(1,rect.width);
  h = Math.max(1,rect.height);
  pad.width = Math.round(w*dpr);
  pad.height = Math.round(h*dpr);
  ctx.setTransform(pad.width/w,0,0,pad.height/h,0,0);
  frame(1,0,0);
}

function mark(value) {
  undo.push({pose,finger,before:current()[finger]});
  current()[finger] = value;
  if (value) finger = pending() || finger;
  persist();
  update();
}
function revert() {
  const op = undo.pop();
  if (!op) return;
  if (op.import) {
    data.splice(0,data.length,...op.import);
    go(op.pose);
  } else {
    if (op.pose !== pose) go(op.pose);
    finger = op.finger;
    current()[finger] = op.before;
  }
  persist();
  update();
}
function local(e) {
  const r = pad.getBoundingClientRect();
  return [e.clientX-r.left,e.clientY-r.top];
}
pad.onpointerdown = e => {
  if (!art || drag || (e.button !== 0 && e.button !== 1)) return;
  const pos = local(e);
  if (space || e.button === 1) {
    drag = {id:e.pointerId, pan:true, ox:pos[0]-x, oy:pos[1]-y};
    pad.style.cursor = 'grabbing';
  } else {
    if (pos[0]<x || pos[1]<y || pos[0]>x+scale*crop()[2] || pos[1]>y+scale*crop()[3]) return;
    const from = nativePoint(pos);
    lines = true;
    drag = {id:e.pointerId, f:finger, line:{from,to:from}};
    update();
  }
  e.preventDefault();
  pad.setPointerCapture(e.pointerId);
};
pad.onpointermove = e => {
  if (drag?.id !== e.pointerId) return;
  const pos = local(e);
  if (drag.pan) return frame(zoom,pos[0]-drag.ox,pos[1]-drag.oy);
  drag.line.to = nativePoint(pos);
  draw();
};
pad.onpointerup = e => {
  if (drag?.id !== e.pointerId) return;
  const {line,f} = drag;
  cancel();
  if (!line) return;
  line.to = nativePoint(local(e));
  if (Math.hypot(line.from[0]-line.to[0],line.from[1]-line.to[1])*scale < 4) return;
  finger = f;
  mark(line);
};
pad.onlostpointercapture = pad.onpointercancel = e => {
  if (drag?.id === e.pointerId) cancel();
};
pad.addEventListener('wheel',e => {
  e.preventDefault();
  magnify(Math.exp(-clamp(e.deltaY,-150,150)*.002),...local(e));
},{passive:false});

$('prev').onclick = () => go(pose-1);
$('next').onclick = () => go(pose+1);
$('pose').onchange = e => { go(+e.target.value); e.target.blur(); };
for (const b of buttons) b.onclick = () => { cancel(); finger = b.dataset.finger; update(); };
$('hidden').onclick = () => mark('occluded');
$('clear').onclick = () => mark(null);
$('undo').onclick = revert;
$('guides').onclick = () => {lines = !lines; update();};
$('minus').onclick = () => magnify(.8);
$('plus').onclick = () => magnify(1.25);
$('fit').onclick = () => frame(1,0,0);
window.onblur = () => { space = false; cancel(); };
window.addEventListener('keydown',e => {
  if (e.key === 'Escape') return cancel();
  if (e.target.tagName === 'SELECT' || e.target.tagName === 'INPUT' || e.altKey) return;
  if (e.code === 'Space' && !e.ctrlKey && !e.metaKey) {
    e.preventDefault();
    space = true;
    if (!drag) pad.style.cursor = 'grab';
    return;
  }
  if (drag) return;
  if (e.ctrlKey || e.metaKey) {
    if (e.key.toLowerCase() === 'z') {e.preventDefault();revert();}
    return;
  }
  if ('123'.includes(e.key) && e.key.length === 1) buttons[+e.key-1].click();
  if (e.key === 'ArrowLeft') $('prev').click();
  if (e.key === 'ArrowRight') $('next').click();
});
window.addEventListener('keyup', e => {
  if (e.code === 'Space') { space = false; if (!drag) pad.style.cursor = 'crosshair'; }
});

$('save').onclick = () => {
  const blob = new Blob([JSON.stringify(snapshot(),null,2)], {type:'application/json'});
  const url = URL.createObjectURL(blob);
  const anchor = document.createElement('a');
  anchor.href = url;
  anchor.download = 'HandAxes.json';
  anchor.click();
  setTimeout(() => URL.revokeObjectURL(url), 30000);
};
$('open').onclick = () => $('file').click();
$('file').onchange = async e => {
  const file = e.target.files[0];
  e.target.value = '';
  if (!file) return;
  try {
    const record = unpack(JSON.parse(await file.text()));
    undo.push({import:data.slice(),pose});
    data.splice(0, data.length, ...record.values);
    go(record.i);
    persist();
  } catch {
    status('Unrecognized file. Your lines are unchanged.');
  }
};
try {
  const saved = localStorage.getItem(key);
  if (saved) {
    const record = unpack(JSON.parse(saved));
    data.splice(0,data.length,...record.values);
    pose = record.i;
    status('Restored locally');
  } else status('Autosave on');
} catch {status('Use Export JSON to save');}
resize();
go(pose);
new ResizeObserver(resize).observe($('stage'));
