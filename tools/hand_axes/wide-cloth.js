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
  // Measured in a 418px frame. The narrow hide, mail and linen openings
  // need more width than a flounced collar. Check both Turn Palm forearms.
  const radius={
    linen:36,hide:42,ash:51,braid:47,veil:36,hunt:44,quill:36,
    choircloth:48,penance:35,mail:36,briar:51,brocade:49,relic:51,
    legendA:32,legendB:34,legendC:32,legendD:41,legendE:41,legendF:41,
    legendG:47,legendH:47,legendI:47,
    // Narrow openings next to the ash knot, chain fringe and rook skull.
    vest24:49,vest86:30,vest122:32
  };
  // Keep the glass and portcullis high in Rest. Leave the bat's eyes,
  // centipede's mandibles and plague lenses clear of the default bracelet.
  const collarY={legendG:60,legendH:60,legendI:60,vest138:38,vest141:47,vest142:38};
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
    const [cx,cy,r,unit]=cell?[name==='vest119'?189:209,high||16,
      radius[name]||radius[cell.sheet],cell.count===2&&!high?47:50]:layout[name];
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
  if(isLegendaryRobe(name)||selected.mode==='original')return;
  const classic=name==='ragged'||name==='vespers';
  if(classic&&!selected.custom)return;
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
      const textile=selected.mode==='multiply'?(classic?l:p[i+j])*rgb[j]/255:ramp[3*l+j];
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
    const threshold=sheet==='mail'?220:90;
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
    ctx.drawImage(art,...sheets.get(sheet)[cell]);
    // Drop the thin gray carrier before applying pigment or reflected light.
    // On Mail it fills even the openings between the links. A bright partial
    // pixel belongs to that matte, while opaque silver highlights must stay.
    const {width,height}=ctx.canvas;
    const frame=ctx.getImageData(0,0,width,height),p=frame.data;
    for(let i=3;i<p.length;i+=4){
      const a=p[i];
      if(!a||a===255)continue;
      if(sheet==='mail'){
        const matte=smooth(112,201,p[i-2])*(1-smooth(218,245,a));
        p[i]=255*smooth(181,236,a)*(1-matte);
      }else p[i]=255*smooth(60,200,a);
    }
    ctx.putImageData(frame,0,0);
  }
  return {draw};
}
