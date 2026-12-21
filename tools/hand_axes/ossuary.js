// The Ossuary reliquary. Socket centres in the finished, unrolled 707 x 927
// painting, measured separately on each rib. Only the large skull has teeth.
const ossuary=(()=>{
  const robe='ossuary',fps=24,period=22*fps,rightOffset=173;
  // Left orbit, right orbit, common height.
  const sockets=[
    [344.1,364.0,45.4], [349.7,359.9,141.2], [349.8,361.0,207.5],
    [352.2,362.9,288.2], [354.5,367.0,374.4], [357.5,371.4,466.1]
  ];
  const width=126,height=120,eyeY=52;
  const frames=[],unlit=[],tracks=[];
  let profile,seconds=0,tick=0,running=!matchMedia('(prefers-reduced-motion: reduce)').matches;

  function light(c,x,y,r,stops){
    const g=c.createRadialGradient(x,y,0,x,y,r);
    for(const [t,col] of stops)g.addColorStop(t,col);
    c.fillStyle=g;c.fillRect(x-r,y-r,2*r,2*r);
  }

  // A joint under each cheek, a recessed throat and a rigid row of teeth.
  // Lift the actual lower incisors from the robe at runtime so the enamel
  // and shadow match the fixed upper jaw at the end of the movement.
  function jaw(c,image,amount,fire){
    const drop=9*amount;
    c.save();
    c.translate(0,23);
    const bone=(path,color)=>{
      c.fillStyle=color;
      c.fill(new Path2D(path));
    };
    bone(`M-11 -10 Q-10 -3 -7 -2 L-5 0 L-3 -.5 L-2 .4 L.3 -.3 L2 .5 L5 0 L7 -2 L11 -9
      Q12 ${drop+7} .5 ${drop+5} Q-12 ${drop+7} -11 -10Z`,'#0e080e');
    c.save();
    c.scale(1,amount*.68);
    c.globalAlpha=fire*.72;
    light(c,-1,12,10,[[0,'#a0fdf7'],[.28,'#49c5ca'],[.63,'#237595aa'],[1,'#0e384a00']]);
    c.restore();
    for(const side of [-1,1]){
      c.save();
      c.scale(side,1);
      const ramus=new Path2D(`M9 -8 Q11 -7 12 -10 L11 0 Q11 ${drop+4} 5 ${drop+4}
        L6 ${drop-1} L8 ${drop-3} Q10 -4 9 -8Z`);
      c.clip(ramus);
      c.drawImage(image,339,54,10,16,3,-10,11,drop+16);
      bone(`M9 -6 L10 -3 L9 ${drop-1} L6 ${drop+1}Z`,'#130e1780');
      c.restore();
    }
    c.translate(0,drop);
    bone('M-10 -1 Q0 1 10 -1 L8 5 L4 6 L-5 6 L-9 4Z','#392625');
    bone('M-8 0 L8 0 L6 4 L1 5 L-5 4Z','#a07d5a');
    c.clip(new Path2D('M-9 -1 Q0 0 9 -1 Q10 6 0 6 Q-9 6 -9 -1Z'));
    c.drawImage(image,345,68.4,18,6,-9,-.6,18,6.5);
    c.globalAlpha=fire*.62;
    bone('M-7 0 L-4 -.6 L0 -.3 L2 0 L7 -.9 L5 .5 L-4 1Z','#b7f4ed');
    c.restore();
  }

  function paint(image,lead,intensity,opening,glow=true){
    const tile=surface(width*2,height*2),c=tile.getContext('2d');
    c.scale(2,2);
    c.translate(width/2,eyeY);
    const fire=intensity/12;
    if(opening)jaw(c,image,opening/8,fire);
    // Cold light inside the apertures, reflected on the brow and cheekbones.
    // The amber bone between them and the nasal cavity remain readable.
    for(const side of [-1,1]){
      c.save();
      c.scale(side,1);
      c.translate(10,0);
      c.globalAlpha=glow?fire*.98:0;
      light(c,0,1,lead?38:48,[[0,'#b9ffff'],[.38,'#31dcfff0'],[.69,'#148fff70'],[1,'#27619100']]);
      c.globalAlpha=fire;
      if(lead)c.scale(1.07,1.07);
      else c.scale(1.17,1.20);
      const aperture=new Path2D('M-6 1 Q-4 -3 1 -3 L5 -4 Q8 1 4 4 L1 5 Q-4 6 -6 1Z');
      c.clip(aperture);
      light(c,-.7,1,6.6,[[0,'#f4fffe'],[.24,'#cfffff'],[.49,'#5ce9ec'],[.72,'#157c9ed0'],[1,'#12354900']]);
      c.restore();
    }
    return tile;
  }

  function load(image){
    profile=sleeveProfile(image.getContext('2d').getImageData(0,0,image.width,image.height),false);
    // A clear first cel leaves the original painting untouched between calls.
    frames.length=unlit.length=tracks.length=0;
    frames.push(surface(2,2));
    unlit.push(frames[0]);
    const bank=new Map();
    // Four different calls, with a shorter echo on the second. The order
    // reverses on the third, starting from the lowest rib.
    const calls=[[6,18,26,4],[119,12,17,3],[163,8,14,2],[264,16,31,-4],[407,21,24,5]];
    for(let i=0;i<sockets.length;i++){
      const track=Array.from({length:period},(_,t)=>{
        for(const [start,rise,fall,delay] of calls){
          const age=t-start-(delay<0?5-i:i)*Math.abs(delay);
          if(age<=0||age>=rise+fall)continue;
          const glow=smooth(0,rise,age)*(1-smooth(rise,rise+fall,age));
          const open=i?0:smooth(rise*.36,rise,age)*(1-smooth(rise+fall*.18,rise+fall*.72,age));
          const level=Math.round(12*glow),gap=Math.round(8*open);
          if(!level&&!gap)continue;
          const key=[i===0,level,gap].join(':');
          if(!bank.has(key)){
            unlit.push(paint(image,i===0,level,gap,false));
            bank.set(key,frames.push(paint(image,i===0,level,gap))-1);
          }
          return bank.get(key);
        }
        return 0;
      });
      tracks.push(track);
    }
  }

  function transforms(matrix,roll){
    const turn=sleeveTurn(roll);
    // Use the forward projection of rollSleeve on both orbits and a third
    // point below the nose. Each rib has a different slope on the sleeve.
    function project(x,height){
      const y=Math.round(height),r=profile.radius[y],m=profile.mid[y],u=(x-m)/r;
      return m+r*turn.project(u);
    }
    return sockets.map(([l,r,y],i)=>{
      const left=project(l,y),right=project(r,y),mid=(left+right)*.5;
      const sx=(right-left)/20,sy=(r-l)/20;
      const dy=i?6:25;
      const slope=(project((l+r)*.5,y+dy)-project((l+r)*.5,y-dy*.2))/(1.2*dy);
      const m=new DOMMatrix(matrix).multiplySelf(new DOMMatrix([sx,0,slope*sy,sy,mid,y]))
        .translateSelf(-width/2,-eyeY).scaleSelf(width,height);
      return [m.a,m.b,m.c,m.d,m.e,m.f];
    });
  }

  function draw(c,id,matrix,roll){
    const t=(tick+(id.endsWith('-right')?rightOffset:0))%period;
    if(!tracks.some(track=>track[t]))return;
    const placements=transforms(matrix,roll);
    for(let i=0;i<tracks.length;i++){
      const index=tracks[i][t];
      if(!index)continue;
      c.save();
      c.transform(...placements[i]);
      c.drawImage(relics.blend(robe,unlit[index],frames[index]),0,0,1,1);
      c.restore();
    }
  }
  function advance(dt){
    if(!running)return false;
    const prev=tick;
    seconds=(seconds+dt)%(period/fps);
    tick=Math.floor(seconds*fps);
    return tick!==prev&&tracks.some(t=>t[prev]!==t[tick]||
      t[(prev+rightOffset)%period]!==t[(tick+rightOffset)%period]);
  }
  return {robe,fps,rightOffset,frames,unlit,tracks,load,draw,advance,transforms,
    running:()=>running,toggle(){running=!running}};
})();
