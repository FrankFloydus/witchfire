// Append ringLegendA then ringLegendB after the original 25 heads.
// Cells are zero-based, in reading order. Preserve this order across saves.
const ringLegendSheets={
  ringLegendA:{
    rows:[0,314,627,939,1254],cols:[0,313,630,940,1254],
    // Leave out the second winged insect.
    omit:4
  },
  ringLegendB:{
    rows:[0,310,625,937,1254],cols:[0,300,616,943,1254],
    // The alternate lock plate is already represented in the cuffs.
    omit:6
  }
};
function readRingLegends(name,source){
  const {rows,cols,omit}=ringLegendSheets[name];
  return readJewelrySheet(source,rows,cols).filter((_,cell)=>cell!==omit);
}

// Each unique keeps the base ring's profile and shank width. Its painted
// setting uses local radii, independent of the finger, hand, pose and fit.
function ringLegend(id,name,level,baseId,metal,inlay,head,width,height){
  const base=lootRings.find(r=>r.id===baseId&&r.rarity==='base');
  if(!base?.motif)throw Error('Missing ring construction for '+id);
  return metalItem(id,name,level,metal,inlay,base.motif,base.half,head,[width,height],baseId);
}
lootRings.push(
  // ringLegendA
  ringLegend('whitehart','The Last Hart',72,'chaplet','verdigris','ivory',25,1.58,1.82),
  ringLegend('watchowl','The Sleepless Judge',86,'talon','sepulchre','pearl',26,1.63,1.71),
  ringLegend('vesperrose','Rose of the Scaffold',79,'ivy','claret','sepulchre',27,1.54,1.63),
  ringLegend('nacre','The Black Pearl',90,'moonstone','pearl','auric',28,1.57,1.56),
  ringLegend('fishbone','The Drowned Moon',52,'reed','ivory','spectre',29,1.62,1.65),
  ringLegend('graveclaw','Hand of the Pit',64,'thorns','claret','ivory',30,1.49,1.70),
  ringLegend('thornram','The Ember Ram',75,'bloodstone','sepulchre','auric',31,1.81,1.63),
  ringLegend('firstbite','First Thirst',66,'fang','claret','ivory',32,1.57,1.72),
  ringLegend('hornetqueen','Empress of Stings',96,'scarab','auric','sepulchre',33,1.72,1.68),
  ringLegend('swampking','The Mire King',78,'viper','verdigris','auric',34,1.62,1.52),
  ringLegend('deadroot','Roots of the Hollow',82,'writ','abyss','pearl',35,1.67,1.74),
  ringLegend('deathcap','Feast of Spores',48,'sutured','claret','ivory',36,1.61,1.71),
  ringLegend('crabclaw','Wreckers’ Tithe',61,'twine','auric','pearl',37,1.75,1.62),
  ringLegend('nightlily','The Last Lily',88,'ossicle','heather','auric',38,1.64,1.67),
  ringLegend('crowncobra','Heir to Venom',99,'jade','claret','auric',39,1.48,1.76),
  // ringLegendB
  ringLegend('deadmarshal','The Nameless Marshal',54,'nail','sepulchre','auric',40,1.34,1.69),
  ringLegend('violettomb','The Violet Tomb',85,'confessor','heather','ivory',41,1.42,1.76),
  ringLegend('crackedbell','The Thirteenth Toll',63,'amber','verdigris','auric',42,1.54,1.68),
  ringLegend('redscript','The Forbidden Leaf',80,'seal','claret','ivory',43,1.74,1.57),
  ringLegend('bloodknife','Price of Treason',92,'blooddrop','claret','pearl',44,1.45,1.80),
  ringLegend('thirstcup','The Empty Vow',87,'urn','auric','claret',45,1.44,1.71),
  ringLegend('plaguebeak','The Last Physician',56,'hematite','sepulchre','verdigris',46,1.58,1.66),
  ringLegend('marrowharp','Strings of Marrow',70,'wake','ivory','sepulchre',47,1.56,1.76),
  ringLegend('lastwick','The Last Wick',60,'rosary','sepulchre','ivory',48,1.42,1.73),
  ringLegend('rimecourt','The Frozen Court',95,'rime','abyss','pearl',49,1.63,1.76),
  ringLegend('oathfist','The Iron Oath',43,'ashband','sepulchre','auric',50,1.36,1.65),
  ringLegend('lastjudge','The Weight of Sin',74,'felon','claret','auric',51,1.41,1.78),
  ringLegend('grinningfool','The Laughing Heir',98,'mask','sepulchre','claret',52,1.67,1.75),
  ringLegend('cinderanvil','Anvil of the Damned',46,'penny','sepulchre','claret',53,1.73,1.48),
  ringLegend('ivoryquill','The Final Testament',76,'citrine','sepulchre','ivory',54,1.47,1.81)
);
