// Evaluated by export_game.py in a fresh Atelier. Store layers, never whole
// dressed hands. The same sleeve image fits every pose with its own matrix.
({review,previous}) => {
  const compatible=[artRevision,artKey.previousPaint,artKey.fittedCollection,artKey.firstLoot,artKey.fourWide,artKey.twoRobes,artKey.firstWardrobe];
  if(review){
    if(!compatible.includes(review.artRevision) || review.version!==version ||
       review.drawings?.length!==ids.length || !ids.every(id=>review.drawings.some(row=>row.id===id)))
      throw Error('Use a full review from this Atelier build.');
    model.importData(review);
  }else if(previous && (Object.keys(previous.corrections||{}).length || Object.keys(previous.modelFits||{}).length ||
           Object.keys(previous.modelCuffLayers||{}).length || Object.keys(previous.modelCuffPairs||{}).length)){
    if(!compatible.includes(previous.revision))throw Error('Recheck saved corrections in the new Atelier before exporting.');
    function restorePairs(id,pairs){
      for(const [key,value] of Object.entries(pairs||{})){
        const [robe,cuff,...extra]=key.split('@');
        if(extra.length||value===null)throw Error('Invalid cuff pair in previous wardrobe.');
        model.setCuffPair(id,robe,cuff,value);
      }
    }
    for(const [id,fit] of Object.entries(previous.modelFits||{}))model.setModelFit(id,fit);
    for(const [robe,value] of Object.entries(previous.modelCuffLayers||{}))model.setCuffLayer(null,robe,value);
    restorePairs(null,previous.modelCuffPairs);
    for(const [id,row] of Object.entries(previous.corrections||{})){
      if(row.axes)model.setDrawing(id,{axes:previous.revision===artRevision?row.axes:reprojectAxes(id,row.axes)});
      for(const [slot,fit] of Object.entries(row.gear||{}))model.setGear(id,slot,{fit});
      for(const [robe,value] of Object.entries(row.cuffLayers||{}))model.setCuffLayer(id,robe,value);
      restorePairs(id,row.cuffPairs);
    }
  }
  // Import explicit colours only when the owner bakes a full JSON review.
  // Never read a different browser's private choices or include notes in the game.
  const outfit=review?review.equipment:previous?.palette;
  if(outfit)gear.restore(outfit);
  const snapshot=model.exportData(), {finishes,fallbackDye,clothDyes,relicModes,robeGlow,palettes}=gear.outfit();
  const manifest={revision:artRevision,catalog:publicCatalog(),modelFits:snapshot.modelFits,
    palette:{finishes,fallbackDye,clothDyes,relicModes,robeGlow},relics:{},corrections:{},cloth:{},poses:{}}, tiles=[];
  if(palettes.length)manifest.palette.palettes=palettes;
  if(snapshot.modelCuffLayers)manifest.modelCuffLayers=snapshot.modelCuffLayers;
  if(snapshot.modelCuffPairs)manifest.modelCuffPairs=snapshot.modelCuffPairs;
  const rolled=new Map(),registrations=new Map();
  function register(key,matrix){
    if(!registrations.has(key))registrations.set(key,[]);
    registrations.get(key).push(matrix);
  }
  const surfaceCtx=surface(1,1).getContext('2d',{willReadFrequently:true});
  function add(image,w=image.width,h=image.height){
    const rect=[0,0,w,h,0];
    tiles.push({image,rect});
    return rect;
  }
  // Keep the unlit cel immediately to the left of its lit counterpart.
  // The sleeve shader can then blend both with one sampler, even across pages.
  function paired(base,lit){
    const w=base.width,h=base.height;
    const strip=surface(w*2+4,h),c=strip.getContext('2d');
    c.drawImage(base,0,0);c.drawImage(lit,w+4,0);
    const rect=add(strip),motion=[0,0,w,h,0],glow=[0,0,w,h,0];
    tiles.at(-1).pair={motion,glow};
    return {motion,glow};
  }
  function legacyFrames(fx){
    return fx.frames.map((lit,i)=>paired(fx.unlit[i],lit).glow);
  }
  manifest.vigil={fps:vigil.fps,frames:legacyFrames(vigil),tracks:vigil.tracks};
  for(const {id,gear:records,axes,cuffLayers,cuffPairs} of snapshot.drawings){
    const side=id.split('-')[1],changes={};
    if(Object.values(axes).some(Boolean))changes.axes=axes;
    if(cuffLayers)changes.cuffLayers=cuffLayers;
    if(cuffPairs)changes.cuffPairs=cuffPairs;
    for(const [slot,{fit}] of Object.entries(records)){
      if(fit)(changes.gear??={})[slot]=fit;
    }
    if(Object.keys(changes).length)manifest.corrections[id]=changes;
    const pose=manifest.poses[id]={order:fittings[id].order||['cuff','middle','index','thumb'],layers:{},sleeves:{}};
    for(const name of robeNames){
      const roll=fitting(id,name).roll;
      const key=name+'-'+side+(roll?'@'+roll:'');
      if(roll)(pose.sleeveTiles??={})[name]=key;
      const {matrix,image,width,height}=gear.cloth(id,name,!!manifest.cloth[key]);
      if(name===vigil.robe)pose.vigil=vigil.transforms(matrix,roll);
      if(name===ossuary.robe)pose.ossuary=ossuary.transforms(matrix,roll);
      const ornament=relics.sleeve(name,matrix,roll);
      if(ornament){
        (pose.relics??={})[name]=ornament;
        register(roll?name+'@'+roll:name,ornament);
        if(roll){
          const ref=name+'@'+roll;
          rolled.set(ref,{name,roll});
          (pose.rolledRelics??={})[name]=ref;
        }
      }
      if(image){
        // Keep only the packed tile. Full-size 2D paintings stay in the Atelier.
        const w=gameRobes.includes(name)?width:Math.min(isLegendaryRobe(name)?340:218,width);
        const tile=surface(w,Math.round(w*height/width)),ctx=tile.getContext('2d');
        ctx.imageSmoothingQuality='high';
        ctx.drawImage(image,0,0,w,tile.height);
        manifest.cloth[key]=add(tile);
      }
      const [,,tw,th]=manifest.cloth[key];
      matrix[0]*=width/tw;matrix[1]*=width/tw;
      matrix[2]*=height/th;matrix[3]*=height/th;
      pose.sleeves[name]=matrix;
    }
    const [w,h]=drawingSizes[id];
    surfaceCtx.canvas.width=w;
    surfaceCtx.canvas.height=h;
    surfaceCtx.imageSmoothingQuality='high';
    for(const slot of pose.order){
      if(fitting(id,slot).hidden)continue;
      for(const {id:design} of slot==='cuff'?lootCatalog.cuffs:lootCatalog.rings){
        gear.setStyle(side,slot,design);
        const f=fitting(id,slot),margin=Math.ceil(3*f.radius+8);
        const ox=Math.max(0,Math.floor(f.x-margin)),oy=Math.max(0,Math.floor(f.y-margin));
        const sw=Math.min(w-ox,2*margin+2),sh=Math.min(h-oy,2*margin+2);
        if(sw<=0||sh<=0)throw Error('Fit outside '+id+' '+slot+' '+design);
        surfaceCtx.clearRect(0,0,w,h);
        const ornament=gear.renderSlot(surfaceCtx,id,slot);
        const crop=surfaceCtx.getImageData(ox,oy,sw,sh),rgba=crop.data;
        let l=w,r=-1,t=h,b=-1;
        for(let i=3;i<rgba.length;i+=4)if(rgba[i]){
          const x=ox+(i>>2)%sw,y=oy+Math.floor((i>>2)/sw);
          l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y);
        }
        if(r<l)throw Error('Empty visible slot '+id+' '+slot+' '+design);
        const tile=surface(r-l+1,b-t+1);
        // A deferred draw of the whole staging canvas can pin a full hand
        // per ring. Reuse the tight readback so only the inked patch survives.
        tile.getContext('2d',{willReadFrequently:true}).putImageData(crop,ox-l,oy-t);
        // These sources are ~2x gameplay resolution. Keep oversampling at
        // the wrist without allocating full 1254-pixel-scale jewelry pages.
        const scale=slot==='cuff'?.54:.72;
        const layer=pose.layers[slot+'-'+design]={at:[l,t],size:[tile.width,tile.height],
          rect:add(tile,Math.ceil(tile.width*scale),Math.ceil(tile.height*scale))};
        if(ornament){
          register(design,ornament);
          layer.effect=ornament;
          if(f.clip?.length)layer.clip=f.clip;
        }
      }
    }
  }
  // Shelf pack with two clear texels on each side for linear filtering.
  const limit=4096,heights=[2];
  let page=0,x=2,y=2;
  // Append motion cels as their own shelves so adding an effect does not
  // move or resample any existing sleeve, cuff or ring.
  tiles.sort((a,b)=>b.rect[3]-a.rect[3]);
  const firstMotion=tiles.length;
  manifest.ossuary={fps:ossuary.fps,rightOffset:ossuary.rightOffset,clearFrame:0,
    tracks:ossuary.tracks,frames:legacyFrames(ossuary)};
  // One reusable set per piece, regardless of slot, hand or pose.
  // Never bake a glow into the painted base.
  function track(id,roll=0){
    const fx=relics.effect(id);
    if(!fx)throw Error('Missing legendary motion for '+id);
    const entry={period:fx.period,mode:relics.mode(id)};
    // Crop only empty padding. A single bound across both loops keeps the
    // tangent, size and clip stable when swapping variants or advancing time.
    const variants=['motion','glow'];
    const frames=variants.map(variant=>Array.from({length:relics.cels},
      (_,i)=>relics.tile(id,i,variant,roll)));
    const {width:w,height:h}=frames[0][0];
    if(id==='vest144'){
      // Keep glass and exterior drips registered against one uncropped rect.
      entry.flask=add(flask.mask(roll));
      const pairs=frames[0].map((cel,i)=>paired(cel,frames[1][i]));
      for(const variant of variants)entry[variant]=pairs.map(pair=>pair[variant]);
      return entry;
    }
    const c=surface(w,h).getContext('2d',{willReadFrequently:true});
    for(const loop of frames)for(const cel of loop)c.drawImage(cel,0,0);
    const ink=c.getImageData(0,0,w,h).data;
    let x=w,y=h,r=0,b=0;
    for(let i=0;i<w*h;i++)if(ink[i*4+3]){
      const u=i%w,v=Math.floor(i/w);
      x=Math.min(x,u);y=Math.min(y,v);r=Math.max(r,u+1);b=Math.max(b,v+1);
    }
    if(x>=r||y>=b)throw Error('Invisible effect for '+id+' at roll '+roll);
    x=Math.max(0,x-1);y=Math.max(0,y-1);
    const cw=Math.min(w,r+1)-x,ch=Math.min(h,b+1)-y;
    for(const m of registrations.get(roll?id+'@'+roll:id)||[]){
      m[4]+=m[0]*x/w+m[2]*y/h;m[5]+=m[1]*x/w+m[3]*y/h;
      m[0]*=cw/w;m[1]*=cw/w;m[2]*=ch/h;m[3]*=ch/h;
    }
    const crop=cel=>{
        const tile=surface(cw,ch);
        tile.getContext('2d').drawImage(cel,-x,-y);
        return tile;
    };
    if(clothMotion(id)){
      const pairs=frames[0].map((cel,i)=>paired(crop(cel),crop(frames[1][i])));
      for(const variant of variants)entry[variant]=pairs.map(pair=>pair[variant]);
    }else{
      for(const [j,variant] of variants.entries())entry[variant]=frames[j].map(cel=>add(crop(cel)));
    }
    return entry;
  }
  for(const {id,rarity} of designIndex.values()){
    if(rarity==='legendary'&&!relics.legacy(id))manifest.relics[id]=track(id);
  }
  for(const [key,{name,roll}] of rolled)
    (manifest.rolledRelics??={})[key]=track(name,roll);
  tiles.push(...tiles.splice(firstMotion).sort((a,b)=>b.rect[3]-a.rect[3]));
  for(const [index,{rect,pair}] of tiles.entries()){
    if(index===firstMotion){x=2;y=heights[page]+2}
    const [,,w,h]=rect;
    if(Math.max(w,h)>limit-4)throw Error('Oversize gear layer');
    if(x+w+2>limit){x=2;y=heights[page]+2}
    if(y+h+2>limit){x=2;y=2;heights[++page]=2}
    rect[0]=x;rect[1]=y;rect[4]=page;
    if(pair){
      for(const r of [pair.motion,pair.glow]){
        r[0]=x+(r===pair.glow?r[2]+4:0);r[1]=y;r[4]=page;
      }
    }
    x+=w+4;heights[page]=Math.max(heights[page],y+h+2);
  }
  const pngs=heights.map((height,index)=>{
    const atlas=surface(limit,height),c=atlas.getContext('2d');
    c.imageSmoothingQuality='high';
    for(const {image,rect:[left,top,w,h,p]} of tiles)if(p===index)c.drawImage(image,left,top,w,h);
    const png=atlas.toDataURL('image/png').split(',')[1];
    if(!png)throw Error('Could not encode gear page '+index);
    atlas.width=1;
    return png;
  });
  return {manifest,pngs,count:tiles.length};
}
