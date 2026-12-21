// The volume is independent of the highlights baked into the 24 cloth cels.
// Project the glass coordinates once per roll, then let gravity follow the screen.
const flask=(()=>{
  const maps=new Map();
  function mask(roll=0){
    if(maps.has(roll))return maps.get(roll);
    const [x,y,w,h]=clothMotion('vest144').rect;
    const image=surface(w,h),c=image.getContext('2d');
    c.translate(-x,-y);
    const glass=new Path2D('M251 216 Q260 171 323 157 Q348 172 359 243 Q368 163 393 157 Q452 168 466 255 Q430 276 422 296 L414 276 Q415 315 383 325 L383 314 Q378 336 337 344 Q316 333 304 280 Q295 300 263 277 Q248 246 251 216Z');
    const u=c.createLinearGradient(230,0,486,0),v=c.createLinearGradient(0,120,0,376);
    u.addColorStop(0,'black');u.addColorStop(1,'red');
    v.addColorStop(0,'black');v.addColorStop(1,'lime');
    c.fillStyle=u;c.fillRect(x,y,w,h);
    c.globalCompositeOperation='lighter';c.fillStyle=v;c.fillRect(x,y,w,h);
    c.fillStyle='#0000ff99';
    c.fill(new Path2D('M278 233 Q277 193 316 174 L301 197Z M292 221 L311 186 L304 210Z M411 167 Q460 198 435 243 Q442 196 411 167Z'));
    // Apply coverage once. Adding antialiased passes inside a clip would
    // corrupt RG coordinates at the rim, pulling the surface out of place.
    c.globalCompositeOperation='destination-in';c.fillStyle='white';c.fill(glass);
    const tile=roll?rolledOrnament('vest144',roll).project(image):image;
    if(maps.size>=6)maps.delete(maps.keys().next().value);
    maps.set(roll,tile);
    return tile;
  }

  function renderer(){
    const out=surface(1,1);
    const gl=out.getContext('webgl2',{alpha:true,premultipliedAlpha:false,preserveDrawingBuffer:true});
    if(!gl)return null;
    const program=gl.createProgram();
    function attach(type,code){
      const shader=gl.createShader(type);
      gl.shaderSource(shader,code);
      gl.compileShader(shader);
      if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(shader));
      gl.attachShader(program,shader);
    }
    attach(gl.VERTEX_SHADER,`#version 300 es
    out vec2 uv;
    void main(){
      vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);
      uv=vec2(p.x,1.-p.y);
      gl_Position=vec4(p*2.-1.,0.,1.);
    }`);
    attach(gl.FRAGMENT_SHADER,`#version 300 es
    precision highp float;
    uniform sampler2D vessel;
    uniform vec2 down;
    uniform float t, level;
    in vec2 uv;
    out vec4 result;
    ${bloodShader}
    void main(){result=blood_surface(texture(vessel,uv),down,t,0.,level);}`);
    gl.linkProgram(program);
    if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program));
    gl.useProgram(program);
    gl.bindTexture(gl.TEXTURE_2D,gl.createTexture());
    gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);
    const loc=name=>gl.getUniformLocation(program,name);
    const gravity=loc('down'),time=loc('t'),gain=loc('level');
    let active;
    return (map,m,phase,level)=>{
      if(active!==map){
        out.width=map.width;out.height=map.height;
        gl.viewport(0,0,out.width,out.height);
        gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,map);
        active=map;
      }
      const s=Math.hypot(m.b/map.width,m.d/map.height)||1;
      gl.uniform2f(gravity,m.b/map.width/s,m.d/map.height/s);
      gl.uniform1f(time,phase);gl.uniform1f(gain,level);
      gl.drawArrays(gl.TRIANGLES,0,3);
      return out;
    };
  }
  let render;
  function draw(ctx,roll,seconds,right){
    if(render===undefined)render=renderer();
    if(!render)return; // Retain the painted flask and animated drops without WebGL2.
    const level=relics.mode('vest144')==='glow'?relics.level('vest144'):0;
    ctx.drawImage(render(mask(roll),ctx.getTransform(),seconds*1.9+(right?2.36:0),level),0,0,1,1);
  }
  return {draw,mask};
})();
