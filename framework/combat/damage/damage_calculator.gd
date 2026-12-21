extends RefCounted
## Prototype rules. Compute delivery power once at launch, then apply the ability's
## damage choice per contact. Beams supply their live tick damage instead.
const Projectile := preload("res://framework/delivery/projectiles/projectile_profile.gd")
const Damage := preload("res://framework/combat/effects/damage_effect.gd")
const Snapshot := preload("res://framework/combat/effects/resolved_effect.gd")

static func projectile(spell: Projectile, power: float) -> int:
	return spell.charge.resolve(spell.damage, power) if spell.charge else spell.damage

static func contact(effects: Array[Snapshot], base: int) -> int:
	for effect in effects:
		if effect is Damage.Resolved:
			return effect.fixed_damage if effect.fixed_damage > 0 else maxi(0, base)
	return 0
