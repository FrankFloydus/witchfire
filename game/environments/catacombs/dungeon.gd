extends Node3D
## Stock rules and seed retain editable chambers. Other combinations assemble
## the same authored assets from the original two RNG streams.
const Profile := preload("res://framework/world/dungeon_profile.gd")
const AUTHORED_SEED := 7649
@export var extend_dungeon := true
@export var layout_seed := AUTHORED_SEED
@export var profile := Profile.new():
	set(value):
		profile = value if value else Profile.new()
const STEP := 4
const AXES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const Plan := preload("res://framework/world/dungeon_plan.gd")
const Chamber := preload("res://game/environments/catacombs/rooms/chamber.gd")
# Layout keys are independent of asset filenames.
const PIECE_SCENES := {
	"architecture/arch": "res://game/environments/catacombs/architecture/SCN_Architecture_Arch.tscn",
	"architecture/ashlar": "res://game/environments/catacombs/architecture/SCN_Architecture_Ashlar.tscn",
	"architecture/cage": "res://game/environments/catacombs/architecture/SCN_Architecture_Cage.tscn",
	"architecture/ossuary": "res://game/environments/catacombs/architecture/SCN_Architecture_Ossuary.tscn",
	"architecture/paving": "res://game/environments/catacombs/architecture/SCN_Architecture_Paving.tscn",
	"architecture/pier": "res://game/environments/catacombs/architecture/SCN_Architecture_Pier.tscn",
	"architecture/reliquary": "res://game/environments/catacombs/architecture/SCN_Architecture_Reliquary.tscn",
	"architecture/sconce": "res://game/environments/catacombs/architecture/SCN_Architecture_Sconce.tscn",
	"architecture/threshold": "res://game/environments/catacombs/architecture/SCN_Architecture_Threshold.tscn",
	"architecture/vault": "res://game/environments/catacombs/architecture/SCN_Architecture_Vault.tscn",
	"props/banner": "res://game/environments/catacombs/props/SCN_Prop_Banner.tscn",
	"props/barrel_and_jug": "res://game/environments/catacombs/props/SCN_Prop_BarrelAndJug.tscn",
	"props/candle_body": "res://game/environments/catacombs/props/SCN_Prop_CandleBody.tscn",
	"props/chains": "res://game/environments/catacombs/props/SCN_Prop_Chains.tscn",
	"props/contact_shadow": "res://game/environments/catacombs/props/SCN_Prop_ContactShadow.tscn",
	"props/effigy": "res://game/environments/catacombs/props/SCN_Prop_Effigy.tscn",
	"props/emerald_gate": "res://game/environments/catacombs/props/SCN_Prop_EmeraldGate.tscn",
	"props/flame": "res://game/environments/catacombs/props/SCN_Prop_Flame.tscn",
	"props/grate_glow": "res://game/environments/catacombs/props/SCN_Prop_GrateGlow.tscn",
	"props/runner": "res://game/environments/catacombs/props/SCN_Prop_Runner.tscn",
	"props/skulls": "res://game/environments/catacombs/props/SCN_Prop_Skulls.tscn",
	"../enemies/warden/warden": "res://game/characters/enemies/warden/SCN_Warden.tscn",
	"../enemies/cantor/cantor": "res://game/characters/enemies/cantor/SCN_Cantor.tscn",
}
var tiles := {}
var exit_tile := Vector2i(1000,1000)
var goal: Marker3D
var lamps := []
var _configured := false

func _uses_authored_layout() -> bool:
	if layout_seed != AUTHORED_SEED:
		return false
	# Compare the values, including edits made directly on the shared resource.
	var authored := Profile.new()
	for field in authored.get_script().get_script_property_list():
		if field.usage & PROPERTY_USAGE_STORAGE and profile.get(field.name) != authored.get(field.name):
			return false
	return true

func _enter_tree() -> void:
	if _configured: return
	_configured=true
	layout_seed=get_tree().get_meta(&"witchfire_seed",layout_seed)
	var plan := Plan.new(profile)
	plan.generate(layout_seed)
	for p in plan.tiles:
		if extend_dungeon or p==Vector2i.ZERO or plan.tiles[p].room==1:
			tiles[p]=true
	lamps=plan.lamps
	if not _uses_authored_layout():
		_assemble(plan)
	if not extend_dungeon:
		for node in $Wings.get_children(): node.free()
	else:
		exit_tile=plan.finish
		goal=$Wings.find_child("Goal",true,false) as Marker3D
	# Child markers are authoritative when artists move a baked fixture.
	var retained:={}
	for mark in find_children("Lamp*","Marker3D",true,false):
		if not mark.has_meta(&"lamp_index"): continue
		var idx:int=mark.get_meta(&"lamp_index")
		var pos:Vector3=mark.position+mark.get_parent().position
		lamps[idx].x=pos.x
		lamps[idx].y=pos.y
		lamps[idx].z=pos.z
		retained[idx]=true
	if not extend_dungeon:
		var subset:=[]
		for i in lamps.size():
			if retained.has(i):subset.append(lamps[i])
		lamps=subset

func _assemble(plan:RefCounted)->void:
	for child in get_children():child.free()
	var wings:=Node3D.new()
	wings.name="Wings"
	add_child(wings)
	var groups:={}
	for i in [-2,-1]+plan.rooms.keys():
		if not extend_dungeon and i not in [-2,1]:continue
		var section:Node3D
		if i<0:
			section=Node3D.new()
			section.name="Vestibule" if i==-2 else "Passages"
		else:
			var r:Dictionary=plan.rooms[i]
			section=Chamber.new()
			section.half_width=r.w
			section.half_depth=r.d
			section.position=Vector3(r.x*STEP,0,r.z*STEP)
			section.name="Entrance" if i==1 else "Chamber%d"%i
			section.set_meta(&"room_type",r.type)
		groups[i]=section
		if i in [-2,1]:add_child(section)
		else:wings.add_child(section)
	var library:={}
	var serial:=0
	for part in plan.pieces:
		if not groups.has(part.group): continue
		var section:Node3D=groups[part.group]
		var item:Node3D
		if part.path=="":
			item=Marker3D.new()
			if part.label.begins_with("Lamp"):
				item.set_meta(&"lamp_index",int(part.label.substr(4)))
		else:
			if not library.has(part.path):
				library[part.path]=load(PIECE_SCENES[part.path])
			item=library[part.path].instantiate()
		serial+=1
		item.name=part.label if part.label else str(item.name)+str(serial)
		item.position=part.position-section.position
		item.rotation.y=part.yaw
		item.scale=part.scale
		if part.has("phase"):item.set_meta(&"fire_seed",part.phase)
		section.add_child(item)

func cell(point:Vector3)->Vector2i:
	var p:=to_local(point)
	return Vector2i(floori(p.x/STEP+.5),floori(p.z/STEP+.5))
