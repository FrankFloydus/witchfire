// Visibility is a local preview switch per hand. Hiding a ring keeps its fit.
let editingGear=false,piece='middle',fitModel=null,redrawMirror;
const outfitKey='the-hollow-choir/atelier-outfit-v1';
const isRobe=()=>robeNames.includes(piece);
const controls=[
  ['dx','Across',-90,90,1,' px'],['dy','Down',-90,90,1,' px'],
  ['angle','Angle',-180,180,1,'°'],['roll','Roll',-180,180,1,'°'],
  ['tilt','Tilt',-75,75,1,'°'],['scale','Size',.45,1.8,.01,'%'],
  ['scaleX','Width',.6,1.5,.01,'%','Widen or narrow the sleeve across the wrist. The width axis turns with the sleeve.'],
  ['scaleY','Length',.6,1.5,.01,'%','Stretch or shorten the sleeve from the wrist toward the elbow. The wrist stays in place.']
];
const handSide=()=>drawingId.split('-')[1];
const currentDesign=()=>isRobe()?piece:gear.style(handSide(),piece);
const currentPiece=()=>model.getGear(drawingId,reviewKey(drawingId,piece));
const currentFit=()=>fitModel?model.getModelFit(fitModel)||gearDefaults:effectiveFit(drawingId,piece);
const robeCycle=['none',...lootCatalog.robes.map(d=>d.id)];

function drawThumbnail(id,canvas){
  const c=canvas.getContext('2d');
  c.resetTransform();
  c.clearRect(0,0,canvas.width,canvas.height);
  c.imageSmoothingQuality='high';
  const [w,h]=drawingSizes[id];
  c.scale(canvas.width/w,canvas.height/h);
  c.drawImage(art.source(id),0,0);
  gear.draw(c,id);
  retroRenderer.apply(canvas);
}

function invalidateGear(id){
  gear.invalidate(id);
  globalThis.invalidateGameView?.();
  for(const [key,pic] of pictures)if(!id||key===id)drawThumbnail(key,pic.poster);
  for(const card of cards)card.last=-1;
  for(const cell of film.children)delete cell.dataset.loaded;
  if(view==='drawings')tracing.redraw();
  else if(view==='grid')gridTick();
  else {redraw();thumbWindow()}
}

function persistOutfit(){
  try{localStorage.setItem(outfitKey,JSON.stringify(gear.outfit()))}
  catch{flash('Could not save your outfit locally. Export JSON to keep it.')}
}
function displayGear(persist=true){
  if(persist)persistOutfit();
  if(isRobe()&&gear.robe()!=='none'&&gear.robe()!==piece){
    tracing.cancel();
    piece=gear.robe();
  }
  for(const el of all('[data-toggle-gear]')){
    pressed(el,gear.active());
    el.textContent=gear.active()?'Gear on':gear.robe()==='none'?'Bare':'Jewels off';
  }
  for(const el of all('[data-robe]')){
    const robe=gear.robe();
    el.dataset.style=robe;
    el.textContent={none:'No robe',ragged:'Violet',vespers:'Crimson'}[robe]||designIndex.get(robe).name;
    el.title=(robe==='none'?'No robe':designIndex.get(robe).name)+' · Next robe (R)';
  }
  invalidateGear();
  if(view==='drawings')updateGearEditor();
}
function toggleGear(){gear.toggle();displayGear(false)}
function cycleRobe(){
  gear.setRobe(robeCycle[(robeCycle.indexOf(gear.robe())+1)%robeCycle.length]);
  displayGear();
}

function updateDye(selected){
  const fixed=selected.rarity==='legendary';
  const motion=selected.id===gear.robe()?gear.robeMotion():null;
  const toggle=$('vigilToggle');
  toggle.hidden=!motion;
  if(motion){
    const skulls=motion===ossuary;
    toggle.textContent=(motion.running()?'Pause ':'Animate ')+(skulls?'skulls':'eyes');
    toggle.title=skulls?'Freeze or resume the skulls for fitting':'Freeze or resume the serpent’s eyes for fitting';
  }
  refreshRelics(selected.id);
  $('legendPalette').hidden=!fixed;
  $('palettePanel').hidden=fixed;
  $('jewelPanel').hidden=fixed||isRobe();
  $('dyePanel').hidden=fixed||!isRobe();
  if(fixed){
    $('legendPalette').textContent='Fixed palette · Based on '+baseName(selected);
    return;
  }
  if(isRobe()){
    // The legacy default stores violet as a placeholder. Show the garment's
    // own pigment, including when its sleeves are temporarily hidden.
    const {color,mode,custom}=gear.dye(selected.id),original=!custom||mode==='original';
    $('dyeMode').value=original?'original':mode;
    showColor('dye',original?robePigment(selected.id):color);
    $('resetDye').disabled=!custom;
  }else{
    const finish=gear.colors(selected.id);
    for(const channel of ['metal','gem']){
      const value=finish[channel];
      $(channel+'Color').value=value.startsWith('#')?'custom':value;
      showColor(channel,finishHex(channel,value));
    }
    const solid=selected.id==='band'||selected.head===-1;
    $('gemColor').parentElement.hidden=solid;
    if(solid)$('paletteTarget').value='metal';
  }
  updatePalettes();
}
function setDye(color,mode){
  const current=gear.dye(piece);
  if(current.custom&&current.color===color&&current.mode===mode)return;
  if(!current.custom&&mode==='original')return;
  gear.setDye(color,mode,true,piece);
  displayGear();
}
function chooseDye(color){
  const {mode,custom}=gear.dye(piece);
  setDye(color,!custom||mode==='original'?'painted':mode);
}
function chooseDyeMode(mode){
  const {color,custom}=gear.dye(piece);
  setDye(custom?color:robePigment(piece),mode);
}

const colorPicker=channel=>$(channel==='dye'?'dyeColor':channel+'Picker');
function showColor(channel,hex){
  colorPicker(channel).value=hex;
  $(channel+'Hex').value=hex.toUpperCase();
}
function applyColor(channel,value){
  if(channel==='dye')return chooseDye(value);
  $('paletteTarget').value=channel;
  if(gear.colors(currentDesign())[channel]===value)return updatePalettes();
  gear.setColors(currentDesign(),{[channel]:value});
  displayGear();
}
function initColor(channel){
  const picker=colorPicker(channel),field=$(channel+'Hex');
  picker.oninput=()=>applyColor(channel,picker.value);
  picker.onchange=()=>{applyColor(channel,picker.value);picker.blur()};
  field.title='Enter a hex color, for example #A03B52';
  function target(){
    if(channel==='dye')return;
    $('paletteTarget').value=channel;
    updatePalettes();
  }
  picker.onfocus=target;
  field.onfocus=()=>{target();field.select()};
  field.onkeydown=e=>{
    if(e.key==='Escape')field.value=picker.value.toUpperCase();
    if(e.key==='Enter'||e.key==='Escape'){e.preventDefault();field.blur()}
  };
  field.onblur=()=>{
    const raw=field.value.trim().replace(/^#/,'').toLowerCase();
    if(!/^[a-f\d]{6}$/.test(raw))flash('Use six hex digits, for example #A03B52.');
    else if('#'+raw!==picker.value)applyColor(channel,'#'+raw);
    field.value=picker.value.toUpperCase();
  };
}

// Keep the target local to the editor. Swatches belong to the outfit and
// can be reused across jewelry, robes and hands without changing any fit.
const paletteChannel=()=>isRobe()?'dye':$('paletteTarget').value;
const paletteColor=()=>colorPicker(paletteChannel()).value;
function updatePalettes(preferred=$('paletteSelect').value){
  const list=gear.palettes(),select=$('paletteSelect');
  const active=list.find(p=>p.name===preferred)||list[0];
  if(!list.length){
    if(!select.disabled)select.replaceChildren(new Option('No palettes',''));
  }else if(select.length!==list.length||list.some((p,i)=>select.options[i].value!==p.name)){
    select.replaceChildren(...list.map(p=>new Option(p.name,p.name)));
  }
  if(active)select.value=active.name;
  select.disabled=!active;
  $('paletteTools').hidden=$('paletteActions').hidden=!active;
  $('paletteTarget').hidden=isRobe()||$('gemColor').parentElement.hidden;
  const colors=active?.colors||[],value=paletteColor(),grid=$('paletteColors');
  $('paletteCount').textContent=colors.length===1?'1 color':colors.length+' colors';
  $('addColor').disabled=colors.includes(value);
  $('removeColor').disabled=!colors.includes(value);
  // Keep keyboard focus on a swatch after applying it.
  if(grid.childElementCount!==colors.length||colors.some((hex,i)=>grid.children[i].dataset.color!==hex)){
    grid.replaceChildren(...colors.map(hex=>{
      const button=document.createElement('button');
      button.dataset.color=hex;
      button.style.setProperty('--swatch',hex);
      button.title=hex.toUpperCase();
      button.setAttribute('aria-label','Use '+button.title);
      button.onclick=()=>applyColor(paletteChannel(),hex);
      return button;
    }));
  }
  for(const button of grid.children)pressed(button,button.dataset.color===value);
}
function initPalettes(){
  const select=$('paletteSelect'),form=$('paletteForm'),name=$('paletteName');
  function save(list,selected){
    gear.setPalettes(list);
    updatePalettes(selected);
    persistOutfit();
  }
  function edit(previous=''){
    form.hidden=false;
    form.dataset.previous=previous;
    name.value=previous;
    name.focus();
    name.select();
  }
  function close(){
    form.hidden=true;
    (select.disabled?$('newPalette'):select).focus();
  }
  select.onchange=()=>{form.hidden=true;updatePalettes()};
  $('paletteTarget').onchange=()=>updatePalettes();
  $('newPalette').onclick=()=>edit();
  $('renamePalette').onclick=()=>edit(select.value);
  $('cancelPalette').onclick=close;
  name.onkeydown=e=>{if(e.key==='Escape')close()};
  form.onsubmit=e=>{
    e.preventDefault();
    const list=gear.palettes(),previous=form.dataset.previous,next=name.value.trim();
    if(!next||list.some(p=>p.name!==previous&&p.name.toLowerCase()===next.toLowerCase())){
      flash(next?'That palette name is already in use.':'Enter a palette name.');
      name.focus();
      return;
    }
    if(previous){
      const palette=list.find(p=>p.name===previous);
      if(!palette)return close();
      palette.name=next;
    }else list.push({name:next,colors:[]});
    save(list,next);
    close();
  };
  $('deletePalette').onclick=()=>{
    if(!confirm('Delete “'+select.value+'” and its saved colors? Applied colors will stay.'))return;
    form.hidden=true;
    save(gear.palettes().filter(p=>p.name!==select.value));
  };
  function changeColor(add){
    const list=gear.palettes(),palette=list.find(p=>p.name===select.value),hex=paletteColor();
    if(!palette)return;
    if(add)palette.colors.push(hex);
    else palette.colors=palette.colors.filter(color=>color!==hex);
    save(list,palette.name);
  }
  $('addColor').onclick=()=>changeColor(true);
  $('removeColor').onclick=()=>changeColor(false);
}

function pickGear([x,y],id=drawingId){
  const side=id.split('-')[1];
  let pick=null,nearest=Infinity;
  if(gear.active())for(const slot of slotNames){
    const f=fitting(id,slot);
    if(f.hidden||!gear.on(side,slot))continue;
    const d=Math.hypot(x-f.x,y-f.y)/f.radius;
    if(d<1.38 && d<nearest){pick=slot;nearest=d}
  }
  if(gear.robe()==='none'||(pick&&pick!=='cuff'))return pick;
  const {matrix,image}=gear.cloth(id,gear.robe());
  const p=new DOMMatrix(matrix).inverse().transformPoint({x,y});
  const fabric=p.x>=0&&p.x<image.width&&p.y>=0&&p.y<image.height&&
     image.getContext('2d').getImageData(p.x,p.y,1,1).data[3]>40;
  if(!fabric)return pick;
  // Test the painted cuff at the pointer, not its bounding circle. Fabric
  // is selectable in a cutout, and an exposed edge remains draggable.
  if(gear.active()&&gear.on(side,'cuff')&&cuffLayer(id,gear.robe())>0){
    const probe=surface(1,1).getContext('2d');
    probe.translate(-Math.floor(x),-Math.floor(y));
    gear.renderSlot(probe,id,'cuff');
    if(probe.getImageData(0,0,1,1).data[3]>40)return 'cuff';
  }
  return gear.robe();
}
function choosePiece(name){
  if(name==='robe')name=gear.robe()!=='none'?gear.robe():isRobe()?piece:'ragged';
  if(name!==piece){tracing.cancel();fitModel=null}
  piece=name;
  if(isRobe()&&gear.robe()!==piece){
    gear.setRobe(piece);
    displayGear();
    return;
  }
  updateGearEditor();
}
function savePiece(patch){
  model.setGear(drawingId,reviewKey(drawingId,piece),patch);
  if('fit' in patch)invalidateGear(drawingId);
  updateGearEditor();
  reportSave();
}
function setFitScope(shared){
  fitModel=shared?currentDesign():null;
  updateGearEditor();
}
function usePoseFit(){
  if(fitModel)setFitScope(false);
}
function saveFit(fit){
  if(!fitModel){savePiece({fit});return}
  model.setModelFit(fitModel,fit);
  invalidateGear();
  updateGearEditor();
  reportSave();
}

// Keep this independent of both system clipboard and outfit selection.
// Several new pieces can receive the same calibrated placement in sequence.
let copiedPosition=null;
function copyPosition(){
  const shared=!!fitModel,id=currentDesign();
  copiedPosition={type:designType(),shared,name:designIndex.get(id).name,
    fit:shared?model.getModelFit(id):{...combinedFit(drawingId,piece)},
    layer:isRobe()?(shared?model.getCuffLayer(null,id):robeLayer(drawingId,id)):null};
  updatePositionTools();
}
function canPaste(){
  return copiedPosition && copiedPosition.type===designType() && copiedPosition.shared===!!fitModel;
}
function pastePosition(){
  if(!canPaste())return;
  const id=currentDesign(),source=copiedPosition;
  let fit=source.fit;
  if(!fitModel){
    // Position and rotation add, scale multiplies. Solve for the new
    // local values without changing this model on any other drawing.
    const global=model.getModelFit(id)||gearDefaults;
    fit={dx:fit.dx-global.dx,dy:fit.dy-global.dy,angle:fit.angle-global.angle,
      tilt:fit.tilt-global.tilt,roll:fit.roll-global.roll,scale:fit.scale/global.scale,
      ...(isRobe()?localRobeScale(fit,global):{})};
  }
  try{
    saveFit(fit);
  }catch(error){
    if(!error.message.startsWith('Invalid gear fit for '))throw error;
    flash('Position outside the fit range. Check All poses for this model.');
    return;
  }
  if(isRobe() && (fitModel || robeLayer(drawingId,id)!==source.layer))saveCuffLayer(source.layer);
  flash('Position pasted on '+designIndex.get(id).name);
}
function layerRobe(){
  return isRobe()?piece:piece==='cuff'?gear.robe():'none';
}
function saveCuffLayer(value){
  const robe=layerRobe();
  if(robe==='none')return;
  const target=fitModel?null:drawingId;
  model.setCuffLayer(target,robe,value);
  invalidateGear(target);
  updatePositionTools();
  reportSave();
}
function saveCuffPair(value){
  const robe=layerRobe();
  if(robe==='none')return;
  const target=fitModel?null:drawingId;
  model.setCuffPair(target,robe,designFor(drawingId,'cuff'),value);
  invalidateGear(target);
  updatePositionTools();
  reportSave();
}
function updatePositionTools(){
  updateMirrorTools();
  const clip=copiedPosition;
  $('pastePosition').disabled=!canPaste();
  const info=$('positionSource');
  info.hidden=!clip;
  if(clip){
    const scope=clip.shared?'All poses':'This pose';
    const hint=clip.type!==designType()?'Select '+clip.type:canPaste()?scope:'Select '+scope;
    info.textContent=clip.name+' · '+hint;
    info.title=clip.name+' · '+scope;
  }
  const robe=layerRobe();
  $('cuffLayerTools').hidden=robe==='none';
  if(robe==='none')return;
  const local=model.getCuffLayer(drawingId,robe),shared=model.getCuffLayer(null,robe);
  const chosen=fitModel?shared:local;
  const order=chosen??shared??1;
  pressed($('cuffAbove'),order===1);
  pressed($('cuffBelow'),order===-1);
  $('resetCuffLayer').disabled=chosen===null;
  $('resetCuffLayer').title=fitModel?'Reset this robe to Above':'Inherit the layer for this robe';
  const cuff=designFor(drawingId,'cuff');
  const here=model.getCuffPair(drawingId,robe,cuff);
  const every=model.getCuffPair(null,robe,cuff);
  const selected=fitModel?every:here;
  const above=cuffLayer(drawingId,robe)===1;
  pressed($('pairAuto'),selected===null);
  pressed($('pairAbove'),selected===1);
  pressed($('pairBelow'),selected===-1);
  $('cuffLayerTitle').textContent='Robe default · '+designIndex.get(robe).name;
  $('cuffPairTitle').textContent=designIndex.get(cuff).name+' × '+designIndex.get(robe).name;
  const from=here!==null?'This pair · This pose':every!==null?'This pair · All poses':
    local!==null?'Robe · This pose':shared!==null?'Robe · All poses':'Default';
  const hidden=gear.robe()!==robe||!gear.active()||!gear.on(handSide(),'cuff');
  $('cuffLayerHint').textContent=(hidden?'Hidden · ':'')+(above?'Cuff above':'Cuff below')+' · '+from;
}
function initPositionTools(){
  $('scopeHint').insertAdjacentHTML('afterend',`
    <div id="positionTools">
      <div class="positionRow">
        <button id="copyPosition" type="button" title="Copy placement in the selected scope">Copy position</button>
        <button id="pastePosition" type="button" title="Apply to another item of this type. Keep colors." disabled>Paste position</button>
      </div>
      <div id="positionSource" role="status" hidden></div>
      <button id="propagateOpen" type="button" aria-haspopup="dialog" hidden>Propagate</button>
      <div class="positionRow">
        <button id="mirrorOpen" type="button">Mirror</button>
        <button id="mirrorUndo" type="button" disabled>Undo mirror</button>
      </div>
      <div id="mirrorResult" role="status" hidden></div>
    </div>
    <div id="cuffLayerTools" role="group" aria-label="Cuff layering" hidden>
      <div id="cuffPairTitle"></div>
      <div class="positionRow" role="group" aria-labelledby="cuffPairTitle">
        <button id="pairAuto" type="button" title="Remove only this pair’s override in the selected scope">Auto</button>
        <button id="pairAbove" type="button" title="Only this cuff and robe">+1 Above</button>
        <button id="pairBelow" type="button" title="Only this cuff and robe">−1 Below</button>
      </div>
      <div id="cuffLayerHint" role="status"></div>
      <div id="cuffLayerTitle"></div>
      <div class="positionRow" role="group" aria-labelledby="cuffLayerTitle">
        <button id="cuffAbove" type="button" title="All cuffs without a pair override">+1 Above</button>
        <button id="cuffBelow" type="button" title="All cuffs without a pair override">−1 Below</button>
        <button id="resetCuffLayer" type="button" aria-label="Reset cuff layer">Reset</button>
      </div>
    </div>`);
  $('copyPosition').onclick=copyPosition;
  $('pastePosition').onclick=pastePosition;
  $('pairAuto').onclick=()=>saveCuffPair(null);
  $('pairAbove').onclick=()=>saveCuffPair(1);
  $('pairBelow').onclick=()=>saveCuffPair(-1);
  $('cuffAbove').onclick=()=>saveCuffLayer(1);
  $('cuffBelow').onclick=()=>saveCuffLayer(-1);
  $('resetCuffLayer').onclick=()=>saveCuffLayer(null);
}
// Only offer explicit corrections on this hand and slot. The opposite
// drawing has a separate registration, even for the same pose name.
function fitSources(){
  const copy=$('copyFitFrom');
  if(fitModel){$('copyFitRow').hidden=true;return}
  const sourceIds=liveIds.filter(id=>id!==drawingId&&id.endsWith('-'+handSide())&&
    model.getGear(id,reviewKey(id,piece)).fit);
  const signature=[currentDesign(),drawingId,piece,...sourceIds].join('|');
  if(copy.dataset.source!==signature){
    copy.dataset.source=signature;
    copy.replaceChildren(new Option('Copy fit from…',''),...sourceIds.map(id=>new Option(poseName(id),id)));
  }
  $('copyFitRow').hidden=!sourceIds.length;
  $('copyFit').disabled=!copy.value;
}
function syncDrawingHash(){
  const hash=editingGear?'#gear/'+drawingId:'#drawings';
  if(view==='drawings'&&location.hash!==hash)history.replaceState(null,'',hash);
}
function gearMode(enabled){
  editingGear=enabled;
  fitModel=null;
  $('artPanel').hidden=enabled;
  $('gearPanel').hidden=!enabled;
  $('lines').hidden=enabled;
  document.querySelector('.dragHelp').textContent=enabled?'Drag a piece · Wheel to zoom · Space + drag to pan':'Wheel to zoom · Space + drag to pan';
  pressed($('artTab'),!enabled);
  pressed($('gearTab'),enabled);
  tracing.cancel();
  tracing.redraw();
  updateGearEditor();
  syncDrawingHash();
}
function libraryHash(){return ['#gear','#drawings'].includes(location.hash.split('/')[0])}
function openLibraryHash(){
  const [mode,id]=location.hash.split('/');
  gearMode(mode==='#gear');
  enterDrawings(pictures.has(id)?id:drawingId);
}

function updateGearEditor(){
  if(!editingGear)return;
  const side=handSide(),cloth=isRobe(),enabled=cloth?gear.robe()===piece:gear.on(side,piece);
  const review=currentPiece(), f=fitting(drawingId,piece);
  const selected=designIndex.get(currentDesign());
  if(fitModel!==selected.id)fitModel=null;
  const allPoses=Boolean(fitModel);
  const values=currentFit();
  updateDye(selected);
  $('rollHint').hidden=!cloth;
  if(cloth){
    const limited=Math.abs(f.roll)>=60;
    $('rollHint').dataset.limited=String(limited);
    $('rollTotal').value=(f.roll>0?'+':'')+f.roll+'°'+(limited?' max':'');
    $('fit-roll').setAttribute('aria-describedby','rollHint');
  }else $('fit-roll').removeAttribute('aria-describedby');
  const status=cloth&&!enabled?'Robe hidden. Choose Shown to fit this sleeve.':
    cloth?'Drag the sleeve to fit this wrist. The cuff stays in place.':
    f.hidden?'Covered by fingers. Use Drawing to mark a visible axis.':
    !gear.active()?'Press G to show jewelry.':
    !enabled?'Hidden on the '+side+' hand in every pose.':
    Math.cos(f.roll*deg)<=.015 && selected.id!=='band' && selected.head!==-1?'Palm side · the setting faces away.':'Drag to move. Roll turns the piece around the '+(piece==='cuff'?'wrist.':'finger.');
  $('fitStatus').textContent=status;
  $('designMeta').dataset.grade=selected.rarity;
  $('designMeta').textContent=designLevel(selected);
  for(const [type,control] of Object.entries(designControls)){
    const select=$(control);
    select.hidden=type!==designType();
    if(select.hidden)continue;
    select.value=selected.id;
    select.dataset.grade=selected.rarity;
    select.title=selected.name+' · '+designLevel(selected);
  }
  $('pieceLabel').textContent=selected.name+' · '+sides[side]+' '+(cloth?'sleeve':piece)+' · '+poseName(drawingId);
  $('worn').title=cloth?'Show or hide both sleeves':'Show or hide on this hand across all poses';
  $('worn').textContent=enabled?'Shown':'Hidden';
  pressed($('worn'),enabled);
  pressed($('poseFit'),!allPoses);
  pressed($('allPoses'),allPoses);
  $('scopeHint').hidden=!allPoses;
  $('resetFit').disabled=!(allPoses?model.getModelFit(selected.id):review.fit);
  $('resetFit').title=allPoses?'Remove the shared correction for '+selected.name:'Reset only this pose';
  updatePositionTools();
  fitSources();
  for(const el of all('[data-piece]')){
    const robeTab=el.dataset.piece==='robe';
    const name=robeTab?(cloth?piece:gear.robe()==='none'?'ragged':gear.robe()):el.dataset.piece;
    const rec=model.getGear(drawingId,reviewKey(drawingId,name));
    pressed(el,piece===name);
    el.dataset.badge=rec.fit?'·':'';
    el.classList.toggle('muted',robeTab?gear.robe()==='none':!gear.on(side,name));
  }
  for(const [key,,min,max,,unit] of controls){
    const el=$('fit-'+key);
    const sleeveRoll=cloth&&key==='roll';
    el.parentElement.hidden=cloth?key==='tilt':robeScaleKeys.includes(key);
    el.disabled=el.parentElement.hidden||f.hidden||(cloth&&!enabled);
    const raw=values[key]??1;
    el.min=Math.min(sleeveRoll?-45:min,raw);
    el.max=Math.max(sleeveRoll?45:max,raw);
    if(+el.value!==raw)el.value=raw;
    el.style.setProperty('--fill',100*(+el.value-el.min)/(el.max-el.min)+'%');
    const value=unit==='%'?Math.round(100*raw):Math.round(100*raw)/100;
    const label=(sleeveRoll&&value>0?'+':'')+value+unit;
    $('value-'+key).textContent=label;
    el.setAttribute('aria-valuetext',label);
  }
}
const designControls={rings:'ringStyle',cuffs:'cuffStyle',robes:'robeStyle'};
const grades=['base','legendary'];
const gradeTitles={all:'All',base:'Bases',legendary:'Legendary',new:'New',gothic:'Gothic'};
// Pin this release to its paintings. New is a gallery filter, never a saved rarity.
const gothicRobe=d=>['legendG','legendH','legendI'].includes(vestmentCells.get(d.id)?.sheet);
function matchesCollection(d,filter){
  if(filter==='gothic')return gothicRobe(d);
  if(filter!=='new')return filter==='all'||d.rarity===filter;
  return d.rarity==='legendary' && (d.head>=25 ||
    ['legendD','legendE','legendF','legendG','legendH','legendI'].includes(vestmentCells.get(d.id)?.sheet));
}
const designLevel=d=>(d.rarity==='base'?'Base':'Legendary')+' · Lv. '+d.level;
const baseName=d=>designIndex.get(d.baseId)?.name||d.baseId;
const designType=()=>isRobe()?'robes':piece==='cuff'?'cuffs':'rings';
function selectDesign(name){
  // Ordinary switches still default to This pose. During a repeated
  // All poses transfer, keep the selected scope on each destination.
  const shared=fitModel&&canPaste();
  if(isRobe()){
    choosePiece(name);
    if(shared)setFitScope(true);
    return;
  }
  if(!gear.setStyle(handSide(),piece,name))return;
  fitModel=shared?name:null;
  if(!gear.active())gear.toggle();
  gear.set(handSide(),piece,true);
  displayGear();
}

// Only allocate painted thumbnails for rows that reach the viewport. The
// collector may hold hundreds of robes, each cut from a much larger source image.
let collectionObserver;
function paintDesign(button){
  const pic=button.querySelector('canvas'),c=pic.getContext('2d'),id=button.dataset.design;
  c.imageSmoothingQuality='high';
  if(isRobe())c.drawImage(gear.thumbnail(id),0,0,pic.width,pic.height);
  else gear.renderSlot(c,drawingId,piece,{fit:{x:138,y:111,radius:100,angle:-90,tilt:3,roll:0},design:id});
}
function observeDesigns(grid){
  const observer=new IntersectionObserver(entries=>{
    if(observer!==collectionObserver||!$('collection').open)return;
    for(const entry of entries)if(entry.isIntersecting){
      observer.unobserve(entry.target);
      paintDesign(entry.target);
    }
  },{root:grid,rootMargin:'64px 0px'});
  for(const button of grid.children)observer.observe(button);
  collectionObserver=observer;
}
function designButton(design){
  const btn=document.createElement('button'),pic=isRobe()?surface(246,222):surface(276,214);
  btn.dataset.design=design.id;
  btn.dataset.grade=design.rarity;
  pressed(btn,design.id===currentDesign());
  btn.tabIndex=-1;
  pic.setAttribute('aria-hidden','true');
  const label=document.createElement('small'),name=document.createElement('span');
  label.textContent=designLevel(design);
  name.textContent=design.name;
  btn.append(label,pic,name);
  if(design.rarity==='legendary'){
    const parent=document.createElement('em');
    parent.textContent='From '+baseName(design);
    btn.append(parent);
  }
  btn.onclick=()=>{$('collection').close();selectDesign(design.id)};
  return btn;
}
function filterCollection(grade,initial=false){
  collectionObserver?.disconnect();
  const grid=$('collectionGrid'),items=lootCatalog[grid.dataset.type];
  const normalize=s=>s.toLowerCase().replace(/['’]/g,'');
  const query=normalize($('collectionSearch').value).replace(/\b(?:level|lv\.?)\s*(?=\d)/g,' ').trim().split(/\s+/);
  const matches=items.filter(d=>{
    const gothic=gothicRobe(d);
    const names=normalize([d.name,d.id,d.rarity,d.baseId,baseName(d),gothic?'gothic':''].join(' '));
    return query.every(word=>/^\d+$/.test(word)?Number(word)===Number(d.level):names.includes(word));
  });
  for(const filter of all('[data-grade-filter]')){
    const value=filter.dataset.gradeFilter;
    filter.hidden=value==='gothic'&&!isRobe();
    pressed(filter,value===grade);
    const count=document.createElement('small');
    count.textContent=matches.filter(d=>matchesCollection(d,value)).length;
    filter.replaceChildren(gradeTitles[value],count);
  }
  grid.dataset.filter=grade;
  const visible=matches.filter(d=>matchesCollection(d,grade));
  $('collectionCount').textContent=visible.length+' / '+items.length;
  $('collectionEmpty').hidden=visible.length>0;
  grid.replaceChildren(...visible.map(designButton));
  grid.scrollTop=0;
  if(!visible.length)return;
  const chosen=grid.querySelector('[aria-pressed=true]');
  const start=(initial&&chosen)||grid.firstElementChild;
  start.tabIndex=0;
  if(initial&&chosen)chosen.scrollIntoView({block:'nearest'});
  observeDesigns(grid);
}
function browseGear(){
  const type=designType();
  $('collectionGrid').dataset.type=type;
  $('collectionTitle').textContent=isRobe()?'Robes':(piece==='cuff'?'Bracelets':'Rings')+
    ' · '+sides[handSide()]+' '+(piece==='cuff'?'wrist':piece);
  $('collectionSearch').value='';
  $('collectionSearch').placeholder=isRobe()?'Name, base, level or gothic':'Search name, base or level';
  $('collection').showModal();
  filterCollection('all',true);
  if(!matchMedia('(pointer:coarse)').matches)$('collectionSearch').focus();
}
function initCollection(){
  const grid=$('collectionGrid'),search=$('collectionSearch');
  $('browseGear').onclick=browseGear;
  $('dismissCollection').onclick=()=>$('collection').close();
  $('collection').onclose=()=>{
    if($('collection').open)return;
    collectionObserver?.disconnect();
    grid.replaceChildren();
  };
  for(const btn of all('[data-grade-filter]'))btn.onclick=()=>filterCollection(btn.dataset.gradeFilter);
  $('clearCollection').onclick=()=>{search.value='';filterCollection('all');search.focus()};
  search.oninput=()=>filterCollection(grid.dataset.filter);
  search.onkeydown=e=>{
    if(e.key==='ArrowDown'){e.preventDefault();grid.firstElementChild?.focus()}
    if(e.key==='Enter'&&grid.children.length===1){e.preventDefault();grid.firstElementChild.click()}
  };
  // Tab visits the collection once. Arrow keys move within the responsive grid.
  grid.onfocusin=e=>{
    const prior=grid.querySelector('[tabindex="0"]');
    if(prior)prior.tabIndex=-1;
    e.target.tabIndex=0;
  };
  grid.onkeydown=e=>{
    const columns=getComputedStyle(grid).gridTemplateColumns.split(' ').length;
    const index=Array.prototype.indexOf.call(grid.children,e.target);
    const next={ArrowLeft:index-1,ArrowRight:index+1,ArrowUp:index-columns,
      ArrowDown:index+columns,Home:0,End:grid.children.length-1}[e.key];
    if(next===undefined)return;
    e.preventDefault();
    grid.children[Math.max(0,Math.min(grid.children.length-1,next))].focus();
  };
}
function initGearEditor(){
  initPositionTools();
  redrawMirror=initMirror();
  $('vigilToggle').onclick=()=>{
    gear.robeMotion()?.toggle();
    updateGearEditor();
  };
  for(const btn of all('[data-toggle-gear]'))btn.onclick=toggleGear;
  for(const btn of all('[data-robe]'))btn.onclick=cycleRobe;
  initCollection();
  for(const [type,control] of Object.entries(designControls)){
    const select=$(control);
    for(const grade of grades){
      const group=document.createElement('optgroup');
      group.label=gradeTitles[grade];
      group.dataset.grade=grade;
      for(const d of lootCatalog[type])if(d.rarity===grade)group.append(new Option(d.name,d.id));
      select.append(group);
    }
    select.onchange=e=>{selectDesign(e.target.value);e.target.blur()};
  }
  for(const [channel,options] of [['metal',metalOptions],['gem',gemOptions]]){
    const select=$(channel+'Color');
    for(const [id,name] of Object.entries(options))select.add(new Option(name,id));
    const custom=new Option('Custom','custom');
    custom.disabled=true;
    select.add(custom);
    select.onchange=()=>{
      applyColor(channel,select.value);
      select.blur();
    };
  }
  $('resetDye').onclick=()=>{gear.resetDye(piece);displayGear()};
  $('dyeMode').onchange=e=>{chooseDyeMode(e.target.value);e.target.blur()};
  for(const channel of ['metal','gem','dye'])initColor(channel);
  initPalettes();
  for(const [i,name] of [...slotNames,'robe'].entries()){
    const btn=document.createElement('button');
    btn.dataset.piece=name;
    btn.textContent=name[0].toUpperCase()+name.slice(1);
    btn.title=(name==='robe'?'Fit a sleeve':pieceNames[name])+' ('+(i+1)+')';
    btn.onclick=()=>choosePiece(name);
    $('pieceTabs').append(btn);
  }
  for(const [key,title,min,max,step,,hint] of controls){
    const el=document.createElement('label');
    el.htmlFor='fit-'+key;
    el.textContent=title;
    const input=document.createElement('input'),out=document.createElement('output');
    input.type='range';input.min=min;input.max=max;input.step=step;input.id=el.htmlFor;
    input.value=gearDefaults[key]??1;
    out.id='value-'+key;
    out.setAttribute('for',input.id);
    input.oninput=()=>{
      if(input.disabled||(!isRobe()&&robeScaleKeys.includes(key)))return;
      saveFit({...currentFit(),[key]:+input.value});
    };
    // Keep keyboard focus while stepping the slider. Home and End adjust
    // the focused fit, leaving the current drawing in place.
    input.onkeydown=e=>{if(e.key==='Home'||e.key==='End')e.stopPropagation()};
    input.onpointerup=()=>input.blur();
    el.append(input,out);
    if(hint){
      const help=document.createElement('span');
      help.id='hint-'+key;
      help.setAttribute('role','tooltip');
      help.textContent=hint;
      el.className='robeDimension';
      el.append(help);
      input.setAttribute('aria-label',title);
      input.setAttribute('aria-describedby',help.id);
    }
    $('fitSettings').append(el);
    if(key==='roll')$('fitSettings').append($('rollHint'));
  }
  $('artTab').onclick=()=>gearMode(false);
  $('gearTab').onclick=()=>{
    if(!gear.active())toggleGear();
    gearMode(true);
  };
  $('poseFit').onclick=()=>setFitScope(false);
  $('allPoses').onclick=()=>setFitScope(true);
  $('resetFit').onclick=()=>saveFit(null);
  $('copyFitFrom').onchange=e=>{$('copyFit').disabled=!e.target.value;e.target.blur()};
  $('copyFit').onclick=()=>{
    const id=$('copyFitFrom').value;
    if(!id||fitModel)return;
    const source=model.getGear(id,reviewKey(id,piece)).fit;
    if(source)saveFit({...source});
  };
  $('worn').onclick=()=>{
    if(isRobe()){
      gear.setRobe(gear.robe()===piece?'none':piece);
      displayGear();return;
    }
    if(!gear.active())gear.toggle();
    gear.set(handSide(),piece,!gear.on(handSide(),piece));
    displayGear();
  };
  $('wearAll').onclick=()=>{
    for(const side of ['left','right'])for(const slot of ['index','middle','thumb'])gear.setStyle(side,slot,'domani');
    gear.reset();displayGear();
  };
}
