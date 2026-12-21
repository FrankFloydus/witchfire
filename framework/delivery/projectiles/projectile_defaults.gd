extends Resource
## Flight values shared by payloads with different art.
@export_range(0.5, 96.0, 0.1, "suffix:m/s") var speed := 29.0
@export_range(1, 200) var damage := 1
@export_range(0.2, 60.0, 0.1, "suffix:m") var reach := 26.0
