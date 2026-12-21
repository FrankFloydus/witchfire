// The same 1254 px painting is registered inwards on either side. Use
// the centre of a section perpendicular to the forearm at the wrist.
// [native scale, left pivot X/Y, right pivot X/Y, highest painted point]
const registration = {
  rest:[.49,412,873,412,873,329],
  clasp:[.49,411,873,411,873,377],
  channel:[.49,408,870,408,870,279],
  push:[.49,405,868,405,868,210],
  grasp_reach:[.483,404,868,404,868,202],
  grasp_curl:[.49,409,871,409,871,328],
  grasp_squeeze:[.49,410,872,410,872,379],
  grasp_crush:[.49,408,870,408,870,512],
  turn_edge:[.481,414,875,414,875,306],
  turn_palm:[.49,403,867,403,867,352],
  palm_closing:[.49,413,874,413,874,428],
  palm_closed:[.49,408,870,408,870,506],
  snap_press:[.465,409,871,409,871,281],
  snap_strike:[.465,415,876,415,876,299],
  ward_seal:[.49,404,868,404,868,188]
};

// Joint, optional distal joint, tip and radius in the original paintings.
// Each hand retains its own signed angles and clock from the sampled bones.
const fingertips = {
  rest:{
    Middle:[730,394,814,380,927,341,63],
    Index:[790,490,876,497,981,530,61],
    Thumb:[796,700,0,0,930,645,56]
  },
  channel:{
    Index:[644,392,709,337,841,282,61],
    Middle:[694,458,779,480,889,505,53],
    Ring:[697,533,0,0,817,576,43],
    Thumb:[799,690,0,0,931,649,70]
  },
  push:{
    Middle:[573,372,625,282,673,210,65],
    Index:[711,451,778,371,865,296,63],
    Ring:[444,399,0,0,492,241,59],
    Little:[307,500,0,0,300,403,55],
    Thumb:[817,769,0,0,971,711,62]
  },
  ward_seal:{
    Index:[644,398,0,0,745,189,64],
    // The last two values follow the index edge at the hook's height
    // and its slope. The middle may relax while the index stays locked.
    Middle:[566,354,0,0,588,418,24,602,-.40],
    Thumb:[764,656,0,0,868,536,62]
  }
};
const clamp = (x,lo,hi) => Math.max(lo,Math.min(hi,x));
function smooth(lo,hi,x) {
  const v=clamp((x-lo)/(hi-lo),0,1);
  return v*v*(3-2*v);
}

function surface(w,h) {
  const node=document.createElement('canvas');
  node.width=w; node.height=h;
  return node;
}

// Invocation opens only the ends of the four fingers. Trace the narrow
// gaps and the little finger's overlap beyond the ring seats in Turn Palm.
const palmJoints = [
  ['Index',673,531,[[616,505],[705,355],[799,359],[786,435],[747,503],[711,558]]],
  ['Middle',757,552,[[724,536],[751,501],[783,453],[829,367],[902,371],[889,434],[866,472],[844,500],[828,525],[812,550],[797,570]]],
  ['Ring',834,565,[[806,556],[818,542],[838,507],[858,481],[895,433],[946,424],[939,500],[891,558],[883,573],[873,575],[858,581]]],
  ['Little',856,633,[[826,619],[834,605],[843,593],[853,584],[865,579],[875,574],[883,573],[894,557],[934,529],[955,601],[884,665]]]
];

function palmArticulation(source,right) {
  const {width,height}=source;
  const fixed=surface(width,height),base=fixed.getContext('2d');
  base.drawImage(source,0,0);
  const parts=palmJoints.map(([name,x,y,points])=>{
    const piece=surface(width,height),cut=piece.getContext('2d');
    const mask=new Path2D();
    for (const [u,v] of points) mask.lineTo(right?width-u:u,v);
    mask.closePath();
    cut.clip(mask);
    cut.drawImage(source,0,0);
    // Leave a round joint on the stationary finger. Its overlap covers
    // the inside of the bend without stretching the nail or double tips.
    const px=right?width-x:x;
    base.save();
    base.clip(mask);
    base.beginPath();
    base.rect(0,0,width,height);
    const r=name==='Little'?35:41;
    base.moveTo(px+r,y);
    base.arc(px,y,r,0,Math.PI*2);
    base.clip('evenodd');
    base.clearRect(0,0,width,height);
    base.restore();
    return {name,piece,px,y};
  });
  const result=surface(width,height),ctx=result.getContext('2d');
  return angles=>{
    ctx.clearRect(0,0,width,height);
    ctx.drawImage(fixed,0,0);
    for(const {name,piece,px,y} of parts){
      ctx.save();
      ctx.translate(px,y);
      ctx.rotate(angles[name]);
      ctx.drawImage(piece,-px,-y);
      ctx.restore();
    }
    return result;
  };
}

// A small field around each fingertip. Rotation is inherited by the nail
// from the distal joint. The palm, wrist and all static poses bypass it.
function prepareJointMask(joints, right, width, height, scale, pad) {
  const ids = new Uint8Array(width*height);
  const amplitude = new Float32Array(ids.length);
  const flex = new Float32Array(ids.length);
  const jointData=[];
  for(const [name,coords] of Object.entries(joints)){
    const [x,y,tx,ty,ex,ey,r,edge,slope]=coords;
    const px=pad+(right ? width-2*pad-x*scale : x*scale);
    const py=pad+y*scale;
    const dx=(ex-x)*scale*(right?-1:1),dy=(ey-y)*scale;
    const length=Math.hypot(dx,dy),radius=r*scale;
    const ux=dx/length,uy=dy/length;
    const jx=px+(tx-x)*scale*(right?-1:1),jy=py+(ty-y)*scale;
    const end=tx?(jx-px)*ux+(jy-py)*uy:Infinity;
    jointData.push({name,px,py,jx,jy});
    const x0=Math.max(0,Math.floor(Math.min(px,px+dx)-radius*1.65));
    const x1=Math.min(width,Math.ceil(Math.max(px,px+dx)+radius*1.65));
    const y0=Math.max(0,Math.floor(Math.min(py,py+dy)-radius*1.65));
    const y1=Math.min(height,Math.ceil(Math.max(py,py+dy)+radius*1.65));
    for(let b=y0;b<y1;b++) for(let a=x0;a<x1;a++){
      const along=(a-px)*ux+(b-py)*uy;
      const across=(b-py)*ux-(a-px)*uy;
      let coverage=1;
      if(edge!==undefined){
        const inward=(right?width-pad-a:a-pad)/scale;
        const dy=(b-pad)/scale-ey;
        // Stop the moving hook at the index and above the web of the hand.
        coverage=smooth(0,4,edge+dy*slope-inward)*(1-smooth(8,15,dy));
        if(!coverage)continue;
      }
      const weight=coverage*smooth(-radius*.28,radius*.5,along)*
        (1-smooth(radius*.66,radius*1.5,Math.hypot(across,Math.max(0,along-length))));
      const j=b*width+a;
      if(weight<=amplitude[j])continue;
      amplitude[j]=weight;ids[j]=jointData.length;
      flex[j]=tx?smooth(end-radius*.28,end+radius*.32,along):0;
    }
  }
  const pixels=[];
  let low=height,high=0,west=width,east=0;
  for(let i=0;i<ids.length;i++) if(ids[i]){
    const x=i%width,y=(i/width)|0;
    low=Math.min(low,y);high=Math.max(high,y);west=Math.min(west,x);east=Math.max(east,x);
    pixels.push(i);
  }
  return {ids,amplitude,flex,jointData,pixels:Uint32Array.from(pixels),rect:[west,low,east-west+1,high-low+1]};
}

function skinSurface(bitmap, h, mini) {
  const rig=fingertips[h.pose+'-'+h.side]||fingertips[h.pose];
  const factor=mini?Math.min(1,326/bitmap.width):1;
  const pad=rig?Math.ceil(36*factor):0;
  const width=Math.round(bitmap.width*factor)+pad*2,height=Math.round(bitmap.height*factor)+pad*2;
  const canvas=surface(width,height);
  const ctx=canvas.getContext('2d',{willReadFrequently:true});
  ctx.imageSmoothingQuality='high';
  ctx.drawImage(bitmap,pad,pad,width-2*pad,height-2*pad);
  const source=ctx.getImageData(0,0,width,height);
  const data=source.data;
  // Cutout coverage mirrors the matte proof. No lighting, tint or equipment.
  for(let i=3;i<data.length;i+=4) data[i]=smooth(.10,.90,data[i]/255)*255;
  ctx.putImageData(source,0,0);
  const output={canvas,pad,scale:(width-2*pad)/bitmap.width};
  if(!rig)return output;
  const map=prepareJointMask(rig,h.side==='right',width,height,output.scale,pad);
  const image=ctx.getImageData(0,0,width,height);
  const out=image.data;
  let previous='';
  output.bend = angles=>{
    const key=JSON.stringify(angles);
    if(key===previous)return;
    previous=key;
    const transforms=map.jointData.map(({name,px,py,jx,jy})=>{
      const a=angles[name]||0,t=angles[name+'/Tip']||0;
      const c=Math.cos(a),s=Math.sin(a);
      return {px,py,jx,jy,c,s,tc:Math.cos(t),ts:Math.sin(t)};
    });
    const pixels=map.pixels;
    for(let k=0;k<pixels.length;k++){
      const at=pixels[k], x=at%width,y=(at/width)|0;
      const m=transforms[map.ids[at]-1], w=map.amplitude[at], tip=map.flex[at];
      const u=x-m.px, v=y-m.py;
      let ax=m.c*u+m.s*v+m.px,ay=m.c*v-m.s*u+m.py;
      if(tip){
        const bx=ax-m.jx,by=ay-m.jy;
        ax+=tip*((m.tc-1)*bx+m.ts*by);
        ay+=tip*((m.tc-1)*by-m.ts*bx);
      }
      ax=clamp(x+(ax-x)*w,0,width-1.001);ay=clamp(y+(ay-y)*w,0,height-1.001);
      const ix=ax|0, iy=ay|0;
      const j=(iy*width+ix)*4,l=j+width*4;
      const fx=ax-ix,fy=ay-iy;
      const aa=(1-fx)*(1-fy)*data[j+3],ab=fx*(1-fy)*data[j+7],
        ac=(1-fx)*fy*data[l+3],ad=fx*fy*data[l+7];
      const alpha=aa+ab+ac+ad,idx=at*4;
      out[idx+3]=alpha;
      if(alpha>0)for(let z=0;z<3;z++)
        out[idx+z]=(aa*data[j+z]+ab*data[j+4+z]+ac*data[l+z]+ad*data[l+4+z])/alpha;
    }
    ctx.putImageData(image,0,0,...map.rect);
  };
  return output;
}

// Idle is the reference. All other poses get a shadow-side contour,
// then their individual contact accents, preserving the original alpha.
function inkPainting(image,id) {
  const pose=id.split('-')[0];
  if(pose==='rest')return image;
  const layer=surface(image.width,image.height);
  const ctx=layer.getContext('2d',{willReadFrequently:true});
  ctx.drawImage(image,0,0);
  shadowInk(ctx,pose);
  ctx.globalCompositeOperation='source-atop';
  ctx.fillStyle='#0c0710';
  for(const [opacity,path] of ink[id]){
    ctx.globalAlpha=opacity;
    ctx.fill(new Path2D(path));
  }
  return layer;
}

// Framing stays fixed for an entire clip. Pair shots preserve the distance
// between both wrists. A separate 16:9 option shows the game camera.
function makePainting() {
  const sources=new Map(),layers=new Map(),cameras=new Map();
  async function load(){
    await Promise.all(Object.entries(sprites).map(async ([key,uri])=>{
      const img=new Image();
      img.src=uri;
      await img.decode();
      sources.set(key,inkPainting(orientPose(img,key),key));
    }));
  }

  function crop(clip) {
    if(cameras.has(clip.id))return cameras.get(clip.id);
    let top=720, bound=0;
    for(const frame of clip.frames)for(const h of frame.hands){
      const def=registration[h.pose],right=h.side==='right';
      const [a,b,c,d,tx,ty]=h.matrix;
      const armY=(def[5]-def[right?4:2])*def[0];
      top=Math.min(top,ty+armY*d-Math.abs(b)*240);
      const width=sources.get(h.pose+'-'+h.side).width;
      const fingerX=(width*.92-def[right?3:1])*def[0];
      bound=Math.max(bound,(right?1280-tx:tx)+a*fingerX+Math.abs(c*armY));
    }
    const both=clip.side==='both';
    const rect={cx:both?640:clip.side==='right'?1280-bound*.5:bound*.5,
      w:both?1260:bound+55,h:704-top+55};
    cameras.set(clip.id,rect);
    return rect;
  }

  function layer(h,mini) {
    const id=h.pose+'-'+h.side,key=id+(mini?'/s':'/l');
    if(!layers.has(key))layers.set(key,skinSurface(sources.get(id),h,mini));
    return layers.get(key);
  }

  function paint(canvas,clip,index,{pov=false,wrists=false,zoom=1,mini=false,dx=0,dy=0,raw=false,game=null}={}) {
    const rect=pov?{cx:640,w:1280,h:720}:crop(clip);
    const ctx=canvas.getContext('2d');
    const extra=wrists?148:0;
    const scale=Math.min(canvas.width/(rect.w+extra*.65),canvas.height/(rect.h+extra))*zoom;
    ctx.resetTransform();
    ctx.clearRect(0,0,canvas.width,canvas.height);
    ctx.imageSmoothingQuality=mini?'low':'medium';
    ctx.translate(canvas.width/2+dx,canvas.height+dy);
    ctx.scale(scale,scale);
    // Keep the 16-unit gameplay margin and optional wrist overscan.
    ctx.translate(-rect.cx,-704-extra);
    for(const h of clip.frames[index].hands){
      const palm=h.pose==='turn_palm' && (clip.id.startsWith('invocation-') || h.bones.Index!==undefined);
      const shot=layer(h,mini && !palm);
      shot.bend?.(h.bones);
      const [unit,lx,ly,rx,ry]=registration[h.pose];
      const right=h.side==='right';
      const pivotX=right?sources.get(h.pose+'-'+h.side).width-rx:lx;
      ctx.save();
      const direction=right?-1:1;
      if(game)ctx.translate(direction*game.spacing*h.stance,-game.height*h.stance);
      ctx.transform(...h.matrix);
      if(game)ctx.rotate(direction*game.angle*Math.PI/180*h.stance);
      ctx.scale(unit/shot.scale,unit/shot.scale);
      // Carry the entire painted sign and its fittings through the snap.
      if(h.pose==='ward_seal' && h.bones.Palm)ctx.rotate(h.bones.Palm);
      let frame=shot.canvas;
      if(h.pose==='turn_palm' && h.bones.Index!==undefined){
        shot.open??=palmArticulation(shot.canvas,right);
        frame=shot.open(h.bones);
      }
      ctx.imageSmoothingEnabled=!game?.enabled;
      const x=-pivotX*shot.scale-shot.pad,y=-(right?ry:ly)*shot.scale-shot.pad;
      // Invocation and Undertow can reach the lower edge of the source
      // even at neutral framing. Continue the forearm below the cuff, as
      // in hand_paint.gd and SHD_Paint.gdshader. Work in native units at both sizes.
      const [w,H]=drawingSizes[sourceId(h)],m=ctx.getTransform();
      const bx=m.b*direction*shot.scale,by=m.d*shot.scale;
      const safe=m.f-bx*(right?rx:lx)+by*(H*.94-(right?ry:ly))+Math.min(0,bx*w*.4);
      const descent=by-.57*bx;
      const stretch=descent>0?clamp((canvas.height+3*scale-safe)/descent,0,H*.5):0;
      if(stretch>0){
        const cut=shot.pad+Math.round(.80*H*shot.scale),ratio=stretch/(H*.14);
        // Overlap by one screen pixel to close the two antialiased edges.
        const end=cut+Math.ceil(1/Math.hypot(m.c,m.d));
        ctx.drawImage(frame,0,0,frame.width,end,x,y,frame.width,end);
        ctx.save();
        ctx.translate(x,y+cut);
        ctx.transform(1,0,-direction*.57*ratio,1+ratio,0,0);
        ctx.drawImage(frame,0,cut,frame.width,frame.height-cut,0,0,frame.width,frame.height-cut);
        ctx.restore();
      }else ctx.drawImage(frame,x,y);
      ctx.imageSmoothingEnabled=true;
      ctx.scale(shot.scale,shot.scale);
      ctx.translate(-pivotX,-(right?ry:ly));
      gear.draw(ctx,h.pose+'-'+h.side);
      ctx.restore();
    }
    ctx.resetTransform();
    if(!raw)retroRenderer.apply(canvas);
  }
  return {load,paint,source:id=>sources.get(id)};
}
