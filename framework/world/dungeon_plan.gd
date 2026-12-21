extends RefCounted
## Deterministic port of plan.js. Insertion order matters, including corridor
## bends and the random floor turns consumed while digging.
const Profile := preload("res://framework/world/dungeon_profile.gd")
const AXES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var profile: Profile
var state: int
var tiles := {}
var rooms := {}
var pillars := []
var monsters := []
var finish: Vector2i
var lamps := []
var pieces := []
var seed_value: int

func _init(rules: Profile = null) -> void:
	profile = rules if rules else Profile.new()

func roll() -> float:
	state = (state + 0x6d2b79f5) & 0xffffffff
	var x := ((state ^ (state >> 15)) * (state | 1)) & 0xffffffff
	x = (x ^ (x + (x ^ (x >> 7)) * (x | 61))) & 0xffffffff
	return float(x ^ (x >> 14)) / 4294967296.0

func dig(p: Vector2i, room := -1) -> void:
	if not tiles.has(p):
		tiles[p] = {room=room, walls=[], doors=[], styles=[], floor_turn=floori(roll()*4)}

func chamber(i: int) -> void:
	var first := i == 1
	var x := (i % 3 - 1)*7 + (0 if first else floori(roll()*3)-1)
	var z := -2-floori(i/3.0)*7-(floori(roll()*2) if i>=3 else 0)
	var w := 1 if first or roll() < profile.narrow_room_chance else 2
	var d := 1 if first or i < 3 or roll() < profile.shallow_room_chance else 2
	rooms[i] = {x=x,z=z,w=w,d=d,i=i,type=0 if first else 1+floori(roll()*3)}
	for j in range(-w,w+1):
		for k in range(-d,d+1):
			dig(Vector2i(x+j,z+k),i)

func connect_rooms(a: Dictionary,b: Dictionary) -> void:
	var p := Vector2i(a.x,a.z)
	if a.i+1==b.i:
		p.y+=floori(roll()*(a.d*2+1))-a.d
		var turn := floori((a.x+a.w+b.x-b.w)*.5+.5)
		var end: int = b.z+floori(roll()*(b.d*2+1))-b.d
		while p.x<turn:
			p.x+=1
			dig(p)
		while p.y!=end:
			p.y+=signi(end-p.y)
			dig(p)
		while p.x<b.x:
			p.x+=1
			dig(p)
	else:
		if a.i!=1:
			p.x+=floori(roll()*(a.w*2+1))-a.w
		var turn := floori((a.z-a.d+b.z+b.d)*.5+.5)
		var end: int = b.x+floori(roll()*(b.w*2+1))-b.w
		while p.y>turn:
			p.y-=1
			dig(p)
		while p.x!=end:
			p.x+=signi(end-p.x)
			dig(p)
		while p.y>b.z:
			p.y-=1
			dig(p)

func style(p: Vector2i,t: Dictionary,d: int) -> String:
	if p==finish and d==0: return "gate"
	if p==Vector2i.ZERO: return "grate" if d==2 else "torch"
	if t.room==1:
		if d==2: return "banner"
		if d==0: return "ossuary" if p.x!=0 else "grate"
		if p.y==-2 or (p.x!=0 and p.y==-3): return "torch"
	if t.room>=0:
		var r: Dictionary=rooms[t.room]
		if r.type==2 and d%2==1 and p.y!=r.z: return "ossuary"
		if (d%2==0 and p.x==r.x) or (d%2==1 and p.y==r.z):
			return "grate" if r.type==2 else "torch"
	elif (p.x+p.y)%3==0:
		return "torch" if d==t.walls[0] else "chains"
	var f:=roll()
	for pair in [[.17,"banner"],[.34,"chains"],[.46,"grate"],[.62,"relic"],[.7,"torch"],[.84,"ossuary"]]:
		if f<pair[0]: return pair[1]
	return "stone"

func generate(number: int, extra_routes := profile.extra_routes) -> void:
	seed_value=number
	state=number & 0xffffffff
	var remain := [0,2,3,4,5,6,7,8]
	remain.erase([0,2,6,8][floori(roll()*4)])
	chamber(1)
	for i in remain: chamber(i)
	rooms.sort()
	dig(Vector2i.ZERO)
	var links := []
	for i in rooms:
		for d in [1,3]:
			if d==1 and i%3==2: continue
			if rooms.has(i+d): links.append({a=i,b=i+d,weight=roll(),used=false})
	links.sort_custom(func(a,b):return a.weight<b.weight)
	while not remain.is_empty():
		for e in links:
			if remain.has(e.a)!=remain.has(e.b):
				connect_rooms(rooms[e.a],rooms[e.b])
				e.used=true
				remain.erase(e.a)
				remain.erase(e.b)
				break
	for e in links:
		if not e.used and roll()<extra_routes: connect_rooms(rooms[e.a],rooms[e.b])
	var queue: Array[Vector2i]=[Vector2i.ZERO]
	var dist:={Vector2i.ZERO:0}
	while not queue.is_empty():
		var p: Vector2i=queue.pop_front()
		for delta: Vector2i in AXES:
			var n:=p+delta
			if tiles.has(n) and not dist.has(n):
				dist[n]=dist[p]+1
				queue.append(n)
	var best:=-1
	var final_room:=-1
	for r in rooms.values():
		var length: int=dist[Vector2i(r.x,r.z)]
		if r.i>=6 and length>best:
			best=length
			final_room=r.i
			finish=Vector2i(r.x,r.z-r.d)
	for p: Vector2i in tiles:
		var t: Dictionary=tiles[p]
		for d in 4:
			var n: Vector2i=p+AXES[d]
			if not tiles.has(n): t.walls.append(d)
			elif t.room>=0 and tiles[n].room<0: t.doors.append(d)
		for d in t.walls: t.styles.append(style(p,t,d))
	for p: Vector2i in tiles:
		if not (tiles.has(p+Vector2i.RIGHT) and tiles.has(p+Vector2i.DOWN) and tiles.has(p+Vector2i.ONE)): continue
		var i: int=tiles[p].room
		if i >= 0 and rooms[i].type == 3 and roll() < profile.pillar_omission_chance: continue
		pillars.append(p)
	for r in rooms.values():
		if r.i==1:
			var side:=1 if number%2!=0 else -1
			# Consume both positions even when a slot is empty so later rooms stay stable.
			var warden := ["warden", -side * (.83 + .14 * roll()), -6.12 - roll() * .72, 1]
			var cantor := ["cantor", side * (.94 + .21 * roll()), -8.68 - roll() * .61, 1]
			if profile.spawn_warden: monsters.append(warden)
			if profile.spawn_cantor: monsters.append(cantor)
		else:
			var kind := "warden" if roll() < profile.warden_chance else "cantor"
			monsters.append([kind,r.x*4,r.z*4,r.i])
			if roll() < profile.pair_chance or (profile.always_pair_at_exit and r.i == final_room):
				monsters.append(["cantor" if kind=="warden" else "warden",r.x*4+(4 if roll()>.5 else -4),r.z*4-2.7,r.i])
	decorate()

# All decoration draws use the separate hall stream. A candle consumes
# both a height and an animation phase before the next candle is sampled.
var group:int
func put(path:String,pos:Vector3,yaw:=0.,scale:=Vector3.ONE,label:="")->void:
	pieces.append({group=group,path=path,position=pos,yaw=yaw,scale=scale,label=label})
func lamp(p:Vector3,radius:float,color:Vector3,phase:Variant=null,priority:=0.)->void:
	var data:={x=p.x,y=p.y,z=p.z,range=radius,rgb=color}
	if phase!=null: data.seed=phase
	if priority>0: data.priority=priority
	put("",p,0,Vector3.ONE,"Lamp%03d"%lamps.size())
	lamps.append(data)
func candle(p:Vector3,h:float,angle:float)->void:
	put("props/candle_body",p,angle,Vector3.ONE*(h/.505))
	pieces[-1].phase=8*roll()
func candles(p:Vector3,angle:float,s:=1.)->void:
	var axis:=Vector3(cos(angle),0,-sin(angle))
	for v in [[-.31,.32],[.008,.52],[.24,.26]]:
		var h:float=(v[1]+roll()*.085)*s
		candle(p+axis*v[0]*s,h,angle)
	lamp(p+Vector3.UP*.43,3.6,Vector3(2.13,.77,.24),roll()*7)
func torch(pos:Vector3,flame:Vector3,angle:float,size:float)->void:
	put("architecture/sconce",pos,angle)
	put("props/flame",flame,0,Vector3.ONE*size)
	var phase:=8*roll()
	pieces[-1].phase=phase
	lamp(flame+Vector3.UP*.13,6.7,Vector3(5.6,2.22,.63),phase)
func decorate()->void:
	state=(seed_value+342)&0xffffffff
	for p:Vector2i in tiles:
		var t:Dictionary=tiles[p]
		group=-2 if p==Vector2i.ZERO else t.room
		var center:=Vector3(p.x*4,0,p.y*4)
		put("architecture/paving",center,t.floor_turn*PI*.5)
		put("architecture/vault",center)
		for d in t.doors:
			put("architecture/arch",center+Vector3(AXES[d].x*2,0,AXES[d].y*2),-PI*.5*d)
		for j in t.walls.size():
			var d:int=t.walls[j]
			var kind:String=t.styles[j]
			var axis:=Vector3(AXES[d].x,0,AXES[d].y)
			var pos:=center+axis*2
			var angle:=-PI*.5*d
			put("architecture/ossuary" if kind=="ossuary" else "architecture/ashlar",pos,angle)
			match kind:
				"gate":
					put("architecture/threshold",pos,angle)
					put("props/emerald_gate",pos,angle)
					lamp(pos-axis*.81+Vector3.UP*1.75,6.2,Vector3(.16,6.6,5.2))
					put("",pos-axis*.58,0,Vector3.ONE,"Goal")
				"grate":
					put("architecture/cage",pos,angle)
					put("props/grate_glow",pos,angle)
					lamp(pos-axis*.84+Vector3.UP*1.54,4.7,Vector3(.14,1.24,2.05))
				"torch":
					torch(pos,pos-axis*.48+Vector3.UP*1.73,angle,.69)
				"banner","chains":
					put("props/"+kind,pos,angle)
				"relic":
					put("architecture/reliquary",pos,angle)
					if roll()<.54:
						candles(pos-axis*.42+Vector3.UP*.902,angle)
					else:
						put("props/effigy",pos-axis*.41+Vector3.UP*.86978,angle)
						var anchor:=pos-axis*.415
						put("props/contact_shadow",anchor+Vector3.UP*.904,0,Vector3(.99,1,.96))
						for s in [-1,1]:
							candle(anchor+Vector3(cos(angle)*s*.609,.685,-sin(angle)*s*.609),.29 if s>0 else .391,angle)
						lamp(pos-axis*.995+Vector3.UP*1.142,3.74,Vector3(2.24,1.22,.47),pos.x+pos.z)
			if kind in ["stone","banner","chains"]:
				var f:=roll()
				if f<.30 or (t.room==1 and kind=="banner"):
					put("props/skulls",pos-axis*.62+Vector3.UP*.01,angle)
				elif f<.51:
					put("props/barrel_and_jug",pos-axis*.81,angle)
	for p:Vector2i in pillars:
		group=tiles[p].room
		var pos:=Vector3(p.x*4+2,0,p.y*4+2)
		put("architecture/pier",pos)
		put("props/contact_shadow",pos+Vector3.UP*.006,0,Vector3(2.12,1,2.12))
	for r in rooms.values():
		group=r.i
		var center:=Vector3(r.x*4,0,r.z*4)
		var color:=Vector3(.55,1.87,1.25) if r.type==2 else (Vector3(2.37,.57,.29) if r.type==1 else Vector3(.63,2.58,4.35))
		lamp(center+Vector3.UP*3.42,9.1,color,null,1.45)
		if r.i==1 or r.type==1:
			put("props/runner",center+Vector3(0,0,2.54 if r.i==1 else 0))
		if r.i==1:
			for s in [-1,1]:
				torch(Vector3(2*s,0,-5.73),Vector3(2*s,1.73,-5.24),0,.655)
				candles(Vector3(s*2.52,.014,-5.46),s*-.17,1.05)
				candles(Vector3(s*1.46,.014,-13.41),.03,1.29)
	for m in monsters:
		group=m[3]
		put("../enemies/%s/%s"%[m[0],m[0]],Vector3(m[1],0,m[2]),0,Vector3.ONE,m[0].capitalize())
