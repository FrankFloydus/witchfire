// Coordinates are hundredths of the trimmed front painting, with (0,0)
// at its centre. Eclipse uses the rebuilt bezel as its reference instead.
// The caller owns the clock, visibility, roll and hand projection.
const jewelMotion=(()=>{
  const tau=Math.PI*2, {sin,cos,abs,pow}=Math;
  const ink='#170d20', bone='#ffeed1', gold='#ffbb48', fire='#ff6524',
    blood='#f22a42', ice='#82cfff', sea='#46e5da', dusk='#c488ff', bile='#c2ed48';
  const unit=t=>t-Math.floor(t), wave=t=>.5-.5*cos(tau*t);
  const clamp=x=>Math.max(0,Math.min(1,x));

  function paint(id,c,t,glow){
    const a=t*tau, s=sin(a), h=cos(a), p=wave(t), q=wave(t+.25);
    c.save();
    c.scale(.01,.01);
    c.lineJoin='round';
    c.lineCap='round';
    const opacity=c.globalAlpha;
    function path(xy,color,width=0,k=1){
      c.globalAlpha=opacity*clamp(k);
      c.beginPath();
      for(let i=0;i<xy.length;i+=2)c.lineTo(xy[i],xy[i+1]);
      if(width){c.strokeStyle=color;c.lineWidth=width;c.stroke()}
      else{c.closePath();c.fillStyle=color;c.fill()}
    }
    function oval(x,y,rx,ry,color,k=1,angle=0,width=0){
      c.globalAlpha=opacity*clamp(k);
      c.beginPath();c.ellipse(x,y,rx,ry,angle,0,tau);
      if(width){c.lineWidth=width;c.strokeStyle=color;c.stroke()}
      else{c.fillStyle=color;c.fill()}
    }
    function light(x,y,r,color,k=1){
      if(!glow)return;
      // Let the last transparent pixels fade before a neighbouring atlas cell.
      r=Math.min(r,66-Math.max(abs(x),abs(y)));
      if(r<=0)return;
      const g=c.createRadialGradient(x,y,0,x,y,r);
      g.addColorStop(0,color);g.addColorStop(.42,color+'73');g.addColorStop(1,color+'00');
      oval(x,y,r,r,g,.8*k);
    }
    function chip(x,y,r,color,k=1){
      path([x-r,y,x,y-1.42*r,x+r,y,x,y+1.16*r],color,0,k);
      path([x-r,y,x,y-1.42*r,x,y],bone,0,k*.9);
    }
    function star(x,y,r,color,k=1){
      light(x,y,r*2.35,color,k*.85);
      path([x-r,y,x-r*.22,y-r*.2,x,y-r*1.35,x+r*.2,y-r*.2,x+r,y,
        x+r*.2,y+r*.18,x,y+r*1.12,x-r*.2,y+r*.2],color,0,k);
      chip(x,y,r*.33,bone,k);
    }
    function pair(fn){fn(-1);fn(1)}
    function cycle(n,fn){
      for(let i=0;i<n;i++){
        const u=unit(t+i/n);
        fn(u,i,sin(u*Math.PI));
      }
    }
    function travel(xy,u,color,k=1,width=3){
      const j=u*(xy.length/2-1), i=Math.floor(j)*2, f=j%1;
      const x=xy[i]+(xy[i+2]-xy[i])*f, y=xy[i+1]+(xy[i+3]-xy[i+1])*f;
      path([...xy.slice(0,i+2),x,y],color,width,k*.8);
      light(x,y,19,color,k);
      chip(x,y,width*1.12,bone,k);
    }
    function drop(x,y,length,u,color,r=5,drift=0){
      const f=u*u,k=clamp((1-u)*7),v=y+length*f,b=x+drift*f;
      const w=r*(.35+.65*sin(u*2.4));
      path([x,y,b+w,v,b,v+w,b-w,v],color,0,k*.78);
      oval(b,v,w,w*1.2,color,k);chip(b-w*.32,v-w*.3,w*.42,bone,k);
      light(b,v,18,color,k);
    }
    function flame(x,y,r,color,offset=0){
      const b=a+offset,d=sin(b*2)*.24,e=cos(b*3)*.14,m=1+.22*sin(b)+.1*cos(b*3);
      light(x,y-r*.45,1.36*r,color,.8);
      c.save();c.translate(x,y);c.scale(r,r*m);
      path([0,.05,-.35,-.18,-.21,-.51,-.25+d,-.78,-.04,-.6,d,-1.16,
        .21+e,-.76,.18,-.37,.42+d/2,-.63,.32,-.18],color,0,.91);
      path([0,0,-.16,-.21,.03+e,-.64,.07,-.32,.19,-.38,.13,-.1],bone,0,.96);
      c.restore();
    }
    function eye(x,y,r,color,u,look=0){
      const lid=1-pow(wave(u),14);
      oval(x,y,r*1.23,r*.91,ink);
      oval(x,y,r,r*.75*lid,color);
      oval(x+look*r,y,r*.26,r*.75*lid,ink);
      chip(x-r*.32,y-r*.27,r*.31,bone,lid);
      light(x,y,r*2.45,color,lid*.55);
    }
    function impact(x,y,r,color,k){
      light(x,y,r*.8,color,1-k);
      for(let j=0;j<7;j++){
        const b=j*2.4, vx=cos(b)*r,vy=-abs(sin(b))*r*(j%2?.63:1);
        const point=f=>[x+vx*f,y+vy*f+f*f*r*.52];
        path([...point(k*.65),...point(k)],color,2.4,1-k);
        chip(...point(k),3,bone,1-k);
      }
    }
    function ripple(x,y,r,u,color,aspect=.5){
      const d=(.15+.85*u)*r;
      oval(x,y,d,d*aspect,color,1-u,0,3.8-2*u);
      light(x,y,d,color,(1-u)*.55);
    }

    switch(id){
      case 'beholder': {
        const look=12*Math.tanh(2*s),lid=1-pow(wave(t+.15),18);
        oval(0,0,21,19,'#430b1a',.91);
        oval(0,0,21,19*lid,'#be111d',.87);
        for(let i=0;i<13;i++){
          const b=i*tau/13;
          path([look*.7+7*cos(b),10*sin(b)*lid,20*cos(b),18*sin(b)*lid],fire,1.3,.52*lid);
        }
        oval(look*.6,0,10,17*lid,fire,.73);
        path([look-6,0,look*.8,-21*lid,look+6,0,look*.8,20*lid],ink);
        star(look-6,-6+4*h,7,gold,lid);
        light(look,1,35,blood,lid*.52);
        break;
      }
      case 'skull':
        pair(d=>flame(20*d,-1,16+3*d*s,dusk,d));
        star(0,-24,5+5*p,blood);
        break;
      case 'ravenwing':
        pair(d=>cycle(3,(u,i,k)=>{
          const x=d*(24+17*u+3*i),y=-24+i*7+66*u;
          path([x-6*d,y-10,x+6*d,y-5,x+4*d,y+11,x,y+4],ice,0,.76*k);
          light(x,y,13,ice,k);
        }));
        star(-9+16*p,-6+12*h,7,ice);
        break;
      case 'ransom':
        pair(d=>travel([44*d,-17,34*d,-8,31*d,11,26*d,26,0,34],t,gold,sin(t*Math.PI)));
        drop(0,17,39,t,blood,7);
        break;
      case 'rift':
        cycle(2,(u,i,k)=>travel([-18,29,-5,13,-4,2,7,-4,8,-11,19,-22,14,-38],u,i?dusk:bone,k,4));
        path([-3,6,-18,-3,-23,-17,-34,-19],dusk,2,p*p);
        light(0,0,39,dusk,.25+.6*q);
        break;
      case 'saint':
        pair(d=>drop(10*d,-9,45,unit(t+.16*d),ice,4,d*5));
        star(33*s,-9-30*abs(h),7,gold,.4+.6*abs(h));
        break;
      case 'blackwidow':
        pair(d=>path([0,12,d*(23+s*5),27,d*39,47+h*4],bone,1.8,p));
        cycle(3,(u,i,k)=>travel([0,11,0,32,5*s,55],u,blood,k,2));
        light(0,10,28,blood,q);
        break;
      case 'cagedflame':
        flame(0,11,25,sea);
        cycle(3,(u,i,k)=>chip(8*sin(u*tau+i),-3-u*39,3,ice,k));
        break;
      case 'corvid':
        pair(d=>eye(d*18,-8,6,blood,t,.23*s));
        drop(0,30,27,unit(t+.3),blood);
        break;
      case 'redglass':
        for(let i=-2;i<=2;i++){
          const k=pow(wave(t-i*.13),3),x=i*13;
          path([x-4,24,x-4,-2,x,-8,x+4,-2,x+4,24],gold,0,k);
          light(x,9,24,fire,k);chip(x,-6,6,bone,k);
        }
        break;
      case 'whitehart':
        pair(d=>travel([13*d,-8,20*d,-19,34*d,-21,28*d,-36,34*d,-47],t,sea,sin(t*Math.PI)));
        star(0,-33,7+7*q,bile);
        break;
      case 'watchowl':
        pair(d=>eye(d*19,1+1.5*cos(a+.31),7.5,gold,t-.08,.48*Math.tanh(3*s)));
        break;
      case 'vesperrose':
        cycle(5,(u,i,k)=>{
          const x=sin(a+i*2.51)*(4+u*41),y=-17+cos(a+i*2.51)*u*24+u*u*43;
          oval(x,y,7,4+2*h,blood,k,a+i);
          path([x-4,y,x+2,y-3,x+5,y],bone,1.5,k*.78);
          light(x,y,14,blood,k*.72);
        });
        break;
      case 'nacre':
        oval(0,8,17,17,'#140f21',.87);
        oval(2*s,8,13,13,dusk,.25);
        oval(6*s,8,12,13,ink);
        star(-10*h,6+10*s,6,ice);
        light(0,7,33,dusk,.28+.44*p);
        break;
      case 'fishbone':
        cycle(4,(u,i,k)=>{
          const x=16+i*7+5*sin(a+i),y=12-67*u;
          oval(x,y,2+u*6,2+u*6,sea,k,0,2);
          chip(x-2,y-2,2,bone,k);
          light(x,y,16,sea,.6*k);
        });
        ripple(10,9,26,t,sea,.88);
        break;
      case 'graveclaw':
        for(let i=-1;i<=1;i++){
          const u=unit(t-i*.1),x=i*31;
          travel([x+7,-40+abs(i)*12,x-4,-16,x+4,14,x-6,41],u,blood,sin(u*Math.PI),5);
        }
        break;
      case 'thornram':
        pair(d=>cycle(3,(u,i,k)=>travel([0,8,d*21,-10,d*17,-28,d*32,-39,d*46,-19,d*37,0],u,fire,k,2.7)));
        flame(0,20,19,gold);
        break;
      case 'firstbite':
        pair(d=>drop(d*20,13,44,unit(t+.25*d),blood,5));
        star(0,23,4+5*p,blood);
        break;
      case 'hornetqueen':
        pair(d=>{
          const lift=sin(4*a)+.20*cos(a+.17);
          path([d*7,-7,d*32,-19+lift*9,d*52,-11+lift*16,d*42,8+lift*15,d*9,2],gold,0,.45);
          path([d*8,-6,d*31,(-16+lift*9),d*50,-11+lift*16],bone,2,.81);
          light(d*32,lift*11,25,gold,.35+.24*lift);
        });
        star(0,39,7,gold,.5+.5*s);
        break;
      case 'swampking':
        oval(0,19,10+p*9,8+p*13,bile,.48);
        light(0,20,36,bile,.36+p*.61);
        cycle(3,(u,i,k)=>oval(13*sin(i*2+a),23-32*u,2+5*u,2+5*u,bone,k,0,2));
        break;
      case 'deadroot':
        for(let i=-2;i<=2;i++){
          const u=unit(t+i*.12);
          travel([0,27,i*9,12,i*3,-5,i*7,-21,i*19,-24,i*21,-40],u,ice,sin(Math.PI*u),2.6);
        }
        break;
      case 'deathcap':
        cycle(8,(u,i,k)=>{
          const x=(i%2?1:-1)*(14+u*29)+sin(2*a+i)*8;
          chip(x,12-u*68,3.8,bile,k);light(x,12-u*74,15,bile,.75*k);
        });
        pair(d=>light(d*10,-2,13,bile,p));
        break;
      case 'crabclaw':
        pair(d=>{
          path([38*d,11,27*d,31,6*d,46-17*p],ice,4,q);
          star(d*(8-5*p),42-15*p,7,ice);
        });
        impact(0,28,33,sea,unit(t+.49));
        break;
      case 'nightlily':
        for(let i=-2;i<=2;i++){
          const x=i*(10+8*p),y=-14-21*p+i*i*4;
          path([0,5,x*.4,-8,x,y],gold,2,.7);
          star(x,y,5+2*wave(t+i*.15),dusk);
        }
        break;
      case 'crowncobra': {
        const x=6*sin(3*a),y=1+32*p;
        path([0,-14,2,-2,x,y,x-9,y+8],blood,3);
        path([x,y,x+8,y+7],blood,3);
        light(x,y,21,blood,.71);
        pair(d=>eye(8*d,-23,4,gold,t+.24));
        break;
      }
      case 'deadmarshal':
        path([-26,-7,-13,-10,12,-10,28,-7,11,-4,-16,-4],blood,0,.8);
        light(16*s,-7,24,fire,.8);
        star(18*s,-7+2*h,7,fire);
        break;
      case 'violettomb':
        cycle(3,(u,i,k)=>{
          const x=18*sin(i*2.1+a)*u;
          path([0,5,x,-27*u,x+6*s,-46*u],dusk,4,k);
          star(x+6*s,-46*u,7,dusk,k);
        });
        break;
      case 'crackedbell': {
        const x=20*s;
        oval(0,39,10,9,'#23141b');
        path([0,31,x,40],ink,5);
        oval(x,38+2*h,8,7,'#754029');chip(x-2,37+2*h,4,gold);
        pair(d=>ripple(d*21,36,26,unit(t+.25*d),gold,.48));
        break;
      }
      case 'redscript':
        for(let i=0;i<4;i++){
          const u=unit(t-i*.13),d=i%2?1:-1,y=-24+11*i;
          travel([d*35,y,d*29,y-4,d*25,y+1,d*14,y-2],u,blood,sin(u*Math.PI));
        }
        pair(d=>eye(d*5,-7,3,blood,t));
        break;
      case 'bloodknife':
        travel([0,-14,0,9,-3,23,0,42],unit(t+.47),blood,wave(t+.47),5);
        drop(0,39,19,t,blood,5);
        break;
      case 'thirstcup':
        pair(d=>drop(28*d,-29,66,unit(t+d*.24),blood,5,d*3));
        ripple(0,-29,40,t,blood,.2);
        break;
      case 'plaguebeak':
        pair(d=>{
          const x=d<0?2:29,r=d<0?10:6;
          oval(x,-13,r,r,'#172822');
          path([x-4,-20+4*h,x+6,-15+4*h],bile,4,.72);
          star(x+4*s,-14+5*h,r,bile);
        });
        cycle(3,(u,i,k)=>oval(45+10*sin(a+i),33-38*u,3+6*u,5+8*u,bile,.46*k));
        break;
      case 'marrowharp':
        for(let i=-1;i<=1;i++){
          const u=unit(t-i/3),x=i*9,k=sin(u*Math.PI);
          path([x,-31,x+6*sin(3*a)*k,-7,x,13],gold,2,.75);
          star(x+5*sin(3*a),12-42*u,7,bone,k);
        }
        break;
      case 'lastwick':
        flame(0,-10,35,fire);
        drop(-23,-4,40,t,bone,4,-3);
        break;
      case 'rimecourt':
        for(let i=-1;i<=1;i++){
          const u=unit(t+.21*i),x=i*29,k=sin(u*Math.PI);
          travel([x,15,x-6,-8,x,-46+abs(i)*15],u,ice,k,4);
          star(x+6*s,5+46*u,5,bone,k);
        }
        break;
      case 'oathfist':
        travel([-33,-12,-12,-13,-1,0,2,13,24,8],t,gold,sin(Math.PI*t),4);
        impact(-8,-9,48,fire,t);
        break;
      case 'lastjudge':
        pair(d=>{
          const x=d*29+h*3,y=11+d*s*10;
          path([x,-19,x-12,y,x+12,y,x,-19],gold,2);
          path([x-14,y,x+14,y,x+7,y+6,x-7,y+6],d>0?'#ab2638':'#c3813a');
          path([x-12,y,x+12,y],gold,2);
          light(x,y,21,d>0?blood:gold,.57);
        });
        break;
      case 'grinningfool':
        oval(1,11,12,2+6*p,ink);
        path([-14,6,-3,10,7,9,15,5,9,11,-2,13,-10,11],bone);
        pair(d=>eye(d*10,-3,4,blood,t+.16*d));
        pair(d=>star(39*d,5+11*d*s,7,gold));
        break;
      case 'cinderanvil':
        impact(0,-31,47,gold,t);
        flame(0,8,24+6*s,fire);
        break;
      case 'ivoryquill':
        travel([-45,46,-37,23,-25,2,0,-18,28,-36],t,bone,sin(Math.PI*t));
        cycle(3,(u,i,k)=>drop(-44,40,17,u,dusk,4,13*u));
        break;

      // Bracelets
      case 'reliquary':
        pair(d=>flame(d*5,-1,8,fire,d));
        for(let i=-1;i<=1;i++){
          const u=unit(t+.25*i);
          travel([i*13,-9,i*20,-18,i*23,-44+abs(i)*14],u,gold,sin(Math.PI*u),2.3);
        }
        break;
      case 'eclipse':
        oval(0,0,27,27,'#f77c24',.65);
        oval(5*s,-3*h,26,26,'#150f1a',.84);
        light(-24*s,22*h,25,fire,.81);
        star(-26*s,26*h,8,gold);
        break;
      case 'dragons':
        pair(d=>{
          const v=unit(t+.25*d);
          travel([14*d,-27,4*d,-21,14*d,-12,9*d,-6,0,7],v,d<0?ice:gold,sin(Math.PI*v),4);
        });
        ripple(0,2,22,unit(t+.25),ice,1.3);
        break;
      case 'snakebite':
        eye(17,-32,4,bile,t);
        drop(20,-25,45,t,bile,4,-6);
        pair(d=>light(d*12,4,15,bile,wave(t+.1*d)));
        break;
      case 'mourner':
        pair(d=>drop(d*14,-7,46,unit(t+.12*d),ice,3,d*3));
        travel([-31,-7,-14,-13,0,-14,14,-13,31,-7],t,bone,sin(Math.PI*t),2);
        break;
      case 'gargoyle':
        pair(d=>eye(8*d,-8,3.8,blood,t));
        cycle(4,(u,i,k)=>{
          const x=sin(a+i*1.6)*u*24;
          path([0,4,x*.53,12+16*u,x,12+39*u],blood,2.1,k);
          chip(x,12+39*u,3,fire,k);
        });
        break;
      case 'censer':
        cycle(3,(u,i,k)=>{
          const x=13*sin(a+i*2.1),y=4-59*u;
          oval(x,y,3+14*u,2+5*u,dusk,.8*k,.41*h,3);
          light(x,y,20,dusk,k*.72);
        });
        flame(0,15,18,dusk);
        break;
      case 'spiderqueen':
        pair(d=>{
          for(let i=0;i<3;i++){
            const b=a+i*2.1,x=d*(28+i*8);
            path([13*d,-8,x,-22+i*12,x+d*6*sin(b),9+11*i+5*cos(b)],bone,2.5,.39);
            chip(x+d*6*sin(b),9+11*i+5*cos(b),3,blood);
          }
        });
        light(0,15,24,blood,p);
        break;
      case 'blackheart': {
        const beat=pow(wave(t+.12),21)+.76*pow(wave(t-.12),27);
        c.scale(1+beat*.22,1+beat*.26);
        path([-5,-8,-16,-13,-21,0,-15,14,0,24,19,-2,15,-16,5,-11],blood,0,.56*beat);
        light(0,1,39,blood,beat);
        chip(-9,-7,3+beat*2,blood,.81);
        travel([-12,-8,-4,2,2,-3,9,-12,14,-13],t,blood,sin(t*Math.PI),3);
        break;
      }
      case 'lantern':
        flame(0,10,31,sea);
        pair(d=>path([d*17,-20,d*17,17],bone,2,.32+.24*s));
        cycle(3,(u,i,k)=>star(24*sin(a+i*2.1),12-45*u,5,sea,k));
        break;
      case 'kraken':
        pair(d=>{
          eye(8*d,-13,4,sea,t);
          const x=31*d+6*s;
          path([d*8,-7,23*d,3,x,24,41*d,24+10*h,39*d,15+10*h],sea,3,.59);
          chip(39*d,15+10*h,4,bone);
        });
        ripple(0,13,21,t,sea,.86);
        break;
      case 'starclaw':
        pair(d=>{
          const x=22*d*h,y=34*d*s;
          path([x+8*d*s,y-12*d*h,x,y],ice,2);
          star(x,y,6,ice);
        });
        c.rotate(a);star(0,0,11+4*p,ice);
        break;
      case 'hellhounds':
        for(let i=-1;i<=1;i++){
          const x=i*31,y=13+abs(i)*7;
          flame(x,y+5,15+7*sin(a+i*2),fire,i);
          pair(d=>eye(x+5*d,y-24,2.6,blood,t+i/3));
        }
        break;
      case 'borrowedhour':
        path([-11,-23,11,-23,0,-1],blood,0,1-t);
        path([-12,24,0,24-20*t,12,24],gold,0,t);
        cycle(4,(u,i,k)=>chip(1.7*sin(a+i),-10+u*31,2.6,gold,k));
        light(0,2,23,gold,.34+.43*p);
        break;
      case 'matins':
        for(let i=-4;i<=4;i++){
          const x=i*8,k=pow(wave(t-i*.1),5);
          path([x,18,x,-17+abs(i)*4],gold,3,k);
          star(x,-16+abs(i)*4-13*k,5,bone,k);
          light(x,0,14,gold,.66*k);
        }
        break;
      case 'porcelain':
        travel([-35,-35,-24,-27,-24,-14,-19,-7,-23,4,-21,19,-15,34],t,sea,sin(t*Math.PI),2);
        drop(-21,-7,44,unit(t+.33),ice,3);
        break;
      case 'scorpion':
        path([-17,-13,-10+4*s,-31,-15+6*s,-43],bile,4,.75);
        drop(-17,-14,52,t,bile,5,12);
        light(-17,-17,20,bile,.42+.45*q);
        break;
      case 'pomegranate':
        for(let i=0;i<6;i++){
          const k=pow(wave(t-i/6),7),x=15*sin(i*tau/6),y=3+15*cos(i*tau/6);
          oval(x,y,5,7,blood,.86*k);star(x,y-2,7,blood,k);
        }
        drop(0,25,32,t,blood,3);
        break;
      case 'shipwreck':
        pair(d=>cycle(2,(u,i,k)=>{
          const x=d*(15+28*u),y=27-19*sin(u*Math.PI)+3*sin(a+.32);
          path([x-d*16,31,x-d*8,y+5,x,y,x+d*6,y+3,x,y+5],sea,3,k);
          light(x,y,17,sea,k*.68);chip(x-d*4,y-5,3,bone,k);
        }));
        break;
      case 'ammonite':
        cycle(3,(u,i,k)=>{
          const b=u*tau*1.6,r=4+u*40;
          const x=r*cos(b),y=r*sin(b);
          path([.8*r*cos(b-.46),.8*r*sin(b-.46),x,y],dusk,3,k);
          star(x,y,5+i,ice,k);
        });
        break;
      case 'scorchedabbey':
        pair(d=>flame(21*d,-9,24,fire,1.5*d));
        flame(0,27,22,gold);
        cycle(5,(u,i,k)=>chip(36*sin(i*2.52)+4*s,12-70*u,2.8,gold,k));
        break;
      case 'blowfly':
        pair(d=>{
          const z=sin(a*4)+.22*cos(a+.43),x=30*d;
          oval(x,8+z*13,24,8,sea,.29,d*(.63+.62*z));
          path([d*6,-11,x,5+z*12,d*47,17+z*19],bone,2,.63);
          eye(d*8,-31,6,blood,t,.21*s);
        });
        break;
      case 'brazenbull':
        pair(d=>{
          eye(d*12,-6,4,gold,t);
          cycle(3,(u,i,k)=>{
            const x=d*(5+u*28)+4*sin(a+i),y=20+27*u;
            oval(x,y,2+u*9,3+u*6,fire,.45*k);
            light(x,y,15,fire,.75*k);chip(x,y,2.7,gold,k);
          });
        });
        break;
      case 'wolftrap': {
        const gap=3+23*pow(p,.28);
        pair(d=>{
          for(let i=-2;i<=2;i++){
            const x=i*13,y=d*(gap-abs(i)*2);
            path([x-7,y+13*d,x+7,y+13*d,x,y],ink,3,.92);
            path([x-6,y+12*d,x+6,y+12*d,x,y],bone,0,.84);
            path([x+6,y+12*d,x,y,x,y+11*d],'#8b6061');
          }
        });
        impact(0,0,46,blood,t);
        break;
      }
      case 'toll':
        pair(d=>travel([d*41,23,d*41,-16,d*37,-34,d*25,-39,0,-38],unit(t+.25*d),gold,.76,2));
        oval(0,36,10,10,'#211420');
        oval(15*s,35+2*h,8,8,'#743528');star(15*s-1,33+2*h,6,gold);
        cycle(2,u=>ripple(0,30,58,u,gold,.44));
        break;
    }
    c.restore();
  }

  // Recommended animation and duration in seconds. Both versions use
  // the same action, so switching light never resets a gesture.
  const entries=new Map();
  function add(mode,periods){
    for(const [id,period] of Object.entries(periods)){
      entries.set(id,{rect:[-.75,-.75,1.5,1.5],period,mode,
        draw(ctx,phase,glow){paint(id,ctx,unit(phase),glow)}
      });
    }
  }
  add('motion',{
    beholder:2.7,ransom:1.75,saint:2.45,blackwidow:2.2,corvid:2.6,
    watchowl:2.55,vesperrose:2.35,nacre:2.8,fishbone:2.4,graveclaw:1.6,
    firstbite:2.05,hornetqueen:1.92,crowncobra:1.9,crackedbell:1.8,bloodknife:1.68,
    thirstcup:2.25,lastjudge:2.45,grinningfool:2.1,ivoryquill:2.4,
    snakebite:2.1,mourner:2.55,gargoyle:1.95,spiderqueen:2.45,blackheart:1.7,
    kraken:2.55,borrowedhour:2.85,porcelain:2.7,scorpion:2.1,pomegranate:2.7,
    shipwreck:2.35,blowfly:1.92,wolftrap:1.62,toll:2.25
  });
  add('glow',{
    skull:2.3,ravenwing:2.5,rift:1.66,cagedflame:2.1,redglass:2.4,whitehart:2.6,
    thornram:2.55,swampking:2.65,deadroot:2.6,deathcap:2.45,crabclaw:2.1,nightlily:2.6,
    deadmarshal:2.25,violettomb:2.55,redscript:2.3,plaguebeak:2.65,marrowharp:2.4,
    lastwick:2.25,rimecourt:2.45,oathfist:1.77,cinderanvil:1.67,
    reliquary:2.2,eclipse:2.95,dragons:2.45,censer:2.7,lantern:2.2,
    starclaw:2.85,hellhounds:2.35,matins:2.75,ammonite:2.95,scorchedabbey:2.15,brazenbull:2.3
  });
  return id=>entries.get(id)??null;
})();
