// The sprites show only the near surface. Project the painted folds on a
// tapered wrist, keeping the attachment, silhouette and holes at the seam.
// The two older designs were painted diagonally. Their cross-sections follow
// the same 0.56 radian angle used by the registration in sleeves.js.
function sleeveProfile({width:w,height:h,data:src},diagonal){
  const a=diagonal?.56:0,dx=Math.cos(a),dy=Math.sin(a);
  const length=Math.ceil(w*dy+h*dx)+2;
  const lo=new Float32Array(length).fill(w+h),hi=new Float32Array(length).fill(-1);
  // u runs around the arm, t runs from wrist to elbow. Positive roll moves
  // detail towards the thumb before the right-hand reflection is applied.
  for(let y=0;y<h;y++)for(let x=0,i=y*w*4;x<w;x++,i+=4){
    if(src[i+3]<150)continue;
    const t=Math.round((w-x)*dy+y*dx),u=x*dx+y*dy;
    lo[t]=Math.min(lo[t],u);
    hi[t]=Math.max(hi[t],u);
  }
  // Soften the projected width near tassels and stepped ornament edges.
  const mid=new Float32Array(length),radius=new Float32Array(length);
  const windowSize=Math.ceil(w*.07);
  for(let t=0;t<length;t++){
    let left=0,right=0,n=0;
    for(let k=Math.max(0,t-windowSize);k<=Math.min(length-1,t+windowSize);k++){
      if(hi[k]<=lo[k])continue;
      const weight=windowSize+1-Math.abs(t-k);
      left+=weight*lo[k];right+=weight*hi[k];n+=weight;
    }
    if(!n)continue;
    mid[t]=(left+right)/(2*n);radius[t]=(right-left)/(2*n);
  }
  return {mid,radius,dx,dy};
}

// Move a carved centre panel as one piece. The folds on its two sides
// absorb the extra travel gradually. The old wrap stretched the far side
// over fivefold and halved the width between the eyes at 60 degrees.
function sleeveTurn(degrees){
  const sine=Math.sin(degrees*deg);
  const shift=.81*sine/Math.sqrt(1+1.65*sine*sine);
  const span=1-.24*sine*sine;
  function project(u){
    const a=Math.abs(u);
    if(a>=1||!degrees)return u;
    // Integrated trapezoid. Linear through the centre, then ease into
    // the side folds and settle back on the original silhouette.
    const fold=a<.20?0:a<.50?(a-.2)**2/.6:a<.90?a-.35:.60-5*(1-a)**2;
    return shift+u*span+(Math.sign(u)*(1-span)-shift)*fold/.60;
  }
  return {shift,project};
}

// A monotone inverse lookup is shared by all cross-sections of a painting.
// Solve it once instead of searching separately at every cloth pixel.
function sleeveInverse(project){
  const n=2048,table=new Float32Array(2*n+1);
  let j=0;
  for(let i=-n,lo=-n;i<n;i++){
    const hi=project((i+1)/n)*n;
    for(;j-n<=hi;j++)table[j]=(i+(j-n-lo)/(hi-lo))/n;
    lo=hi;
  }
  return u=>{
    const x=(u+1)*n,i=Math.floor(x);
    return table[i]+(table[i+1]-table[i])*(x-i);
  };
}

function rollSleeve(frame,degrees,diagonal){
  if(!degrees)return;
  const {width:w,height:h,data:out}=frame;
  const {mid,radius,dx,dy}=sleeveProfile(frame,diagonal);
  const src=out.slice(),inverse=sleeveInverse(sleeveTurn(degrees).project);
  // Inverse projection. Keep both end points fixed as the front turns.
  for(let y=0;y<h;y++)for(let x=0,i=y*w*4;x<w;x++,i+=4){
    if(!src[i+3])continue;
    const t=Math.round((w-x)*dy+y*dx),r=radius[t];
    if(r<4)continue;
    const u=(x*dx+y*dy-mid[t])/r;
    if(Math.abs(u)>=1)continue;
    const offset=r*(inverse(u)-u);
    const sx=x+offset*dx,sy=y+offset*dy;
    if(sx<0||sx>=w-1||sy<0||sy>=h-1)continue;
    const x0=Math.floor(sx),y0=Math.floor(sy),fx=sx-x0,fy=sy-y0;
    const j=4*(y0*w+x0),k=j+4*w;
    const w0=(1-fx)*(1-fy)*src[j+3],w1=fx*(1-fy)*src[j+7];
    const w2=(1-fx)*fy*src[k+3],w3=fx*fy*src[k+7];
    const total=w0+w1+w2+w3;
    if(total<64)continue;
    const blend=smooth(64,242,total)*smooth(0,.05,1-Math.abs(u));
    for(let c=0;c<3;c++){
      const channel=(w0*src[j+c]+w1*src[j+4+c]+w2*src[k+c]+w3*src[k+4+c])/total;
      out[i+c]+=blend*(channel-src[i+c]);
    }
  }
}
