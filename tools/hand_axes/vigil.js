// The Adder's Vigil. Register one small painted socket on each bend of the
// coil. The same compact bank of eye cels drives the browser and the game.
const vigil=(()=>{
  const robe='vest119',fps=24,period=24*fps,rightOffset=137;
  // Centres, spans and angles in the padded 707 x 927 sleeve. The first
  // socket covers the original iris on the snake's head, even when shut.
  const sockets=[
    [367,63,126,67,-12,15],
    [319,238,110,56,-16,10,7],[239,280,74,38,-40,0,9],[391,226,60,32,1,16],
    [323,375,137,72,-8,14],[418,375,79,41,12,17],
    [354,541,174,88,-16],[248,599,85,54,-38],[479,539,92,55,26,10]
  ];
  const frames=[],unlit=[],tracks=[];
  let profile,tick=0,seconds=0,running=!matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Paint inside the aperture only. The scales above and below fold over
  // the iris, with the upper eyelid travelling farther. Never squash the eye.
  function paint(source,gaze,blink,glow=true){
    const tile=surface(168,80),c=tile.getContext('2d');
    c.scale(tile.width/700,tile.height/310);
    c.imageSmoothingQuality='high';
    c.drawImage(source,0,0,700,310);
    const aperture=new Path2D('M123 174 C207 148 228 80 350 80 C465 80 506 145 578 172 C504 202 459 262 350 262 C238 262 202 204 123 174Z');
    c.save();
    c.clip(aperture);
    // Translate iris texture and slit together. A shadow at the canthi
    // conceals the far edge as the eye looks away.
    c.drawImage(source,-127+gaze*30,-25,954,360);
    const shade=c.createLinearGradient(128,0,572,0);
    for(const [t,col] of [[0,'#090508'],[.21,'#10050848'],[.5,'#16060900'],[.79,'#10050848'],[1,'#090508']])
      shade.addColorStop(t,col);
    c.fillStyle=shade;c.fillRect(0,0,700,310);
    // Catchlight travels with the pupil, behind both lids.
    const center=350+gaze*30;
    const aura=c.createRadialGradient(center,167,4,center,167,175);
    aura.addColorStop(0,'#ffd35300');aura.addColorStop(.5,'#ffb21694');aura.addColorStop(1,'#ff870000');
    if(glow){c.fillStyle=aura;c.fillRect(100,65,500,210)}
    c.fillStyle='#fffdcd';c.beginPath();c.arc(center-37,125,16,0,Math.PI*2);c.fill();
    if(blink){
      const f=blink/4;
      for(const upper of [true,false]){
        const curve=upper?-132+159*f:125-98*f;
        const path=new Path2D();
        path.moveTo(115,173);
        path.bezierCurveTo(270,173+curve,424,173+curve,585,173);
        path.lineTo(585,upper?0:310);path.lineTo(115,upper?0:310);path.closePath();
        c.save();c.clip(path);
        c.fillStyle='#19251a';c.fillRect(0,0,700,310);
        // Texture the moving lids with the scales from the painted rim.
        const s=source.width/700,sy=source.height/310;
        c.drawImage(source,220*s,(upper?43:267)*sy,220*s,25*sy,109,upper?73:175,485,upper?124:91);
        c.fillStyle=upper?'#0c160c33':'#08060f7a';c.fillRect(0,0,700,310);
        c.restore();
        c.lineWidth=15;c.strokeStyle='#120b0c';c.stroke(path);
        c.translate(0,-8);c.lineWidth=4;c.strokeStyle='#b19051';c.stroke(path);c.translate(0,8);
      }
    }
    c.restore();
    return tile;
  }

  async function load(image){
    const source=new Image();
    source.src=vigilSource;
    await source.decode();
    profile=sleeveProfile(image.getContext('2d').getImageData(0,0,image.width,image.height),false);
    // Hold each focus, dart over 3-5 ticks, occasionally glance back. No
    // restart on a hand pose change. Offset each eye on the same long loop.
    const looks=[[0,0],[22,-3],[50,3],[94,1],[144,-4],[203,0],[233,4],
      [245,2],[281,-2],[323,0],[384,4],[430,-3],[487,2],[534,0]];
    const blink=[1,3,4,4,3,2,1],blinks=[62,186,273,405,416,552];
    const offsets=[0,147,362,59,296,465,202,509,109];
    function frame(gaze,lid){
      unlit.push(paint(source,gaze,lid,false));
      frames.push(paint(source,gaze,lid));
    }
    for(let gaze=-4;gaze<=4;gaze++)frame(gaze,0);
    // Keep the current pupil position during partial closure.
    for(let lid=1;lid<=3;lid++)for(const g of [-3,0,3])frame(g,lid);
    frame(0,4);
    for(const [i,phase] of offsets.entries()){
      tracks.push(Array.from({length:period},(_,t)=>{
        const local=(t+phase)%period;
        const k=looks.findLastIndex(([at])=>at<=local),[at,to]=looks[k];
        const from=k?looks[k-1][1]:0;
        const gaze=Math.round(from+(to-from)*smooth(0,3+i%3,local-at))*(i%2?-1:1);
        const age=(t+phase*3)%period;
        const close=blinks.find(b=>age>=b&&age<b+blink.length);
        if(close===undefined)return gaze+4;
        const lid=blink[age-close];
        return lid===4?18:9+(lid-1)*3+Math.round(gaze/3)+1;
      }));
    }
  }

  function transforms(matrix,roll){
    const turn=sleeveTurn(roll),shift=turn.shift;
    return sockets.map(([x,y,w,h,angle,inset=0,outer=0],index)=>{
      // Use the forward projection of the same rolled cross-section as
      // the cloth. Its local slope foreshortens the socket at the flanks.
      const m=profile.mid[y],r=profile.radius[y],u=(x-m)/r;
      const stretch=(turn.project(u+.005)-turn.project(u-.005))/.01;
      // Pull the eyelid tips in at the edges of the coil. Gold spines and
      // negative space between them are part of the silhouette, not the skin.
      const far=Math.max(0,shift)/.702,near=Math.max(0,-shift)/.702;
      const cx=m+r*turn.project(u)-far*inset+near*outer;
      const head=index===0;
      const t=new DOMMatrix(matrix).translateSelf(cx,y+(head?4*far:0))
        .scaleSelf(Math.min(stretch,1.35)*(1-(head?.29:.18)*far),1-(head?.43:.27)*far).rotateSelf(head?angle*(1-far):angle)
        .scaleSelf(w,h).translateSelf(-.5,-.5);
      return [t.a,t.b,t.c,t.d,t.e,t.f];
    });
  }
  function render(c,placements,time){
    for(let i=0;i<placements.length;i++){
      c.save();
      c.transform(...placements[i]);
      const index=tracks[i][time%period];
      c.drawImage(relics.blend(robe,unlit[index],frames[index]),0,0,1,1);
      c.restore();
    }
  }
  function draw(c,id,matrix,roll){
    render(c,transforms(matrix,roll),tick+(id.endsWith('-right')?rightOffset:0));
  }
  function preview(tile){
    const k=tile.width/627;
    render(tile.getContext('2d'),transforms([k,0,0,k,-40*k,0],0),0);
  }
  function advance(dt){
    if(!running)return false;
    seconds=(seconds+dt)%(period/fps);
    const prev=tick;
    tick=Math.floor(seconds*fps);
    return prev!==tick&&tracks.some(t=>t[prev]!==t[tick]||
      t[(prev+rightOffset)%period]!==t[(tick+rightOffset)%period]);
  }
  return {robe,fps,frames,unlit,tracks,load,draw,preview,advance,transforms,
    running:()=>running,toggle(){running=!running}};
})();
