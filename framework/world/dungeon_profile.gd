extends Resource
## Script defaults describe the rooms saved in SCN_Dungeon for seed 7649.
## Edit GEN_Dungeon to generate a different layout or encounter on entry.

@export_group("Layout")
## Chance to dig each optional connection after joining all rooms.
@export_range(0.0, 1.0, 0.01) var extra_routes := 0.42
## Three tiles wide instead of five. The entrance is always three tiles wide.
@export_range(0.0, 1.0, 0.01) var narrow_room_chance := 0.52
## Three tiles deep instead of five. The first row is always three tiles deep.
@export_range(0.0, 1.0, 0.01) var shallow_room_chance := 0.60
## Only the blue chambers (room type 3) can omit interior pillars.
@export_range(0.0, 1.0, 0.01) var pillar_omission_chance := 0.55

@export_group("Entrance")
@export var spawn_warden := true
@export var spawn_cantor := true

@export_group("Other Rooms")
## The first enemy is a Cantor when this roll fails.
@export_range(0.0, 1.0, 0.01) var warden_chance := 0.60
## A second enemy of the other kind joins the first.
@export_range(0.0, 1.0, 0.01) var pair_chance := 0.64
## Guarantee both enemies in the last room regardless of Pair Chance.
@export var always_pair_at_exit := true
