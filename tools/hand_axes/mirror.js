// Both clipboard and Mirror start with the visible proportions. The shared
// correction is already applied to the destination, so store only the ratio.
const robeScaleKeys=['scaleX','scaleY'];
function localRobeScale(total,shared){
  const result={};
  for(const key of robeScaleKeys){
    const factor=(total[key]??1)/(shared[key]??1);
    if(Math.abs(factor-1)>1e-9)result[key]=factor;
  }
  return result;
}

// Mirror one correction between two independently registered drawings.
// In the local bone frame the axial component stays put and the transverse
// component changes sign. Measure both in units of the local finger radius.
function mirrorFit(source,target,slot,shared){
  const cloth=robeNames.includes(slot);
  const a=fitting(source,slot,true),b=fitting(target,slot,true);
  const pose=fitting(source,slot), origin=fitting(target,slot,false,gearDefaults);
  if(pose.hidden||origin.hidden)return null;
  const theta=(a.angle+b.angle)*deg, k=b.radius/a.radius;
  const x=pose.x-a.x,y=pose.y-a.y;
  const g=shared||gearDefaults;
  const angle=b.angle-(pose.angle-a.angle)-origin.angle-g.angle;
  const wrap=v=>v-360*Math.round(v/360);
  // Fabric already flips its texture on the right. Positive roll always
  // means toward the thumb. Metalwork instead rotates around the bone.
  const roll=cloth?pose.roll:b.roll-(pose.roll-a.roll);
  const fit={
    dx:b.x-origin.x+k*(Math.cos(theta)*x+Math.sin(theta)*y)-g.dx,
    dy:b.y-origin.y+k*(Math.sin(theta)*x-Math.cos(theta)*y)-g.dy,
    angle:wrap(angle),
    roll:cloth?roll-g.roll:wrap(roll-origin.roll-g.roll),
    tilt:cloth?0:b.tilt+(pose.tilt-a.tilt)-origin.tilt-g.tilt,
    scale:pose.radius/a.radius/g.scale
  };
  if(cloth)Object.assign(fit,localRobeScale(pose,g));
  for(const field in fit)fit[field]=Number(fit[field].toFixed(6));
  return fit;
}

function otherHand(id){
  return id.endsWith('-left')?'right':'left';
}
function oppositeDrawing(id){
  return id.split('-')[0]+'-'+otherHand(id);
}
function mirrorEntry(source,slot){
  const id=oppositeDrawing(source),design=designFor(source,slot);
  const key=reviewKey(source,slot),shared=model.getModelFit(design);
  const adjusted=model.getGear(source,key).fit||(slotNames.includes(slot)&&model.getGear(source,slot).fit)||
    model.getDrawing(source).axes[slot]||shared;
  return placementEntry({source,id,slot,design,key,shared,adjusted,fit:mirrorFit(source,id,slot,shared)});
}
// Both batch tools protect the same records, including legacy shared slots.
function placementEntry({source,id,slot,design,key,shared,adjusted,fit}){
  const cloth=robeNames.includes(slot);
  const entry=model.getGear(id,key);
  const legacy=cloth?null:model.getGear(id,slot);
  const prior=entry.fit||legacy?.fit;
  // An omitted factor means 100%. A neutral source still differs from a
  // stretched destination, whose saved edit must stay protected.
  const keys=Object.keys(gearDefaults);
  if(cloth)keys.push(...robeScaleKeys);
  const protectedBy=prior?'Saved fit':model.getDrawing(id).axes[slot]?'Traced axis':
    [entry,legacy].some(r=>r&&(r.verdict!=='pending'||r.note.trim()))?'Protected':
    shared?'Shared fit':'';
  const row={source,id,slot,design,key,protectedBy,before:entry.fit,fit};
  if(!fit)row.skip='Occluded';
  else if(!adjusted)row.skip='No source edit';
  else if(Math.abs(fit.dx)>1024||Math.abs(fit.dy)>1024||Math.abs(fit.tilt)>180||
          fit.scale<.25||fit.scale>3||
          (cloth&&robeScaleKeys.some(k=>fit[k]<.5||fit[k]>2)))row.skip='Outside range';
  else if(keys.every(k=>Math.abs((fit[k]??1)-((prior||gearDefaults)[k]??1))<1e-6))
    row.skip='Already aligned';
  return row;
}
function mirrorPlan(mode){
  const sourceIds=mode==='all'?liveIds.filter(id=>id.endsWith('-'+handSide())):[drawingId];
  const parts=mode==='pose'?[...slotNames,...(gear.robe()==='none'?[]:[gear.robe()])]:[piece];
  return sourceIds.flatMap(id=>parts.map(slot=>mirrorEntry(id,slot)));
}

// Preview with the actual renderer, without changing equipped designs, the
// drawing cache, browser storage or any review. The proposed slots show
// the source models even if a different item is currently equipped there.
function paintMirror(canvas,id,rows,after,detail=false){
  const c=canvas.getContext('2d'),[w,h]=drawingSizes[id],side=id.split('-')[1];
  const parts=new Map(rows.map(row=>[row.slot,row]));
  function sample(slot){
    const row=parts.get(slot);
    if(!row||!after)return {design:designFor(id,slot),fit:fitting(id,slot)};
    const {key,design}=row;
    const local=row.apply?row.fit:model.getGear(id,key).fit||
      (slotNames.includes(slot)&&model.getGear(id,slot).fit)||gearDefaults;
    return {design,fit:fitting(id,slot,false,composeFit(local,model.getModelFit(design)))};
  }
  const robe=rows.find(row=>robeNames.includes(row.slot))?.slot||gear.robe();
  const below=cuffLayer(id,robe,sample('cuff').design)<0;
  const drawSlot=slot=>{
    if(parts.has(slot)||(gear.active()&&gear.on(side,slot)))gear.renderSlot(c,id,slot,sample(slot));
  };
  c.resetTransform();
  c.clearRect(0,0,canvas.width,canvas.height);
  const anchor=detail&&fitting(id,rows[0].slot,false,gearDefaults);
  if(anchor&&!anchor.hidden){
    // Keep the finger, not the floating ring, at the center of the close-up.
    const scale=canvas.width/(anchor.radius*9);
    c.translate(canvas.width/2,canvas.height/2);
    c.scale(scale,scale);
    c.translate(-anchor.x,-anchor.y);
  }else{
    const scale=Math.min(canvas.width/w,canvas.height/h);
    c.translate((canvas.width-w*scale)/2,canvas.height-h*scale);
    c.scale(scale,scale);
  }
  c.imageSmoothingQuality='high';
  c.drawImage(art.source(id),0,0);
  if(below)drawSlot('cuff');
  if(robe!=='none')gear.drawRobe(c,id,robe,sample(robe).fit);
  for(const slot of fittings[id].order||['cuff','middle','index','thumb']){
    if(!below||slot!=='cuff')drawSlot(slot);
  }
  retroRenderer.apply(canvas);
}

function updateMirrorTools(){
  const target=sides[otherHand(drawingId)],depth=model.mirrorDepth();
  $('mirrorOpen').textContent='Mirror to '+target.toLowerCase();
  $('propagateOpen').hidden=!fingers.includes(piece);
  $('propagateOpen').textContent='Propagate · '+sides[handSide()]+' '+piece+(piece==='thumb'?'':' finger');
  const action=model.lastFitAction()==='propagate'?'propagation':'mirror';
  $('mirrorUndo').disabled=!depth;
  $('mirrorUndo').textContent='Undo '+action;
  $('mirrorUndo').title=depth?'Undo the last '+action+' · Ctrl+Z · '+depth+' available':'No batch to undo';
}
function gearBatchDone(message){
  invalidateGear();
  for(const id of liveIds)showDrawingStatus(id);
  updateGearEditor();
  reportSave();
  $('mirrorResult').textContent=message;
  $('mirrorResult').hidden=false;
  flash(message);
}
function undoGearBatch(){
  if(!model.mirrorDepth())return;
  try{
    const label=model.lastFitAction()==='propagate'?'Propagation':'Mirror';
    const {count,skipped}=model.mirrorUndo();
    gearBatchDone('Restored '+count+(skipped?' · Kept '+skipped+' later edits':' · '+label+' undone'));
  }catch(e){flash(e.message)}
}
function initMirror(){
  const panel=$('mirrorDialog'),overwrite=$('mirrorOverwrite'),apply=$('mirrorApply');
  const poseSelect=$('propagatePose'),list=$('mirrorList');
  let scope,rows,focus,propagate,paintPair;
  const slotTitle=s=>robeNames.includes(s)?'Robe':s[0].toUpperCase()+s.slice(1);
  const plan=()=>propagate?propagationPlan(scope):mirrorPlan(scope);
  const rowId=r=>propagate?r.id+'/'+r.key:r.source;
  function showPair(row){
    focus=rowId(row);
    const {source,id}=row;
    const group=propagate?[row]:rows.filter(r=>r.source===source);
    for(const b of list.children)pressed(b,b.dataset.source===focus&&(propagate||scope==='all'));
    $('mirrorSourceLabel').textContent=poseName(source)+' · '+sides[handSide()];
    $('mirrorTargetLabel').textContent=poseName(id)+' · '+(propagate?designIndex.get(row.design).name:sides[otherHand(source)]+' preview');
    const detail=propagate&&$('ringDetail').checked;
    paintPair=()=>{
      paintMirror($('mirrorSource'),source,group,false,detail);
      paintMirror($('mirrorTarget'),id,group,true,detail);
    };
    paintPair();
  }
  function showList(){
    const selectable=propagate||scope==='all';
    const visible=scope==='rings'?rows.filter(row=>row.id===poseSelect.value):rows;
    list.replaceChildren();
    for(const row of visible){
      const lock=!row.skip&&row.protectedBy;
      const item=document.createElement(selectable?'button':'div');
      if(selectable){
        item.dataset.source=rowId(row);
        item.onclick=()=>showPair(row);
      }
      const label=document.createElement('span'),state=document.createElement('small');
      if(propagate)label.textContent=scope==='ring'?poseName(row.id):designIndex.get(row.design).name;
      else label.textContent=scope==='all'?poseName(row.source):slotTitle(row.slot)+' · '+designIndex.get(row.design).name;
      state.textContent=row.skip||(lock?(overwrite.checked?'Replace':row.protectedBy):'Ready');
      item.dataset.status=row.skip?'skip':lock?(overwrite.checked?'replace':'keep'):'ready';
      item.append(label,state);
      list.append(item);
    }
    const selected=visible.find(row=>rowId(row)===focus)||visible.find(row=>row.apply)||visible[0];
    if(!selected)return;
    showPair(selected);
    if(selectable)list.querySelector('[aria-pressed=true]')?.scrollIntoView({block:'nearest'});
  }
  function preview(mode){
    if(mode){
      scope=mode;
      overwrite.checked=false;
      focus=null;
    }
    const from=sides[handSide()],to=sides[otherHand(drawingId)];
    $('mirrorRoute').textContent=propagate?from+' · '+slotTitle(piece):from+' → '+to;
    for(const b of all('[data-mirror]'))pressed(b,b.dataset.mirror===scope);
    for(const b of all('[data-propagate]'))pressed(b,b.dataset.propagate===scope);
    rows=plan();
    const counts={ready:0,protected:0,skipped:0};
    for(const row of rows){
      const lock=!row.skip&&row.protectedBy;
      row.apply=!row.skip&&(!lock||overwrite.checked);
      if(lock)counts.protected++;
      if(row.apply)counts.ready++;
      if(row.skip)counts.skipped++;
    }
    poseSelect.hidden=scope!=='rings';
    const sourceName=designIndex.get(currentDesign()).name;
    if(propagate){
      $('mirrorHeading').textContent=scope==='rings'?'Preview pose only':scope==='ring'?'Preview poses':'Preview rings';
      $('mirrorTitle').textContent='Propagate '+sourceName;
      if(scope==='rings')propagationPoses(rows,mode?drawingId:poseSelect.value);
      $('mirrorHint').textContent=rows.some(row=>row.skip==='No source edit')?
        'Adjust the source ring first. Only edited positions are copied.':
        rows.every(row=>row.skip==='Occluded')?'Select a pose where this finger is visible.':
        scope==='rings'?'The pose and ring selectors change the preview only. Apply covers all ready rings and poses on this finger.':
        'Preview a destination above. Apply updates every ready position on this finger. Equipped items stay the same.';
    }else{
      $('mirrorTitle').textContent='Mirror positions';
      $('mirrorHeading').textContent=scope==='pose'?poseName(drawingId)+' · Entire pose':
        slotTitle(piece)+' · '+sourceName;
      const mismatch=rows.some(r=>r.design!==designFor(r.id,r.slot)||
        (slotNames.includes(r.slot)&&!gear.on(otherHand(r.source),r.slot)));
      $('mirrorHint').textContent=mismatch?
        'Preview uses the source models. Equip them on the '+to.toLowerCase()+' to see their saved positions.':
        'Only positions change. Your outfit, layering and axes stay as they are.';
      if(mode)focus=rows.find(r=>r.source===drawingId&&r.apply)?.source;
    }
    $('mirrorSummary').textContent=counts.ready+(propagate?' to apply · ':' to mirror · ')+
      (overwrite.checked?0:counts.protected)+' protected · '+counts.skipped+' unchanged';
    $('mirrorProtect').hidden=!counts.protected;
    $('mirrorRisk').textContent='Overwrite '+counts.protected+' protected position'+(counts.protected===1?'':'s');
    apply.disabled=!counts.ready;
    const span=scope==='finger'?'this pose':'all poses';
    apply.textContent=overwrite.checked?'Review overwrite':propagate?'Apply '+counts.ready+' · '+span:'Apply mirror';
    $('mirrorError').hidden=true;
    showList();
  }
  function open(sameHand){
    propagate=sameHand;
    panel.dataset.propagate=String(propagate);
    $('mirrorModes').hidden=propagate;
    $('propagateModes').hidden=!propagate;
    panel.showModal();
    preview(propagate?'rings':fitModel?'all':'item');
  }
  $('mirrorOpen').onclick=()=>open(false);
  $('propagateOpen').onclick=()=>open(true);
  $('mirrorUndo').onclick=undoGearBatch;
  $('mirrorCancel').onclick=()=>panel.close();
  for(const b of all('[data-mirror]'))b.onclick=()=>preview(b.dataset.mirror);
  for(const b of all('[data-propagate]'))b.onclick=()=>preview(b.dataset.propagate);
  poseSelect.onchange=showList;
  $('ringDetail').onchange=showList;
  overwrite.onchange=()=>preview();
  apply.onclick=()=>{
    const error=message=>{
      $('mirrorError').hidden=false;
      $('mirrorError').textContent=message;
    };
    // A second tab can update the review while this dialog is open.
    const snapshot=rows.map(({apply,...row})=>row);
    if(JSON.stringify(snapshot)!==JSON.stringify(plan())){
      preview(scope);
      error('Positions changed. Check the refreshed preview and try again.');
      return;
    }
    const changes=rows.filter(r=>r.apply),risk=changes.filter(r=>r.protectedBy).length;
    if(!changes.length)return;
    const target=propagate?handSide()+' '+piece:otherHand(drawingId)+' hand';
    if(risk&&(!overwrite.checked||!confirm('Replace '+risk+' protected position'+(risk===1?'':'s')+
      ' on the '+target+'? You can undo this batch.'))){
      preview(scope);
      return;
    }
    try{
      const payload=changes.map(({id,key,fit,before})=>({id,slot:key,fit,before}));
      const count=propagate?model.applyPropagation(payload):model.applyMirror(payload);
      panel.close();
      const kept=rows.filter(r=>!r.skip&&!r.apply).length;
      const label=propagate?'Applied '+count+' · '+target:'Mirrored '+count+' to '+otherHand(drawingId);
      gearBatchDone(label+(kept?' · '+kept+' protected':''));
    }catch(e){error(e.message)}
  };
  // A motion frame only needs the two canvases. Keep the current selection
  // and its pending changes intact until the owner applies or cancels them.
  return ()=>{if(panel.open)paintPair?.()};
}
