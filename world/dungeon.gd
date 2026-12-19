extends Node3D
## The reference seed is baked into editable chamber scenes. Other seeds
## assemble the same authored assets from the original two RNG streams.
@export var extend_dungeon := true
@export var layout_seed := 7649
@export_range(0.0,1.0,0.01) var extra_routes := 0.42
const STEP := 4
const PITCH := 7
const AXES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const Plan := preload("res://world/layout/plan.gd")
const Chamber := preload("res://world/rooms/chamber.gd")
var tiles := {}
var exit_tile := Vector2i(1000,1000)
var goal: Marker3D
var lamps := []
var _configured := false

func _enter_tree() -> void:
	if _configured: return
	_configured=true
	layout_seed=get_tree().get_meta(&"witchfire_seed",layout_seed)
	var plan:=Plan.new()
	plan.generate(layout_seed,extra_routes)
	for p in plan.tiles:
		if extend_dungeon or p==Vector2i.ZERO or plan.tiles[p].room==1:
			tiles[p]=true
	lamps=plan.lamps
	if layout_seed!=7649 or not is_equal_approx(extra_routes,.42):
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
				library[part.path]=load(("res://world/"+part.path+".tscn").simplify_path())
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
