extends Resource

@export_range(0.5, 15.0, 0.01, "suffix:m/s") var walk_speed := 3.64
@export_range(0.5, 15.0, 0.01, "suffix:m/s") var sprint_speed := 5.84
## Metres between opposite foot contacts. These also set head and wrist pace.
@export_range(0.4, 3.0, 0.01, "suffix:m") var walk_step := 1.4
@export_range(0.4, 3.0, 0.005, "suffix:m") var sprint_step := 1.825
@export_range(0.2, 2.0, 0.01, "suffix:m") var jump_height := 0.9
@export_range(5.0, 40.0, 0.1, "suffix:m/s²") var gravity := 20.0
## Horizontal steering in flight. Releasing the controls preserves momentum.
@export_range(0.0, 40.0, 0.5, "suffix:m/s²") var air_control := 13.0
@export_range(0.0, 0.15, 0.001, "suffix:m") var bob := 0.039
