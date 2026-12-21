// Append to the 25 existing clasp paintings. The spare panther (cell 4)
// reads too much like the black hounds on a moving wrist.
function readCuffLegends(source){
  return readJewelrySheet(source,[0,310,625,938,1254],[0,312,626,939,1254])
    .filter((_,cell)=>cell!==4);
}

lootCuffs.push(
  metalItem('kraken','Ransom of the Deep',81,'verdigris','pearl','twist',.58,25,[1.72,1.81],'serpent'),
  metalItem('starclaw','The Star Between',82,'abyss','ivory','lancet',.63,26,[1.84,1.82],'vow'),
  metalItem('hellhounds','The Three Hungers',84,'sepulchre','claret','lace',.56,27,[1.96,1.85],'boneclasp'),
  metalItem('borrowedhour','The Borrowed Hour',85,'claret','auric','glass',.605,28,[1.61,1.83],'glasswork'),
  metalItem('matins','Last Chord of Matins',86,'heather','auric','reeds',.48,29,[1.76,1.89],'choirpipe'),
  metalItem('porcelain','A Face on Loan',88,'pearl','spectre','drape',.53,30,[1.57,1.78],'cowl'),
  metalItem('scorpion','The Emperor’s Dose',89,'sepulchre','verdigris','hook',.5,31,[1.84,1.82],'gaze'),
  metalItem('pomegranate','Six Seeds Below',90,'claret','auric','vine',.475,32,[1.79,1.82],'vines'),
  metalItem('shipwreck','No Shore Awaits',92,'spectre','ivory','fan',.59,33,[1.92,1.86],'scallop'),
  metalItem('ammonite','Fossil of the First Tide',93,'pearl','heather','quill',.58,34,[1.71,1.80],'quills'),
  metalItem('scorchedabbey','Unhallowed Vespers',94,'sepulchre','auric','chapel',.64,35,[1.81,1.91],'chapel'),
  metalItem('blowfly','Feast of Carrion',96,'sepulchre','pearl','stitch',.59,36,[1.92,1.86],'scar'),
  metalItem('brazenbull','The Brazen Verdict',97,'verdigris','auric','stud',.59,37,[1.78,1.78],'rivets'),
  metalItem('wolftrap','Poacher’s Penance',98,'pearl','claret','fang',.59,38,[1.86,1.76],'jaw'),
  metalItem('toll','The Bell That Begs',100,'sepulchre','auric','chain',.48,39,[1.48,1.80],'fetters')
);
