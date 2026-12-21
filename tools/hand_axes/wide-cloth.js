// Representative thread shown in the picker. The nine full-colour paintings
// on each sheet carry the actual palette, including contrasting trim.
const robeThreads={
  linen:     '77543a c2ab8a 536580 998779 403840 b07838 80764d 3e4961 884634',
  hide:      'ae7946 782c23 433634 435039 947050 694431 394057 9b5529 822e25',
  ash:       '777277 423737 977658 8b909e 783c2b 934832 816779 793029 8b2122',
  braid:     '997044 556680 862f27 676731 872433 514040 543d52 88492e 972f2c',
  veil:      'ab957b 484250 722031 513550 ceb498 7c4768 446467 465e80 862c26',
  hunt:      '948579 ae5026 775238 585439 996538 403338 b7a68c 5d6371 593728',
  quill:     '30304b 9e8160 34405b 965233 2f6257 867256 777681 643765 7791a1',
  choircloth:'822238 324364 38333a b29c80 286053 586980 504666 672458 745234',
  penance:   '835832 55232b 573732 9a5c4a 76706c 572955 946039 862426 b19f7e',
  ritual:    'a89282 74506c 814339 802637 565880 94857b 676144 9e703a 781c39',
  briar:     '636932 603657 484050 982236 365831 626135 934541 483458 823029',
  brocade:   '8496a6 346441 ab692a 585362 b3867e 2d3e64 a45124 673674 94252b',
  relic:     '772432 286062 3f305d b89b73 884939 8d4a2d bdb5b0 643559 20604b'
};
// Five independent grayscale masters get their own material ramp.
const houseThreads={ragged:'#682881',vespers:'#892738',raven:'#455788',
  shroud:'#aa8266',choir:'#95334b',moth:'#654395',pelt:'#637844'};
function robePigment(name){
  const cell=vestmentCells.get(name);
  if(cell && robeThreads[cell.sheet])return '#'+robeThreads[cell.sheet].split(' ')[cell.cell];
  return houseThreads[name]||'#9340bd';
}

// The accessory follows the fitted wrist. A visual variant never seeds another
// pose or allocates a rendered image during a metadata-only review export.
function makeWideCloth(){
  // Center X, cuff center Y, horizontal radius and axial unit, in source pixels.
  const layout={
    raven:  [627,56,151,154],
    shroud: [609,49,151,160],
    choir:  [623,53,169,161],
    moth:   [625,43,161,155],
    pelt:   [657,52,136,154]
  };
  // Half-widths in a 418px tile, in sheet order. Fit the gathered fabric,
  // excluding projecting antlers, petals, tassels and chains. Preserve ease
  // for Turn Palm. Owner adjustments apply afterwards in wrist coordinates.
  const openings={
    linen:     [55,59,53,52,54,59,53,54,55],
    hide:      [55,54,56,53,53,62,52,50,54],
    ash:       [53,49,48,53,56,50,49,54,47],
    braid:     [53,57,51,43,50,54,49,53,51],
    veil:      [58,55,51,55,58,50,57,55,51],
    hunt:      [62,61,60,58,59,56,65,62,68],
    quill:     [46,55,50,54,54,59,45,57,44],
    choircloth:[51,57,45,54,58,52,54,49,39],
    penance:   [49,52,54,48,49,49,52,55,53],
    ritual:    [52,55,53,52,54,54,51,51,52],
    briar:     [50,45,49,51,47,45,46,43,46],
    brocade:   [52,55,59,48,58,58,60,63,69],
    relic:     [57,58,53,59,59,60,55,54,65]
  };
  const radius={
    legendA:32,legendB:34,legendC:32,legendD:41,legendE:41,legendF:41,
    legendG:47,legendH:47,legendI:47,
    // Narrow opening next to the rook skull.
    vest122:32
  };
  // Keep the glass and portcullis high in Rest. Leave the bat's eyes,
  // centipede's mandibles and plague lenses clear of the default bracelet.
  const collarY={vest47:33,vest49:36,vest50:55,vest51:48,vest53:31,vest100:30,vest117:25,
    legendG:60,legendH:60,legendI:60,vest138:38,vest141:47,vest142:38};
  const masters=new Map(), finished=new Map();
  const sheets=makeVestmentSheets();
  let selected={color:'#9340bd',mode:'painted',custom:false};
  let current=null;
  async function load(){
    // Only the source bitmaps are shared across styles. No expanded, dyed or
    // mirrored copies are created until a player actually wears that cut.
    await Promise.all(Object.entries({...wideSources,...vestSources}).map(async ([name,uri])=>{
      const img=new Image();
      img.src=uri;
      await img.decode();
      masters.set(name,img);
    }));
  }
  function setDye(color,mode,custom=true){
    if(!/^#[0-9a-f]{6}$/i.test(color)||!['original','painted','multiply'].includes(mode))return;
    if(color!==selected.color||mode!==selected.mode||custom!==selected.custom){
      selected={color,mode,custom};
      current=null;
      for(const [key,item] of finished)if(!isLegendaryRobe(item.name))finished.delete(key);
    }
  }
  function fabric(name,thumbnail=false){
    if(!thumbnail&&current?.name===name)return current.image;
    const cell=vestmentCells.get(name);
    const source=masters.get(cell?.sheet||name);
    const size=cell?1254/(cell.count||3):source.width;
    const tile=surface(thumbnail?246:size,thumbnail?222:size);
    const c=tile.getContext('2d',{willReadFrequently:true});
    c.imageSmoothingQuality='high';
    if(cell){
      c.scale(tile.width/418,tile.width/418);
      sheets.draw(c,source,cell);
    }else{
      c.drawImage(source,0,0,tile.width,tile.width);
    }
    dyeFabric(tile,name,selected);
    if(!thumbnail)current={name,image:tile};
    return tile;
  }
  function placement(id,name,metadataOnly=false,f=fitting(id,name)){
    const right=id.endsWith('-right');
    const cell=vestmentCells.get(name);
    // The adder's projecting horn is wider than its actual neck. The left
    // wing of the rook throws the weight of the cloth to one side.
    const high=cell&&(collarY[name]||collarY[cell.sheet]);
    const [cx,cy,r,unit]=cell?[name==='vest119'?189:209,high||(frontSeams[cell.sheet]?.[cell.cell]?23:16),
      openings[cell.sheet]?.[cell.cell]||radius[name]||radius[cell.sheet],
      cell.count===2&&!high?47:50]:layout[name];
    const size=cell?1254/(cell.count||3):1254, k=cell?size/418:1;
    const {width,height,offsetX,offsetY}=sleeveFrame(name,size,size);
    const m=new DOMMatrix().translateSelf(f.x,f.y).rotateSelf(f.angle+90)
      .scaleSelf((right?-1:1)*f.radius/(r*k)*(f.scaleX??1),f.radius/(unit*k)*(f.scaleY??1))
      .translateSelf(-cx*k,-cy*k).translateSelf(offsetX,offsetY);
    const result={width,height,image:null,matrix:[m.a,m.b,m.c,m.d,m.e,m.f]};
    if(metadataOnly)return result;
    // At most the two most recent pairs remain resident. Never resize a
    // discarded canvas since a caller can still be packing it for export.
    const key=name+right+":"+f.roll;
    if(!finished.has(key)){
      const {image}=finishSleeve(fabric(name),name,right,f.roll);
      finished.set(key,{name,image});
      if(finished.size>4)finished.delete(finished.keys().next().value);
    }
    result.image=finished.get(key).image;
    return result;
  }
  return {load,placement,setDye,dye:()=>({...selected}),thumbnail:name=>fabric(name,true)};
}

// Apply a dye only to a private fabric tile. The physical bracelets, skin and
// the inherited mint edge of the two older paintings never enter this ramp.
function dyeFabric(tile,name,selected){
  if(isLegendaryRobe(name))return;
  const classic=name==='ragged'||name==='vespers';
  // Old saves keep a violet placeholder even when nobody applied dye.
  // Both reset and an explicit Original must skip that placeholder.
  if(!selected.custom||selected.mode==='original'){
    if(classic||vestmentCells.has(name))return;
    selected={mode:'painted',color:robePigment(name)};
  }
  const rgb=selected.color.slice(1).match(/../g).map(s=>parseInt(s,16));
  const ink=[5,3,9],light=[234,222,239];
  const ramp=new Uint8ClampedArray(768);
  for(let i=0;i<256;i++){
    const v=i/255;
    for(let j=0;j<3;j++){
      ramp[i*3+j]=v<.58?
        ink[j]+(rgb[j]-ink[j])*Math.pow(v/.58,1.52):
        rgb[j]+(light[j]-rgb[j])*((v-.58)/.42);
    }
  }
  const c=tile.getContext('2d'), pixels=c.getImageData(0,0,tile.width,tile.height),p=pixels.data;
  for(let i=0;i<p.length;i+=4){
    if(!p[i+3])continue;
    const r=p[i],g=p[i+1],b=p[i+2];
    if(classic&&g>r&&g>b)continue;
    const warmth=r-b;
    const preserve=name==='vespers'?smooth(18,50,g-b):
      name==='pelt'?smooth(5,12,warmth):0;
    const l=classic?Math.max(r,g,b):Math.round(.25*r+.65*g+.10*b);
    for(let j=0;j<3;j++){
      // Neutralize the pigment of multicolour cloth before multiplication.
      const textile=selected.mode==='multiply'?(classic||vestmentCells.has(name)?l:p[i+j])*rgb[j]/255:ramp[3*l+j];
      p[i+j]=textile+preserve*(p[i+j]-textile);
    }
  }
  c.putImageData(pixels,0,0);
}

// Find the transparent gutters around every hand-painted cell once, on first
// use of a sheet. The wrist opening rarely lands on the geometric cell center.
// Store only source coordinates. Finish a pair only when it is worn.
function makeVestmentSheets(){
  const sheets=new Map();
  function grid(art,sheet,count){
    const w=art.width,h=art.height;
    const c=surface(w,h).getContext('2d',{willReadFrequently:true});
    c.drawImage(art,0,0);
    const data=c.getImageData(0,0,w,h).data;
    const threshold=90;
    const visible=(x,y)=>data[(y*w+x)*4+3]>threshold;
    const rows=new Uint16Array(h);
    for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(visible(x,y))rows[y]++;
    function divisions(counts,count=3){
      const size=counts.length;
      const split=n=>{
        const target=n*size/count;
        let best=Infinity,at;
        for(let i=Math.ceil(target-size/9);i<target+size/9;i++){
          const score=counts[i]+Math.abs(i-target)/size;
          if(score<best){best=score;at=i}
        }
        return at;
      };
      return Array.from({length:count+1},(_,i)=>i===0?0:i===count?size:split(i));
    }
    const result=[], ys=divisions(rows,count);
    for(let row=0; row<count; row++){
      const cols=new Uint16Array(w);
      for(let y=ys[row];y<ys[row+1];y++)for(let x=0;x<w;x++)if(visible(x,y))cols[x]++;
      const xs=divisions(cols,count);
      for(let col=0;col<xs.length-1;col++){
        const spans=[];
        let l=w,r=0;
        for(let y=ys[row]; y<ys[row+1]; y++){
          let left=xs[col],right=xs[col+1]-1;
          while(left<=right&&!visible(left,y))left++;
          while(right>left&&!visible(right,y))right--;
          if(right-left<w/60)continue;
          spans.push({y,left,right});
          l=Math.min(l,left);r=Math.max(r,right);
        }
        // A detached thread must not be mistaken for the gathered throat,
        // nor for the lower pleat used to continue the sleeve off camera.
        const width=r-l+1;
        const top=spans.find(s=>s.right-s.left>.12*width);
        const bottom=spans.findLast(s=>s.right-s.left>.76*width);
        if(!top||!bottom||bottom.y-top.y<h/7)throw Error('Missing sleeve at cell '+(result.length+1));
        const first=spans.filter(s=>s.y>=top.y&&s.y<=top.y+(bottom.y-top.y)*.08);
        const cx=first.reduce((sum,s)=>sum+(s.right+s.left)*.5,0)/first.length;
        const sx=Math.max(xs[col],l-2), sy=Math.max(ys[row],top.y-3);
        const sw=Math.min(xs[col+1],r+3)-sx, sh=bottom.y-sy+1;
        const zoom=Math.min(430*count/w,202/Math.max(cx-sx,sx+sw-cx));
        result.push([sx,sy,sw,sh,209+(sx-cx)*zoom,0,sw*zoom,418]);
      }
    }
    return result;
  }
  function draw(ctx,art,{sheet,cell,count=3}){
    if(!sheets.has(sheet))sheets.set(sheet,grid(art,sheet,count));
    ctx.save();
    clipFrontSeam(ctx,sheet,cell);
    ctx.drawImage(art,...sheets.get(sheet)[cell]);
    ctx.restore();
    // Drop the thin gray carrier before applying pigment or reflected light.
    const {width,height}=ctx.canvas;
    const frame=ctx.getImageData(0,0,width,height),p=frame.data;
    for(let i=3;i<p.length;i+=4){
      const a=p[i];
      if(!a||a===255)continue;
      p[i]=255*smooth(60,200,a);
    }
    ctx.putImageData(frame,0,0);
  }
  return {draw};
}
