// The Blender-guided library has one painted left hand for each pose.
// Reflect the drawing once, before ink, motion and independently fitted gear.
function orientPose(image,id) {
  if(id.endsWith('-left')) return image;
  const {width:w,height:h}=image;
  const right=surface(w,h), ctx=right.getContext('2d',{willReadFrequently:true});
  ctx.setTransform(-1,0,0,1,w,0);
  ctx.drawImage(image,0,0);
  ctx.resetTransform();
  const pixels=ctx.getImageData(0,0,w,h), rgba=pixels.data;
  for(let i=0;i<rgba.length;i+=4){
    const r=rgba[i], g=rgba[i+1], b=rgba[i+2];
    // Isolate the celadon contribution, leaving skin, nails and alpha alone.
    if(g<=r || b<=r || !rgba[i+3])continue;
    const edge=g-r;
    rgba[i]=r+.72*edge;
    rgba[i+1]=r;
    rgba[i+2]=Math.max(b,r+1.16*edge);
  }
  ctx.putImageData(pixels,0,0);
  return right;
}

// Prior annotations are in the old PNG coordinates. Carry each endpoint
// through the finger's local longitudinal and transverse axes. This keeps
// a user's off-axis correction separate from the drawing's new rotation.
function reprojectAxes(id,axes) {
  return Object.fromEntries(Object.entries(axes).map(([finger,line])=>{
    if(!line || line==='occluded')return [finger,line];
    const a=priorFits[id][finger], b=fittings[id][finger];
    const dx=a.to[0]-a.from[0], dy=a.to[1]-a.from[1], length2=dx*dx+dy*dy;
    const ux=b.to[0]-b.from[0], uy=b.to[1]-b.from[1];
    function map([x,y]) {
      x-=a.from[0]; y-=a.from[1];
      const u=(dx*x+dy*y)/length2, v=(dx*y-dy*x)/length2;
      return [b.from[0]+u*ux-v*uy,b.from[1]+u*uy+v*ux]
        .map((n,i)=>Math.max(0,Math.min(n,drawingSizes[id][i])));
    }
    const from=map(line.from), to=map(line.to);
    return [finger,String(from)===String(to)?null:{from,to}];
  }));
}
