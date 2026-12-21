// Bare Idle already has its original painted keyline. For the other cels
// trace the inside of the cutout, including the gaps between fingers.
// Work once per painting, before reduction, finger motion and optional gear.
function shadowInk(ctx,pose) {
  const {width:w,height:h}=ctx.canvas;
  const source=ctx.getImageData(0,0,w,h);
  const rgba=source.data;
  const alpha=i=>rgba[i*4+3];
  const unit=registration[pose][0];
  const width=1.48/unit, feather=.65/unit;
  const radius=Math.ceil(width+feather);
  const mask=new Float32Array(w*h);

  // The colored light can be one pixel inside the antialiased boundary.
  // Read into the form so the line fades out as it meets that light.
  function pressure(i){
    const k=4*i, r=rgba[k],g=rgba[k+1],b=rgba[k+2];
    const luma=(r+2*g+b)*.25;
    const mint=smooth(1,17,g-r);
    const violet=Math.max(smooth(13,34,b-r),smooth(29,48,b-g)*smooth(55,100,luma));
    return (1-mint)*(1-violet)*(1-smooth(86,146,luma));
  }

  // Locate the half-coverage crossing on each grid edge. Varying the
  // width with local light gives broken tapered strokes without a halo.
  function mark(i,dx,dy){
    const j=i+dy*w+dx;
    if(alpha(j)>=128)return;
    const t=(alpha(i)-127.5)/(alpha(i)-alpha(j));
    const x=i%w,y=(i/w)|0;
    const step=dy*w+dx;
    let light=pressure(i);
    for(let n=1;n<=3;n++){
      if(x-dx*n<0 || x-dx*n>=w || y-dy*n<0 || y-dy*n>=h || alpha(i-step*n)<128)break;
      light=Math.min(light,pressure(i-step*n)+.09*(n-1));
    }
    if(light<.03)return;
    const size=width*(.58+.42*light);
    for(let v=Math.max(-radius,-y);v<=radius&&y+v<h;v++){
      for(let u=Math.max(-radius,-x);u<=radius&&x+u<w;u++){
        const n=i+v*w+u;
        if(alpha(n)<20)continue;
        const ex=u-dx*t,ey=v-dy*t;
        const d=Math.sqrt(ex*ex+ey*ey);
        const strength=light*(1-smooth(size-feather,size+feather,d));
        if(strength>mask[n])mask[n]=strength;
      }
    }
  }
  for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){
    const i=y*w+x;
    if(alpha(i)<128)continue;
    mark(i,1,0);mark(i,-1,0);mark(i,0,1);mark(i,0,-1);
  }

  // Preserve the paint on the lit side and avoid doubling existing ink.
  for(let i=0;i<mask.length;i++){
    if(!mask[i])continue;
    const k=4*i, r=rgba[k],g=rgba[k+1],b=rgba[k+2];
    const tone=(r+2*g+b)*.25;
    const fade=smooth(21,43,tone)*(.35+.37*smooth(28,85,tone));
    const amount=mask[i]*pressure(i)*fade;
    if(!amount)continue;
    rgba[k]+=(10-r)*amount;
    rgba[k+1]+=(6-g)*amount;
    rgba[k+2]+=(15-b)*amount;
  }
  ctx.putImageData(source,0,0);
}
