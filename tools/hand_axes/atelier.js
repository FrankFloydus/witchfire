const $ = id=>document.getElementById(id);
const all = selector=>[...document.querySelectorAll(selector)];
const svg = name=>'<svg aria-hidden="true"><use href="#i-'+name+'"></use></svg>';
const pressed = (element,yes)=>element.setAttribute('aria-pressed',String(yes));
const pad = n=>String(n).padStart(2,'0');
const end = c=>c.frames.at(-1).time+c.frames.at(-1).duration;
const sides={left:'Left',right:'Right',both:'Both'};
const titles={'idle':'Expressive idle','cast':'Cast','sustained':'Sustained cast','charge':'Charged cast','jump':'Jump & land'};
const title = c=>titles[c.id.split('-')[0]]||c.title;
const sideName=c=>sides[c.side]+(c.side==='both'?' hands':' hand');
const artKey={
  id:artRevision, previousPaint:'undertow-v2-gear-ede1c69ade68', reprojectAxes, motion:motionRevision, ink:inkRevision, replaced:revisedDrawings,
  previousVersion, compatibleTimelines, replacedInvocation, retiredSpread, previousInvocation, previousSnap, registeredSnap, previousWard,
  approvedTurn:'undertow-v2-gear-bec70cacf079',
  fittedCollection:'undertow-v2-gear-33a8f9830f2c',
  firstLoot:'undertow-v2-gear-d338ebadd358',
  fourWide:'undertow-v2-gear-f6cc006e9541',
  twoRobes:'undertow-v2-gear-03fcf2a76b01',
  firstWardrobe:'undertow-v2-gear-3ce65189625a',
  priorSettings:'undertow-v2-gear-1253535299ba',
  previous:'undertow-v2-gear-b61b998a358d',
  repainted:['turn_edge-left','turn_edge-right','turn_palm-left','turn_palm-right']
};
const readLocal=()=>createReviews(clips,version,undefined,drawingSizes,artKey);
let model=readLocal();
const art=makePainting(), gear=makeGear();
const gallery=$('gallery'), book=$('book'), film=$('film'), large=$('large');
const reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
let view='grid', current=0, frame=0, scope='clip', handFilter='all', fromFull='flip';
let gridPlaying=!reduced, playing=false, speed=1, savedScroll=0, wall=0, elapsed=0, previousTime=0;
let zoom=1, dx=0,dy=0, drag=null, pov=false, wrists=false, strip=true, ready=false;
const active=()=>liveClips[current];
const cards=[];
let messageTimer,gamePreview;

function flash(message) {
  clearTimeout(messageTimer);
  $('toast').textContent=message;
  $('toast').hidden=false;
  messageTimer=setTimeout(()=>$('toast').hidden=true,2800);
}
function reportSave() {
  const ok=model.saved();
  for(const s of [$('saveState'),$('artSave')]){
    s.textContent=ok?'Saved locally':'Export to save';
    s.classList.toggle('warn',!ok);
  }
}
function picture(canvas,maxWidth,force=false) {
  const r=canvas.getBoundingClientRect();
  if(!r.width || !r.height)return false;
  const density=Math.min(window.devicePixelRatio||1,maxWidth/r.width);
  const w=Math.round(r.width*density),h=Math.round(r.height*density);
  if(w!==canvas.width || h!==canvas.height || force){
    canvas.width=w;canvas.height=h;
  }
  return true;
}
function indexAt(c,seconds) {
  let lo=0,hi=c.frames.length;
  while(lo+1<hi){
    const mid=(lo+hi)>>1;
    if(c.frames[mid].time>seconds)hi=mid;else lo=mid;
  }
  return lo;
}

const dial='<svg class="compass" viewBox="0 0 220 220" aria-hidden="true"><g fill="none" stroke="currentColor" stroke-width=".75">'+
  '<circle cx="110" cy="110" r="95"/><circle cx="110" cy="110" r="91" stroke-dasharray=".9 5.06"/>'+
  '<circle cx="110" cy="110" r="77"/><path d="M110 8v17m0 170v17M8 110h17m170 0h17M44 44l9 9m114 114 9 9M44 176l9-9M167 53l9-9"/>'+
  '<path d="m110 8 4 7-4 7-4-7Zm102 102-7 4-7-4 7-4ZM8 110l7-4 7 4-7 4Zm102 102-4-7 4-7 4 7Z" fill="currentColor"/></g></svg>';
function buildGrid() {
  const visible=new IntersectionObserver(entries=>{
    for(const entry of entries){
      const card=cards[+entry.target.dataset.i];
      card.visible=entry.isIntersecting;
      if(card.visible)card.last=-1;
    }
  },{rootMargin:'35px'});
  liveClips.forEach((clip,i)=>{
    const name=title(clip),label=name+' · '+sideName(clip);
    const el=document.createElement('article');
    el.className='tile'; el.dataset.i=i; el.dataset.id=clip.id;el.dataset.side=clip.side;
    el.setAttribute('aria-label',label);
    el.innerHTML='<button class="plate matte" data-hand="'+clip.side+'" aria-label="Open '+label+'">'+dial+
      '<canvas></canvas><span class="handed"><i class="gem '+clip.side+'"></i>'+sides[clip.side]+'</span></button>'+
      '<button class="openLarge" title="Open fullscreen" aria-label="Fullscreen '+label+'">'+svg('full')+'</button>'+
      '<div class="tileFoot"><div class="tileName"><strong>'+name+'</strong><small>'+end(clip).toFixed(2)+' s &nbsp;·&nbsp; '+clip.frames.length+' frames</small></div>'+
      '<button class="openClip" title="Open in Flipbook" aria-label="Open '+label+' in Flipbook">'+svg('strip')+'</button></div>';
    const card={el,clip,canvas:el.querySelector('canvas'),visible:true,last:-1,
      poster:clip.frames.findIndex(f=>['Charged','Catch','Emergence','Emit','Release','Apex','Spread','Tension','Ward'].includes(f.marker))};
    card.poster=Math.max(0,card.poster);
    cards.push(card);
    $('grid').appendChild(el);
    visible.observe(el);
    el.querySelector('.plate').onclick=()=>openClip(i,'flip');
    el.querySelector('.openLarge').onclick=()=>openClip(i,'full');
    el.querySelector('.openClip').onclick=()=>openClip(i,'flip');
    $('animation').add(new Option(label,String(i)));
  });
  updateGrid();
}
function updateGrid() {
  let shown=0;
  for(const {clip,el} of cards){
    el.hidden=handFilter!=='all'&&handFilter!==clip.side;
    if(!el.hidden)shown++;
  }
  $('empty').hidden=shown!==0;
  $('bookMode').disabled=$('screenMode').disabled=shown===0;
  if(shown&&cards[current].el.hidden)current=cards.findIndex(c=>!c.el.hidden);
  reportSave();
}
function gridTick(){
  for(const card of cards){
    if(!card.visible||card.el.hidden)continue;
    const c=card.clip;
    const i=wall?indexAt(c,wall%end(c)):card.poster;
    if(i===card.last)continue;
    if(card.last<0&&!picture(card.canvas,620))continue;
    art.paint(card.canvas,c,i,{mini:true});
    card.last=i;
  }
}
function playButtons(){
  $('pauseGrid').innerHTML=svg(gridPlaying?'pause':'play')+(gridPlaying?'Pause all':'Play all');
  $('pauseGrid').setAttribute('aria-label',gridPlaying?'Pause all':'Play all');
  $('play').innerHTML=svg(playing?'pause':'play');
  $('play').setAttribute('aria-label',playing?'Pause':'Play');
}
function setPlaying(yes) {
  playing=yes;
  if(yes)scope='clip';
  playButtons();
}

function syncFilm(center=false) {
  const cell=film.children[frame];
  if(!cell)return;
  const last=film.querySelector('.current');
  if(last!==cell){
    if(last){last.classList.remove('current');last.removeAttribute('aria-current')}
    cell.classList.add('current');cell.setAttribute('aria-current','true');
  }
  if(film.hidden)return;
  const left=cell.offsetLeft-film.offsetLeft;
  if(center||left<film.scrollLeft+4||left+cell.offsetWidth>=film.scrollLeft+film.clientWidth-4){
    film.scrollLeft=left-(film.clientWidth-cell.offsetWidth)/2;
  }
  thumbWindow();
}
function thumbWindow() {
  if(view==='grid'||view==='drawings'||view==='game'||film.hidden||!film.children.length)return;
  const from=Math.max(0,Math.floor(film.scrollLeft/113)-2);
  const to=Math.min(film.children.length,from+Math.ceil(film.clientWidth/113)+6);
  for(let i=from;i<to;i++){
    const button=film.children[i];
    if(!button.firstElementChild.width||button.dataset.loaded)continue;
    art.paint(button.firstElementChild,active(),i,{mini:true,pov,wrists});
    button.dataset.loaded='1';
  }
}
function buildFilm(){
  const c=active(), content=document.createDocumentFragment();
  $('seek').max=c.frames.length-1;
  $('phases').replaceChildren(new Option('Jump to phase',''));
  $('phases').firstChild.disabled=true;
  c.frames.forEach((f,i)=>{
    const button=document.createElement('button');
    if(f.marker)$('phases').add(new Option(pad(i+1)+' · '+f.marker,String(i)));
    button.title='Frame '+(i+1)+' · '+f.title+' · '+f.time.toFixed(3)+' s';
    button.setAttribute('aria-label',button.title);
    button.innerHTML='<canvas width="166" height="96"></canvas><span>'+pad(i+1)+'<b></b></span>';
    button.querySelector('b').textContent=f.marker;
    button.onclick=()=>seek(i);
    content.append(button);
  });
  film.replaceChildren(content);
  film.scrollLeft=0;
  syncFilm(true);
}
function redraw() {
  if(view==='grid'||view==='drawings'||view==='game'||!ready||!picture(large,2450))return;
  if(pov)retroRenderer.camera(large,active(),frame,{zoom,dx,dy});
  else art.paint(large,active(),frame,{wrists,zoom,dx,dy});
}
function showFrame(center=false) {
  const c=active(), f=c.frames[frame];
  $('seek').value=frame;
  $('phase').textContent=f.title;
  drawingLinks(f.hands);
  $('clock').textContent=f.time.toFixed(3)+' / '+end(c).toFixed(3)+' s';
  $('time').textContent=pad(frame+1)+' / '+c.frames.length;
  syncFilm(center);
  redraw();
}
function seek(i){
  setPlaying(false);
  const n=active().frames.length;
  frame=(i+n)%n;
  elapsed=active().frames[frame].time;
  scope='frame';
  showFrame();
}

function syncBookHash(){
  const hash=view==='grid'?'':'#flip/'+active().id;
  if(location.hash!==hash)history.replaceState(null,'',hash||location.href.split('#')[0]);
}
function display(mode) {
  const rebuild=view==='grid'||view==='game';
  view=mode;document.body.dataset.view=view;
  gallery.hidden=view!=='grid';
  library.hidden=view!=='drawings';
  book.hidden=view==='grid'||view==='drawings'||view==='game';
  gamePreview?.onDisplay();
  pressed($('drawingsMode'),view==='drawings');
  for(const name of ['grid','book','screen'])pressed($(name+'Mode'),view===({book:'flip',screen:'full'}[name]||name));
  retroPanel?.sync();
  if(view==='game')return;
  if(view==='drawings'){refreshPosters();return}
  // When entering from the grid, openClip selects the animation after display.
  if(!rebuild||view==='grid')syncBookHash();
  const fs=view==='full';
  $('expand').innerHTML=svg(fs?'close':'full');
  $('expand').title=fs?'Exit fullscreen (F)':'Fullscreen (F)';
  $('expand').setAttribute('aria-label',fs?'Exit fullscreen':'Fullscreen');
  film.hidden=fs||!strip;
  pressed($('toggleFilm'),!film.hidden);
  if(view==='grid'){
    updateGrid();
    window.scrollTo(0,savedScroll);
    for(const card of cards)card.last=-1;
  }else{
    window.scrollTo(0,0);
    if(!rebuild){syncFilm(true);redraw()}
  }
}
function enterFull(){
  if(view==='full')return;
  fromFull=view;
  display('full');
  if(!document.fullscreenElement && document.documentElement.requestFullscreen)
    document.documentElement.requestFullscreen().catch(()=>flash('Focus view active. Fullscreen is unavailable in this browser.'));
}
function exitFull(to=fromFull){
  if(view!=='full')return;
  display(to);
  if(document.fullscreenElement)document.exitFullscreen().catch(()=>{});
}
function backToGrid(){
  if(view==='drawings')return leaveDrawings('grid');
  if(view==='grid')return;
  if(view==='full')exitFull('grid');else display('grid');
}
function openClip(index,target='flip',animate=!reduced,initialFrame) {
  const prior=view;
  if(prior==='grid'||prior==='game'){
    savedScroll=window.scrollY;
    if(target==='full')enterFull();
    else display('flip');
  }
  current=(index+liveClips.length)%liveClips.length;
  syncBookHash();
  const c=active();
  $('animation').value=current;
  $('stage').dataset.hand=c.side;
  $('large').setAttribute('aria-label',title(c)+' · '+sideName(c));
  scope='clip';
  zoom=1;dx=0;dy=0;syncZoom();
  frame=initialFrame??(prior==='grid'?Math.max(0,cards[current].last):0);
  elapsed=c.frames[frame].time;
  buildFilm();
  showFrame(true);
  setPlaying(animate);
}
function adjacent(direction){
  let index=current;
  for(let n=0;n<liveClips.length;n++){
    index=(index+direction+liveClips.length)%liveClips.length;
    if(!cards[index].el.hidden)break;
  }
  openClip(index,view,playing);
}
function fullscreen(){
  if(view==='game')return gamePreview.full();
  if(view==='drawings')return artFull();
  if(view==='grid'){if(!$('screenMode').disabled)openClip(current,'full')}
  else if(view==='full')exitFull();
  else enterFull();
}
function syncZoom(){
  $('zoom').innerHTML=svg('zoom')+zoom+'×';
  large.classList.toggle('pan',zoom>1);
}
function setZoom(next,x=large.width*.5,y=large.height*.55) {
  const mult=next/zoom;
  dx=x-large.width/2-(x-large.width/2-dx)*mult;
  dy=y-large.height-(y-large.height-dy)*mult;
  dx=clamp(dx,-large.width*(next-1)/2,large.width*(next-1)/2);
  dy=clamp(dy,0,large.height*(next-1));
  zoom=next;
  syncZoom();redraw();
}
function togglePlayback(){
  if(view==='grid'){gridPlaying=!gridPlaying;playButtons()}
  else setPlaying(!playing);
}
function saveFile() {
  const link=document.createElement('a');
  link.href=URL.createObjectURL(new Blob([JSON.stringify(exportReview(),null,2)],{type:'application/json'}));
  link.download='HollowChoir-Hands-'+new Date().toISOString().slice(0,19).replaceAll(':','-')+'.json';
  document.body.append(link);link.click();link.remove();
  setTimeout(()=>URL.revokeObjectURL(link.href),10000);
}
function dialog(title,detail,manual=''){
  $('modalHeading').textContent=title;
  $('modalText').textContent=detail;
  $('manual').hidden=!manual;
  $('manual').value=manual;
  $('modalCancel').hidden=!!manual;
  $('modalOk').textContent=manual?'Done':'Merge';
  const modal=$('transfer');
  modal.returnValue='';
  modal.showModal();
  if(manual){$('manual').focus();$('manual').select()}
  return new Promise(done=>modal.addEventListener('close',()=>done(modal.returnValue==='ok'),{once:true}));
}
async function copyReviews(){
  const content=JSON.stringify(exportReview());
  try{await navigator.clipboard.writeText(content);flash('Atelier JSON copied')}
  catch{await dialog('Copy JSON','Press Ctrl+C or ⌘C to copy the selected JSON.',content)}
}
async function importReviews(){
  const input=$('importFile'),file=input.files[0];input.value='';
  if(!file)return;
  try{
    if(file.size>16000000)throw Error('Choose a JSON file under 16 MB.');
    const data=JSON.parse(await file.text());
    // Test the whole file in memory before offering the merge.
    createReviews(clips,version,{getItem(){return null},setItem(){}},drawingSizes,artKey).importData(data);
    let message = data.artRevision===artRevision?
      'Incoming settings replace matching entries. Empty gear settings keep your local fit.':
      'Only compatible entries will transfer. Check the fit on the current drawings before baking.';
    if(data.equipment?.palettes!==undefined){
      const current=gear.palettes();
      const incoming=validatedPalettes(data.equipment.palettes);
      if(!incoming)throw Error('Invalid palette names or colors.');
      // Keep other locally created palettes when merging an older review.
      const names=new Set(incoming.map(p=>p.name.toLowerCase()));
      data.equipment.palettes=[...incoming,...current.filter(p=>!names.has(p.name.toLowerCase()))];
      if(incoming.length)message+=' Imported palettes replace matching names. Other palettes stay local.';
    }
    if(!await dialog('Import Atelier JSON','Merge “'+file.name+'” with this workspace? '+message))return;
    model.importData(data);
    gear.restore(data.equipment);
    displayGear();
    refreshAllReviews();flash('Atelier settings imported');
  }catch(e){
    // Older files may fail validation of their legacy annotations.
    const message=e instanceof SyntaxError?'That file is not valid JSON.':e.message;
    if(message.includes('different animation version'))flash('This file is for a different animation version.');
    else if(/\b(note|verdict|review)\b/i.test(message))flash('Choose a valid Hand Atelier JSON file.');
    else flash(message);
  }
}
function refreshAllReviews(){
  invalidateGear();
  axesUndo.length=0;
  for(const id of liveIds)showDrawingStatus(id);
  reportSave();
  if(view==='drawings')updateDrawing();
}
// A link to the drawings can open a second tab while the grid stays open.
// Use the latest validated snapshot. Do not copy records from the old axes app.
function otherTab(event){
  if(!ready||!event.newValue)return;
  if(event.key===outfitKey){
    // G and opening an existing workspace are view changes. Never echo a
    // storage notification or let an old tab restore a superseded outfit.
    try{
      if(localStorage.getItem(outfitKey)!==event.newValue)return;
      const outfit=JSON.parse(event.newValue);
      if(!outfit?.styles)return;
      tracing.cancel();
      gear.restore(outfit);
      if(fitModel!==currentDesign())fitModel=null;
      displayGear(false);
    }catch{flash('Could not load the outfit from another tab.')}
    return;
  }
  if(!model.saved())return;
  let external;
  try {external=JSON.parse(event.newValue)}catch{return}
  if(external?.version!==version||external.artRevision!==artRevision||external.schema!==model.exportData().schema)return;
  const fresh=readLocal();
  if(!fresh.saved())return;
  model=fresh;
  refreshAllReviews();
}
function tick(time){
  const dt=previousTime?Math.min(.1,(time-previousTime)/1000):0;
  previousTime=time;
  const gearChanged=ready&&(view!=='grid'||gridPlaying)&&gear.advance(dt);
  if(view==='game'||view==='drawings')gamePreview.tick(dt,gearChanged);
  if(view==='grid'){
    if(gridPlaying)wall+=dt*speed;
    if(gearChanged)for(const card of cards)if(card.visible)card.last=-1;
    gridTick();
  }else if(view==='drawings'){
    if(gearChanged){tracing.redraw();redrawMirror()}
  }else if(view==='game'){
    // The paired player has its own clock and transport.
  }else if(playing){
    elapsed=(elapsed+dt*speed)%end(active());
    const index=indexAt(active(),elapsed);
    if(frame!==index){frame=index;showFrame()}
    else if(gearChanged)redraw();
  }else if(gearChanged)redraw();
  requestAnimationFrame(tick);
}
function filters(side){
  handFilter=side;
  for(const el of all('.filters button'))pressed(el,el.dataset.side===side);
  updateGrid();
}

function bind(){
  window.addEventListener('storage',otherTab);
  all('[data-icon]').forEach(btn=>btn.insertAdjacentHTML('afterbegin',svg(btn.dataset.icon)));
  all('.speed').forEach(el=>{
    for(const s of [.25,.5,1,1.5,2])el.add(new Option(s+'×',s,false,s===1));
    el.onchange=()=>{speed=+el.value;all('.speed').forEach(p=>p.value=speed);el.blur()};
  });
  $('gridMode').onclick=backToGrid;
  $('bookMode').onclick=()=>{if(view==='drawings')leaveDrawings();if(view==='grid'||view==='game')openClip(current);else if(view==='full')exitFull('flip')};
  $('screenMode').onclick=$('expand').onclick=fullscreen;
  $('back').onclick=backToGrid;
  $('pauseGrid').onclick=$('play').onclick=togglePlayback;
  $('animation').onchange=e=>{openClip(+e.target.value,view,playing);e.target.blur()};
  $('phases').onchange=e=>{seek(+e.target.value);e.target.value='';e.target.blur()};
  $('previous').onclick=()=>adjacent(-1);
  $('next').onclick=()=>adjacent(1);
  $('stepBack').onclick=()=>seek(frame-1);
  $('stepForward').onclick=()=>seek(frame+1);
  $('seek').oninput=e=>seek(+e.target.value);
  $('reset').onclick=()=>filters('all');
  all('.filters button').forEach(el=>el.onclick=()=>filters(el.dataset.side));
  $('toggleFilm').onclick=()=>{
    film.hidden=!film.hidden;
    if(view==='flip')strip=!film.hidden;
    pressed($('toggleFilm'),!film.hidden);
    syncFilm(true);redraw();
  };
  $('framing').onchange=e=>{
    pov=e.target.value==='pov';wrists=e.target.value==='wrists';
    retroPanel.sync();
    e.target.blur();setZoom(1);buildFilm();showFrame(true);
  };
  $('zoom').onclick=()=>setZoom(zoom===1?1.5:zoom===1.5?2:zoom===2?3:1);
  large.onpointerdown=e=>{
    drag={x:e.clientX,y:e.clientY,dx,dy,moved:false};
    large.setPointerCapture(e.pointerId);
  };
  large.onpointermove=e=>{
    if(!drag||zoom===1)return;
    const rx=e.clientX-drag.x,ry=e.clientY-drag.y;
    if(Math.hypot(rx,ry)<3)return;
    drag.moved=true;
    dx=clamp(drag.dx+rx*large.width/large.clientWidth,-large.width*(zoom-1)/2,large.width*(zoom-1)/2);
    dy=clamp(drag.dy+ry*large.height/large.clientHeight,0,large.height*(zoom-1));
    redraw();
  };
  // A double click resets zoom without changing a paused frame.
  large.onpointerup=()=>{if(drag&&!drag.moved&&zoom===1&&scope!=='frame')togglePlayback();drag=null};
  large.onpointercancel=()=>drag=null;
  large.ondblclick=()=>setZoom(1);
  large.onwheel=e=>{
    e.preventDefault();
    const r=large.getBoundingClientRect();
    setZoom(clamp(zoom-.25*Math.sign(e.deltaY),1,3),e.offsetX*large.width/r.width,e.offsetY*large.height/r.height);
  };
  film.onscroll=thumbWindow;
  film.onwheel=e=>{
    if(!e.deltaX&&e.deltaY){
      e.preventDefault();film.scrollLeft+=e.deltaY;
    }
  };
  $('export').onclick=$('screenExport').onclick=saveFile;
  $('copy').onclick=copyReviews;
  $('import').onclick=()=>$('importFile').click();
  $('importFile').onchange=importReviews;
  document.addEventListener('fullscreenchange',()=>{
    if(!document.fullscreenElement&&view==='full')exitFull();
  });
  document.addEventListener('keydown',e=>{
    if(e.altKey||!ready||$('transfer').open||$('collection').open||$('mirrorDialog').open)return;
    if(e.key==='Escape'&&retroPanel.close()){e.preventDefault();return}
    if(e.target.matches('textarea,select,input:not([type=range])')){
      if(e.key==='Escape')e.target.blur();
      return;
    }
    if(view==='game'&&!['g','r'].includes(e.key.toLowerCase()))return gamePreview.keys(e);
    if(!e.ctrlKey&&!e.metaKey&&e.key.toLowerCase()==='v'){
      if(!e.repeat){retro.enabled=!retro.enabled;refreshRetro()}
      e.preventDefault();return;
    }
    if(!e.ctrlKey&&!e.metaKey&&e.key.toLowerCase()==='r'){
      if(!e.repeat)cycleRobe();
      e.preventDefault();return;
    }
    if(!e.ctrlKey&&!e.metaKey&&e.key.toLowerCase()==='g'){
      if(!e.repeat)toggleGear();
      e.preventDefault();return;
    }
    if(view==='drawings'&&e.target.matches('#fitSettings input')&&e.key.startsWith('Arrow'))return;
    if(view==='drawings')return drawingKeys(e);
    if(e.ctrlKey||e.metaKey)return;
    if(e.key==='Escape'&&view!=='grid'){
      if(view==='full')exitFull();else backToGrid();
    }else if(e.key===' '){
      if(!e.repeat)togglePlayback();
    }else if(e.key.toLowerCase()==='f'){
      if(!e.repeat)fullscreen();
    }else if(view==='grid')return;
    else if(e.key==='ArrowRight')seek(frame+1);
    else if(e.key==='ArrowLeft')seek(frame-1);
    else if(e.key==='ArrowUp')adjacent(-1);
    else if(e.key==='ArrowDown')adjacent(1);
    else if(e.key==='Home')seek(0);
    else if(e.key==='End')seek(active().frames.length-1);
    else return;
    e.preventDefault();
  });
  new ResizeObserver(()=>{
    if(!ready)return;
    if(view==='grid')for(const card of cards)card.last=-1;
    else{redraw();syncFilm()}
  }).observe(large);
  window.addEventListener('resize',()=>{for(const card of cards)card.last=-1});
}
const gearLink=()=>location.hash.split('/')[0]==='#gear';
function openHash(){
  if(location.hash.split('/')[0]==='#game')return gamePreview.show(location.hash.split('/')[1]);
  if(libraryHash()){
    if(gearLink()&&!gear.active())toggleGear();
    openLibraryHash();
    return;
  }
  const index=liveClips.findIndex(clip=>location.hash==='#flip/'+clip.id);
  if(index<0){
    backToGrid();
    if(location.hash.split('/')[0]==='#flip')syncBookHash();
    return;
  }
  if(view==='drawings')leaveDrawings('grid');
  if(view==='full')exitFull('flip');
  if(cards[index].el.hidden)filters('all');
  previousTime=0;
  openClip(index,'flip',!reduced,0);
  $('play').focus({preventScroll:true});
}
async function start(){
  document.body.dataset.view='grid';
  bind();
  await Promise.all([art.load(),gear.load(),initRetro()]);
  try{gear.restore(JSON.parse(localStorage.getItem(outfitKey)))}catch{}
  if(gear.active()!==(gearLink()||location.hash.split('/')[0]==='#game'))gear.toggle();
  displayGear(false);
  $('loading').hidden=true;
  buildGrid();
  $('canvasArea').insertAdjacentHTML('afterbegin',dial);
  initLibrary();
  initGearEditor();
  playButtons();
  gallery.hidden=false;
  ready=true;
  gamePreview=makeGamePreview();
  gamePreview.init();
  // Paint every poster once, then animate only visible tiles.
  gridTick();
  openHash();
  const pattern=new URLSearchParams(location.search).get('robe');
  if(gearLink()&&robeNames.includes(pattern)){
    choosePiece(pattern);
    const url=new URL(location.href);
    url.searchParams.delete('robe');
    history.replaceState(null,'',url);
  }
  requestAnimationFrame(tick);
}
function startArchive(){
  const page=document.createElement('iframe');
  page.title='Original finger axes';
  page.style.cssText='display:block;width:100%;height:100dvh;border:0';
  document.body.replaceChildren(page);
  page.srcdoc=legacy;
}
const isArchive=()=>legacy && location.hash==='#legacy';
const archived=Boolean(isArchive());
addEventListener('hashchange',()=>{
  if(Boolean(isArchive())!==archived)location.reload();
  else if(ready)openHash();
});
if(archived)startArchive();
else start().catch(e=>{console.error(e);$('loading').hidden=false;$('loading').textContent='Could not open the hand study. '+e.message});
