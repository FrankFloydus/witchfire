// Fittings live in PNG coordinates. A pose is drawn once and reused by every
// animation. The palm side exposes the back of a band, never a second stone.
const slotNames = ['index','middle','thumb','cuff'];
const gameRobes = ['ragged','vespers'];
const robeNames = [...gameRobes,...trialNames];
const lootCatalog={rings:lootRings,cuffs:lootCuffs,robes:lootRobes};
const designIndex=new Map(Object.values(lootCatalog).flat().map(d=>[d.id,d]));
if(designIndex.size!==Object.values(lootCatalog).flat().length)throw Error('Duplicate gear ID');
for(const list of Object.values(lootCatalog)){
  for(const item of list)if(!list.some(parent=>parent.id===item.baseId && parent.rarity==='base'))
    throw Error('Missing base for '+item.id);
}
const pieceNames={index:'Domani',middle:'Domani',thumb:'Domani',cuff:'Reliquary Cuff',
  ...Object.fromEntries(lootRobes.map(d=>[d.id,d.name]))};
function publicCatalog(){
  return Object.fromEntries(Object.entries(lootCatalog).map(([type,list])=>
    [type,list.map(({id,name,rarity,level,baseId})=>({id,name,rarity,level,baseId}))]));
}
const metalOptions={original:'Original',iron:'Iron',silver:'Silver',brass:'Brass',gold:'Gold',copper:'Copper',coal:'Blackened',moss:'Verdigris',night:'Indigo',wine:'Blood iron',bone:'Bone'};
const gemOptions={original:'Original',ruby:'Ruby',emerald:'Emerald',amethyst:'Amethyst',sapphire:'Sapphire',opal:'Opal',amber:'Amber',onyx:'Onyx'};
const stoneTones={ruby:[.95,.11,.21],emerald:[.08,.78,.47],amethyst:[.65,.25,.91],sapphire:[.14,.42,1],opal:[.56,.84,.96],amber:[1,.52,.09],onyx:[.23,.19,.3]};
function dyeHex(value){
  return typeof value==='string' && /^#[0-9a-f]{6}$/i.test(value)?value.toLowerCase():null;
}
function dyeRGB(hex){
  return [1,3,5].map(i=>parseInt(hex.slice(i,i+2),16));
}
function rgbHex(rgb){
  return '#'+rgb.map(v=>Math.round(v).toString(16).padStart(2,'0')).join('');
}
function finishHex(channel,value){
  if(dyeHex(value))return dyeHex(value);
  if(channel==='metal')return (metalTones[value]||metalTones.silver)[2];
  return rgbHex((stoneTones[value]||stoneTones.opal).map(v=>255*v));
}
// Make a four-step lighting ramp from one worn metal color. Keep custom
// values out of the named preset table as the pointer crosses the picker.
function finishRamp(value){
  if(!dyeHex(value))return metalTones[value];
  const rgb=dyeRGB(value);
  const mix=(base,t)=>rgbHex(rgb.map((v,i)=>v*(1-t)+base[i]*t));
  return [mix([10,6,16],.86),mix([18,12,24],.53),value,mix([255,246,221],.55)];
}
// Only tint coloured facets. Leave neutral metal, ink and glints visible.
function colorStone(source,tint){
  const tone=stoneTones[tint]||dyeRGB(tint).map(v=>v/255),tile=surface(source.width,source.height);
  const c=tile.getContext('2d');
  c.drawImage(source,0,0);
  const p=c.getImageData(0,0,tile.width,tile.height),a=p.data;
  for(let i=0;i<a.length;i+=4){
    if(!a[i+3])continue;
    const hi=Math.max(a[i],a[i+1],a[i+2]),lo=Math.min(a[i],a[i+1],a[i+2]);
    const blend=clamp((hi-lo-14)/37,0,1);
    for(let k=0;k<3;k++)a[i+k]+=blend*(lo+(hi-lo)*tone[k]-a[i+k]);
  }
  c.putImageData(p,0,0);
  return tile;
}
const gearDefaults = {dx:0,dy:0,angle:0,roll:0,tilt:0,scale:1};
const deg = Math.PI/180;
function designFor(id,slot){
  return robeNames.includes(slot)?slot:gear.style(id.split('-')[1],slot);
}
function reviewKey(id,slot){
  return robeNames.includes(slot)?slot:slot+'@'+designFor(id,slot);
}
// A legacy slot remains a fallback until the individual model is calibrated.
function effectiveFit(id,slot){
  const local=model.getGear(id,reviewKey(id,slot)).fit;
  if(local)return local;
  if(slotNames.includes(slot))return model.getGear(id,slot).fit||gearDefaults;
  return gearDefaults;
}
function combinedFit(id,slot){
  const local=effectiveFit(id,slot),shared=model.getModelFit(designFor(id,slot));
  return composeFit(local,shared);
}
function composeFit(local,shared){
  if(!shared)return local;
  const fit={dx:local.dx+shared.dx,dy:local.dy+shared.dy,angle:local.angle+shared.angle,
    tilt:local.tilt+shared.tilt,roll:local.roll+shared.roll,scale:local.scale*shared.scale};
  for(const field of ['scaleX','scaleY']){
    const factor=(local[field]??1)*(shared[field]??1);
    if(factor!==1)fit[field]=factor;
  }
  return fit;
}
// Robe defaults remain independent of whichever bracelet is on display.
function robeLayer(id,robe){
  if(robe==='none')return 1;
  return model.getCuffLayer(id,robe)??model.getCuffLayer(null,robe)??1;
}
// A pair exception wins even over a drawing-specific robe default.
function cuffLayer(id,robe,cuff=designFor(id,'cuff')){
  if(robe==='none')return 1;
  return model.getCuffPair(id,robe,cuff)??model.getCuffPair(null,robe,cuff)??robeLayer(id,robe);
}
// Preview a different fit without editing the review or outfit.
function fitting(id,slot,original=false,preview=null){
  if(robeNames.includes(slot)){
    const ref=fitting(id,'cuff',true), change=original?gearDefaults:preview??combinedFit(id,slot);
    return {x:ref.x+change.dx,y:ref.y+change.dy,radius:ref.radius*change.scale,
      scaleX:change.scaleX??1,scaleY:change.scaleY??1,
      angle:ref.angle+change.angle,roll:clamp(change.roll,-60,60),hidden:false};
  }
  const base=fittings[id][slot], traced=original?null:model.getDrawing(id).axes[slot];
  const fit=original?gearDefaults:preview??combinedFit(id,slot);
  const {from,to}=traced?.from?traced:base;
  const dx=to[0]-from[0],dy=to[1]-from[1];
  return {x:from[0]+base.t*dx+fit.dx, y:from[1]+base.t*dy+fit.dy,
    angle:Math.atan2(dy,dx)/deg+fit.angle, radius:base.radius*fit.scale,
    roll:base.roll+fit.roll, tilt:clamp(base.tilt+fit.tilt,-81,81),
    hidden:traced==='occluded'||(!traced?.from&&base.hidden),
    // A front finger can still cover a fine adjustment. Once the original
    // axis lies outside the moved band its cutout belongs to another spot.
    clip:traced?.from||Math.hypot(fit.dx,fit.dy)>base.radius?null:base.clip};
}

function validatedPalettes(rows){
  if(!Array.isArray(rows))return null;
  const next=[],names=new Set();
  for(const entry of rows){
    const name=typeof entry?.name==='string'?entry.name.trim():'';
    if(!name||name.length>48||names.has(name.toLowerCase())||!Array.isArray(entry.colors))return null;
    const colors=entry.colors.map(dyeHex);
    if(colors.includes(null))return null;
    names.add(name.toLowerCase());
    next.push({name,colors:[...new Set(colors)]});
  }
  return next;
}

function makeGear(){
  const stamps={},cache=new Map(),disabled=new Set();
  const sleeves=makeSleeves();
  const finishes=new Map(),tinted=new Map();
  let library=[];
  function palettes(){
    return library.map(({name,colors})=>({name,colors:[...colors]}));
  }
  function setPalettes(rows){
    const next=validatedPalettes(rows);
    if(!next)return false;
    library=next;
    return true;
  }
  function colors(id){return {...(finishes.get(id)||{metal:'original',gem:'original'})}}
  function setColors(id,update){
    const d=designIndex.get(id);
    if(!d||d.rarity!=='base'||!d.metal||!update)return false;
    const finish=colors(id);
    if(typeof update.metal==='string' && (Object.hasOwn(metalOptions,update.metal)||dyeHex(update.metal)))
      finish.metal=dyeHex(update.metal)||update.metal;
    if(d.head!==-1 && id!=='band' && typeof update.gem==='string' && (Object.hasOwn(gemOptions,update.gem)||dyeHex(update.gem)))
      finish.gem=dyeHex(update.gem)||update.gem;
    if(finish.metal==='original' && finish.gem==='original')finishes.delete(id);
    else finishes.set(id,finish);
    cache.clear();
    return true;
  }
  function painted(d,gem,cuff){
    if(gem==='original')return stamps;
    const key=d.id+'-'+gem;
    if(!tinted.has(key)){
      const kind=cuff?'cuffs':'rings';
      if(d.motif){
        const list=stamps[kind].slice();
        list[d.head]=colorStone(list[d.head],gem);
        tinted.set(key,{[kind]:list});
      }else{
        const domani=colorStone(stamps.domani,gem);
        tinted.set(key,{left:domani,right:domani,domani,vesper:colorStone(stamps.vesper,gem)});
      }
      if(tinted.size>32)tinted.delete(tinted.keys().next().value);
    }
    return tinted.get(key);
  }
  // Old reviews had a single cloth swatch. Retain it as the unedited default.
  const clothDyes=new Map(),initial=sleeves.dye();
  let robe='none',fallbackDye=initial;
  const robeMotion=(name=robe)=>name===vigil.robe?vigil:name===ossuary.robe?ossuary:null;
  function dye(name=robe){return {...(clothDyes.get(name)||fallbackDye)}}
  function registerDye(name,color,mode,custom=true){
    if(!/^#[0-9a-f]{6}$/i.test(color)||!['original','painted','multiply'].includes(mode))return;
    const value={color,mode,custom:!!custom};
    if(name==='none')fallbackDye=value;
    else if(robeNames.includes(name)&&!isLegendaryRobe(name))clothDyes.set(name,value);
  }
  function selectDye(name){
    if(isLegendaryRobe(name))return;
    const choice=dye(name),old=sleeves.dye();
    if(choice.color!==old.color||choice.mode!==old.mode||choice.custom!==old.custom)
      sleeves.setDye(choice.color,choice.mode,choice.custom);
  }
  function cloth(id,name,metadataOnly=false,preview){
    if(!metadataOnly)selectDye(name);
    return sleeves.placement(id,name,metadataOnly,preview);
  }
  // Use one placement for both layers, including a proposed Mirror fit.
  // Only the fabric is cached. Motion stays between the fabric and jewelry.
  function drawRobe(ctx,id,name,fit=fitting(id,name)){
    const {image,matrix}=cloth(id,name,false,fit);
    ctx.save();
    ctx.transform(...matrix);
    ctx.drawImage(image,0,0);
    ctx.restore();
    if(relics.mode(name)==='original')return;
    if(robeMotion(name))robeMotion(name).draw(ctx,id,matrix,fit.roll);
    else relics.draw(ctx,id,name,relics.sleeve(name,matrix,fit.roll),fit.roll);
  }
  function thumbnail(name){
    selectDye(name);
    const tile=sleeves.thumbnail(name);
    if(name===vigil.robe)vigil.preview(tile);
    return tile;
  }
  function setDye(color,mode,custom=true,name=robe){
    registerDye(name,color,mode,custom);
    selectDye(name);
  }
  function resetDye(name=robe){
    setDye(initial.color,initial.mode,initial.custom,name);
  }
  function setRobe(name){
    if(name!=='none'&&!robeNames.includes(name))return;
    robe=name;
  }
  // A slot's design is shared across poses, never its placement.
  const styles={left:{},right:{}};
  const style=(side,slot)=>styles[side][slot]||(slot==='cuff'?'cuff':'domani');
  function setStyle(side,slot,name){
    if(!['left','right'].includes(side)||!slotNames.includes(slot)||
       !lootCatalog[slot==='cuff'?'cuffs':'rings'].some(d=>d.id===name))return false;
    if(style(side,slot)!==name){
      styles[side][slot]=name;
      for(const id of cache.keys())if(id.endsWith('-'+side))cache.delete(id);
    }
    return true;
  }
  let active=true;
  const on=(side,slot)=>!disabled.has(side+'-'+slot);
  // Keep the styling choices separate from G, a temporary before/after view.
  function outfit(){
    const designs={},worn={};
    for(const side of ['left','right']){
      designs[side]={};worn[side]={};
      for(const s of slotNames){
        if(s!=='cuff')designs[side][s]=style(side,s);
        worn[side][s]=on(side,s);
      }
    }
    return {palettes:palettes(),relicModes:relics.modes(),robeGlow:relics.levels(),styles:designs,cuffs:{left:style('left','cuff'),right:style('right','cuff')},worn,robe,dye:dye(),fallbackDye:{...fallbackDye},clothDyes:Object.fromEntries(clothDyes),finishes:Object.fromEntries(finishes)};
  }
  function restore(data){
    if(!data)return;
    // Older reviews lack this field. Leave the local library intact.
    if(data.palettes!==undefined)setPalettes(data.palettes);
    relics.restore(data.relicModes,data.robeGlow);
    setRobe(data.robe);
    // A legacy review knows only the shared swatch. Retain marks made on
    // individual models since that file was exported.
    if(data.clothDyes)clothDyes.clear();
    const saved=data.fallbackDye||data.dye;
    if(saved)registerDye('none',saved.color,saved.mode,
      saved.custom??(saved.mode!==initial.mode||String(saved.color).toLowerCase()!==initial.color));
    for(const [name,value] of Object.entries(data.clothDyes||{}))
      if(value&&name!=='none')registerDye(name,value.color,value.mode,value.custom);
    if(data.finishes)finishes.clear();
    for(const [id,value] of Object.entries(data.finishes||{}))setColors(id,value);
    for(const side of ['left','right'])for(const slot of slotNames){
      setStyle(side,slot,slot==='cuff'?data.cuffs?.[side]:data.styles?.[side]?.[slot]);
      const visible=data.worn?.[side]?.[slot];
      if(typeof visible==='boolean'){
        const key=side+'-'+slot;
        visible?disabled.delete(key):disabled.add(key);
      }
    }
    cache.clear();
  }
  async function load(){
    await sleeves.load();
    // Measure the skulls on the unrolled master even after a saved fit.
    const reference=fitting('rest-left',ossuary.robe,true);
    await Promise.all([
      vigil.load(cloth('rest-left',vigil.robe).image),
      ossuary.load(cloth('rest-left',ossuary.robe,false,reference).image)
    ]);
    await Promise.all(Object.entries(ornaments).map(async([name,uri])=>{
      const img=new Image();
      img.src=uri;
      await img.decode();
      if(name==='ringLegendA'||name==='ringLegendB'){
        stamps[name]=readRingLegends(name,img);
        return;
      }
      if(name==='cuffLegendA'){
        stamps[name]=readCuffLegends(img);
        return;
      }
      if(name==='ringmore'||name==='cuffmore'){
        stamps[name]=readExtraSettings(img,name==='cuffmore');
        return;
      }
      if(name==='rings'||name==='cuffs'){
        stamps[name]=readJewelrySheet(img,name==='cuffs'?[0,401,800,1254]:[0,417,801,1254],
          name==='cuffs'?[[0,440,810,1254],[0,445,805,1254],[0,433,820,1254]]:[0,437,817,1254]);
        return;
      }
      // Keep the head's painted bounds from the original material.
      const [ew,eh,cy]=name==='vesper'?[.916,.572,.508]:[.671,1,.5];
      const plate=surface(304,Math.round(304*eh*img.height/(ew*img.width)));
      const c=plate.getContext('2d');
      c.imageSmoothingQuality='high';
      c.drawImage(img,(.5-ew*.5)*img.width,(cy-eh*.5)*img.height,ew*img.width,eh*img.height,0,0,plate.width,plate.height);
      stamps[name]=plate;
      if(name==='domani'){
        stamps.left=cabochon(plate,false);
        stamps.right=cabochon(plate,true);
      }
    }));
    stamps.rings.push(...stamps.ringmore,...stamps.ringLegendA,...stamps.ringLegendB);
    stamps.cuffs.push(...stamps.cuffmore,...stamps.cuffLegendA);
  }

  // Tint only the cool interior of Domani. Retain the painted silver claws,
  // gold crescent, white reflection and original alpha at the silhouette.
  function cabochon(source,right){
    const {width:w,height:h}=source, tile=surface(w,h), c=tile.getContext('2d');
    c.drawImage(source,0,0);
    const pixels=c.getImageData(0,0,w,h), data=pixels.data;
    for(let i=0;i<data.length;i+=4){
      const r=data[i],g=data[i+1],b=data[i+2];
      const gem=clamp((b-r-6)/23,0,1);
      if(!gem)continue;
      const shine=Math.pow(Math.max(r,g,b)/255,5);
      const color=right?[.59*b+57*shine,.28*g+63*shine,.83*b+23*shine]
                       :[.19*r+62*shine,.64*b+43*shine,.42*b+57*shine];
      for(let j=0;j<3;j++)data[i+j]+=(color[j]-data[i+j])*gem;
    }
    c.putImageData(pixels,0,0);
    return tile;
  }

  // Local X runs around the cylinder. Local -Y is the projected bone.
  function render(ctx,id,slot,sample=null){
    const f=sample?.fit||fitting(id,slot);
    if(f.hidden)return;
    const r=f.radius, cuff=slot==='cuff', right=id.endsWith('-right');
    const roll=f.roll*deg, tilt=f.tilt*deg;
    const co=Math.cos(tilt),si=Math.sin(tilt);
    const half=cuff ? .53:.33;
    const outline=cuff ? .032:.075;
    const point=(theta,y,outer=1)=>[outer*Math.sin(theta),outer*si*Math.cos(theta)+y*co];
    ctx.save();
    if(f.clip?.length){
      ctx.beginPath();
      for(const p of f.clip)ctx.lineTo(...p);
      ctx.closePath();
      ctx.clip();
    }
    ctx.translate(f.x,f.y);
    ctx.rotate(f.angle*deg+Math.PI*.5);
    ctx.scale(r,r);
    ctx.lineJoin='round';
    const side=right?'right':'left', design=sample?.design||style(side,slot);
    const metal=designIndex.get(design);
    const finish=colors(design),heads=painted(metal,finish.gem,cuff),tone=finishRamp(finish.metal);
    if(metal.motif){
      const chosen=tone?{...metal,metal:finish.metal,inlay:metal.inlay===metal.metal?finish.metal:metal.inlay}:metal;
      const anchor=paintMetal(ctx,chosen,f,right,cuff,heads);
      ctx.restore();
      return relics.jewel(design,anchor);
    }
    const linear=(stops)=>{
      const g=ctx.createLinearGradient(right?1:-1,0,right?-1:1,0);
      for(const [a,b] of stops)g.addColorStop(a,b);
      return g;
    };
    const silver=linear(tone?[[0,tone[0]],[.17,tone[2]],[.33,tone[1]],[.48,tone[3]],[.57,tone[2]],[.75,tone[1]],[.91,tone[2]],[1,tone[0]]]:[[0,'#2e2333'],[.11,right?'#a481b4':'#7ba395'],[.21,'#5d5056'],[.42,'#e1cdc2'],[.49,'#fff6e3'],[.57,'#ad9998'],[.76,'#574853'],[.9,'#a79391'],[1,'#231d29']]);
    const black=linear([[0,'#160e1c'],[.14,'#332331'],[.41,'#554450'],[.48,'#75616a'],[.62,'#443440'],[.92,'#221525'],[1,'#150f19']]);
    function ribbon(lo,hi,paint,radius=1){
      ctx.beginPath();
      for(let j=-18;j<=18;j++)ctx.lineTo(...point(j*Math.PI/36,lo,radius));
      for(let j=18;j>=-18;j--)ctx.lineTo(...point(j*Math.PI/36,hi,radius));
      ctx.closePath();
      ctx.fillStyle=paint;
      ctx.fill();
    }
    // A soft contact shadow against the skin. The lower lip has a dark bevel.
    ribbon(-half-.048,half+.15,'#150c1b65',1.012);
    ribbon(-half,half+.075,'#18111dc7',1.032);
    ribbon(-half,half,'#160e18',1.06);
    ribbon(-half+outline,half-outline,black,1.052);
    for(const sign of [-1,1]){
      const y=sign*(half-outline*1.1);
      ribbon(y-outline*.55,y+outline*.55,silver,1.06);
      ribbon(y-outline*.55,y-outline*.24,'#fcf6ef69',1.06);
    }
    const cut=(coords,color,width,outer=1.047)=>{
      ctx.beginPath();
      for(const [t,h] of coords)ctx.lineTo(...point(t,h,outer));
      ctx.lineWidth=width;ctx.strokeStyle=color;ctx.stroke();
    };
    // Two chased silver rails and a tooled edge on the wrist piece.
    if(cuff){
      for(const sign of [-1,1]){
        ribbon(sign*.43-.027,sign*.43+.027,'#150c17',1.052);
        ribbon(sign*.44-.009,sign*.44+.009,silver,1.055);
        const strand=[];
        for(let i=-54;i<=54;i++)strand.push([i*Math.PI/108,sign*(.295+.086*Math.cos(i*Math.PI/5.4-roll*20))]);
        cut(strand,'#1c1425',.065);cut(strand,silver,.028);
      }
    }
    const step=Math.PI/(cuff?10:7);
    const offset=roll%step;
    const relief=cuff ? .31:.15;
    for(let i=-12;i<=12;i++){
      const phase=i*step+offset;
      if(Math.abs(phase)>Math.PI/2)continue;
      const shape=[[-.5,0],[0,-1],[.5,0],[0,1],[-.5,0]].map(([u,v])=>[clamp(phase+u*step,-Math.PI/2,Math.PI/2),v*relief]);
      cut(shape,'#130e1a',cuff ? .052:.093);
      cut(shape.slice(0,3),silver,cuff ? .026:.048);
      cut(shape.slice(2),'#816e71',cuff ? .021:.036);
      if(cuff){
        cut([[phase-.1,0],[phase,.16],[phase+.1,0],[phase,-.16],[phase-.1,0]],'#b29e96',.021);
        for(const y of [-.398,0,.398]){
          const [x0,y0]=point(phase,y,1.05);
          ctx.beginPath();ctx.ellipse(x0,y0,.042*Math.cos(phase),.045,0,0,Math.PI*2);
          ctx.fillStyle='#160f17';ctx.fill();
          cut([[phase-.024,y],[phase+.024,y]],silver,.044);
        }
      }
    }
    const facing=Math.cos(roll);
    if(cuff){
      // A broken, hand-engraved finish. A deterministic seed prevents
      // highlights from flickering during playback or when toggling gear.
      let seed=73;
      const rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
      for(let j=0;j<1100;j++){
        const a=rand()*3.04-1.52;
        const b=rand()-.5;
        cut([[a,b],[a+.006+rand()*.044,b+rand()*.026-.013]],j%3?'#1e0f1f50':'#ffe6c752',.007+rand()*.016);
      }
      if(facing<-.28){
        // Palm side clasp. Keep the centre on the reverse of the cuff.
        const center=Math.atan2(-Math.sin(roll),-facing);
        const face=(dx,y)=>point(center+dx,y,1.06);
        ctx.beginPath();
        for(const p of [[-.28,-.38],[.28,-.38],[.28,.38],[-.28,.38]])ctx.lineTo(...face(...p));
        ctx.closePath();ctx.fillStyle='#2e1721';ctx.fill();
        ctx.strokeStyle='#170f1b';ctx.lineWidth=.11;ctx.stroke();
        ctx.strokeStyle=silver;ctx.lineWidth=.049;ctx.stroke();
        cut([[center-.28,.12],[center+.28,.12]],silver,.048);
        for(const y of [-.22,-.06,.24])cut([[center-.04,y],[center+.04,y]],'#130e1a',.07);
        cut([[center,-.07],[center,.16]],silver,.049);
      }
    }
    if(design!=='band' && facing>.015){
      const size=cuff ? .77:1;
      const stone=design==='domani';
      const [x,y]=point(roll,0,stone?1.18:1.055);
      // The metal rim projects as an ellipse. The tangent also shears it
      // along the finger as the open palm tips away from the viewer.
      const shear=-si*Math.sin(roll);
      const w=stone ? 1.14:1.98,h=stone ? 1.70:1.39;
      if(stone){
        // Keep the collet rooted in the band. Its raised outer edge exposes
        // a sliver of metal when the finger turns away from the viewer.
        for(let i=0;i<=4;i++){
          const [sx,sy]=point(roll,0,1.04+i*.035);
          ctx.save();
          ctx.transform(facing,shear,0,co,sx,sy);
          ctx.beginPath();
          ctx.ellipse(0,0,w*.51,h*.46,0,0,Math.PI*2);
          ctx.fillStyle=i===0?'#110b19':i===3?silver:'#493644';
          ctx.fill();
          ctx.restore();
        }
      }
      ctx.translate(x,y);
      ctx.transform((stone?facing:Math.max(.12,facing))*size,shear*size,0,Math.max(.25,co)*size,0,0);
      if(cuff){
        ctx.drawImage(heads.vesper,-1.06,-.66,2.12,1.32);
        ctx.scale(.77,.77);
        ctx.drawImage(heads.domani,-.47,-.91,.94,1.82);
        // Tint only the cabochon and keep the original setting silver.
        ctx.beginPath();ctx.ellipse(0,0,.349,.6,0,0,Math.PI*2);ctx.clip();
        ctx.filter=finish.gem!=='original'?'none':right?'hue-rotate(68deg) saturate(1.7) brightness(.76)':'hue-rotate(-68deg) saturate(1.8) brightness(.64)';
        ctx.drawImage(heads.domani,-.47,-.91,.94,1.82);
      }else{
        ctx.shadowColor='#180d1dd9';
        ctx.shadowBlur=1.5;ctx.shadowOffsetY=1.5;
        // Match the upper rim light on both dorsal sides.
        if(stone&&right)ctx.scale(-1,1);
        ctx.drawImage(stone?heads[side]:heads.vesper,-w/2,-h/2,w,h);
      }
    }
    ctx.restore();
  }

  function advance(dt){
    const legacyChanged=robeMotion()&&relics.mode(robe)!=='original'&&robeMotion().advance(dt);
    const names=[robe];
    if(active)for(const side of ['left','right'])for(const slot of slotNames)
      if(on(side,slot))names.push(style(side,slot));
    return relics.advance(dt,names)||!!legacyChanged;
  }
  // Tight static layers keep each moving face immediately above its own
  // band. Save the original finger occlusion for the animation too.
  function layers(id,side){
    if(cache.has(id))return cache.get(id);
    const list=[];
    for(const slot of fittings[id].order||['cuff','middle','index','thumb']){
      if(!on(side,slot))continue;
      const f=fitting(id,slot);
      if(f.hidden)continue;
      const half=Math.ceil(f.radius*3+8),x=Math.floor(f.x)-half,y=Math.floor(f.y)-half;
      const tile=surface(2*half+2,2*half+2),c=tile.getContext('2d');
      c.imageSmoothingQuality='high';
      c.translate(-x,-y);
      const matrix=render(c,id,slot,{fit:f});
      if(matrix){matrix[4]+=x;matrix[5]+=y}
      list.push({slot,name:style(side,slot),tile,x,y,matrix,clip:f.clip});
    }
    cache.set(id,list);
    return list;
  }
  function draw(ctx,id){
    const side=id.split('-')[1],list=active?layers(id,side):[];
    const below=active&&on(side,'cuff')&&cuffLayer(id,robe)<0;
    function put(layer){
      const {name,tile,x,y,matrix,clip}=layer;
      ctx.drawImage(tile,x,y);
      if(!matrix)return;
      ctx.save();
      if(clip?.length){
        ctx.beginPath();
        for(const p of clip)ctx.lineTo(...p);
        ctx.closePath();
        ctx.clip();
      }
      relics.draw(ctx,id,name,matrix);
      ctx.restore();
    }
    if(below)for(const l of list)if(l.slot==='cuff')put(l);
    if(robe!=='none')drawRobe(ctx,id,robe);
    for(const l of list)if(!below||l.slot!=='cuff')put(l);
  }
  return {advance,draw,load,on,style,colors,setColors,thumbnail,setStyle,renderSlot:render,active:()=>active,toggle(){active=!active;cache.clear()},
    setRobe,robe:()=>robe,cloth,robeMotion,drawRobe,outfit,restore,dye,setDye,resetDye,palettes,setPalettes,
    set(side,slot,value){const k=side+'-'+slot;value?disabled.delete(k):disabled.add(k);cache.clear()},
    reset(){disabled.clear();cache.clear();active=true},
    invalidate(id){id?cache.delete(id):cache.clear()}};
}

// Keep the motion/review version stable. The separate art signature tells
// an editor which source, fit calibration and visibility authored the review.
function exportReview(){
  const data=model.exportData();
  data.artRevision=artRevision;
  data.equipment={items:pieceNames,catalog:publicCatalog(),...gear.outfit(),units:'native PNG pixels / degrees',placements:{},sleeves:{},wideTrials:{},sleeveRoll:{}};
  for(const id of ids){
    data.equipment.sleeves[id]=Object.fromEntries(gameRobes.map(s=>[s,gear.cloth(id,s,true).matrix]));
    data.equipment.wideTrials[id]=Object.fromEntries(trialNames.map(s=>[s,gear.cloth(id,s,true).matrix]));
    data.equipment.sleeveRoll[id]=Object.fromEntries(robeNames.map(s=>[s,fitting(id,s).roll]));
    const slots=data.equipment.placements[id]={};
    for(const s of slotNames){
      const {x,y,radius,angle,roll,tilt,hidden}=fitting(id,s);
      const round=v=>Math.round(v*100)/100;
      slots[s]={center:[round(x),round(y)],radius:round(radius),angle:round(angle),roll,tilt,hidden};
    }
  }
  return data;
}
