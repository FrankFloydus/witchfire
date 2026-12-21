extends Resource

@export_range(0.1, 10.0, 0.01, "suffix:m/s") var speed := 1.95
@export_range(0.1, 50.0, 0.01, "suffix:m") var awareness := 12.5
@export_range(0.1, 20.0, 0.01, "suffix:m") var stand_off := 1.89
## Extra distance beyond awareness where an alerted enemy can still track the player.
@export_range(0.0, 50.0, 0.01, "suffix:m") var sight_margin := 2.5
## Beyond this margin an enemy loses interest even before reaching the last sighting.
@export_range(0.0, 50.0, 0.01, "suffix:m") var abandon_margin := 6.5
@export_range(0.01, 2.0, 0.01, "suffix:m") var arrival_radius := 0.15
