// All dimensions are local to the fitted radius. Legendary pieces inherit
// their base's construction but keep a fixed finish and unique setting.
function metalItem(id,name,level,metal,inlay,motif,half,head=-1,span=null,baseId=id){
  return {id,name,level,rarity:baseId===id?'base':'legendary',baseId,metal,inlay,motif,half,head,span};
}
// These four use the original registration and renderer in gear.js.
function originalMetal(id,name,level){
  return {id,name,level,rarity:'base',baseId:id,metal:'silver',inlay:'silver'};
}
const lootRings=[
  metalItem('ashband','Iron Ring',1,'iron','iron','plain',.185),
  metalItem('penny','Crimped Copper Ring',3,'copper','brass','hammer',.255),
  metalItem('twine','Grave Twine',5,'copper','brass','twist',.205),
  metalItem('nail','Coffin Nail',7,'coal','iron','stud',.355),
  metalItem('bond','Fetter Ring',9,'iron','copper','clasp',.34),
  metalItem('reed','Three Reeds',11,'silver','brass','reeds',.29),
  metalItem('sutured','Sutured Band',13,'hide','bone','stitch',.36),
  metalItem('hematite','Hematite Signet',15,'iron','silver','plain',.335,9,[1.15,1.22]),
  metalItem('felon','Felon’s Chain',17,'coal','iron','chain',.26),
  originalMetal('band','Engraved Band',19),
  metalItem('amber','Fossil Amber',21,'brass','copper','hammer',.36,10,[1.15,1.26]),
  metalItem('braid','Mourner’s Cord',23,'coal','silver','drape',.355),
  metalItem('wake','Wake Ring',25,'silver','coal','slit',.31),
  metalItem('bloodstone','Bloodstone Ring',27,'copper','iron','reeds',.28,12,[1.05,1.49]),
  metalItem('thorns','Briar Hook',29,'coal','iron','hook',.315),
  metalItem('rosary','Penitent’s Ring',31,'brass','bone','bead',.265),
  metalItem('fang','Jackal’s Teeth',33,'iron','bone','fang',.35),
  metalItem('quartz','Grave Quartz',35,'night','iron','slit',.28,11,[1.12,1.64]),
  metalItem('chaplet','Burial Chaplet',37,'moss','silver','vine',.365),
  metalItem('writ','Grave Writ',39,'bone','coal','script',.42),
  metalItem('citrine','Crypt Citrine',41,'coal','brass','glass',.305,3,[1.25,1.50]),
  metalItem('viper','Adder Skin',43,'moss','brass','scale',.42),
  metalItem('talon','Raptor Ring',45,'coal','silver','quill',.325),
  originalMetal('domani','Domani',47),
  metalItem('lacework','Catacomb Tracery',49,'night','silver','chapel',.41),
  metalItem('seal','Black Wax Seal',51,'coal','wine','script',.39,14,[1.29,1.46]),
  metalItem('urn','Cinerary Ring',53,'coal','copper','urn',.43),
  metalItem('rime','Rime Seal',55,'silver','iron','scale',.34,0,[1.32,1.52]),
  metalItem('confessor','Confessor’s Band',57,'wine','bone','lancet',.38),
  metalItem('ivy','Grave Ivy',59,'moss','brass','vine',.32,1,[1.18,1.62]),
  metalItem('choirstall','Choir Stall',61,'brass','gold','glass',.405),
  metalItem('crown','Crown of Ivory',63,'iron','bone','hook',.31,13,[1.62,1.45]),
  metalItem('scarab','King of Dust',65,'coal','copper','scale',.42,4,[1.47,1.68]),
  metalItem('ossicle','Widow’s Fans',67,'coal','bone','fan',.36),
  metalItem('garnet','Garnet Claw',69,'iron','silver','fang',.325,15,[1.32,1.63]),
  originalMetal('vesper','Vesper',71),
  metalItem('blooddrop','Last Offering',73,'wine','silver','chapel',.39,2,[1.27,1.72]),
  metalItem('jade','Jade Coil',75,'moss','gold','twist',.29,16,[1.53,1.65]),
  metalItem('moonstone','Pale Conjunction',77,'night','silver','drape',.31,5,[1.51,1.70]),
  metalItem('mask','Mask of Lament',79,'coal','bone','lancet',.415,17,[1.30,1.76]),
  metalItem('beholder','The Waking Eye',81,'auric','claret','hook',.38,6,[1.74,1.47],'crown'),
  metalItem('skull','Ivory Pretender',83,'sepulchre','ivory','lancet',.42,7,[1.40,1.78],'mask'),
  metalItem('ravenwing','Wings of Midnight',85,'abyss','pearl','quill',.35,8,[1.91,1.51],'talon'),
  metalItem('ransom','The Last Ransom',87,'claret','pearl','fang',.39,18,[1.49,1.73],'garnet'),
  metalItem('rift','The Wound Between',89,'abyss','heather','slit',.41,19,[1.29,1.79],'quartz'),
  metalItem('saint','Our Lady of Rain',91,'pearl','sepulchre','drape',.395,20,[1.33,1.79],'braid'),
  metalItem('blackwidow','Mother of Venom',93,'sepulchre','claret','fan',.39,21,[1.67,1.73],'ossicle'),
  metalItem('cagedflame','Cold Vigil',95,'spectre','pearl','chapel',.425,22,[1.43,1.80],'lacework'),
  metalItem('corvid','First Carrion',97,'ivory','claret','quill',.395,23,[1.47,1.77],'talon'),
  metalItem('redglass','The Bleeding Choir',100,'claret','auric','glass',.43,24,[1.49,1.81],'choirstall')
];
const lootCuffs=[
  metalItem('manacle','Iron Cuff',1,'iron','coal','plain',.405),
  metalItem('hide','Tanner’s Due',3,'hide','bone','lace',.53),
  metalItem('rivets','Gatekeeper',5,'coal','brass','stud',.59),
  metalItem('tongs','Smith’s Bracer',7,'iron','copper','hammer',.54),
  metalItem('buckle','Double Shackle',9,'coal','silver','clasp',.585),
  metalItem('gallows','Gallows Rope',11,'hide','brass','twist',.325),
  metalItem('lock','Gaoler’s Lock',13,'coal','iron','stud',.5,9,[1.34,1.30]),
  metalItem('scar','Sutured Hide',15,'hide','silver','stitch',.59),
  metalItem('fetters','Prison Chain',17,'iron','coal','chain',.405),
  metalItem('boneclasp','Hound’s Collar',19,'hide','bone','lace',.56,10,[1.61,1.33]),
  metalItem('choirpipe','Organ Pipes',21,'brass','gold','reeds',.44),
  metalItem('cross','Copper Grave Cross',23,'copper','iron','hammer',.55,11,[1.37,1.54]),
  metalItem('portcullis','Portcullis',25,'coal','iron','slit',.635),
  metalItem('cowl','Weeping Cowl',27,'night','silver','drape',.53),
  metalItem('gaze','Barbed Eye',29,'iron','coal','hook',.5,12,[1.74,1.40]),
  metalItem('sinner','Sinner’s Collar',31,'wine','bone','bead',.475),
  metalItem('pike','Pike Teeth',33,'hide','bone','fang',.545),
  metalItem('wolf','Winter Maw',35,'iron','silver','quill',.52,0,[1.77,1.51]),
  metalItem('vines','Vines of Mourning',37,'coal','moss','vine',.475),
  metalItem('scale','Addermail',39,'moss','iron','scale',.6),
  metalItem('catechism','Funeral Script',41,'bone','wine','script',.61),
  metalItem('obsidian','Nightbriar',43,'moss','iron','hook',.47,1,[1.65,1.60]),
  metalItem('quills','Black Pinions',45,'coal','silver','quill',.58),
  metalItem('urnwall','Ash Niches',47,'iron','brass','urn',.645),
  metalItem('jaw','Ivory Jaw',49,'coal','bone','fang',.59,13,[1.69,1.49]),
  metalItem('glasswork','Votive Glass',51,'night','brass','glass',.605),
  metalItem('gate','Verdigris Gate',53,'moss','brass','slit',.615,14,[1.35,1.61]),
  metalItem('chapel','Chapel of Ash',55,'night','bone','chapel',.64),
  metalItem('bat','Vesper Bell',57,'wine','silver','chapel',.54,2,[1.97,1.45]),
  metalItem('vow','Vow of Silence',59,'silver','coal','lancet',.63),
  metalItem('feathers','Raven’s Heart',61,'coal','wine','quill',.53,15,[1.87,1.49]),
  metalItem('barbs','Widow’s Hooks',63,'wine','iron','hook',.48),
  metalItem('serpent','Deepwater Coil',65,'moss','gold','twist',.56,3,[1.63,1.57]),
  originalMetal('cuff','Reliquary Cuff',67),
  metalItem('scallop','Pilgrim’s Shell',69,'silver','brass','fan',.59),
  metalItem('wings','Severed Wings',71,'iron','silver','fan',.5,16,[1.95,1.41]),
  metalItem('apse','Choir Screen',73,'coal','gold','grate',.615),
  metalItem('silkmoth','Violet Shroud',75,'night','silver','vine',.44,5,[1.95,1.53]),
  metalItem('cathedral','Red Basilica',77,'coal','wine','stud',.66,4,[1.49,1.79]),
  metalItem('fingerbone','Martyr’s Finger',79,'wine','bone','urn',.615,17,[1.37,1.74]),
  metalItem('reliquary','Bones of the Saint',81,'ivory','auric','urn',.66,6,[1.45,1.78],'fingerbone'),
  metalItem('eclipse','The Blackened Hour',83,'sepulchre','auric','grate',.57,7,[1.58,1.58],'apse'),
  metalItem('dragons','Twin Sovereigns',85,'auric','abyss','scale',.62,8,[1.93,1.71],'scale'),
  metalItem('snakebite','The Usurper',87,'verdigris','auric','twist',.53,18,[1.71,1.68],'serpent'),
  metalItem('mourner','Her Last Witness',89,'pearl','abyss','drape',.61,19,[1.40,1.72],'cowl'),
  metalItem('gargoyle','Grin of the Spire',91,'sepulchre','claret','slit',.635,20,[1.91,1.64],'gate'),
  metalItem('censer','Incense of Oblivion',93,'heather','auric','bead',.55,21,[1.53,1.73],'sinner'),
  metalItem('spiderqueen','Queen of the Brood',95,'ivory','claret','hook',.59,22,[1.70,1.69],'barbs'),
  metalItem('blackheart','Heart of the Fallen',97,'claret','pearl','fan',.565,23,[1.97,1.46],'wings'),
  metalItem('lantern','Light for the Dead',100,'sepulchre','spectre','chapel',.665,24,[1.64,1.79],'chapel')
];

// Four values per material: undercut, tarnish, rubbed metal and exposed edge.
const metalTones={
  iron:['#201b24','#4c454b','#837e80','#c7c3bb'],
  coal:['#14101b','#2d2736','#4d4657','#897e91'],
  brass:['#2c1721','#67402c','#aa7549','#ecc881'],
  copper:['#2b1620','#703a31','#ba6845','#f5ae77'],
  silver:['#221d29','#504858','#aa9e9c','#f1e4cc'],
  gold:['#391a1c','#875124','#cc8e43','#ffdb87'],
  moss:['#0d161c','#244039','#457165','#94b496'],
  wine:['#200e18','#541725','#93323e','#de9279'],
  night:['#151226','#342b53','#574b81','#a094ce'],
  bone:['#34222c','#756053','#c5b18c','#f2dfb6'],
  hide:['#210f18','#401d1e','#753d2c','#a26646'],
  // Fixed finishes on the named legendary pieces.
  auric:['#30101e','#8d4528','#eda647','#ffdf9a'],
  claret:['#190d17','#5f0e28','#ae2934','#fc9177'],
  sepulchre:['#100e19','#242035','#514456','#a69791'],
  ivory:['#29171f','#8a6351','#cab798','#fff2c7'],
  abyss:['#091023','#202048','#405297','#a9bdfa'],
  pearl:['#191830','#44435c','#a79da7','#fff8e4'],
  heather:['#251029','#592765','#9362b7','#e4c4fa'],
  spectre:['#0b1720','#1b484e','#58a4a4','#bcffd9'],
  verdigris:['#0f1822','#224337','#519671','#b6d778']
};

// Number of repeats over the visible half cylinder and the relief on each
// edge. A pointed hem, a deep scallop and a straight welt all share a fit.
const metalProfiles={
  scale:[6,.04,.22],chapel:[7,.32,0],hook:[4,.39,.09],drape:[4,0,.33],
  fang:[5,-.06,.39],quill:[5,.18,.25],chain:[4,-.17,-.17],stud:[5,.07,.07],
  fan:[4,.34,.08],lancet:[5,.24,.23],slit:[6,.18,.18],glass:[4,.17,.17],
  urn:[5,.12,.08],bead:[6,.10,.10],vine:[5,.15,.15],grate:[5,.25,.04]
};

// The caller has already clipped the registered drawing, translated to the
// shank, rotated the bone toward -Y and scaled the context by the radius.
function paintMetal(ctx,design,f,right,cuff,heads){
  if(f.hidden||!design.motif)return;
  const {motif,half:h}=design, body=metalTones[design.metal], trim=metalTones[design.inlay];
  const roll=f.roll*Math.PI/180, tilt=f.tilt*Math.PI/180;
  const co=Math.cos(tilt), si=Math.sin(tilt), limit=Math.PI*.5;
  const ink='#170f1c', line=cuff ? .026:.048, n=cuff?48:32;
  // Broad steps of value with a warm key and a cold sliver of reflected light.
  function sheen(p){
    const g=ctx.createLinearGradient(right?1:-1,0,right?-1:1,0);
    for(const [x,col] of [[0,p[0]],[.05,right?'#996fa6':'#63988b'],[.11,p[1]],
      [.3,p[2]],[.38,p[2]],[.4,p[3]],[.46,p[3]],[.53,p[2]],[.65,p[1]],
      [.76,p[1]],[.88,p[2]],[.98,p[0]]])g.addColorStop(x,col);
    return g;
  }
  const main=sheen(body), edge=sheen(trim);
  const profile=metalProfiles[motif];
  // Unit ribbons and panels share a local cylinder. Clamp at the silhouette
  // so an engraved stroke on the back cannot fold across the front.
  function point(a,b,r=1.05){
    a=Math.max(-limit,Math.min(limit,a));
    return [r*Math.sin(a),r*si*Math.cos(a)+b*h*co];
  }
  function inkPath(vertices,color,weight=0){
    ctx.beginPath();
    for(const v of vertices)ctx.lineTo(...v);
    if(weight){ctx.lineWidth=weight;ctx.strokeStyle=color;ctx.stroke()}
    else{ctx.closePath();ctx.fillStyle=color;ctx.fill()}
  }
  function panel(path,color,weight=0){
    if(!weight||path.every(v=>Math.abs(v[0])<limit)){
      inkPath(path.map(([a,b])=>point(a,b)),color,weight);
      return;
    }
    // Clip the line while it still lies on the unrolled band. Clamping a
    // stroke to the outermost texel would leave a bright line on its side.
    ctx.beginPath();
    for(let i=1;i<path.length;i++){
      const [x,y]=path[i-1],[u,v]=path[i];
      if(Math.min(x,u)>=limit||Math.max(x,u)<=-limit)continue;
      const cut=(a,b)=>Math.abs(a)<limit?point(a,b):
        point(Math.sign(a)*limit,y+(Math.sign(a)*limit-x)*(v-y)/(u-x));
      if(i===1||Math.abs(x)>=limit)ctx.moveTo(...cut(x,y));
      ctx.lineTo(...cut(u,v));
    }
    ctx.lineWidth=weight;ctx.strokeStyle=color;ctx.stroke();
  }
  // Reuse a single silhouette for the contact shadow, metal and edging.
  const contour=[];
  for(let i=0;i<=n;i++){
    const a=i*Math.PI/n-limit;
    let peak=0;
    if(profile){
      const theta=(a-roll)*profile[0]*2;
      peak=1-Math.abs(Math.atan2(Math.sin(theta),Math.cos(theta)))/Math.PI;
    }
    contour.push([Math.sin(a),si*Math.cos(a),1+peak*(profile?.[1]||0),1+peak*(profile?.[2]||0)]);
  }
  function ribbon(lo,hi,color,r=1.05){
    const path=[];
    for(const b of [lo,hi]){
      const reverse=b===hi;
      for(let i=0;i<=n;i++){
        const [x,y,top,bottom]=contour[reverse?n-i:i];
        path.push([x*r,y*r+b*h*co*(b<0?top:bottom)]);
      }
    }
    if(color)inkPath(path,color);
    else{
      ctx.beginPath();
      for(const v of path)ctx.lineTo(...v);
      ctx.closePath();
      ctx.clip();
    }
  }
  function boss(a,b,w){
    if(Math.abs(a)>=limit)return;
    const [x,y]=point(a,b,1.08), rw=w*Math.cos(a), rh=w*co;
    ctx.beginPath();
    ctx.ellipse(x,y,rw,rh,0,0,Math.PI*2);
    ctx.fillStyle=ink;ctx.fill();
    inkPath([[x-rw*.8,y],[x,y-rh*.86],[x+rw*.8,y],[x,y+rh*.8]],edge);
    inkPath([[x-rw*.8,y],[x,y-rh*.86],[x+rw*.36,y-rh*.51]],trim[3]);
  }
  function repeat(count,offset,fn){
    const step=Math.PI/count;
    let a=((roll+limit+step*offset)%step+step)%step-limit;
    if(a>-limit+step*.5)a-=step;
    for(;a<limit+step*.5;a+=step)if(a>=-limit-step*.5)fn(a,step*.5);
  }
  // Two loose straps leave real skin between the clasps.
  if(motif==='clasp'){
    for(const d of [-1,1]){
      ribbon(.65*d-.39,.65*d+.44,'#1a0d1dbf',1.024);
      ribbon(.65*d-.37,.65*d+.37,ink,1.063);
      ribbon(.65*d-.28,.65*d+.28,main);
      ribbon(.65*d-.19,.65*d-.10,body[3]);
    }
    repeat(cuff?4:3,0,(a,w)=>{
      const t=w*.41;
      const plate=[[a-t,-.83],[a+t,-.86],[a+t*.58,0],[a+t,.91],[a-t,.91],[a-.54*t,.04]];
      panel(plate,edge);panel([...plate,plate[0]],ink,line);
      panel(plate.slice(0,2),trim[3],line);
      for(const d of [-1,1])boss(a,d*.61,.083);
    });
    return;
  }
  ribbon(-1.06,1.24,'#1c0c1e63',1.012);
  ribbon(-1,1.12,'#180d1dd9',1.035);
  ribbon(-1,1,ink,1.06);
  ribbon(-.91,.91,main);
  if(!['plain','hammer','twist','reeds','script','stitch'].includes(motif))ribbon(-.75,.75,'#160d2068');
  ctx.save();
  ribbon(-.96,.96,null,1.052);
  switch(motif){
    case 'plain':
      ribbon(-.85,-.54,'#efe3bb42');
      ribbon(.57,.84,'#130d1d8f');
      break;
    case 'hammer':
      repeat(cuff?6:5,0,(a,w)=>{
        panel([[a-w,-.84],[a-w*.4,-.79],[a+w,.91],[a-w*.65,.82]],'#1b112133');
        panel([[a-w,-.74],[a-w,.75]],body[0],line);
        panel([[a-w+.045,-.69],[a-w+.045,.33]],body[3],line*.58);
        if(cuff){boss(a,-.52,.092);boss(a,.52,.092)}
      });
      break;
    case 'reeds':
      for(const d of [-1,1]){
        ribbon(.34*d-.135,.34*d+.135,ink);
        ribbon(.56*d-.046,.56*d+.046,body[3]);
      }
      ribbon(-.16,.16,edge);
      break;
    case 'stud':
      repeat(cuff?7:5,0,(a,w)=>{
        panel([[a-w,-.69],[a+w,-.69],[a+.62*w,.68],[a-.85*w,.68]],main);
        panel([[a-w,-.68],[a-.85*w,.65],[a+.62*w,.65]],ink,line);
        boss(a,0,cuff ? .153:.174);
        if(cuff)boss(a-w,.73,.067);
      });
      break;
    case 'lace':
      repeat(6,0,(a,w)=>{
        panel([[a-w,-.76],[a+w,.72]],ink,.13);
        panel([[a-w,-.78],[a+w,.69]],body[2],.067);
        for(const d of [-1,1]){
          panel([[a+w*.63,d*.69],[a-w*.35,d*.4]],ink,.07);
          panel([[a+w*.66,d*.65],[a-w*.24,d*.42]],edge,.04);
        }
      });
      break;
    case 'scale':
      for(let j=cuff?1:0;j>=0;j--){
        const top=j===0?-.8:-.2, bottom=cuff&&j===0 ? .31:.87;
        repeat(6,j*.5,(a,w)=>{
          const p=[[a-w,top],[a+w,top],[a+.79*w,bottom-.29],[a,bottom],[a-.79*w,bottom-.29]];
          panel(p,main);
          panel([p[1],p[2],p[3],[a-.17*w,top+.11]],'#100d1e87');
          panel([p[4],p[3],p[2]],ink,line*3);
          panel([p[4],p[3],p[2]],edge,line*1.41);
          panel([p[4],p[3]],trim[3],line*.71);
          panel([[a-.53*w,top+.18],[a-.02*w,top+.07],[a-.35*w,bottom-.42]],'#fff4bd75');
        });
      }
      break;
    case 'chapel':
      repeat(7,0,(a,w)=>{
        const arch=[[a-w,.75],[a-w,-.16],[a,-.9],[a+w,-.16],[a+w,.75]];
        panel(arch,ink);panel(arch,edge,line*1.85);
        panel([[a-w*.65,.66],[a-w*.65,-.08],[a,-.58]],trim[2],line*.74);
        if(cuff){
          panel([[a,.59],[a,-.09]],edge,line);
          panel([[a-.058,.16],[a+.058,.16]],edge,line);
        }
      });
      break;
    case 'vine':
      repeat(5,0,(a,w)=>{
        for(const d of [-1,1]){
          const leaf=[[a-w,0],[a-.35*w,d*.62],[a+w,d*.74],[a+.62*w,d*.42],[a+.67*w,d*.21],[a-.10*w,d*.11]];
          panel(leaf,edge);
          panel(leaf.slice(0,3),trim[3],line*.75);
          panel([leaf[0],[a,d*.31],[a+.53*w,d*.53]],ink,line*.91);
        }
        boss(a-w,0,line*2.7);
      });
      break;
    case 'twist':
      ribbon(-.9,.9,ink);
      repeat(9,0,(a,w)=>{
        const coil=[[a-w,-.27],[a-.54*w,.28],[a+w,.78],[a+.52*w,.12],[a-.14*w,-.47],[a-w,-.83]];
        panel(coil,main);
        panel(coil.slice(2,5),edge,line*1.45);
        panel(coil.slice(0,3),'#230f1bcc',line);
        panel([coil[0],coil[3],coil[4]],'#fff0d67a');
      });
      break;
    case 'stitch':
      ribbon(-.16,.22,ink);
      ribbon(-.085,.024,body[1]);
      repeat(cuff?9:6,0,(a,w)=>{
        const seam=[[a-w*.23,-.52],[a+w*.35,.46]];
        panel(seam,ink,.128);
        panel(seam,edge,.068);
        for(const [x,y] of seam)boss(x,y,.056);
      });
      break;
    case 'chain':
      ribbon(-.82,.82,ink);
      repeat(4,0,(a,w)=>{
        const link=[[a-w*.55,-.56],[a+w*.51,-.56],[a+w*.79,0],[a+w*.56,.56],
          [a-w*.53,.56],[a-w*.79,0],[a-w*.55,-.56]];
        panel(link,main,.124);
        panel(link.slice(0,3),body[3],line);
        const tie=[[a+w*.39,-.06],[a+w*1.61,.12]];
        panel(tie,ink,.22);
        panel(tie,edge,.13);
        panel(tie,trim[3],line);
      });
      break;
    case 'drape':
      ribbon(-.65,.85,ink);
      repeat(4,0,(a,w)=>{
        for(const y of [.07,.65]){
          const swag=[[a-w,-.54],[a-.76*w,y*.44-.19],[a-.54*w,y-.14],[a,y],
            [a+.51*w,y-.14],[a+.79*w,y*.44-.2],[a+w,-.54]];
          panel(swag,body[1],line*2.7);
          panel(swag,edge,line*1.6);
          panel(swag.slice(1,4),trim[3],line*.6);
        }
        boss(a-w,-.45,.113);boss(a,.84,.081);
      });
      break;
    case 'slit':
      repeat(6,0,(a,w)=>{
        const arch=[[a-w,.68],[a-.65*w,-.47],[a,-.96],[a+.73*w,-.39],[a+w,.68],[a,.96]];
        panel(arch,main);
        panel([arch[2],arch[3],arch[4],arch[5],[a,.5]],'#1b11216f');
        panel([[a-.48*w,.04],[a,-.8],[a+.48*w,.03],[a,.85]],ink);
        panel([[a,.73],[a+.54*w,0],[a+.11*w,-.6]],edge,line);
      });
      break;
    case 'hook':
      ribbon(-.79,.72,ink);
      repeat(4,0,(a,w)=>{
        // A bent briar grows out of the shank and hooks back over itself.
        const tip=[[a-w,.16],[a-.48*w,-.06],[a-.26*w,-.5],[a-.31*w,-.84],
          [a-.47*w,-1.03],[a+.07*w,-.81],[a+.30*w,-.45],[a+.21*w,-.06],[a+w,.16]];
        panel(tip,edge);
        panel([tip[4],tip[5],tip[6],tip[7],[a-.03*w,-.42]],trim[1]);
        panel(tip.slice(0,5),trim[3],line*.77);
        const stem=[tip[0],[a-.45*w,.52],[a+.24*w,.39],tip[8]];
        panel(stem,main,.082);
        panel(stem.slice(1,3),trim[3],line*.59);
        panel([[a-.48*w,.53],[a-.19*w,.45],[a-.66*w,.93]],edge);
        if(cuff)boss(a+.51*w,.24,.063);
      });
      break;
    case 'bead':
      ribbon(-.62,.65,ink);
      ribbon(-.1,.07,main);
      repeat(6,0,(a,w)=>{
        boss(a,0,cuff ? .223:.169);
        boss(a+w,0,.074);
        if(cuff)for(const d of [-1,1])boss(a+w,d*.44,.054);
      });
      break;
    case 'fang':
      repeat(5,0,(a,w)=>{
        const tooth=[[a-w,-.44],[a-.6*w,-.65],[a+.69*w,-.56],[a+w,-.37],
          [a+.63*w,.6],[a,1.12],[a-.39*w,.89]];
        panel(tooth,edge);
        panel(tooth.slice(2,6),'#230f1b85');
        panel([tooth[0],tooth[6],tooth[5],tooth[4]],ink,line);
        panel([tooth[1],[a,.36],tooth[6]],trim[3],line*.6);
        if(cuff)boss(a,-.52,.083);
      });
      break;
    case 'script':
      ribbon(-.70,.69,main);
      repeat(cuff?8:6,0,(a,w)=>{
        const side=Math.round((a-roll)/(w*2))%2?-1:1;
        panel([[a-.6*w,-.31],[a,-.66],[a+.18*w,.58],[a-.29*w,.31]],trim[0],line*1.25);
        panel([[a+.66*w,-.42*side],[a-.41*w,.08],[a+.49*w,.26*side]],edge,line);
        panel([[a+w*.74,-.21],[a+w*.74,.37]],ink,line*.7);
      });
      break;
    case 'quill':
      repeat(5,0,(a,w)=>{
        const plume=[[a-w,-.3],[a-.12*w,-1.10],[a+.87*w,-.36],[a+.3*w,-.35],
          [a+.73*w,.07],[a+.35*w,.06],[a+.3*w,.36],[a-.05*w,1.07],[a-.86*w,.05]];
        panel(plume,edge);
        panel(plume.slice(1,8),'#140d209c');
        panel([plume[0],plume[1],plume[2]],trim[3],line*.77);
        panel([plume[7],plume[8],plume[0]],ink,line);
        panel([plume[1],[a,.08],plume[7]],body[1],line);
      });
      break;
    case 'urn':
      repeat(5,0,(a,w)=>{
        const cup=[[a-.7*w,-.52],[a+.69*w,-.52],[a+.39*w,.22],[a,.43],[a-.54*w,.16]];
        panel(cup,edge);panel(cup.slice(1,4),trim[1]);
        panel(cup.slice(0,2),trim[3],line);
        panel([[a-.44*w,.56],[a,.37],[a+.49*w,.57]],edge,line*1.52);
        panel([[a-w,-.5],[a-w,.46]],ink,line*1.9);
        if(cuff)boss(a,-.045,.085);
      });
      break;
    case 'lancet':
      repeat(5,0,(a,w)=>{
        const tomb=[[a-.9*w,-.24],[a,-1],[a+.89*w,-.22],[a+.58*w,.52],[a,.96],[a-.68*w,.36]];
        panel(tomb,ink);
        panel([...tomb,tomb[0]],edge,line*1.24);
        panel([[a,-.62],[a,.59]],edge,.071);
        panel([[a-w*.49,-.09],[a+w*.47,-.09]],edge,.059);
        if(cuff)boss(a,-.1,.084);
      });
      break;
    case 'glass':
      repeat(4,0,(a,w)=>{
        const pane=[[a-w,0],[a,-.97],[a+w,0],[a,.97]];
        panel(pane,ink);
        panel([pane[1],pane[2],pane[3]],main);
        panel([pane[0],pane[1],[a,.29]],edge);
        panel([...pane,pane[0]],ink,line*2.7);
        panel([...pane,pane[0]],edge,line*1.32);
        panel([pane[0],pane[1]],trim[3],line*.74);
        boss(a-w,0,.068);
      });
      break;
    case 'fan':
      repeat(4,0,(a,w)=>{
        for(const d of [-1,0,1]){
          const x=a+d*.62*w,t=Math.abs(d)*.46-1.11;
          const fin=[[a,.68],[x-w*.27,t+.07],[x,t],[x+w*.31,t+.13]];
          panel(fin,edge);
          panel([fin[0],fin[2],fin[3]],'#2513286b');
          panel(fin.slice(0,3),trim[3],line*.69);
        }
        boss(a,.61,.094);
      });
      break;
    case 'grate':
      repeat(5,0,(a,w)=>{
        const gate=[[a-w,.62],[a-w,-.29],[a,-1.03],[a+w,-.29],[a+w,.62]];
        panel(gate,ink);panel(gate,edge,line*2.34);
        for(const j of [-1,0,1]){
          const x=a+j*w*.46;
          panel([[x,.59],[x,-.75+.39*Math.abs(j)]],main,line*2.6);
          panel([[x,.51],[x,-.64+.39*Math.abs(j)]],body[3],line*.7);
        }
        boss(a,.03,.105);
      });
      break;
  }
  for(const d of [-1,1]){
    ribbon(d*.86-.05,d*.86+.05,motif==='hammer'||motif==='plain'?main:edge);
    ribbon(d*.94-.022,d*.94+.022,ink);
  }
  // Seed the hammered finish by design. Batching facets and chips keeps
  // the preview inexpensive while a fitted ring is dragged.
  let seed=0;
  for(const c of design.id)seed=Math.imul(seed,31)+c.charCodeAt(0)|0;
  const rand=()=>((seed=Math.imul(seed,1664525)+1013904223>>>0)/4294967296);
  for(const pigment of ['#180d222a','#ffe6b524']){
    ctx.beginPath();
    for(let i=0;i<(cuff?50:34);i++){
      const a=roll+rand()*2*Math.PI,b=1.95*rand()-.97;
      const t=Math.atan2(Math.sin(a),Math.cos(a)),w=rand()*.22+.04;
      if(Math.abs(t)>1.49)continue;
      ctx.moveTo(...point(t,b));
      ctx.lineTo(...point(t+w,b-.14));
      ctx.lineTo(...point(t+w*.67,b+.21));
      ctx.lineTo(...point(t-.04,b+.38));
      ctx.closePath();
    }
    ctx.fillStyle=pigment;
    ctx.fill();
  }
  for(const pigment of ['#180d2261','#ffe6b550']){
    ctx.beginPath();
    for(let i=0;i<(cuff?137:64);i++){
      const a=roll+rand()*2*Math.PI,b=1.83*rand()-.92;
      const t=Math.atan2(Math.sin(a),Math.cos(a)),w=rand()*.123+.018;
      if(Math.abs(t)>1.49)continue;
      ctx.moveTo(...point(t,b));
      ctx.lineTo(...point(t+w,b-.07));
      ctx.lineTo(...point(t+.017,b+.092));
      ctx.closePath();
    }
    ctx.fillStyle=pigment;
    ctx.fill();
  }
  ctx.restore();
  const facing=Math.cos(roll);
  if(design.head<0||facing<=.015)return;
  const art=heads[cuff?'cuffs':'rings'][design.head];
  const k=Math.min(design.span[0]/art.width,design.span[1]/art.height);
  const w=k*art.width,height=k*art.height;
  // A single rigid painted face on the cylinder's tangent plane. Across
  // the band it foreshortens and shears, along the finger it follows tilt.
  const [x,y]=point(roll,0,cuff?1.12:1.16);
  ctx.transform(facing,-si*Math.sin(roll),0,co,x,y);
  if(right)ctx.scale(-1,1);
  // Capture the same tangent used by the painted setting. A hidden or
  // back-facing stone returns no transform.
  const anchor=design.rarity==='legendary'?ctx.getTransform().scaleSelf(
    ...(design.id==='eclipse'?design.span:[w,height])):null;
  ctx.shadowColor='#160815df';
  ctx.shadowBlur=1.5;
  ctx.shadowOffsetY=Math.max(1,f.radius*.065);
  // Reuse only the central stones of these two paintings. Their original
  // radial bezels are replaced by a plain stepped seat and a dark lip.
  if(design.id==='citrine'||design.id==='eclipse'){
    const diamond=design.id==='citrine',rx=design.span[0]*.5,ry=design.span[1]*.5;
    const sides=diamond?4:12, step=Math.PI*2/sides;
    function bevel(r){
      return Array.from({length:sides},(_,i)=>[rx*r*Math.sin(i*step),-ry*r*Math.cos(i*step)]);
    }
    const outer=bevel(1), lip=bevel(.72);
    inkPath(outer,ink);
    ctx.shadowColor='transparent';
    for(let i=0;i<sides;i++){
      const j=(i+1)%sides;
      const shade=Math.round((1+Math.cos((i+.5)*step+.45))*1.5);
      inkPath([outer[i],lip[i],lip[j],outer[j]],body[shade]);
      inkPath([outer[i],outer[j]],trim[shade],.036);
    }
    inkPath(lip,ink);
    const rim=bevel(.68);
    inkPath([...rim,rim[0]],edge,.053);
    // Chased foil and tiny folded prongs break the broad dark shoulders.
    const corners=bevel(.91), seat=bevel(.75);
    for(let i=0;i<sides;i++){
      const j=(i+1)%sides;
      inkPath([corners[i],corners[j]],trim[i%3===0?2:1],.025);
      inkPath([seat[i],seat[j]],body[0],.035);
      // Uneven wear along each bevel keeps the casting close to the paint.
      const abrasion=(t,r)=>[(outer[i][0]*(1-t)+outer[j][0]*t)*r,
        (outer[i][1]*(1-t)+outer[j][1]*t)*r];
      for(let chip=0;chip<(diamond?8:4);chip++){
        const t=rand()*.84,r=.78+rand()*.19;
        inkPath([abrasion(t,r),abrasion(t+.09,r-.05),abrasion(t+.08,r+.025)],
          chip%2?'#1e102597':'#ffe2a668');
      }
      if(!diamond&&i%2===0)continue;
      const [x,y]=corners[i], [u,v]=seat[i];
      const prong=[[x*.98,y*.98],[u+v*.11,v-u*.11],[u*.83,v*.83],[u-v*.11,v+u*.11]];
      inkPath(prong,trim[1]);inkPath(prong.slice(0,3),trim[3],.019);
    }
    ctx.beginPath();
    for(const v of bevel(.62))ctx.lineTo(...v);
    ctx.closePath();
    ctx.clip();
    const aw=rx*(diamond?2.54:2.79),ah=ry*(diamond?2.20:2.79);
    ctx.drawImage(art,-aw*.5,-ah*.5,aw,ah);
    return anchor;
  }
  ctx.drawImage(art,-w*.5,-height*.5,w,height);
  return anchor;
}
