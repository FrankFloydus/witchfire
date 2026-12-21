extends Resource

## Distance at which windup can start. Contact timing belongs to the animation.
@export_range(0.1, 20.0, 0.01, "suffix:m") var attack_range := 1.98
@export_range(0.0, 10.0, 0.01, "suffix:s") var initial_delay := 0.0
@export_range(0.0, 10.0, 0.01, "suffix:s") var cooldown := 1.16
@export_group("Melee only")
## Rechecked against the current position when the strike lands.
@export_range(0.1, 20.0, 0.01, "suffix:m") var melee_reach := 2.33
@export_range(1, 100, 1) var melee_damage := 16
