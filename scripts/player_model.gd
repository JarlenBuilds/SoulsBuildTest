## PlayerModel — procedural humanoid (souls-style armored knight) built
## from primitives, with code-driven animation: walk/run cycle, jump
## tuck, dash lean, attack swings, idle breathing, and hit flash.
## Attached under the Player body; the physics capsule stays for movement.
class_name PlayerModel
extends Node3D

signal attack_anim(kind: String, duration: float)

const ARMOR := Color(0.42, 0.45, 0.55)
const CLOTH := Color(0.18, 0.16, 0.14)
const STEEL := Color(0.62, 0.65, 0.72)

## Parent player (untyped — no editor class cache in headless runs).
var player
var _phase := 0.0
var _attack_timer := 0.0
var _attack_kind := ""
var _attack_dur := 0.35
var _swipe_yaw := 0.0
var _death := false
var _death_t := 0.0
var _crackle_tween: Tween
## Weapon rig: holder at the right hand, drawn weapon + tip marker.
var weapon_holder: Node3D
var dagger: Node3D
var greatsword: Node3D
var weapon_tip: Node3D
## Draw animation: "belt" (dagger) or "shoulder" (greatsword).
var _draw_timer := 0.0
var _draw_kind := ""

var mat_armor: StandardMaterial3D
var mat_cloth: StandardMaterial3D
var hips: Node3D
var torso: Node3D
var torso_pivot: Node3D
var head: Node3D
var shoulder_l: Node3D
var shoulder_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var hip_l: Node3D
var hip_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var _flash_tween: Tween


func _ready() -> void:
	player = get_parent()
	# The physics capsule is 1.8 m tall centered on the body origin, so
	# the model's feet must hang 0.9 m below to actually touch the floor.
	position.y = -0.9
	mat_armor = _mat(ARMOR)
	mat_cloth = _mat(CLOTH)
	_build()
	if player and player.has_signal("attack_started"):
		player.attack_started.connect(_on_attack_started)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, material: StandardMaterial3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = material
	parent.add_child(mi)
	return mi


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _build() -> void:
	# Hips carry the whole figure; origin at the feet.
	hips = Node3D.new()
	hips.position = Vector3(0, 0.98, 0)
	add_child(hips)
	_part(hips, _box(Vector3(0.34, 0.18, 0.24)), Vector3.ZERO, mat_cloth)

	# Torso pivot (for lean), torso mesh above the hips.
	torso_pivot = Node3D.new()
	hips.add_child(torso_pivot)
	torso = _part(torso_pivot, _box(Vector3(0.42, 0.55, 0.26)), Vector3(0, 0.36, 0), mat_armor)
	# Chest ridge + belt + tabard for a little armored flair.
	_part(torso_pivot, _box(Vector3(0.10, 0.34, 0.04)), Vector3(0, 0.38, -0.14), _mat(STEEL))
	_part(torso_pivot, _box(Vector3(0.36, 0.06, 0.24)), Vector3(0, 0.10, 0), mat_cloth)
	_part(torso_pivot, _box(Vector3(0.22, 0.42, 0.04)), Vector3(0, -0.14, -0.13), mat_cloth)
	# Sheathed sword across the back.
	_part(torso_pivot, _box(Vector3(0.07, 0.85, 0.07)), Vector3(0, 0.32, 0.17), _mat(STEEL))
	_part(torso_pivot, _box(Vector3(0.22, 0.06, 0.10)), Vector3(0, -0.06, 0.17), mat_cloth)
	# Shoulder pauldrons.
	_part(torso_pivot, _box(Vector3(0.16, 0.14, 0.28)), Vector3(-0.26, 0.58, 0), mat_armor)
	_part(torso_pivot, _box(Vector3(0.16, 0.14, 0.28)), Vector3(0.26, 0.58, 0), mat_armor)
	# Head + helm.
	head = Node3D.new()
	head.position = Vector3(0, 0.72, 0)
	torso_pivot.add_child(head)
	var h := CapsuleMesh.new()
	h.radius = 0.11
	h.height = 0.30
	_part(head, h, Vector3.ZERO, mat_armor)
	_part(head, _box(Vector3(0.14, 0.05, 0.02)), Vector3(0, 0.02, -0.115), mat_cloth)
	_part(head, _box(Vector3(0.04, 0.10, 0.24)), Vector3(0, 0.10, 0), _mat(STEEL))

	# Arms: shoulder pivot -> upper arm -> elbow pivot -> forearm.
	shoulder_l = _limb(torso_pivot, Vector3(-0.27, 0.52, 0), Vector3(0.10, 0.30, 0.10))
	elbow_l = _limb(shoulder_l, Vector3(0, -0.32, 0), Vector3(0.09, 0.28, 0.09))
	shoulder_r = _limb(torso_pivot, Vector3(0.27, 0.52, 0), Vector3(0.10, 0.30, 0.10))
	elbow_r = _limb(shoulder_r, Vector3(0, -0.32, 0), Vector3(0.09, 0.28, 0.09))

	# Legs: hip pivot -> thigh -> knee pivot -> shin.
	hip_l = _limb(hips, Vector3(-0.11, -0.05, 0), Vector3(0.13, 0.42, 0.13))
	knee_l = _limb(hip_l, Vector3(0, -0.46, 0), Vector3(0.11, 0.40, 0.11))
	hip_r = _limb(hips, Vector3(0.11, -0.05, 0), Vector3(0.13, 0.42, 0.13))
	knee_r = _limb(hip_r, Vector3(0, -0.46, 0), Vector3(0.11, 0.40, 0.11))
	# Feet.
	_part(knee_l, _box(Vector3(0.12, 0.07, 0.22)), Vector3(0, -0.24, -0.04), mat_cloth)
	_part(knee_r, _box(Vector3(0.12, 0.07, 0.22)), Vector3(0, -0.24, -0.04), mat_cloth)

	# Weapon holder at the right hand (end of the forearm).
	weapon_holder = Node3D.new()
	weapon_holder.position = Vector3(0, -0.30, 0)
	elbow_r.add_child(weapon_holder)
	_build_dagger()
	_build_greatsword()


## A small dagger in the right hand, hidden until drawn.
func _build_dagger() -> void:
	dagger = Node3D.new()
	dagger.visible = false
	weapon_holder.add_child(dagger)
	var steel := _mat(STEEL)
	# Grip in the fist, blade extending along the hand's forward (-Z) so
	# it reaches out ahead of the character during swings.
	_part(dagger, _box(Vector3(0.035, 0.05, 0.14)), Vector3(0, 0.02, 0.03), mat_cloth)
	_part(dagger, _box(Vector3(0.03, 0.13, 0.05)), Vector3(0, 0.02, -0.06), steel)
	_part(dagger, _box(Vector3(0.022, 0.012, 0.42)), Vector3(0, 0.02, -0.30), steel)
	# Jagged edge teeth along one side.
	_part(dagger, _box(Vector3(0.022, 0.05, 0.05)), Vector3(0, 0.10, -0.22), steel)
	_part(dagger, _box(Vector3(0.022, 0.05, 0.05)), Vector3(0, 0.10, -0.40), steel)
	var tip := Node3D.new()
	tip.position = Vector3(0, 0.02, -0.52)
	dagger.add_child(tip)
	dagger.set_meta("tip", tip)


## The broken greatsword: a long blade with a snapped tip, in the back
## hand. Hidden until drawn.
func _build_greatsword() -> void:
	greatsword = Node3D.new()
	greatsword.visible = false
	weapon_holder.add_child(greatsword)
	var steel := _mat(STEEL)
	_part(greatsword, _box(Vector3(0.05, 0.06, 0.20)), Vector3(0, 0.02, 0.06), mat_cloth)
	_part(greatsword, _box(Vector3(0.05, 0.22, 0.06)), Vector3(0, 0.02, -0.12), steel)
	_part(greatsword, _box(Vector3(0.035, 0.018, 0.85)), Vector3(0, 0.02, -0.60), steel)
	# The snapped tip: a shorter, offset segment further out.
	_part(greatsword, _box(Vector3(0.035, 0.018, 0.30)), Vector3(0, 0.02, -1.16), steel)
	weapon_tip = Node3D.new()
	weapon_tip.position = Vector3(0, 0.02, -1.32)
	greatsword.add_child(weapon_tip)


## The tip of whichever weapon is currently drawn (null for fists).
func get_weapon_tip() -> Node3D:
	if player == null:
		return null
	match player.active_weapon_slot:
		"hip":
			return dagger.get_meta("tip") if dagger != null and dagger.visible else null
		"back":
			return weapon_tip if greatsword != null and greatsword.visible else null
	return null


## A joint chain: pivot Node3D with a limb mesh hanging below it.
func _limb(parent: Node3D, pos: Vector3, size: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)
	var m := _box(size)
	_part(pivot, m, Vector3(0, -size.y * 0.5, 0), mat_armor)
	return pivot


func _process(delta: float) -> void:
	if player == null:
		return
	var t := Time.get_ticks_msec() / 1000.0
	var vel: Vector3 = player.velocity
	var flat := Vector3(vel.x, 0, vel.z)
	var speed := flat.length()
	var on_floor: bool = player.is_on_floor()

	# Face movement direction; while attacking face the camera's forward;
	# while locked on, face the TARGET so movement reads as strafing.
	# NOTE: the model's visual front is its local -Z, so add PI — without
	# it the knight walks backwards, staring into the camera.
	var face_dir := flat
	var game := get_tree().get_first_node_in_group("game")
	if game and game.get("lock_target") != null and is_instance_valid(game.lock_target):
		face_dir = (game.lock_target.global_position - global_position)
	elif _attack_timer > 0.0 or player.get("_attack_state") == "charge":
		var cam := get_viewport().get_camera_3d()
		if cam:
			face_dir = -cam.global_transform.basis.z
	if face_dir.length() > 0.2:
		var target_yaw := atan2(face_dir.x, face_dir.z) + PI
		rotation.y = lerp_angle(rotation.y, target_yaw, 10.0 * delta)

	# --- Pose layers (later layers override earlier ones) ---
	# Defaults: idle breathing. KNEES BEND BACKWARD (negative), the way
	# human anatomy works — never fold the shins forward.
	var torso_pitch := sin(t * 1.4) * 0.02
	var hip_l_rot := 0.05
	var hip_r_rot := 0.05
	var knee_l_rot := -0.1
	var knee_r_rot := -0.1
	var arm_l := sin(t * 1.4) * 0.05
	var arm_r := -sin(t * 1.4) * 0.05
	var elbow_bend := 0.25
	var bob := 0.0

	if on_floor and speed > 0.5:
		# Walk / run cycle.
		var run := clampf(speed / 6.0, 0.3, 1.3)
		_phase += delta * (6.0 + speed * 1.3)
		var sw := sin(_phase)
		hip_l_rot = sw * 0.55 * run
		hip_r_rot = -sw * 0.55 * run
		knee_l_rot = -maxf(0.0, -sw) * 0.85 * run - 0.08
		knee_r_rot = -maxf(0.0, sw) * 0.85 * run - 0.08
		arm_l = -sw * 0.45 * run
		arm_r = sw * 0.45 * run
		torso_pitch = 0.10 * run
		bob = absf(cos(_phase)) * 0.05 * run
	elif not on_floor:
		# Airborne tuck — knees fold BACKWARD, heels toward the rear.
		hip_l_rot = 0.45
		hip_r_rot = 0.25
		knee_l_rot = -0.7
		knee_r_rot = -0.4
		arm_l = -0.7
		arm_r = -0.7
		torso_pitch = 0.12

	# Dash: dynamic forward lunge — torso leans in, arms swept back, legs
	# driving. Not a panicked flail.
	if player.get("_dash_timer") and player._dash_timer > 0.0:
		torso_pitch = 0.45
		arm_l = -0.7
		arm_r = -0.7
		hip_l_rot = 0.5
		hip_r_rot = -0.3
		knee_l_rot = -0.5
		knee_r_rot = -0.2

	# Draw animation: reach for the belt (dagger) or over the shoulder
	# (greatsword), then the weapon appears in the hand.
	if _draw_timer > 0.0:
		_draw_timer -= delta
		var du := 1.0 - _draw_timer / DRAW_TIME  # 0..1
		var reach := smoothstep(0.0, 0.6, du) * (1.0 - smoothstep(0.75, 1.0, du))
		if _draw_kind == "belt":
			arm_r = lerpf(0.0, 0.95, reach)   # sweep down to the hip
			elbow_bend = 1.4 * reach
			_swipe_yaw = 0.25 * reach
		else:
			arm_r = lerpf(0.0, -2.3, reach)    # reach up behind the shoulder
			elbow_bend = 0.5
			_swipe_yaw = -0.3 * reach
		if _draw_timer <= 0.0:
			_show_active_weapon()
	elif _attack_timer <= 0.0 and player.get("_attack_state") != "charge":
		# Idle: stow any drawn weapon when it isn't the active one.
		_show_active_weapon()
	# Attack swing overrides the right arm (and adds torso twist).
	if _death:
		_death_pose(delta)
		return
	elif player.get("_attack_state") == "charge":
		# Heavy wind-up: arm rises progressively, trembling as it charges.
		var frac: float = clampf(player._charge_timer / player.HEAVY_CHARGE_TIME, 0.0, 1.0)
		arm_r = -0.3 - 1.9 * frac + sin(t * 34.0) * 0.025 * frac
		elbow_bend = 1.2 - 0.3 * frac
		torso_pitch += 0.22 * frac
	elif _attack_timer > 0.0:
		_attack_timer -= delta
		var u := 1.0 - _attack_timer / _attack_dur  # 0..1 swing progress
		# Weapon-specific swings. Fists stay the forward PUNCH thrust
		# (placeholder for all unarmed attacks).
		var wslot: String = player.active_weapon_slot if player != null else "fists"
		if wslot == "hip":
			# Dagger: quick horizontal swipe (light); committed forward
			# thrust (heavy — the character steps in via player lunge).
			if _attack_kind == "heavy":
				var thrust := smoothstep(0.1, 0.4, u) * (1.0 - smoothstep(0.8, 1.0, u))
				arm_r = lerpf(-0.4, 1.35, thrust)
				elbow_bend = 0.9 - thrust * 0.85
				torso_pitch += thrust * 0.25
				_swipe_yaw = 0.0
			else:
				var cut := smoothstep(0.15, 0.5, u) * (1.0 - smoothstep(0.75, 1.0, u))
				arm_r = 1.1 * cut + 0.2
				elbow_bend = 0.5
				_swipe_yaw = lerpf(0.7, -0.7, cut)  # slash across the body
				torso_pitch += 0.12 * cut
		elif wslot == "back":
			# Greatsword: wide sweeping cuts; heavy is a big overhead smash.
			if _attack_kind == "heavy":
				var lift := smoothstep(0.0, 0.35, u)
				var smash := smoothstep(0.45, 0.7, u) * (1.0 - smoothstep(0.85, 1.0, u))
				arm_r = -2.3 * lift + 1.4 * smash
				elbow_bend = 0.9 - 0.4 * smash
				torso_pitch += 0.35 * smash
				_swipe_yaw = 0.0
			else:
				var swing := smoothstep(0.1, 0.5, u) * (1.0 - smoothstep(0.8, 1.0, u))
				arm_r = 0.2 + 1.1 * swing
				elbow_bend = 0.4
				_swipe_yaw = lerpf(-0.9, 0.9, swing)  # broad arc across
				torso_pitch += 0.2 * swing
		else:
			# Fists: cock back, then drive FORWARD toward the target
			# (positive rotation swings a limb to -Z).
			var amp := 1.5 if _attack_kind == "heavy" else 1.1
			var thrust := smoothstep(0.12, 0.45, u) * (1.0 - smoothstep(0.8, 1.0, u))
			arm_r = lerpf(-0.6, amp, thrust)
			elbow_bend = 0.9 - thrust * 0.7
			torso_pitch += thrust * (0.3 if _attack_kind == "heavy" else 0.15)
			_swipe_yaw = (thrust * 0.35 if _attack_kind == "heavy" else thrust * 0.12)
	else:
		_swipe_yaw = lerpf(_swipe_yaw, 0.0, 10.0 * delta)

	# Apply pose.
	hips.position.y = 0.98 + bob
	torso_pivot.rotation.x = torso_pitch
	torso_pivot.rotation.y = _swipe_yaw
	hip_l.rotation.x = hip_l_rot
	hip_r.rotation.x = hip_r_rot
	knee_l.rotation.x = knee_l_rot
	knee_r.rotation.x = knee_r_rot
	shoulder_l.rotation.x = arm_l
	shoulder_r.rotation.x = arm_r
	elbow_l.rotation.x = elbow_bend
	elbow_r.rotation.x = elbow_bend


## Show/hide the weapon matching the player's active slot.
func _show_active_weapon() -> void:
	if player == null:
		return
	if dagger != null:
		dagger.visible = player.active_weapon_slot == "hip"
	if greatsword != null:
		greatsword.visible = player.active_weapon_slot == "back"


## Begin a draw animation: "belt" for hip weapons, "shoulder" for back
## weapons. Called by the controller on weapon swap.
func play_draw(kind: String) -> void:
	_draw_kind = kind
	_draw_timer = DRAW_TIME


## Duration of the weapon-draw reach.
const DRAW_TIME := 0.45


## --- Death ------------------------------------------------------------------

## Kneel, crackle with magic, and hold — the controller handles the
## singularity swallow, fade and respawn.
func play_death() -> void:
	_death = true
	_death_t = 0.0
	# Magic crackle: flickering emissive pulses across the armor.
	mat_armor.emission_enabled = true
	mat_cloth.emission_enabled = true
	if _crackle_tween and _crackle_tween.is_valid():
		_crackle_tween.kill()
	_crackle_tween = create_tween().set_loops()
	_crackle_tween.tween_property(mat_armor, "emission", Color(0.35, 0.1, 0.8), 0.12)
	_crackle_tween.tween_property(mat_armor, "emission", Color(0.05, 0.0, 0.15), 0.09)
	_crackle_tween.tween_property(mat_cloth, "emission", Color(0.5, 0.15, 0.9), 0.11)
	_crackle_tween.tween_property(mat_cloth, "emission", Color(0.03, 0.0, 0.1), 0.1)


func _death_pose(_delta: float) -> void:
	_death_t += _delta
	var k: float = clampf(_death_t / 0.9, 0.0, 1.0)  # kneel progress
	k = smoothstep(0.0, 1.0, k)
	hips.position.y = lerpf(0.98, 0.52, k)
	torso_pivot.rotation.x = lerpf(0.0, 0.5, k)  # slump forward
	torso_pivot.rotation.y = 0.0
	# Right knee to the ground, left leg planted forward.
	hip_l.rotation.x = 1.05 * k
	knee_l.rotation.x = -0.4 * k
	hip_r.rotation.x = -0.5 * k
	knee_r.rotation.x = -1.5 * k
	# Arms droop.
	shoulder_l.rotation.x = 0.15 * k
	shoulder_r.rotation.x = 0.15 * k
	elbow_l.rotation.x = 0.2
	elbow_r.rotation.x = 0.2


## Restore the model after the respawn (called by the controller).
func reset_after_death() -> void:
	_death = false
	_death_t = 0.0
	_swipe_yaw = 0.0
	if _crackle_tween and _crackle_tween.is_valid():
		_crackle_tween.kill()
	mat_armor.emission_enabled = false
	mat_cloth.emission_enabled = false
	mat_armor.emission = Color.BLACK
	mat_cloth.emission = Color.BLACK
	scale = Vector3.ONE
	rotation.y = 0.0


func _on_attack_started(kind: String) -> void:
	_attack_kind = kind
	_attack_dur = 0.55 if kind == "heavy" else 0.35
	_attack_timer = _attack_dur
	_spawn_slash(kind, _attack_dur)


## Crescent slash arc ahead of the character, parented to the model so
## it follows the knight's facing (away from the camera).
func _spawn_slash(kind: String, dur: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6) if kind == "heavy" else Vector2(1.1, 1.1)
	q.center_offset = Vector3(0, 0, 0.01)
	mi.mesh = q
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/slash.gdshader")
	mi.material_override = sm
	mi.position = Vector3(0, 1.25, -0.95)
	mi.rotation = Vector3(PI * 0.5, 0, 0)  # lie flat, facing up-forward
	if kind == "light":
		mi.rotate_object_local(Vector3(0, 0, 1), -0.6)
	add_child(mi)
	var tw := create_tween()
	tw.tween_method(
		func(u: float): sm.set_shader_parameter("progress", u),
		0.0, 1.0, dur * 0.7
	)
	tw.tween_property(mi, "visible", false, 0.01)
	tw.tween_callback(mi.queue_free)


## Damage flash across all armor/cloth materials.
func flash_red() -> void:
	var orig_a := mat_armor.albedo_color
	var orig_c := mat_cloth.albedo_color
	mat_armor.albedo_color = Color(1.0, 0.15, 0.15)
	mat_cloth.albedo_color = Color(1.0, 0.15, 0.15)
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(mat_armor, "albedo_color", orig_a, 0.45)
	_flash_tween.parallel().tween_property(mat_cloth, "albedo_color", orig_c, 0.45)


func set_visible_model(v: bool) -> void:
	visible = v
