// Artwork stays immutable. Both the browser and the game sample these same
// small cels, in the coordinates of the painted setting or the sleeve.
const relics=(()=>{
  const saved=new Map(),tiles=new Map(),levels=new Map();
  const cels=24;
  let seconds=0, paused=matchMedia('(prefers-reduced-motion: reduce)').matches;
  const legacy=name=>name===vigil.robe||name===ossuary.robe;
  function effect(name){return jewelMotion(name)||clothMotion(name)}
  function mode(name){return saved.get(name)??effect(name)?.mode??'glow'}
  function select(name,value){
    if(designIndex.get(name)?.rarity!=='legendary'||!['original','motion','glow'].includes(value))return;
    saved.set(name,value);
  }
  function level(name){return levels.get(name)??.45}
  function setLevel(name,value){
    if(isLegendaryRobe(name)&&Number.isFinite(value))levels.set(name,Math.max(0,Math.min(1,value)));
  }
  function restore(data,amounts){
    if(amounts&&typeof amounts==='object'){
      levels.clear();
      for(const [name,value] of Object.entries(amounts))setLevel(name,value);
    }
    if(!data||typeof data!=='object'||Array.isArray(data))return;
    saved.clear();
    for(const [name,value] of Object.entries(data))select(name,value);
  }
  function tile(name,index,variant,roll=0){
    const key=name+'-'+index+'-'+variant+'@'+roll;
    if(tiles.has(key))return tiles.get(key);
    if(roll){
      const image=rolledOrnament(name,roll).project(tile(name,index,variant));
      if(tiles.size>=320)tiles.delete(tiles.keys().next().value);
      tiles.set(key,image);
      return image;
    }
    const fx=effect(name),[x,y,w,h]=fx.rect;
    const px=robeNames.includes(name)?Math.min(208,Math.ceil(Math.max(w,h)*.63)):lootCuffs.some(d=>d.id===name)?96:64;
    const k=px/Math.max(w,h), image=surface(Math.ceil(w*k),Math.ceil(h*k));
    const ctx=image.getContext('2d');
    ctx.scale(image.width/w,image.height/h);
    ctx.translate(-x,-y);
    fx.draw(ctx,index/cels,variant==='glow');
    if(tiles.size>=320)tiles.delete(tiles.keys().next().value);
    tiles.set(key,image);
    return image;
  }
  function project(matrix,x,y,w,h){
    const m=matrix.translate(x,y).scaleSelf(w,h);
    return [m.a,m.b,m.c,m.d,m.e,m.f];
  }
  function jewel(name,anchor){
    const fx=anchor&&jewelMotion(name);
    return fx?project(anchor,...fx.rect):null;
  }
  // Custom rolls use the full cloth projection. Share the resulting
  // patch between wrists and let each wrist matrix place it in the pose.
  function sleeve(name,matrix,roll){
    const fx=clothMotion(name);
    if(!fx)return null;
    const rect=roll?rolledOrnament(name,roll).rect:fx.rect;
    return project(new DOMMatrix(matrix),...rect);
  }
  function frame(name,right){
    return Math.floor((seconds/effect(name).period+(right?.375:0))*cels)%cels;
  }
  // Interpolate premultiplied samples. Overlaying the lit frame on the
  // unlit frame would double the opacity of smoke, glass and thin edges.
  const mixed=new WeakMap();
  function blend(name,base,lit){
    const amount=mode(name)==='glow'?level(name):0;
    if(amount===0)return base;
    if(amount===1)return lit;
    let pair=mixed.get(lit);
    if(!pair){
      pair={image:surface(lit.width,lit.height)};
      mixed.set(lit,pair);
    }
    if(pair.amount!==amount){
      const c=pair.image.getContext('2d');
      c.globalCompositeOperation='copy';c.globalAlpha=1-amount;c.drawImage(base,0,0);
      c.globalCompositeOperation='lighter';c.globalAlpha=amount;c.drawImage(lit,0,0);
      pair.amount=amount;
    }
    return pair.image;
  }
  function draw(ctx,id,name,matrix,roll=0){
    if(!matrix||mode(name)==='original')return;
    const index=frame(name,id.endsWith('-right'));
    let cel=tile(name,index,mode(name),roll);
    if(clothMotion(name)&&mode(name)==='glow')cel=blend(name,tile(name,index,'motion',roll),cel);
    ctx.save();
    ctx.transform(...matrix);
    if(name==='vest144')flask.draw(ctx,roll,seconds,id.endsWith('-right'));
    ctx.drawImage(cel,0,0,1,1);
    ctx.restore();
  }
  function advance(dt,names){
    if(paused)return false;
    const before=seconds;
    seconds+=dt;
    return names.some(name=>{
      if(name==='vest144'&&mode(name)!=='original')return true;
      const fx=effect(name);
      return fx&&mode(name)!=='original'&&
        Math.floor(before*cels/fx.period)!==Math.floor(seconds*cels/fx.period);
    });
  }
  return {effect,legacy,cels,mode,select,restore,tile,jewel,sleeve,draw,advance,
    level,setLevel,blend,levels:()=>Object.fromEntries(levels),
    modes:()=>Object.fromEntries(saved),paused:()=>paused,toggle(){paused=!paused}};
})();

function refreshRelics(name){
  const block=$('relicControls'),mode=$('relicMode'),pause=$('relicPause');
  const slider=$('robeGlow');
  $('robeGlowControl').hidden=!isLegendaryRobe(name)||relics.mode(name)!=='glow';
  slider.value=Math.round(relics.level(name)*100);
  $('robeGlowValue').textContent=slider.value+'%';
  slider.oninput=()=>{
    relics.setLevel(name,Number(slider.value)/100);
    displayGear();
  };
  block.hidden=!(relics.legacy(name)||relics.effect(name));
  if(block.hidden)return;
  const legacy=relics.legacy(name);
  mode.value=relics.mode(name);
  mode.onchange=()=>{
    relics.select(name,mode.value);
    displayGear();
    mode.blur();
  };
  pause.hidden=legacy;
  if(legacy)$('vigilToggle').hidden=mode.value==='original';
  pause.disabled=mode.value==='original';
  pause.textContent=relics.paused()?'Play':'Pause';
  pause.title='Preview playback for all animated fittings';
  pause.onclick=()=>{relics.toggle();refreshRelics(name)};
}
