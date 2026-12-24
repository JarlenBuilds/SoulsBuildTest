## DeathEffigy — a tiny Reality Tear left where the player fell, holding
## the Motes they dropped. Walking over it flashes 'temporum collapsa',
## returns the Motes, and the effigy turns to dust.
extends MeshInstance3D

var motes := 0
var _collected := false
var _area: Area3D
var _age := 0.0


func setup(amount: int) -> void:
	motes = amount


func _process(delta: float) -> void:
	_age += delta


func _ready() -> void:
	add_to_group("effigies")
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 1  # detect the player's Base-layer body
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.2
	cs.shape = sph
	_area.add_child(cs)
	add_child(_area)
	_area.body_entered.connect(_on_body_entered)
	# Idle bob so it reads as magical, not a static decal.
	var tw := create_tween().set_loops()
	tw.tween_property(self, "position:y", position.y + 0.12, 1.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "position:y", position.y, 1.4)\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_body_entered(body: Node3D) -> void:
	# Grace period so it can't collect itself the instant it spawns under
	# the dying player, and never while the death sequence is running.
	if _collected or _age < 3.0 or not body.is_in_group("player"):
		return
	if body.get("is_dead") == true:
		return
	_collected = true
	if body.get("motes") != null:
		body.motes += motes
		body.motes_changed.emit(body.motes)
	var game := get_tree().get_first_node_in_group("game")
	if game and game.has_method("flash_effigy_text"):
		game.flash_effigy_text()
	# Turn to dust: bloom outward, fade, gone.
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "scale", Vector3(1.8, 1.8, 1.8), 0.6)
	tw.tween_property(self, "transparency", 1.0, 0.6)
	tw.chain().tween_callback(queue_free)
