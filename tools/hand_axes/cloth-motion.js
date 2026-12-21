// Local effects in the unrolled 707 × 927 sleeve. Keep the ink independent
// of the cloth bitmap, hand, pose and clock so the atlas can sample it too.
const clothMotion=(()=>{
  const bank=new Map();
  const tau=Math.PI*2;
  const sin=t=>Math.sin(tau*t), cos=t=>Math.cos(tau*t);
  const wrap=t=>t-Math.floor(t), beat=t=>(1-cos(t))*.5;
  const swell=t=>Math.sin(Math.PI*wrap(t));
  const cream='#fff3c0', ink='#150d1a', mint='#91ffe7', ice='#b0ecff', ember='#ff6721';

  function brush(c,glow){
    function paint(path,color,alpha=1,width=0){
      const p=typeof path==='string'?new Path2D(path):path;
      const prev=c.globalAlpha;
      c.globalAlpha*=Math.min(1,Math.max(0,alpha));
      if(width){
        c.strokeStyle=color;
        c.lineWidth=width;
        c.stroke(p);
      }else{
        c.fillStyle=color;
        c.fill(p);
      }
      c.globalAlpha=prev;
    }
    function dot(x,y,r,color,alpha=1,ry=r){
      const p=new Path2D();
      p.ellipse(x,y,r,ry,0,0,tau);
      paint(p,color,alpha);
    }
    function light(x,y,r,color,alpha=1){
      if(!glow)return;
      // Leave enough coloured spill around a bright core to survive the Retro pass.
      r*=1.85;
      alpha*=1.45;
      const g=c.createRadialGradient(x,y,0,x,y,r);
      g.addColorStop(0,color);
      g.addColorStop(.22,color+'c4');
      g.addColorStop(.57,color+'59');
      g.addColorStop(1,color+'00');
      dot(x,y,r,g,alpha);
    }
    function at(x,y,angle,sx,sy,draw,opacity=1){
      c.save();c.translate(x,y);c.rotate(angle);c.scale(sx,sy);
      c.globalAlpha*=Math.max(0,Math.min(1,opacity));
      draw();c.restore();
    }
    function mask(path,draw){
      c.save();c.clip(new Path2D(path));draw();c.restore();
    }
    // Brush taper, a broken outer tongue and a single bent core.
    function flame(x,y,w,h,t,color,core=cream){
      at(x,y,0,w,h,()=>{
        const d=.55*sin(t)+.24*sin(3*t),a=-.77+.13*cos(t*2);
        light(0,-.4,.93,color,.46);
        paint(`M0 0 Q-.97 -.15 -.69 -.64 L-.42 -.43 Q-.52 -.72 ${d} -1.08
          Q${d-.18} ${a} .33 -.52 L.58 -.72 Q.97 -.12 0 0`,color,.89);
        paint(`M0 -.02 Q-.48 -.18 -.27 -.46 L-.15 -.32 Q-.2 -.58 ${d*.6} -.76 Q.62 -.16 0 -.02`,core,.94);
      });
    }
    // Broken bands of reflected colour keep moving metal and cloth faceted.
    function shade(x,y,dx,dy,...colors){
      const g=c.createLinearGradient(x,y,x+dx,y+dy);
      colors.forEach((v,i)=>g.addColorStop(i/(colors.length-1),v));
      return g;
    }
    return {c,paint,dot,light,at,mask,flame,shade};
  }

  function add(id,rect,period,render){
    // Shared padding lets the light extend beyond the physical ornament.
    const [x,y,w,h]=rect,top=Math.max(0,y-54);
    rect=[x-54,top,w+108,h+y-top+54];
    bank.set(typeof id==='number'?'vest'+id:id,{rect,period,draw(c,phase,glow=true){
      c.save();
      c.lineJoin='round';
      c.lineCap='round';
      render(brush(c,glow),wrap(phase));
      // Feather only the free wrist edge so an airborne spark never hits a hard cut.
      if(top===0){
        c.globalCompositeOperation='destination-in';
        const fade=c.createLinearGradient(0,0,0,19);
        fade.addColorStop(0,'#0000');fade.addColorStop(1,'#000');
        c.fillStyle=fade;c.fillRect(rect[0],0,rect[2],rect[3]);
      }
      c.restore();
    }});
  }

  // Armillary spheres cross in front of the brass and vanish behind the hub.
  add('orrery',[196,0,323,295],3.7,({light,paint,at,dot,shade},t)=>{
    light(358,66,43,'#275cff',.4+.22*beat(t*2));
    light(358,166,68,'#4232ff',.23+.23*beat(t));
    for(const [angle,age,dir,tint] of [[-.35,t,1,'#48ceff'],[.56,.36-t,-1,'#ff912a']]){
      at(357,139,angle,1,1,()=>{
        const f=sin(age),s=.93+.27*f;
        const arc='M-107 0 A107 47 0 1 1 107 0 A107 47 0 1 1 -107 0';
        paint(arc,tint,.37,7);
        paint(arc,cream,.8,2);
        for(let i=12;i>0;i--){
          const a=age-dir*.014*i;
          dot(107*cos(a),47*sin(a),8-i*.53,tint,.88-i*.062);
        }
        at(107*cos(age),47*f,0,s,s,()=>{
          light(0,0,36,tint,.98);
          dot(0,0,15,cream);
          dot(0,0,12,shade(-9,-12,14,22,'#ffffff',tint,'#281354','#100923'));
          dot(-5,-6,4,'#fffdec');
        },.64+.36*beat(age+.25));
      });
    }
    at(358,65,.4*sin(t),1,1,()=>{
      paint('M0 -40 L5 -6 L43 0 L6 5 L0 42 L-5 5 L-39 0 L-5 -6Z',ice,.7);
      dot(0,0,9,'#f8ffff');
    });
  });

  // Twin lancets and the quatrefoil. The lead strips interrupt the fire.
  add(118,[295,69,117,166],2.65,({mask,light,dot,paint},t)=>{
    for(const [i,path] of [
      'M305 224V171 Q305 137 325 126 Q349 136 349 170 Q349 207 305 230Z',
      'M400 227V170 Q400 136 381 126 Q361 138 361 169 Q361 208 400 230Z',
      'M347 88 Q355 66 363 88 Q383 98 363 105 Q355 139 347 105 Q326 96 347 88'
    ].entries()){
      const x=[326,382,355][i],y=i===2?98:174,age=wrap(t-i*.16);
      mask(path,()=>{
        paint(path,'#ff6317',.38*beat(age));
        light(x,y+55-110*age,43,'#ffb12d',swell(age));
        for(let j=0;j<6;j++){
          const a=wrap(age+j/6);
          dot(x+16*sin(j*.36+a),y+53-104*a,1.65,cream,swell(a),4);
        }
        paint(`M${x} 120v106 M301 179Q354 170 405 177`,ink,.75,2.1);
      });
    }
    light(355,98,19,'#ff582a',beat(t-.31));
  });

  // Four separate rivulets follow the painted blood trails.
  add(120,[306,46,127,181],2.2,({at,paint,light},t)=>{
    for(const [i,[start,drift,fall]] of [[331,10,-29],[342,5,-11],[402,2,6],[411,-9,21]].entries()){
      const a=wrap(t+.29*i),p=a*a,x=start+drift*Math.min(1,p*2)+fall*Math.max(0,p*2-1);
      const y=69+p*145;
      light(start,70,15,'#ed1136',.72*beat(a+.35));
      at(x,y,p>.5?-fall/73:-drift/73,.75+swell(a)*.35,1,()=>{
        paint('M0 -19 Q1 -9 4 -3 C10 9 -9 10 -5 -1Z','#4a071d');
        paint('M0 -13 Q2 -6 3 -2 C6 6 -4 7 -3 -1Z','#c2122f');
        paint('M-1 -5 Q-5 1 -1 2 L0 -1Z','#ffd4b1');
      },Math.min(1,4*swell(a)));
    }
  });

  // A moth takes off from the moonstone and banks over the crescent.
  add(121,[288,21,132,178],2.75,({at,paint,light,dot},t)=>{
    const x=355+28*sin(t),y=172-119*beat(t);
    light(x,y,24,'#c598ff',.75);
    at(x,y,.4*cos(t),1,1,()=>{
      for(const side of [-1,1])at(0,0,0,side*(.21+.79*beat(t*4)),1,()=>{
        const wing='M1 -2 Q8 -15 24 -14 L20 -3 L14 0 Q21 6 13 14 L11 9 L6 11Z';
        paint(wing,ink,1,3);paint(wing,'#9379c2');
        paint('M1 -2 Q9 -13 23 -13 L15 -5 L8 -3 L12 -1 L4 1Z',cream);
        dot(11,5,3,'#493456');dot(11,5,1.7,ice);
        paint('M0 -5 Q3 -11 7 -12',cream,.9,1);
      });
      paint('M0 -8 Q5 -3 0 11 Q-4 0 0 -8',cream);
    });
  });

  // Sockets kindle, then a single split flight feather breaks free.
  add(122,[289,26,129,196],2.6,({at,light,paint,flame},t)=>{
    for(const [i,x] of [332,385].entries()){
      const a=beat(t-.13*i);
      light(x,61,19,ice,a*.83);
      flame(x,68,6+3*a,5+14*a,t*2+i*.3,'#7899f0',ice);
    }
    at(354+35*sin(t),83+116*t,.86*cos(t),.67+.27*cos(t*2),1,()=>{
      paint('M0 22 Q-28 1 4 -29 L5 -15 L2 -9 L8 -13 L7 0 L3 3 L7 3Z',ink,1,3);
      paint('M0 22 Q-28 1 4 -29 L5 -15 L2 -9 L8 -13 L7 0 L3 3 L7 3Z','#b2b1ca');
      paint('M3 -24 Q-8 -3 2 28',cream,.94,2);
    },swell(t));
  });

  // Smoke curls inside the two incense chambers.
  add(123,[290,33,132,195],2.45,({mask,light,paint},t)=>{
    for(const [i,x] of [330,380].entries()){
      const a=t+i*.41;
      light(x+11-22*i,61,15,mint,.7*beat(a));
      mask(i?'M362 160Q364 99 398 128L417 220H379Q361 210 362 160':
        'M350 160Q349 98 315 128L293 220H335Q351 210 350 160',()=>{
        light(x,177+14*sin(a),44,'#4ef5dd',.8);
        for(let j=0;j<3;j++){
          const p=wrap(a+j/3),y=204-66*p,k=17*sin(a*2+j*.24);
          paint(`M${x} ${y+26} q${k} -12 0 -24 t${-k} -23 q${13+k} 14 6 29Z`,mint,.51*swell(p));
        }
      });
    }
  });

  // A double heartbeat runs from the reliquary up through the cross.
  add(124,[300,8,122,220],1.9,({light,paint,at},t)=>{
    for(const lead of [0,.24]){
      const a=wrap(t-lead),y=202-169*a,x=364-a*7;
      const power=Math.min(1,5*swell(a))*(lead ? .62 : 1);
      light(x,y,26,'#ff2745',power);
      at(x,y,-.04,1,1,()=>{
        paint('M0 -13 L4 -3 L2 8 L0 21 L-4 -1Z','#d81728');
        paint('M0 -10 L2 -2 L0 9 L-1 -3Z',cream);
      },power);
      const pulse=beat(a+.75)**6;
      light(359,60,35,'#ffc554',pulse);
      for(const s of [-1,1]){
        const d=42*wrap(a+.25);
        at(359+s*d,60,0,s,1,()=>{
          paint('M-16 0 L0 -3 L8 0 L0 2Z',cream);
        },pulse);
      }
    }
  });

  // One spider pays out silk. Opposite pairs of legs move together.
  add(125,[303,47,114,148],3.05,({at,paint,dot,light},t)=>{
    const x=356+14*sin(t),y=81+83*beat(t);
    paint(`M354 51Q${x} ${y-15} ${x} ${y}`,cream,.83,1.8);
    at(x,y,-.24*sin(t),1,1,()=>{
      light(0,0,29,'#948dd7',.56);
      for(const side of [-1,1])at(0,0,0,side,1,()=>{
        for(let i=0;i<4;i++){
          const bend=4*sin(3*t+i*.35+side*.21);
          const path=`M3 ${i*3-5} L${13+i} ${i*8-14+bend} L${19+Math.abs(1-i)} ${i*12-18+bend}`;
          paint(path,ink,1,4.5);paint(path,'#cec1a1',.84,1.5);
        }
      });
      dot(0,-5,9,ink,1,12);dot(0,8,6,ink);
      paint('M-5 -12L4 -11 L-3 2 L4 2Z','#da2338');
      dot(-2,10,1.5,cream);dot(2,10,1.5,cream);
    });
  });

  // Winter breath rolls off the fangs as the eyes flash blue.
  add(126,[274,71,180,174],2.25,({at,paint,light,dot},t)=>{
    for(const x of [315,407]){
      light(x,104,26,'#19bfff',.25+.75*beat(t+.25));
      dot(x,104,5,ice,beat(t+.25),3.4);
    }
    for(let i=0;i<5;i++){
      const a=wrap(t+i*.105),s=.35+1.25*a,x=364+24*a*sin(t+i*.31),y=160+55*a;
      at(x,y,.33*sin(t+i*.2),s,s,()=>{
        paint('M-21 1 Q-17 -12 -8 -7 C-9 -21 10 -16 8 -6 Q20 -11 21 -3 L16 -4 Q25 8 9 10 L14 5 Q3 12 -23 5 L-10 4Z','#74bded',.42);
        paint('M-16 0 Q-10 -9 -6 -3 Q-12 6 6 3 Q-1 9 -16 0Z',ice,.7);
        dot(18,9,2,cream);
      },swell(a));
    }
  });

  // Stagger the vents. The fire catches below the lip, then spills up its sides.
  add(127,[157,0,398,350],1.86,({flame,light,paint,at,dot,shade},t)=>{
    const hot=.45+.48*beat(3*t)+.07*sin(5*t);
    light(357,122,69,'#ff4005',hot);
    for(const s of [-1,1]){
      at(357,0,0,s,1,()=>{
        paint('M10 212 Q74 141 148 196 Q74 153 10 212 M14 291 Q68 213 143 249 Q75 226 14 291',shade(0,0,151,0,'#ff9821','#ffef75','#ff2a00'),.32+.65*hot);
        for(let j=0;j<4;j++){
          const a=2*t+j*.32+s*.13,b=beat(a);
          const x=[22,52,89,125][j],y=[139,132,161,182][j];
          light(x,y-23,31,ember,.27+.22*b);
          at(x,y,.23*s+.15*sin(a),1,1,()=>{
            flame(0,0,14+8*b,45+(.5+.5*sin(a))*52,a,ember,'#ffef83');
          });
          flame(x+8,y,7,23+27*b,a+.42,'#ffbe0d',cream);
        }
        for(let j=0;j<10;j++){
          const a=wrap(t*2+j*.371+s*.26),x=26+12*j+22*sin(a*.6+j*.4),y=202-176*a;
          dot(x,y,1.6+j%3,cream,swell(a),5+j%4);
          light(x,y,10,'#ff6212',.7*swell(a));
        }
      });
    }
    paint('M357 49L364 130L357 183L350 131Z','#37111b',.81);
    paint('M355 57L357 129L355 149L351 130Z',cream,hot);
  });

  // A pale edge leaves the sickle. Stagger the burn along the ears it cuts.
  add(128,[118,24,354,350],2.65,({mask,paint,shade,at,light},t)=>{
    const steel='M135 191 C149 103 263 34 386 62 L381 94 C310 71 171 116 135 191';
    const flash=beat(t+.31)**3;
    mask(steel,()=>{
      const x=452-442*t;
      paint(steel,'#58edba',.56*flash);
      paint(steel,shade(x,120,112,54,'#59ffb900','#62ffbcab','#faffd9','#75ffd3b8','#66ffc400'),swell(t));
      light(x+53,97,99,mint,flash);
    });
    const cut=Math.min(1,Math.max(0,(t-.15)*1.95));
    mask('M304 78L395 86L418 329L219 365L178 298L248 243L305 208Z',()=>{
      at(390,91,-.38-.81*cut,.62,.65,()=>{
        mask('M0 0 C-111 -42 -224 17 -255 118 C-189 11 -55 22 0 0',()=>{
          paint('M0 0 C-111 -42 -224 17 -255 118 C-189 11 -55 22 0 0',
            shade(-155,0,-94,20,'#99ffe9ea','#65ffd7ee','#48cc9a5c','#2b775000'));
          paint('M-3 0 Q-61 -8 -132 18 L-105 6 Q-202 30 -247 104 Q-165 16 -96 19Z',cream,.88);
          light(-105,10,64,'#49efad',.82);
        });
      },Math.sin(Math.PI*cut));
    });
    for(const [i,[x,y,turn]] of [[286,195,-.32],[306,249,-.04],[363,235,.24],[346,299,.38],[263,302,-.21]].entries()){
      const a=wrap(t-.19-i*.06),hot=beat(a+.14)**3;
      light(x,y,48,ember,hot);
      at(x,y,turn,1,1,()=>{
        const d=17*sin(3*a);
        paint(`M0 14 Q-27 4 -14 -31 L-7 -16 Q-12 -41 ${d} -61 Q-2 -40 12 -23 L16 -34 Q24 -1 0 14`,'#ff5216');
        paint(`M0 11 Q-16 -5 -5 -25 L-3 -14 L${d} -37 Q16 -5 0 11`,cream);
      },hot);
    }
  });

  // Bioluminescence fans out down the bell, trailing into its tendrils.
  add(129,[242,41,227,217],2.5,({paint,light,dot},t)=>{
    for(const side of [-1,1]){
      for(let i=0;i<3;i++){
        const a=wrap(t+.08*i+.06*side),d=14+i*18;
        const x=356+side*(d+30*a*a),y=64+a*(112+7*i);
        const path=`M${356+side*d} 64 Q${356+side*d} 116 ${x} ${y} q${side*23*sin(t+.3*i)} 24 0 52`;
        paint(path,'#56e7fb',.73*swell(a),3);
        paint(path,cream,.69*swell(a),1.2);
        light(x,y,20,ice,.87*swell(a));
        dot(x,y,4.5,ice,swell(a),6);
      }
    }
  });

  // Violet facets light along their own planes. A tiny fracture propagates.
  add(130,[277,21,159,153],2.15,({paint,light},t)=>{
    for(const [i,path] of [
      'M288 109L297 67L299 94Z','M307 66L322 40L317 74Z',
      'M338 103L338 60L356 35L350 90Z','M356 35L374 53L365 87L351 91Z',
      'M338 103L365 87L358 134Z','M365 87L374 53L375 103L358 134Z',
      'M385 62L393 47L401 75Z','M406 72L419 98L418 112Z'
    ].entries()){
      paint(path,i%2?'#f7cdff':'#bc70ff',.91*beat(t-i*.095)**3);
    }
    light(356,91,36,'#ff67fd',beat(t-.33)*.73);
    paint('M354 37L350 90L356 99L355 122L363 95L357 91L366 85L353 89Z',cream,beat(t-.17)**5);
  });

  // Wicks flare in sequence. Two drops travel at different speeds.
  add(131,[269,8,183,208],2.3,({flame,light,dot,paint},t)=>{
    for(const [i,[x,y]] of [[298,101],[362,81],[390,61],[420,128]].entries()){
      const a=t+.365*i,power=beat(a);
      light(x,y,14,'#ffbd4a',power);
      flame(x,y,5+5*power,10+(x===420?8:14)*power+3*sin(3*a),a*3,'#ff9815');
    }
    for(const [x,y,a] of [[291,144,t],[362,113,wrap(t+.65)]]){
      const h=57*a*a;
      paint(`M${x} ${y} v${h}`,'#f1bd86',.8*swell(a),5);
      dot(x,y+h,4.2,'#ffdfac',swell(a),6);
      dot(x-1,y+h+2,1.7,cream,swell(a));
    }
  });

  // Slide the painted iris and slit together behind the stationary lash line.
  add(132,[246,54,236,190],3.24,({c,at,light,dot,paint,shade,mask},t)=>{
    const {image}=gear.cloth('rest-left','vest132',false,fitting('rest-left','vest132',true));
    const u=t*24,step=i=>beat(.5*Math.max(0,Math.min(1,(u-i)/2)));
    const dx=-44*step(1)+9*step(5)+65*step(8)-6*step(13)-44*step(16)+20*step(20);
    const dy=6*step(1)-13*step(5)+6*step(8)+10*step(13)-17*step(16)+8*step(20);
    const aperture='M265 154 C295 132 320 95 367 95 Q425 95 452 158 C406 169 373 185 323 182 Q283 177 265 154Z';
    mask(aperture,()=>{
      // Continue the veins across the area vacated by the iris.
      c.drawImage(image,284,136,39,35,265,95,104+dx*.6,92);
      c.drawImage(image,411,124,23,38,367+dx*.6,95,92-dx*.6,92);
      at(368+dx,132+dy,-dx*.003,1-.003*Math.abs(dx),1,()=>{
        mask('M-44 -8 C-42 -69 44 -67 43 -5 C43 61 -44 58 -44 -8Z',()=>{
          c.drawImage(image,323,93,89,87,-45,-45,89,95);
        });
      });
      paint(aperture,shade(263,0,190,0,'#1d020afe','#4e15222e','#4e152200','#4e15223a','#1d020afe'));
      paint(aperture,shade(0,95,0,91,'#1d020ad6','#4d102416','#4d102400','#4d102400','#430a1e8a'));
    });
    light(367+dx,150+dy,33,'#ff3109',.34);
    const blink=Math.max(0,1-Math.abs(u-15));
    const glint=364+.9*dx;
    dot(glint,112+.5*dy,3.2,'#fff6ef',.98,3.9);
    dot(glint+8,114+.5*dy,1.7,cream);
    if(blink)mask(aperture,()=>{
      paint(aperture,shade(0,93,0,94,'#270f17','#873e2c','#300e0c','#16070d','#662121'),blink);
      paint('M263 155 Q363 181 454 156',ink,blink,8);
      paint('M263 151 Q363 174 454 151','#e88b57',blink,3);
    });
  });

  // A seal burns across the open leaves. Broken letters escape up the spine.
  add(133,[198,0,357,355],3.4,({at,light,paint,dot,shade},t)=>{
    const runes=['M-7 12L4 -13L7 5L-9 -4','M0 -14V14 M-9 -5L0 4L9 -5','M0 -12L-9 5L0 0L9 5Z M0 0V15','M-10 -6L0 8L10 -6 M0 -13V15'];
    const power=beat(t),rise=beat(t+.18);
    light(364,175,83,'#b52dff',.3+.46*rise);
    for(const [start,h] of [[184,0],[312,1]]){
      for(let j=0;j<4;j++){
        const a=t-.07*j+h*.11,x=363+j*2;
        const p=`M${x} ${start} Q${393+j*10} ${start-91+j*15} ${445+j*26} ${start-87+j*19}`;
        paint(p,'#fa9aff',beat(a)**3,11);
        paint(p,cream,beat(a)**2,4);
      }
    }
    for(let i=0;i<6;i++){
      const a=wrap(t+i/6);
      at(365+86*sin(i*.36+a*.45)*a,206-179*a,.25*cos(a+i*.33),.7+.55*a,.85+.4*a,()=>{
        light(0,0,20,'#ad24ff',.9);
        paint(runes[i%4],'#5d125c',1,8);
        paint(runes[i%4],'#ffecff',1,4);
      },swell(a));
    }
    at(353,156,t*tau,1,1,()=>{
      const halo='M-61 0 A61 61 0 1 1 61 0 A61 61 0 1 1 -61 0';
      paint(halo,'#b92bff',.75,11);paint(halo,'#ffe7ff',1,3);
      paint('M0 -57 L34 46 L-54 -18 H54 L-34 46 Z','#ffe5fa',1,4);
      for(let i=0;i<5;i++)dot(61*sin(i/5),-61*cos(i/5),6,cream);
    },power**2);
  });

  // Petals peel free in an updraft, catching the green pollen underneath.
  add(134,[269,23,176,191],3.1,({paint,light,at,dot},t)=>{
    light(368,164,45,'#82faab',.32+.49*beat(t*2));
    for(let i=0;i<10;i++){
      const a=wrap(t+i*.37);
      dot(365+38*sin(i*.27+a*.34),160-76*a,2.4,cream,swell(a));
    }
    for(let i=0;i<3;i++){
      const a=wrap(t+i/3),x=360+51*sin(a*.6+i*.41);
      at(x,161-113*a,.4+2.9*sin(a+i*.26),1,.25+.75*beat(a*2),()=>{
        const petal='M-17 1Q-8 -15 2 -10 L6 -12Q16 -10 17 4 Q10 13 -17 1';
        paint(petal,ink,1,3.8);paint(petal,'#8e1739');
        paint('M-16 0 Q-8 -11 4 -9L10 -10 Q-2 -6 -16 0',mint,.8);
        paint('M-13 1Q0 3 12 -5 Q6 10 -13 1','#390d24');
      },swell(a));
    }
  });

  // The missing disk crosses the golden crescent in eclipse.
  add(135,[302,13,103,112],3.5,({paint,mask,light,dot},t)=>{
    const moon='M348 32 C309 41 314 102 354 102 C396 102 403 39 359 31 C391 40 385 83 354 83 C321 83 319 41 348 32';
    const a=beat(t),x=307+96*t;
    mask(moon,()=>{
      paint(moon,cream,.43*a);
      dot(x,70,37,'#17192a',Math.min(1,2*a));
    });
    light(354,61,44,'#ffd092',.36*(1-a));
    for(let i=0;i<4;i++){
      const p=wrap(t+.25*i);
      dot(354+39*cos(p),59+37*sin(p),2.7,cream,beat(t+i*.31));
    }
  });

  // Sparks race out from the gargoyle's eyes along fractures in the stone.
  add(136,[254,50,207,148],2.35,({at,light,paint},t)=>{
    for(const side of [-1,1]){
      const a=wrap(t+.08*side),heat=beat(a);
      at(359+34*side,144,0,side,1,()=>{
        light(0,0,30,ember,.98*heat);
        paint('M-12 2 L7 -10 L12 -2 L6 4Z',cream,.9*heat);
        for(const [i,p] of ['M4 -2L17 -19L14 -23L35 -34L31 -45L55 -64',
          'M16 -19L28 -20L30 -27L45 -26','M7 1L11 12L27 17L25 22L37 31'].entries()){
          const q=beat(a-.1*i-.18)**2;
          paint(p,ink,.88*q,5);paint(p,'#ff912a',q,2.4);
        }
      });
    }
  });

  // Fire fills the keyhole and heats the rivets before racing over the iron.
  add(137,[150,12,395,325],2.95,({paint,light,shade,mask,at},t)=>{
    const heart=beat(t+.25)**2,rim=beat(t+.04)**3;
    const hole='M340 232L349 183 C328 172 339 149 356 149 C378 149 381 174 365 184 L375 232Z';
    light(357,182,89,'#ff4811',.84*heart);
    mask(hole,()=>{
      paint(hole,shade(357,150,0,86,'#ab1108','#ff5811','#ffe33e',cream),.92*heart);
      at(357,232,0,1,.43+.57*heart,()=>{
        paint(`M-12 0 L-5 -54 L-11 -68 L-4 -64 L${7*sin(t*4)} -86 Q4 -68 12 -66 L5 -54 L13 0Z`,cream,.96);
      });
    });
    paint(hole,'#ffb427',heart,5);
    for(const side of [-1,1]){
      at(356,0,0,side,1,()=>{
        paint('M0 120L12 128L35 126L42 119L68 120L81 132L86 165L79 180L90 230L59 248L51 258L31 260L0 282',
          '#ff7112',rim,5);
        for(const y of [148,217]){
          light(61,y,35,'#ff530e',rim*.76);
          paint(`M54 ${y-5}l9 -4 7 6 -4 10 -9 1Z`,cream,rim);
        }
        const path='M53 113 Q50 44 4 41';
        paint(path,shade(50,121,-37,-77,'#fc3c0c','#ffc532',cream,'#f77c08'),.92*beat(t-.12)**3,11);
      });
      const links=side<0?
        ['M262 126Q253 166 228 184Q250 157 262 126','M232 162Q186 169 183 219Q198 175 232 162','M206 207Q201 243 160 277Q191 241 206 207']:
        ['M436 102Q450 128 472 149Q442 133 436 102','M463 137Q498 153 494 190Q489 157 463 137','M473 181Q493 201 497 226Q484 198 473 181','M485 215Q475 240 487 262Q467 235 485 215'];
      for(const [j,link] of links.entries()){
        const heat=beat(t-.08-.089*j)**5;
        paint(link,ember,heat*.76,11);
        paint(link,cream,heat);
      }
    }
  });

  // Four bats climb past the ears as the open jaws draw in a breath of fire.
  add(138,[160,12,395,324],2.65,({at,paint,light,shade},t)=>{
    const breath=beat(t+.12)**2;
    for(const side of [-1,1]){
      at(356+side*26,119,0,side,1,()=>{
        const eye=beat(t+.19)**2;
        light(0,0,23,'#ff092a',eye);
        paint('M-7 3L5 -7L9 -4L4 5L-3 6Z','#ffdf94',eye);
      });
    }
    light(358,180,36,'#ff123b',.86*breath);
    paint('M346 156L358 170L368 155L363 188L358 199L352 190Z','#ff2441',breath);
    for(let i=0;i<5;i++){
      const a=wrap(2*t+i*.2),k=1-a,s=.44+.74*swell(a);
      at(358+k*(32*sin(i*.36+a*.6)),178+84*k*k,.47*sin(i*.26+a),s,s,()=>{
        const d=19*sin(2*a+.13*i);
        paint(`M0 -12Q-15 -8 -11 9L-6 4Q-4 18 ${d} 36Q5 15 11 19L8 4L13 12Q12 -6 0 -12`,
          shade(0,-11,0,45,'#ffb25b','#ff1744','#b6094900'));
        paint(`M0 -10Q-9 -4 ${d*.6} 19Q7 7 0 -10`,cream);
      },swell(a)*(.22+.78*breath));
    }
    for(const [i,side] of [-1,1,-1,1].entries()){
      const a=wrap(t-i*.25),f=beat(t*4+.16*i),s=(i<2?1:.8)*(.74+.34*swell(a));
      const x=356+side*(71+38*sin(.6*a)-12*a),y=227-138*a+9*sin(2*a);
      at(x,y,side*(.4*cos(a)-.17),s,s,()=>{
        light(0,-5,32,'#ff1a33',.95);
        for(const wing of [-1,1])at(0,0,0,wing*(.85+.22*f),1,()=>{
          const h=12-43*f;
          const path=`M3 -3L19 ${h-5}L22 ${h-2}L45 ${h-9}Q30 ${h+1} 34 ${h+13}Q23 ${h+8} 22 ${h+20}Q12 ${h+9} 4 14Z`;
          paint(`M0 0L18 ${h-10}L23 ${h-6}L48 ${h-13}L36 ${h+1}L30 ${h+11}L21 ${h+5}L3 15Z`,'#ff5545',.94);
          paint(path,'#0e0815');
          paint(`M7 -1L19 ${h-3}L37 ${h-6}L20 ${h+1}L22 ${h+12}Z`,'#622039');
        });
        paint('M-7 -15L-2 -10L3 -10L8 -15L6 3L0 19L-6 5Z','#100a16');
      },Math.min(1,2.4*swell(a)));
    }
  });

  // Both glass chambers replace the baked sand, including the thread in the neck.
  add(139,[258,47,190,258],3.84,({c,light,dot,paint,mask,shade},t)=>{
    const {image}=gear.cloth('rest-left','vest139',false,fitting('rest-left','vest139',true));
    const u=t*24,reverse=u>16;
    const a=reverse?Math.max(0,(23-u)/7):Math.max(0,Math.min(1,(u-1)/13));
    const upper=161-76*Math.sqrt(1-a),lower=282-85*Math.sqrt(a);
    const glass='M303 85 Q350 76 401 83 C413 115 358 135 357 161 C355 177 437 204 415 262 L393 277 Q340 283 290 277 C251 225 343 185 346 164 C348 147 287 123 303 85Z';
    mask(glass,()=>{
      paint(glass,shade(281,0,140,0,'#624948','#282332','#1b1721','#3d3035','#201d28','#5c4844'));
      c.globalAlpha=.44;
      c.drawImage(image,329,84,48,20,294,81,114,64);
      c.drawImage(image,305,211,35,27,269,168,166,116);
      c.globalAlpha=1;
      for(let i=0;i<135;i++)dot(351+66*sin(i*.373),85+194*wrap(i*.618),1.3,'#ffca88',.36);
      function sand(edge,bottom){
        mask(edge+'V'+bottom+'H271Z',()=>{
          paint(glass,shade(284,0,134,0,'#502008','#b2530c','#eb8f12','#ffc453','#aa4b07','#79370b'));
          c.globalAlpha=.47;
          c.drawImage(image,309,260,85,15,275,bottom-90,151,93);
          c.globalAlpha=1;
          for(let i=0;i<330;i++)dot(351+69*sin(i*.379),bottom-91*wrap(i*.32117),1.6,i%4?cream:'#63180d',.56);
          paint(edge,'#ffac29',.52,23);
          paint(edge,'#ffdb6c',.68,12);
          paint(edge,cream,.93,4);
        });
      }
      if(a<1)sand(`M271 ${upper-6}Q350 ${upper+6} 428 ${upper-7}`,162);
      if(a>0)sand(`M271 ${lower+39}Q330 ${lower+15} 350 ${lower}Q375 ${lower+19} 428 ${lower+40}`,286);
      if(a>0&&a<1){
        const y0=154;
        paint(`M352 ${y0} L350 ${lower}`,'#ffac29',.96,6);
        for(let i=0;i<23;i++){
          const p=wrap(a*2.7+i*.37);
          dot(351+2*sin(.41*i+a),y0+p*(lower-y0),1.7,cream,.95,3.8);
          dot(351+(4+7*p)*sin(i*.367+a),y0+p*(lower-y0),1.3,'#ffbd42',.86);
        }
      }
      paint('M305 84Q312 66 326 73L318 95Z M302 220Q306 203 344 171L315 206Z M370 179Q413 208 412 235Z M378 108L396 91L386 106Z','#f4e3ff',.88);
    });
    light(351,161,39,'#ff9716',.79*swell(a));
    light(352,Math.min(lower,250),25,'#ffc038',.63*a);
  });

  // Two spirits climb out of the lantern at different heights.
  add(140,[278,41,151,219],2.15,({light,at,paint,dot,shade},t)=>{
    for(const s of [-1,1]){
      const a=wrap(t+.21*s),x=357+s*28+10*sin(a),y=219-123*a;
      light(x,y,31,'#70ff42',.97*swell(a));
      at(x,y,.23*cos(a),s,1,()=>{
        paint('M-2 34Q7 24 -7 14 C-28 -19 11 -29 13 -4 Q16 4 9 11 L9 6 Q2 16 11 19 L6 17 Q12 25 -2 34Z',shade(0,-14,0,46,'#41ac32','#83fc63','#40d45b00'));
        paint('M2 23Q2 14 -6 6Q-12 -12 3 -12Q11 -7 6 3 Q0 10 2 23Z','#e7ffbc',.85);
        paint('M-7 -4L-1 0L-3 4L-6 2Z M2 0L7 -7L6 0L2 2Z','#166741');
      },Math.min(1,3*swell(a)));
    }
  });

  // Paired chitin hooks flex in a wave down the carapace.
  add(141,[256,27,190,202],1.85,({paint,at,light,shade},t)=>{
    for(let i=0;i<5;i++){
      const y=55+i*22,w=16+i*7;
      light(352,y,16,'#ff5531',.84*beat(t-i*.15));
      for(const s of [-1,1]){
        const a=t-.15*i+s*.11;
        at(352+s*w,y,0,s,1,()=>at(0,0,.59*sin(a),.84,.77,()=>{
          const claw='M-5 3Q9 -12 23 -6 Q38 -1 34 21 Q28 5 17 2L5 9Z';
          paint(claw,ink,.88,3);paint(claw,shade(0,-8,3,18,'#381019','#ba4733','#872121','#37101b','#5b1317'),.88);
          paint('M0 0 Q28 -19 33 12 Q23 -6 0 0','#de7558',.8);
          paint('M25 0Q35 5 34 22L30 12Z',cream);
        }));
      }
    }
  });

  // A slow exhalation from the beak vents. Keep the painted lenses transparent.
  add(142,[106,15,320,265],4.6,({mask,light,paint,at,dot,shade},t)=>{
    const breath=beat(t+.12)**2;
    light(330,120,23,'#b3cf70',.14+.22*breath);
    mask('M330 89A31 31 0 1 1 330 151A31 31 0 1 1 330 89',()=>{
      const x=269+126*t;
      paint('M296 88H364V152H296Z',shade(x-25,97,46,16,'#bdde9600','#e2f6cc92','#bed78c00'),swell(t));
      dot(320,101,4,'#e1e9d8',.8*breath,2);
    });
    for(const [x,y,delay] of [[225,193,0],[259,168,.32]]){
      const a=wrap(t+delay),u=1-a;
      light(x,y,26,'#93b353',.46*swell(a));
      at(x,y,-.55+.18*sin(a),.8+.42*a,1,()=>{
        const bend=29*sin(a),h=47+119*a;
        const smoke=`M0 0 C19 -37 ${bend-32} -46 ${bend} ${-h*.57} Q${bend+50} ${-h*.83} -12 ${-h}
          Q${bend+27} ${-h*.8} ${bend-14} ${-h*.58} C${bend-46} -36 2 -24 0 0`;
        paint(smoke,shade(0,0,0,-h,'#a4ba5f00','#c6d587','#728558','#8fa77100'),.59*swell(a));
        paint(`M0 0 Q16 -23 -1 -43 Q-10 -64 ${bend+6} ${-h*.7} Q-17 -55 0 -41 Q20 -24 0 0`,'#d7e8a9',.44*swell(a));
        light(bend-6,-h*.55,22,'#85984d',.27*swell(a));
      },Math.min(1,5*u));
    }
  });

  // Consecration travels in two directions over the crossed gold keys.
  add(143,[96,0,519,344],2.7,({at,paint,light,dot,shade},t)=>{
    const pulse=beat(t+.18);
    light(355,167,60,'#ff1541',.3+.49*pulse);
    for(const s of [-1,1]){
      const a=wrap(t+(s>0?.14:0)),b=wrap(a+.5);
      at(355,164,0,s,1,()=>{
        const x=171*a,y=-88*a;
        light(x,y,55,'#ffb619',swell(a));
        paint('M-147 85 L151 -74',shade(x-135,y+64,208,-104,'#ff950000','#ff9e1d90','#fffece','#ffbd3100'),swell(a),15);
        const power=beat(b+.23)**2;
        light(164,-74,47,'#ffad18',power);
        at(165,-77,.21*sin(b),1,1,()=>{
          paint('M0 -49 L10 -9 L48 0 L9 8 L0 49 L-8 9 L-48 0 L-8 -8Z','#ffba23',power);
          paint('M0 -40 L4 -3 L37 0 L3 4 L0 37 L-4 3 L-35 0 L-3 -4Z','#fffbc4',power);
        });
        for(let j=0;j<5;j++){
          const k=wrap(a+j*.19);
          dot(95+88*sin(k*.36+j*.63),167-129*k,3.8,cream,swell(k),7);
        }
      });
    }
    light(355,83,44,'#ffd353',pulse);
    paint('M354 21L363 68L392 79L363 87L354 142L346 87L318 79L346 68Z','#ffbe30',pulse);
    paint('M354 38V124M329 79H382','#fffde0',pulse,6);
  });

  // The blood shader fills the glass continuously. Only the pendant and
  // droplets on the external thorn cage belong to this short repeating track.
  add(144,[153,23,414,391],3.3,({light,paint,dot,at,shade},t)=>{
    const pulse=beat(2*t)**3;
    light(359,153,41,'#ff081f',.18+.58*pulse);
    paint('M358 137L366 155L358 170L350 153Z','#ff5253',pulse);
    for(const [i,x,y] of [[0,186,291],[1,492,305],[2,163,204],[3,549,217],[4,289,404]]){
      const a=wrap(t+i*.37),k=swell(a);
      at(x,y+47*a*a,.08*sin(a),.75+.32*k,.6+.65*a,()=>{
        light(0,0,15,'#ff0022',k*.86);
        paint('M0 -23Q3 -9 7 0Q10 14 0 15Q-11 13 -7 0Z',shade(-8,0,17,0,'#2d0014','#cb031f','#790011','#33001b'));
        dot(-3,4,1.8,'#ff9b86',.94,4);
      },k);
    }
  });

  // Twin ghost lights escape behind the bars and join the upper windows.
  add(145,[277,26,160,216],2.95,({at,paint,mask,light,dot},t)=>{
    for(const side of [-1,1]){
      const a=wrap(t+.12*side);
      light(358+34*side,214,21,ice,.87*beat(a+.25));
      light(356+45*side,57,20,mint,.91*beat(a-.37));
      mask(side<0?'M314 232L317 149L343 146L355 194L355 224Z M317 136L342 128L333 95L316 110Z M298 80L321 64L317 33L300 49Z':
        'M366 230L382 150L399 154L401 230Z M373 128L397 133L393 105L378 99Z M389 65L411 83L403 35L394 46Z',()=>{
        at(357+side*(28+14*a+5*sin(a*2)),218-174*a,.14*cos(a),side,1,()=>{
          light(0,0,24,ice);
          paint('M-4 38 Q9 23 -4 13 C-24 -13 16 -19 9 3 Q1 9 7 22 L3 19 Q7 28 -4 38Z','#56e6fd');
          dot(0,-1,5,'#eeffff',.95,7);
        });
      });
    }
  });

  return id=>bank.get(id)??null;
})();

// A single affine placement cannot follow both the narrow throat and flared
// hem. For a fitted roll reuse the actual sleeve profile and inverse lookup.
// Only x changes, so keep the input rows and interpolate in premultiplied RGBA.
const rolledOrnament=(()=>{
  const maps=new Map();
  function make(name,roll){
    const [x,y,w,h]=clothMotion(name).rect;
    const {image}=gear.cloth('rest-left',name,false,fitting('rest-left',name,true));
    // Include the full smoothing window below the effect.
    const rows=Math.min(image.height,y+h+Math.ceil(image.width*.07)+1);
    const frame=image.getContext('2d').getImageData(0,0,image.width,rows);
    const {mid,radius}=sleeveProfile(frame,false);
    const {project}=sleeveTurn(roll),inverse=sleeveInverse(project);
    let l=x+w,r=x;
    for(let i=y;i<y+h;i++){
      const m=mid[i],s=radius[i];
      l=Math.min(l,s<4?x:m+s*project((x-m)/s));
      r=Math.max(r,s<4?x+w:m+s*project((x+w-m)/s));
    }
    const left=Math.floor(l)-2,width=Math.ceil(r)-left+2;
    const rect=[left,y,width,h];
    let map;
    function build(tw,th){
      const ow=Math.min(tw,Math.ceil(width*tw/w));
      const from=new Int32Array(ow*th).fill(-1),weight=new Float32Array(ow*th);
      // Leave a texel for linear filtering of a rotated sprite. Holes in
      // lace, torn folds and projecting horns all keep their painted edges.
      const dx=Math.ceil(width/ow)+1,dy=Math.ceil(h/th)+1;
      function solid(u,v){
        for(let j=v-dy;j<=v+dy;j++)for(let i=u-dx;i<=u+dx;i++){
          if(frame.data[4*(frame.width*j+i)+3]<150)return false;
        }
        return true;
      }
      for(let j=0;j<th;j++){
        const v=Math.floor(y+(j+.5)*h/th),m=mid[v],s=radius[v];
        for(let i=0;i<ow;i++){
          const u=left+(i+.5)*width/ow,k=Math.floor(u);
          if(!solid(k,v))continue;
          const z=s<4?0:(u-m)/s;
          const source=s<4||Math.abs(z)>=1?u:m+s*inverse(z);
          const q=(source-x)*tw/w-.5;
          if(q<0||q>=tw-1)continue;
          from[j*ow+i]=4*(j*tw+Math.floor(q));
          weight[j*ow+i]=q-Math.floor(q);
        }
      }
      return {tw,th,ow,from,weight};
    }
    return {rect,project(tile){
      const {width:tw,height:th}=tile;
      if(!map||map.tw!==tw||map.th!==th)map=build(tw,th);
      const {ow,from,weight}=map;
      const out=surface(ow,th),c=out.getContext('2d');
      const dst=c.createImageData(ow,th),p=dst.data;
      const src=tile.getContext('2d').getImageData(0,0,tw,th).data;
      for(let i=0;i<from.length;i++){
        const j=from[i];
        if(j<0)continue;
        const a=src[j+3]*(1-weight[i]),b=src[j+7]*weight[i];
        if(a+b<.5)continue;
        for(let k=0;k<3;k++)p[4*i+k]=(a*src[j+k]+b*src[j+4+k])/(a+b);
        p[4*i+3]=a+b;
      }
      c.putImageData(dst,0,0);
      return out;
    }};
  }
  return (name,roll)=>{
    const key=name+'@'+roll;
    if(!maps.has(key)){
      if(maps.size>=6)maps.delete(maps.keys().next().value);
      maps.set(key,make(name,roll));
    }
    return maps.get(key);
  };
})();
