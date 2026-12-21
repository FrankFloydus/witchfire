// The review model never owns display preferences or filtered pixels.
const retroKey='the-hollow-choir/atelier-retro-v1';
function retroValues(values){
  const result={...retroConfig.defaults};
  for(const [key,[min,max,step]] of Object.entries(retroConfig.ranges)){
    const v=values?.[key];
    if(Number.isFinite(v)&&v>=min&&v<=max)result[key]=Number((Math.round(v/step)*step).toFixed(6));
  }
  return result;
}
async function reloadRetroGame(){
  // Offline builds carry only the three numeric settings from packaging.
  if(location.protocol==='http:'&&['127.0.0.1:8731','localhost:8731'].includes(location.host)){
    try {
      const options={cache:'no-store',signal:AbortSignal.timeout(1800)};
      const head=await fetch('/',{...options,method:'HEAD'});
      retroConfig.live=head.headers.has('X-Atelier-Retro');
      if(!retroConfig.live)return retroConfig.game=retroConfig.game?retroValues(retroConfig.game):null;
      const response=await fetch('/retro.json',options);
      if(response.ok){
        const values=await response.json();
        retroConfig.game=values&&Object.keys(retroConfig.ranges).some(key=>Number.isFinite(values[key]))?retroValues(values):null;
      }
      else throw Error('Game profile unavailable');
    }catch{retroConfig.live=false;flash('Game offline · Using the last available settings')}
  }
  if(!retroConfig.game)return null;
  return retroConfig.game=retroValues(retroConfig.game);
}
function makeRetroRenderer(){
  let context=null,failed=false,backdrop=null,shot=null;
  async function load(){
    if(!retroConfig.dungeon)return;
    const image=new Image();
    image.src=retroConfig.dungeon;
    await image.decode();
    backdrop=image;
  }
  // One reusable drawing buffer for all thumbnails, gear and animation.
  function setup(){
    const buffer=surface(1,1);
    const gl=buffer.getContext('webgl2',{alpha:false,antialias:false,depth:false,stencil:false});
    if(!gl)return null;
    function programFor(frag){
      const program=gl.createProgram();
      function attach(type,source){
        const shader=gl.createShader(type);
        gl.shaderSource(shader,source);
        gl.compileShader(shader);
        if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(shader));
        gl.attachShader(program,shader);
        gl.deleteShader(shader);
      }
      attach(gl.VERTEX_SHADER,`#version 300 es
        void main(){
          gl_Position=vec4(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.,0.,1.);
        }`);
      attach(gl.FRAGMENT_SHADER,frag);
      gl.linkProgram(program);
      if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program));
      return program;
    }
    // A Godot hint_screen_texture mip is softened before its next downsample.
    // Measured with a white step in Forward+ (18, 52, 100, 155, 203, 237).
    // Only the glare samples this pyramid. The hand stays at full resolution.
    const blur=programFor(`#version 300 es
      precision highp float;
      uniform highp sampler2D previous;
      uniform vec2 pitch;
      out vec4 result;
      const float weights[4]=float[4](.214607,.189879,.131514,.071303);
      void main(){
        vec3 sum=vec3(0.);
        for(int y=-3;y<=3;y++)for(int x=-3;x<=3;x++){
          vec2 uv=(gl_FragCoord.xy+vec2(x,y))*pitch;
          sum+=texture(previous,uv).rgb*weights[abs(x)]*weights[abs(y)];
        }
        result=vec4(sum,1.);
      }`);
    const pitch=gl.getUniformLocation(blur,'pitch');
    // The preview layer contains only hands. Light them before compositing
    // with the pre-post dungeon capture, then use the ordinary game shader.
    const compose=programFor(`#version 300 es
      precision highp float;
      uniform highp sampler2D skin, room;
      out vec4 result;
      ${retroConfig.lighting}
      void main(){
        vec2 uv=gl_FragCoord.xy/vec2(textureSize(skin,0));
        vec4 hand=illuminate(texture(skin,uv));
        result=vec4(mix(texture(room,uv).rgb,hand.rgb,hand.a),1.);
      }`);
    gl.useProgram(compose);
    gl.uniform1i(gl.getUniformLocation(compose,'room'),1);
    const classic=gl.getUniformLocation(compose,'classic');
    const program=programFor(retroConfig.source);
    gl.useProgram(program);
    gl.disable(gl.DITHER);
    const locations={};
    for(const name of ['pixels','levels','dither','retro'])locations[name]=gl.getUniformLocation(program,name);
    gl.uniform1i(gl.getUniformLocation(program,'blurred_scene'),1);
    const target=gl.TEXTURE_2D;
    const textures=Array.from({length:5},()=>{
      const tex=gl.createTexture();
      gl.bindTexture(target,tex);
      gl.texParameteri(target,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
      gl.texParameteri(target,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
      gl.texParameteri(target,gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE);
      gl.texParameteri(target,gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE);
      return tex;
    });
    const output=gl.createFramebuffer();
    gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL,gl.NONE);
    const limit=gl.getParameter(gl.MAX_TEXTURE_SIZE);
    if(backdrop){
      gl.bindTexture(target,textures[4]);
      gl.texImage2D(target,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,backdrop);
    }
    return (ctx,w,h,preview)=>{
      const settings=preview||retro;
      if(gl.isContextLost()||Math.max(w,h)>limit)return false;
      const resized=buffer.width!==w||buffer.height!==h||w===1;
      if(buffer.width!==w)buffer.width=w;
      if(buffer.height!==h)buffer.height=h;
      gl.activeTexture(gl.TEXTURE0);
      gl.bindTexture(target,textures[0]);
      gl.bindFramebuffer(gl.FRAMEBUFFER,output);
      if(preview){
        if(resized)gl.texImage2D(target,0,gl.RGBA,w,h,0,gl.RGBA,gl.UNSIGNED_BYTE,null);
        gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,target,textures[0],0);
        gl.bindTexture(target,textures[3]);
        gl.texImage2D(target,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,ctx.canvas);
        gl.activeTexture(gl.TEXTURE1);
        gl.bindTexture(target,textures[4]);
        gl.useProgram(compose);
        gl.uniform1i(classic,settings.enabled?1:0);
        gl.viewport(0,0,w,h);
        gl.drawArrays(gl.TRIANGLES,0,3);
        gl.activeTexture(gl.TEXTURE0);
      }else gl.texImage2D(target,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,ctx.canvas);
      gl.useProgram(blur);
      for(let i=1;i<=2;i++){
        const mw=Math.max(1,w>>i),mh=Math.max(1,h>>i);
        if(resized){
          gl.bindTexture(target,textures[i]);
          gl.texImage2D(target,0,gl.RGBA,mw,mh,0,gl.RGBA,gl.UNSIGNED_BYTE,null);
        }
        gl.bindTexture(target,textures[i-1]);
        gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,target,textures[i],0);
        gl.viewport(0,0,mw,mh);
        gl.uniform2f(pitch,1/mw,1/mh);
        gl.drawArrays(gl.TRIANGLES,0,3);
      }
      gl.bindFramebuffer(gl.FRAMEBUFFER,null);
      gl.useProgram(program);
      gl.viewport(0,0,w,h);
      gl.bindTexture(target,textures[0]);
      gl.activeTexture(gl.TEXTURE1);
      gl.bindTexture(target,textures[2]);
      gl.uniform1i(locations.retro,settings.enabled?1:0);
      for(const key of ['pixels','levels','dither'])gl.uniform1f(locations[key],settings[key]);
      gl.drawArrays(gl.TRIANGLES,0,3);
      if(gl.isContextLost())return false;
      ctx.drawImage(buffer,0,0);
      return true;
    };
  }
  function apply(canvas,gameView=false,preview=null){
    const {width:w,height:h}=canvas;
    if((!retro.enabled&&!gameView)||!w||!h)return;
    const ctx=canvas.getContext('2d');
    ctx.save();
    ctx.resetTransform();
    function underlay(){
      ctx.globalCompositeOperation='destination-over';
      if(gameView&&backdrop)ctx.drawImage(backdrop,0,0,w,h);
      else {ctx.fillStyle='#292630';ctx.fillRect(0,0,w,h)}
      ctx.globalCompositeOperation='source-over';
    }
    if(!preview)underlay();
    if(!failed&&!context){
      try{context=setup()}catch(error){console.warn('Atelier WebGL',error)}
      failed=!context;
    }
    if((preview&&!backdrop)||!context?.(ctx,w,h,preview)){
      if(preview){
        ctx.globalCompositeOperation='source-atop';
        ctx.fillStyle='rgba(0,10,40,.34)';
        ctx.fillRect(0,0,w,h);
        underlay();
      }
      softwareRetro(ctx,w,h,preview||retro);
    }
    ctx.restore();
  }
  // In 16:9 review, sample at the game resolution first. Panning and
  // magnification happen after post so the dither stays locked to the shot.
  function camera(canvas,clip,index,{zoom,dx,dy}){
    const w=retro.width,h=w*9/16;
    if(shot?.width!==w)shot=surface(w,h);
    art.paint(shot,clip,index,{pov:true,raw:true});
    apply(shot,true);
    const fit=Math.min(canvas.width/w,canvas.height/h),scale=fit*zoom;
    const ctx=canvas.getContext('2d');
    ctx.resetTransform();
    ctx.clearRect(0,0,canvas.width,canvas.height);
    ctx.save();
    ctx.imageSmoothingEnabled=!retro.enabled;
    ctx.drawImage(shot,(canvas.width-w*scale)/2+dx,canvas.height-h*scale+dy,w*scale,h*scale);
    ctx.restore();
  }
  return {apply,load,camera};
}

// Separable equivalent for browsers without WebGL2. The fallback uses
// box samples at the downsample boundaries and clamps odd image sizes.
function softwareMip(src,w,h,stride){
  const mw=Math.max(1,w>>1),mh=Math.max(1,h>>1);
  const a=new Float32Array(mw*mh*3),tmp=new Float32Array(a.length);
  for(let y=0;y<mh;y++)for(let x=0;x<mw;x++){
    const sx=Math.floor(x*w/mw),sy=Math.floor(y*h/mh);
    const i=(sy*w+sx)*stride,r=w>1?stride:0,d=h>1?w*stride:0;
    for(let k=0;k<3;k++)a[(y*mw+x)*3+k]=(src[i+k]+src[i+r+k]+src[i+d+k]+src[i+d+r+k])*.25;
  }
  function blur(from,to,step,count){
    for(let i=0;i<from.length;i++){
      const n=Math.floor(i/step)%count;
      const lo=i-n*step,hi=lo+(count-1)*step;
      to[i]=.214607*from[i]+.189879*(from[Math.max(lo,i-step)]+from[Math.min(hi,i+step)])+
        .131514*(from[Math.max(lo,i-2*step)]+from[Math.min(hi,i+2*step)])+
        .071303*(from[Math.max(lo,i-3*step)]+from[Math.min(hi,i+3*step)]);
    }
  }
  blur(a,tmp,3,mw);
  blur(tmp,a,3*mw,mh);
  return new Uint8ClampedArray(a);
}
function softwareRetro(ctx,w,h,settings=retro){
  const image=ctx.getImageData(0,0,w,h),src=image.data;
  const mw=Math.max(1,w>>2),mh=Math.max(1,h>>2);
  const mip=softwareMip(softwareMip(src,w,h,4),Math.max(1,w>>1),Math.max(1,h>>1),3);
  const taps=[[0,0,.20]];
  for(let i=0;i<8;i++){
    const c=Math.cos(i*.785398),s=Math.sin(i*.785398);
    taps.push([5*c,5*s,.058],[13*c,13*s,.039]);
  }
  const {enabled,pixels,levels,dither}=settings;
  const {bayer,bloom,vignette}=retroConfig,block=enabled?pixels:1;
  const colors=new Float64Array(3),tint=new Float64Array(3);
  for(let cy=0,base=0;base<h;cy++,base+=block){
    const y=h-1-Math.min(h-1,base+(block>>1)),v=(y+.5)/h;
    for(let cx=0,left=0;left<w;cx++,left+=block){
      const x=Math.min(w-1,left+(block>>1)),u=(x+.5)/w;
      const at=(y*w+x)*4;
      colors.fill(0);
      for(let j=0;j<taps.length;j++){
        const tap=taps[j];
        const a=clamp((u+tap[0]/w)*mw-.5,0,mw-1),b=clamp((v+tap[1]/h)*mh-.5,0,mh-1);
        const ax=a|0,by=b|0,fx=a-ax,fy=b-by;
        const p=3*(by*mw+ax),q=ax<mw-1?p+3:p,down=by<mh-1?3*mw:0;
        for(let k=0;k<3;k++){
          tint[k]=(mip[p+k]*(1-fx)+mip[q+k]*fx)*(1-fy)+(mip[p+k+down]*(1-fx)+mip[q+k+down]*fx)*fy;
        }
        const glare=smooth(.62,1,Math.max(tint[0],tint[1],tint[2])/255)*tap[2];
        for(let k=0;k<3;k++)colors[k]+=glare*tint[k];
      }
      const shade=1-vignette*smooth(.18,.78,Math.sqrt((u-.5)**2+(v-.5)**2));
      const bias=.5+dither*(bayer[(cx&3)+4*(cy&3)]-7.5)/16;
      for(let k=0;k<3;k++){
        const c=Math.min(255,(src[at+k]+colors[k]*bloom*(enabled ? .28 : .42))*shade);
        colors[k]=enabled?Math.floor(Math.round(c)*(levels-1)/255+bias)*255/(levels-1):c;
      }
      for(let row=h-1-base;row>=Math.max(0,h-base-block);row--){
        for(let p=4*(row*w+left),end=4*(row*w+Math.min(w,left+block));p<end;p+=4){
          src[p]=colors[0];src[p+1]=colors[1];src[p+2]=colors[2];
        }
      }
    }
  }
  ctx.putImageData(image,0,0);
}

const retro={enabled:false,width:1920,...retroConfig.defaults};
const retroRenderer=makeRetroRenderer();
let retroPanel,retroRefresh=0;
async function initRetro(){
  let saved=null;
  try{saved=JSON.parse(localStorage.getItem(retroKey))}catch{}
  const profile=await reloadRetroGame();
  const url=new URL(location.href);
  const gameLink=url.searchParams.get('preview')==='game';
  if(gameLink){
    // One-shot comparison links do not overwrite the user's own tuning.
    url.searchParams.delete('preview');
    history.replaceState(null,'',url);
    pov=true;
    $('framing').value='pov';
  }
  Object.assign(retro,retroValues(gameLink?profile:saved??profile),{
    enabled:gameLink||saved?.enabled===true,width:saved?.width===1280?1280:1920
  });
  await retroRenderer.load();
  document.body.classList.toggle('retroOn',retro.enabled);
  retroPanel=setupRetroPanel(retro,refreshRetro);
}
function refreshRetro(){
  document.body.classList.toggle('retroOn',retro.enabled);
  try{localStorage.setItem(retroKey,JSON.stringify(retro))}catch{flash('Retro settings are temporary')}
  retroPanel?.sync();
  // Coalesce slider movement. Preserve the clock, zoom, selected frame and votes.
  cancelAnimationFrame(retroRefresh);
  retroRefresh=requestAnimationFrame(()=>{
    if(!ready)return;
    for(const card of cards)card.last=-1;
    for(const cell of film.children)delete cell.dataset.loaded;
    if(view==='drawings'){refreshPosters();tracing.redraw()}
    else if(view==='grid')gridTick();
    else {redraw();thumbWindow()}
  });
}
function refreshPosters(){
  for(const [id,pic] of pictures)drawThumbnail(id,pic.poster);
}
