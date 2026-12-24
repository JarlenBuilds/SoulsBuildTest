## CornerEnemy — stationary hostile sentinel for the greybox arena.
## No movement/AI: it simply hurts whoever strays into its AttackArea.
## The attack registers in the PHYSICAL world (Base) plus the two Rylms
## whose walls are geometrically FURTHEST from this enemy's corner —
## so shifting to those two Rylms does NOT save you near this corner.
## Solid body: layer Base only (never Environment_Solid — the camera
## probe must not react to enemies). Can be damaged and killed by the
## player's strikes; dying grants World Motes.
class_name CornerEnemy
extends StaticBody3D

## Bitmask of layers the attack registers in (Base + two Rylm bits).
## NE corner -> Substance|Spirit (25), SE -> Life|Spirit (19),
## SW -> Life|Death (7), NW -> Death|Substance (13).
@export_flags_3d_physics var attack_layers := 1

@export var damage := 5
## Seconds between damage ticks while the player remains inside the
## damage volume — standing in (or passing through) the aura re-damages;
## attacks never make the player invulnerable.
@export var hit_cooldown := 1.2
@export var enemy_health := 30
## Motes granted to the player when destroyed.
@export var mote_reward := 60
## Eternal enemies respawn (full reset) whenever the player rests at a
## Reality Tear; the rest stay down until the player dies.
@export var eternal := false

var dead := false
var _cooling := false
var _victim = null  # player whose hitbox is inside the damage volume
var _initial_pos: Vector3
var _initial_health := 0

@onready var attack_area: Area3D = $AttackArea
@onready var _mesh: MeshInstance3D = _find_mesh()


func _find_mesh() -> MeshInstance3D:
	for child in get_children():
		if child is MeshInstance3D:
			return child
	return null


func _ready() -> void:
	add_to_group("enemies")
	# Solid in the physical world only; ignores nothing else, is ignored
	# by the camera probe (no Environment_Solid bit).
	collision_layer = 1
	collision_mask = 0
	attack_area.collision_layer = attack_layers
	attack_area.collision_mask = attack_layers
	attack_area.area_entered.connect(_on_area_entered)
	attack_area.area_exited.connect(_on_area_exited)
	_initial_pos = global_position
	_initial_health = enemy_health


## Full reset after the player dies: restore position, health and all
## activity — used by the death system.
func reset() -> void:
	dead = false
	enemy_health = _initial_health
	global_position = _initial_pos
	_cooling = false
	_victim = null
	collision_layer = 1
	attack_area.collision_layer = attack_layers
	attack_area.collision_mask = attack_layers
	attack_area.monitoring = true
	visible = true
	if _mesh:
		_mesh.transparency = 0.0


## Player strikes land here.
func take_damage(amount: int, _from_position: Vector3) -> void:
	if dead:
		return
	enemy_health -= amount
	_hurt_flash()
	if enemy_health <= 0:
		_die()


func _hurt_flash() -> void:
	var mat := _mesh.get_active_material(0) as StandardMaterial3D
	if mat == null:
		return
	var orig := mat.albedo_color
	mat.albedo_color = Color(1.0, 0.25, 0.25)
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color", orig, 0.3)


func _die() -> void:
	dead = true
	attack_area.collision_layer = 0
	attack_area.collision_mask = 0
	attack_area.monitoring = false
	collision_layer = 0
	# Grant motes to the player.
	var p := get_tree().get_first_node_in_group("player")
	if p and p.get("motes") != null and not p.is_dead:
		p.motes += mote_reward
		p.motes_changed.emit(p.motes)
	# Crumble: sink and fade, then hide — the node SURVIVES so the death
	# system's reset() can resurrect it.
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "position:y", position.y - 1.5, 1.2)
	tw.tween_property(_mesh, "transparency", 1.0, 1.2)
	tw.chain().tween_callback(func(): visible = false)


func _on_area_entered(area: Area3D) -> void:
	if _cooling or dead:
		# Even while cooling, remember who is inside so the next tick
		# lands on schedule — being inside the volume always hurts.
		var v0 := area.get_parent()
		if _is_valid_victim(v0):
			_victim = v0
		return
	var victim := area.get_parent()
	if _is_valid_victim(victim):
		_victim = victim
		_strike(victim)


func _on_area_exited(area: Area3D) -> void:
	if area.get_parent() == _victim:
		_victim = null


func _is_valid_victim(v) -> bool:
	# Duck-typed: cross-class_name references need the editor's global
	# class cache, which headless runs don't build.
	return v != null and v.has_method("take_damage") and v.is_in_group("player")


## One damage tick; re-arms itself and ticks again the moment the cooldown
## expires if the victim is STILL inside — attacks never grant immunity,
## only leaving the volume (or a Rylm shift) avoids damage.
func _strike(victim) -> void:
	if dead or not is_instance_valid(victim):
		_victim = null
		return
	_cooling = true
	victim.take_damage(damage, global_position)
	get_tree().create_timer(hit_cooldown).timeout.connect(func() -> void:
		_cooling = false
		if not dead and _victim != null and is_instance_valid(_victim):
			_strike(_victim))

