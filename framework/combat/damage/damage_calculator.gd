extends RefCounted
## Prototype rules. Compute delivery power once at launch, then apply the ability's
## damage choice per contact. Beams supply their live tick damage instead.
const PressureWave := preload("res://framework/delivery/areas/pressure_wave.gd")
const Damage := preload("res://framework/combat/effects/damage_effect.gd")
const Snapshot := preload("res://framework/combat/effects/resolved_effect.gd")

static func projectile(spell: Resource, power: float, half_power: float, full_power: float, half_damage: int) -> int:
	if spell is PressureWave:
		return roundi(lerpf(spell.damage, spell.full_damage, clampf(power, 0., 1.)))
	if spell.id == &"combined" and power < full_power:
		return half_damage if power >= half_power else 1
	return spell.damage

static func contact(effects: Array[Snapshot], base: int) -> int:
	for effect in effects:
		if effect is Damage.Resolved:
			return effect.fixed_damage if effect.fixed_damage > 0 else maxi(0, base)
	return 0
