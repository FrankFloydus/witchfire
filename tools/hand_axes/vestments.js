// The sheet and cell identify a painting. Their order fixes the saved IDs,
// independently of level sorting, display names and the currently worn dye.
const vestmentSheets={
  linen:['Wayfarer’s Shift','Chapel Linen','Mill Cloth','Winding Sheet','Novice Habit',
    'Pauper’s Pall','Pilgrim Smock','Vigil Robes','Almoner’s Coat'],
  hide:['Buckskin Wraps','Tanner’s Coat','Hide Bindings','Trapper’s Mantle','Rawhide Knots',
    'Boar Hide','Warden’s Jacket','Cured Leather','Mercenary Coat'],
  ash:['Ash Veil','Soot Rags','Burnt Shroud','Funeral Gauze','Cinder Wraps',
    'Charred Mantle','Spent Incense','Smouldering Weave','Pyre Cloth'],
  braid:['Roadside Braid','Sailor’s Knot','Belfry Cord','Marsh Rope','Votive Bands',
    'Knotted Vow','Widow’s Weave','Bellringer’s Coat','Binding Rites'],
  veil:['Lace Cowl','Mourner’s Mantle','Chalice Lace','Widow’s Veil','Bride’s Shroud',
    'Thistle Lace','Sepulchral Veil','Altar Lace','Vesper Mantilla'],
  hunt:['Hare Skin','Fox Mantle','Hound Fur','Tracker’s Coat','Lynx Pelt',
    'Wild Hunt','Winter Fleece','Wolf Mantle','Bear Hide'],
  quill:['Crow Quills','Owl Down','Rook Mantle','Kite Feathers','Starling Pinions',
    'Vulture’s Shroud','Shrike Plumage','Harpy Down','Heron Flight'],
  choircloth:['Choir Velvet','Hymnal Robes','Acolyte’s Cassock','Cantor’s Habit','Chancel Drape',
    'High Nave','Matins Vestment','Bishop’s Velvet','Cathedral Train'],
  penance:['Hermit’s Cord','Torn Penance','Scourge Bindings','Martyr’s Knots','Fasting Habit',
    'Confessor’s Rope','Sackcloth Oath','Flagellant’s Wraps','Absolution'],
  mail:['Riveted Shroud','Iron Mesh','Gravekeeper’s Mail','Siege Mantle','Jailer’s Links',
    'Chain Cassock','Watchtower Garb','Blacksmith’s Weave','Knight’s Pall'],
  briar:['Nettle Lace','Bramble Mantle','Barbed Shroud','Rose Thorns','Ivy Veil',
    'Hemlock Briars','Hawthorn Lace','Briar Chapel','Crown of Thorns'],
  brocade:['Silver Damask','Vine Brocade','Gilt Rosette','Spire Embroidery','Silken Aisle',
    'Pearl Filigree','Sanctuary Cloth','Royal Brocade','Coronation Robes'],
  relic:['Reliquary Cloth','Votive Inlay','Oracle’s Habit','Saint’s Shroud','Seal of Dust',
    'Shrine Vestment','Hallowed Pall','Ritual Mantle','Archon’s Regalia']
};
const vestmentCells=new Map();
const lootRobes=[];
function registerRobe(id,name,level,baseId=id){
  lootRobes.push({id,name,level,rarity:baseId===id?'base':'legendary',baseId});
}
registerRobe('ragged','Ragged Violet',1);
registerRobe('vespers','Crimson Vespers',35);
registerRobe('raven','Raven Mantle',47);
registerRobe('shroud','Penitent Shroud',17);
registerRobe('choir','Hollow Choir',56);
registerRobe('moth','Night Moth',31);
registerRobe('pelt','Fen Pelt',42);
registerRobe('ossuary','Ossuary',78,'vest79');
registerRobe('orrery','Orrery',96,'vest111');
for(const [sheet,names] of Object.entries(vestmentSheets)){
  names.forEach((name,cell)=>{
    const n=vestmentCells.size;
    const id='vest'+(n+1);
    vestmentCells.set(id,{sheet,cell});
    registerRobe(id,name,1+Math.round(99*n/116));
  });
}
// Each sheet starts at an explicit ID. F and I use only the upper pair.
// C already belongs to Ossuary and Orrery under their original IDs.
const legendaryVestments=[
  ['legendA',118,[
    ['The Martyrs’ Window',67,'choir'],['The Adder’s Vigil',85,'vest98'],
    ['The Weeping Saint',47,'vespers'],['Lunar Requiem',40,'moth']
  ]],
  ['legendB',122,[
    ['The Pale Rook',56,'raven'],['Censer of Sighs',100,'vest109'],
    ['Heart of Thorns',91,'vest99'],['The Widow’s Loom',61,'vest44']
  ]],
  ['legendD',126,[
    ['Winter’s Hunger',57,'vest53'],['The Furnace',86,'vest89'],
    ['The Last Sheaf',32,'vest7'],['Bell of the Drowned',45,'vest29']
  ]],
  ['legendE',130,[
    ['Royal Geode',97,'vest108'],['Taper of Vigils',69,'vest68'],
    ['The Open Eye',99,'vest111'],['The Forbidden Psalter',73,'vest65']
  ]],
  ['legendF',134,[
    ['Midnight Rose',87,'vest94'],['The Horned Moon',64,'vest51']
  ]],
  ['legendG',136,[
    ['Gargoyle of the Belfry',92,'vest87'],['The Unpardoned',82,'vest86'],
    ['Vesper Bat',52,'moth'],['The Final Hour',98,'vest110']
  ]],
  ['legendH',140,[
    ['Will-o’-the-Wisp',62,'vest43'],['The Worm King',88,'vest92'],
    ['Black Death',72,'vest60'],['The Sacristan',70,'vest70']
  ]],
  ['legendI',144,[
    ['Blood Reliquary',96,'vest109'],['The Pale Gate',90,'vest88']
  ]]
];
for(const [sheet,start,entries] of legendaryVestments){
  entries.forEach(([name,level,parent],cell)=>{
    const id='vest'+(start+cell);
    vestmentCells.set(id,{sheet,cell,count:2});
    registerRobe(id,name,level,parent);
  });
}
vestmentCells.set('ossuary',{sheet:'legendC',cell:0,count:2});
vestmentCells.set('orrery',{sheet:'legendC',cell:1,count:2});
const trialNames=lootRobes.map(r=>r.id).filter(id=>id!=='ragged'&&id!=='vespers');
const fixedRobes=new Set(lootRobes.filter(r=>r.rarity==='legendary').map(r=>r.id));
const isLegendaryRobe=id=>fixedRobes.has(id);
