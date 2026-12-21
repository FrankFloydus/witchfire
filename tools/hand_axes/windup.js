// Runs in Originals' private scope. These are frozen Godot frames, with
// identical scenery shared across samples. No fitting or review state here.
function wireWindup(){
  const raw=document.getElementById('wFrames'), button=el('oMotion'), strip=el('wStrip');
  if(!raw?.textContent)return {active:false,close(){},open(){}};
  const mark=el('wMark'), play=el('wPlay'), rate=el('wRate');
  const pressed=(control,value)=>control.setAttribute('aria-pressed',String(value));
  let data, ready, side='left', gear=false, retro=false, zoom=false, comparing=false;
  let index=0, cycle=0, raf=0, active=false, playing=false;
  const reduced=matchMedia('(prefers-reduced-motion: reduce)').matches;
  const label=i=>data.times[i]<15?'Idle':'Clasp';
  const previews=[];
  const surface=document.createElement('canvas');
  surface.width=1280;surface.height=720;
  const paint=surface.getContext('2d',{alpha:false});
  async function load(){
    data=JSON.parse(raw.textContent);
    const tasks=[];
    for(const clip of Object.values(data.clips))for(const frame of clip){
      if(!frame)continue;
      const image=new Image();
      image.src='data:image/webp;base64,'+frame[2];
      frame[2]=image;
      tasks.push(image.decode());
    }
    await Promise.all(tasks);
    for(const [i,t] of data.times.entries()){
      const btn=document.createElement('button'), thumb=document.createElement('canvas');
      thumb.width=256;thumb.height=160;
      btn.title=label(i)+' · '+t+' ms';
      btn.setAttribute('aria-label',btn.title);
      btn.innerHTML='<div><span>'+label(i)+' · </span>'+t+' ms</div>';
      btn.prepend(thumb);
      btn.onclick=()=>seek(i);
      strip.append(btn);
      previews.push(thumb.getContext('2d'));
    }
    panel.dataset.windup='ready';
  }
  function frameAt(i,hand=side){
    const variant=(retro?'retro':'native')+'-'+(gear?'gear':'clean');
    const base=data.clips['left-'+variant][0];
    const frame=data.clips[hand+'-'+variant][i];
    paint.drawImage(base[2],0,0);
    if(frame&&frame!==base)paint.drawImage(frame[2],frame[0],frame[1]);
  }
  function drawPair(){
    // At 14 and 15 ms both wrists are within one pixel of their previous
    // position. Compare identically framed crops without realigning either.
    canvas.width=1152;canvas.height=648;
    for(let row=0; row<2; row++)for(let col=0; col<2; col++){
      frameAt(col+1,row?'right':'left');
      ctx.drawImage(surface,row?704:0,396,576,324,col*576,row*324,576,324);
    }
    canvas.setAttribute('aria-label','Idle at 14 ms and Clasp at 15 ms. Left hand above, right hand below.');
  }
  function compare(value){
    // The focused thumbnail or hand control disappears in comparison.
    // Keep shortcuts inside the modal when that happens.
    if(value)el('wCompare').focus({preventScroll:true});
    comparing=value;
    panel.classList.toggle('compare',value);
    el('wPair').hidden=!value;
    pressed(el('wCompare'),value);
    el('wCompare').textContent=value?'Back to motion':'Compare';
    if(value)run(false);
    if(active)refresh();
  }
  function showFrame(i){
    index=i;
    if(!active||!previews.length)return;
    frameAt(i);
    const x=side==='left'?0:640;
    if(zoom)ctx.drawImage(surface,x,360,640,360,0,0,canvas.width,canvas.height);
    else ctx.drawImage(surface,0,0);
    const text=label(i)+' · '+data.times[i]+' ms';
    mark.textContent=text;
    canvas.setAttribute('aria-label',side+' cast · '+text+(gear?' · trial gear':' · no gear')+(retro?' · Retro':' · Native'));
    previews.forEach((v,n)=>pressed(v.canvas.parentElement,n===i));
  }
  function refresh(){
    pressed(el('wL'),side==='left');pressed(el('wR'),side==='right');
    pressed(el('wGear'),gear);pressed(el('wRetro'),retro);pressed(el('wZoom'),zoom);
    canvas.classList.toggle('retro',retro);
    if(!previews.length)return;
    if(comparing)return drawPair();
    for(const [i,p] of previews.entries()){
      frameAt(i);
      p.drawImage(surface,side==='left'?0:768,400,512,320,0,0,p.canvas.width,p.canvas.height);
    }
    canvas.width=zoom?640:1280;
    canvas.height=zoom?360:720;
    showFrame(index);
  }
  // Hold the beginning and end for inspection. Within the gesture the
  // timestamps come directly from the cast keys, including the 1 ms cut.
  function tick(now){
    if(!active||!playing)return;
    if(!cycle)cycle=now;
    const slow=Number(rate.value), last=data.times.at(-1);
    const t=((now-cycle)%(450+last*slow+650)-450)/slow;
    const next=Math.max(0,data.times.findLastIndex(ms=>ms<=t));
    if(index!==next)showFrame(next);
    raf=requestAnimationFrame(tick);
  }
  function run(yes){
    cancelAnimationFrame(raf);
    playing=yes&&!!previews.length&&active;
    play.textContent=playing?'Pause':'Play';
    if(playing){
      cycle=0;
      raf=requestAnimationFrame(tick);
    }
  }
  function seek(i){
    if(comparing)compare(false);
    run(false);
    showFrame((i+previews.length)%previews.length);
  }
  function toggle(){
    if(comparing)compare(false);
    if(playing)run(false);
    else if(previews.length){run(true);if(index!==data.times.length-1)cycle=performance.now()-450-data.times[index]*Number(rate.value)}
  }
  function key(e){
    if(e.altKey||e.ctrlKey||e.metaKey||!previews.length||e.target===rate)return;
    const k=e.key.toLowerCase();
    if(k==='arrowleft'||k==='arrowright')seek(index+(k==='arrowleft'?-1:1));
    else if(k==='home')seek(0);
    else if(k==='end')seek(previews.length-1);
    else if(k===' '){if(!e.repeat)toggle()}
    else if(!e.repeat&&['l','r','g','v','z','c'].includes(k)){
      if(comparing&&['l','r','z'].includes(k))compare(false);
      el({l:'wL',r:'wR',g:'wGear',v:'wRetro',z:'wZoom',c:'wCompare'}[k]).click();
    }
    else return;
    e.preventDefault();
  }
  function setMode(value){
    active=value;
    pressed(button,value);
    el('wTools').hidden=!value;
    panel.classList.toggle('motion',value);
  }
  async function open(){
    if(comparing)compare(false);
    setMode(true);render();
    canvas.width=1280;canvas.height=720;
    mark.textContent='Loading…';
    play.disabled=true;
    button.focus({preventScroll:true});
    try{
      await (ready??=load());
      if(!active||!panel.open)return;
      play.disabled=false;
      index=0;refresh();run(!reduced);
    }catch(error){
      mark.textContent='Capture unavailable';
      console.error(error);
    }
  }
  function close(){
    if(!active)return;
    run(false);setMode(false);compare(false);
    canvas.classList.remove('retro');
  }
  button.hidden=false;
  button.onclick=open;
  el('wL').onclick=()=>{side='left';refresh()};
  el('wR').onclick=()=>{side='right';refresh()};
  el('wGear').onclick=()=>{gear=!gear;refresh()};
  el('wRetro').onclick=()=>{retro=!retro;refresh()};
  el('wZoom').onclick=()=>{zoom=!zoom;refresh()};
  el('wCompare').onclick=()=>{if(previews.length)compare(!comparing)};
  play.onclick=toggle;
  rate.onchange=()=>{if(playing)run(true);play.focus()};
  return {get active(){return active},open,close,key};
}
