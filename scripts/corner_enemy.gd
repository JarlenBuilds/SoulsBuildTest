## CornerEnemy — stationary hostile sentinel for the greybox arena.
## No movement/AI: it simply hurts whoever strays into its AttackArea.
## The attack registers in the PHYSICAL world (Base) plus the two Rylms
## whose walls are geometrically FURTHEST from this enemy's corner —
## so shifting to those two Rylms does NOT save you near this corner.
## Solid body: layer Base only (never Environment_Solid — the camera
## probe must not react to enemies).
class_name CornerEnemy
extends StaticBody3D

## Bitmask of layers the attack registers in (Base + two Rylm bits).
## NE corner -> Substance|Spirit (25), SE -> Life|Spirit (19),
## SW -> Life|Death (7), NW -> Death|Substance (13).
@export_flags_3d_physics var attack_layers := 1

@export var damage := 5
@export var hit_cooldown := 1.2

@onready var attack_area: Area3D = $AttackArea

var _cooling := false


func _ready() -> void:
	add_to_group("enemies")
	# Solid in the physical world only; ignores nothing else, is ignored
	# by the camera probe (no Environment_Solid bit).
	collision_layer = 1
	collision_mask = 0
	attack_area.collision_layer = attack_layers
	attack_area.collision_mask = attack_layers
	attack_area.area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area3D) -> void:
	if _cooling:
		return
	var victim := area.get_parent()
	# Duck-typed: cross-class_name references need the editor's global
	# class cache, which headless runs don't build.
	if victim and victim.has_method("take_damage") and victim.is_in_group("player"):
		_cooling = true
		victim.take_damage(damage, global_position)
		get_tree().create_timer(hit_cooldown).timeout.connect(
			func(): _cooling = false
		)
