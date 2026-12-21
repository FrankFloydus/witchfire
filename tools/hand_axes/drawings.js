// The same drawing may be animated hundreds of times. Trace it once in the
// coordinate system of its native PNG, separately from any motion review.
const poseName=id=>id.split('-')[0].replaceAll('_',' ').replace(/\b\w/g,c=>c.toUpperCase());
const sourceId=h=>h.pose+'-'+h.side;
const fingers=['index','middle','thumb'];
// Preserve the full library for review imports, saved fits and Godot exports.
// Only active clips and their drawings belong in navigation and bulk edits.
const ids=Object.keys(sprites);
const activeClip=c=>!c.id.startsWith('snap-');
const liveClips=clips.filter(activeClip);
const livePoses=new Set(liveClips.flatMap(c=>c.frames.flatMap(f=>f.hands.map(sourceId))));
const liveIds=ids.filter(id=>livePoses.has(id));
const pictures=new Map();
const axesUndo=[];
let tracing, drawingId=liveIds[0],finger='index',linesVisible=true,returnTo='grid';
const library=document.getElementById('library');
const currentArt=()=>model.getDrawing(drawingId);
const drawingForSide=side=>drawingId.split('-')[0]+'-'+side;

function saveDrawing(patch){
  model.setDrawing(drawingId,patch);
  if(patch.axes)invalidateGear(drawingId);
  showDrawingStatus(drawingId);
  updateDrawing();
  reportSave();
}
function chooseFinger(name){
  finger=name;
  tracing.setFinger(name);
  for(const btn of all('[data-finger]'))pressed(btn,btn.dataset.finger===finger);
}
function setLines(visible){
  linesVisible=visible;
  tracing.setLines(visible);
  $('lines').textContent=visible?'Hide lines':'Show lines';
}
function markAxis(name,value){
  const axes=currentArt().axes;
  axesUndo.push({id:drawingId,name,old:axes[name]});
  axes[name]=value;
  if(value)setLines(true);
  chooseFinger(value?fingers.find(f=>axes[f]===null)||name:name);
  saveDrawing({axes});
}
function undoAxis(){
  const op=axesUndo.pop();
  if(!op)return;
  if(op.id!==drawingId)selectDrawing(op.id);
  const axes=currentArt().axes;
  axes[op.name]=op.old;
  chooseFinger(op.name);
  saveDrawing({axes});
}
function showDrawingStatus(id){
  const button=pictures.get(id).element;
  const n=Object.values(model.getDrawing(id).axes).filter(Boolean).length;
  button.querySelector('b').textContent=n?n+'/3':'';
}
function updateDrawing(){
  const {axes}=currentArt();
  $('axisCount').textContent=Object.values(axes).filter(Boolean).length+' / 3';
  for(const b of all('[data-finger]')){
    const line=axes[b.dataset.finger];
    b.dataset.status=line==='occluded'?'hidden':line?'line':'pending';
    b.title=b.textContent+' · '+(line==='occluded'?'Occluded':line?'Marked':'Unmarked');
  }
  $('occluded').disabled=axes[finger]==='occluded';
  $('clearLine').disabled=!axes[finger];
  $('undoLine').disabled=!axesUndo.length;
  tracing.redraw();
  updateGearEditor();
}

function selectDrawing(id){
  if(!pictures.has(id))return;
  const samePose=id.split('-')[0]===drawingId.split('-')[0];
  pictures.get(drawingId).element.removeAttribute('aria-current');
  drawingId=id;
  const {element,uses}=pictures.get(id);
  element.setAttribute('aria-current','true');
  if(innerWidth>880)element.scrollIntoView({block:'nearest'});
  $('drawing').value=id;
  $('canvasArea').dataset.hand=handSide();
  for(const b of all('[data-hand-select]'))pressed(b,b.dataset.handSelect===handSide());
  tracing.setPair(drawingForSide('left'),drawingForSide('right'));
  chooseFinger(samePose?finger:fingers.find(f=>currentArt().axes[f]===null)||'index');
  $('useCount').textContent=uses.length+' animation'+(uses.length===1?'':'s');
  $('uses').replaceChildren();
  for(const {clipIndex,frameIndex} of uses){
    const c=liveClips[clipIndex], button=document.createElement('button');
    button.textContent=title(c)+' · '+sides[c.side];
    const label=document.createElement('b');
    label.textContent='#'+pad(frameIndex+1)+' ↗';
    button.append(label);
    button.onclick=()=>{
      leaveDrawings('grid');
      if(cards[clipIndex].el.hidden)filters('all');
      openClip(clipIndex,'flip',false);seek(frameIndex);
    };
    $('uses').append(button);
  }
  updateDrawing();
  gamePreview?.drawing(id);
  syncDrawingHash();
}
function stepDrawing(delta){
  const i=liveIds.indexOf(drawingId);
  selectDrawing(liveIds[(i+delta+liveIds.length)%liveIds.length]);
}
function enterDrawings(id=drawingId){
  if(!ready)return;
  if(view!=='drawings'){
    if(view==='full')exitFull('flip');
    returnTo=view;
    if(view==='grid')savedScroll=window.scrollY;
    setPlaying(false);
    display('drawings');
  }
  selectDrawing(id);
  syncDrawingHash();
}
function leaveDrawings(to=returnTo){
  if(view!=='drawings')return;
  tracing.cancel();tracing.setPan(false);
  if(document.fullscreenElement===library)document.exitFullscreen().catch(()=>{});
  library.classList.remove('focus');
  display(to);
  if(to==='flip')showFrame(true);
}
function artFull(){
  if(document.fullscreenElement===library)document.exitFullscreen().catch(()=>{});
  else if(library.classList.contains('focus')||!library.requestFullscreen)library.classList.toggle('focus');
  else library.requestFullscreen().catch(()=>library.classList.add('focus'));
}
function drawingKeys(e){
  if(e.ctrlKey||e.metaKey){
    if(e.key.toLowerCase()==='z'&&!e.shiftKey){
      if(!e.repeat)editingGear?undoGearBatch():undoAxis();
      e.preventDefault();
    }
    return;
  }
  if(e.key==='ArrowRight')stepDrawing(1);
  else if(e.key==='ArrowLeft')stepDrawing(-1);
  else if(e.key==='ArrowDown')stepDrawing(2);
  else if(e.key==='ArrowUp')stepDrawing(-2);
  else if(e.key==='Home')selectDrawing(liveIds[0]);
  else if(e.key==='End')selectDrawing(liveIds.at(-1));
  else if(editingGear && ['1','2','3','4','5'].includes(e.key)){choosePiece(slotNames[+e.key-1]||'robe')}
  else if(['1','2','3'].includes(e.key)){chooseFinger(fingers[+e.key-1]);updateDrawing()}
  else if(e.code==='Space')tracing.setPan(true);
  else if(e.key==='Escape'){
    if(document.fullscreenElement===library||library.classList.contains('focus'))artFull();
    else leaveDrawings();
  }else if(e.key.toLowerCase()==='f'){if(!e.repeat)artFull()}
  else return;
  e.preventDefault();
}
function drawingLinks(hands){
  const key=hands.map(sourceId).join(',');
  const parent=$('drawingLinks');
  if(parent.dataset.key===key)return;
  parent.dataset.key=key;
  parent.replaceChildren();
  for(const h of hands){
    const id=sourceId(h),btn=document.createElement('button');
    btn.title='Open '+poseName(id)+' · '+sides[h.side]+' in Drawings';
    btn.innerHTML='<i class="gem '+h.side+'"></i>';
    btn.append(poseName(id)+' '+sides[h.side][0]+' ↗');
    btn.onpointerdown=()=>setPlaying(false);
    btn.onclick=()=>enterDrawings(id);
    parent.append(btn);
  }
}
function initLibrary(){
  $('drawingTotal').textContent=liveIds.length;
  for(const b of all('[data-hand-select]'))b.onclick=()=>selectDrawing(drawingForSide(b.dataset.handSelect));
  tracing=makeTracing($('tracePad'),markAxis,(z,min,max)=>{
    $('fitDrawing').textContent=Math.round(100*z)+'%';
    $('zoomIn').disabled=z>=max;
    $('zoomOut').disabled=z<=min;
  });
  for(const [i,id] of liveIds.entries()){
    const btn=document.createElement('button');
    const side=id.split('-')[1];
    const title=pad(i+1)+' · '+poseName(id)+' · '+sides[side];
    btn.title=title;btn.setAttribute('aria-label',title);
    btn.dataset.id=id;
    btn.innerHTML='<i class="gem '+side+'"></i><b></b><span>'+poseName(id)+'</span>';
    const [w,h]=drawingSizes[id];
    const poster=surface(224,Math.round(h/w*224));
    btn.prepend(poster);
    drawThumbnail(id,poster);
    btn.onclick=()=>selectDrawing(id);
    const uses=[];
    liveClips.forEach((c,clipIndex)=>{
      const frameIndex=c.frames.findIndex(f=>f.hands.some(h=>sourceId(h)===id));
      if(frameIndex!==-1)uses.push({clipIndex,frameIndex});
    });
    pictures.set(id,{element:btn,uses,poster});
    showDrawingStatus(id);
    $('sheets').append(btn);
    $('drawing').add(new Option(title,id));
  }
  $('archive').hidden=!legacy;
  $('drawingsMode').onclick=()=>view==='game'?gamePreview.openDrawing():enterDrawings();
  $('drawing').onchange=e=>{selectDrawing(e.target.value);e.target.blur()};
  $('leaveDrawing').onclick=()=>leaveDrawings();
  $('prevDrawing').onclick=()=>stepDrawing(-1);
  $('nextDrawing').onclick=()=>stepDrawing(1);
  $('fullDrawing').onclick=artFull;
  $('fitDrawing').onclick=tracing.fit;
  $('zoomIn').onclick=()=>tracing.magnify(1.25);
  $('zoomOut').onclick=()=>tracing.magnify(.8);
  $('lines').onclick=()=>setLines(!linesVisible);
  $('occluded').onclick=()=>markAxis(finger,'occluded');
  $('clearLine').onclick=()=>markAxis(finger,null);
  $('undoLine').onclick=undoAxis;
  for(const b of all('[data-finger]'))b.onclick=()=>{chooseFinger(b.dataset.finger);updateDrawing()};
  $('artExport').onclick=saveFile;
  window.addEventListener('keyup',e=>{if(e.code==='Space')tracing.setPan(false)});
  window.addEventListener('blur',()=>{tracing.setPan(false);tracing.cancel()});
  new ResizeObserver(()=>{if(view==='drawings')tracing.resize()}).observe($('tracePad'));
}
