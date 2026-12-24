## Player — greybox CharacterBody3D for the Rylm PoC.
## Armored-weight feel: heavy gravity, momentum-locked jumps (no air
## steering — leaps of faith commit), and a ground dash (Shift) that is
## pure repositioning with NO invulnerable frames.
## Body stays on the Base layer forever; Rylm shifting is handled by
## PhasingPoC via the "Hitbox" child Area3D.
## Scene layout expected:
##   Player (CharacterBody3D, player.gd)
##     +- CollisionShape3D
##     +- PlayerMesh (MeshInstance3D)
##     +- Hitbox (Area3D + CollisionShape3D — the thing that phases)
##     +- CameraRig (Node3D, camera_rig.gd) -> SpringArm3D -> Camera3D
class_name PhasePlayer
extends CharacterBody3D

## Emitted whenever health changes. Consumers read the fraction for UI.
signal health_changed(health: int, max_health: int)
## Emitted whenever mana changes.
signal mana_changed(mana: float)
## Emitted whenever stamina changes.
signal stamina_changed(stamina: float)
## Emitted when an attack's strike begins (drives model + slash anim).
signal attack_started(kind: String)

## Rylm the hitbox occupies (0 = Real) — set by PhasingPoC; attacks deal
## double damage while shifted.
var rylm: int = 0
## Master input gate — cleared while parked in the Reality Tear.
var input_enabled := true
## True while the player is being washed by a river current (ForestMap):
## ground control and jumps are suspended, the current owns the movement.
var in_water := false

## Attacks: light punch (1 dmg) and heavy (3 dmg at full charge).
## Heavy: Ctrl+click starts a wind-up charge; release (or 3 s cap) swings.
## Damage scales with hold time — 100% at 3 s, 30% on a brief press.
## While in any Rylm the same value again is added on top.
const LIGHT_DMG := 1
const HEAVY_DMG := 3
## Dagger heavies lunge the character forward a committed step.
const DAGGER_LUNGE_SPEED := 9.0
const HEAVY_CHARGE_TIME := 0.95  # fast-paced combat: another full second off
const HEAVY_MIN_PCT := 0.3
const LIGHT_WINDUP := 0.12
## Attacks cost 5% of max stamina (flat int, so more stamina = more
## swings), modified by the weapon class. After any attack there is a
## 0.5 s interval before the next (also scaled by weapon class).
const ATTACK_STAMINA_PCT := 0.05
const ATTACK_COOLDOWN := 0.5
## Weapon classes: stamina-cost and attack-interval multipliers.
const WEAPON_CLASS_STAM := {"light": 0.5, "finesse": 0.5, "simple": 1.0, "heavy": 1.25}
const WEAPON_CLASS_CD := {"light": 0.5, "finesse": 1.0, "simple": 1.0, "heavy": 1.25}
var _attack_cooldown := 0.0
const HEAVY_RELEASE_WINDUP := 0.08
const STRIKE_TIME := 0.2
const LUNGE_SPEED := 4.0
## Strike volume sits this far ahead of the body center, past the capsule
## (0.4), so hits connect while the player stays just outside most
## enemy damage auras.
const STRIKE_REACH := 1.35

## Armored, heavy movement tuning — light jog in armor.
const SPEED := 5.0
## ~2x jump height vs the old 4.0 (height scales with velocity squared:
## 4.0 * sqrt(2) ~= 5.66, rounded up against the 1.9x gravity multiplier).
const JUMP_SPEED := 5.7
const GRAVITY_MULT := 1.9
const ACCEL := 10.0
## Air control: ~10% of normal movement influence — a full jump arc can
## nudge roughly a tenth of jog speed, enough to clear a ledge lip.
const AIR_ACCEL := 0.02

## Dash: burst of speed in the input direction. No i-frames — if an
## attack shares your Rylm it lands; evade by shifting Rylms instead.
const DASH_SPEED := 11.0
const DASH_TIME := 0.22
const DASH_COOLDOWN := 0.8

## Knockback when struck: lofted AWAY from the strike point — softened so
## the player isn't flung huge distances on every hit.
const KNOCKBACK_SPEED := 6.5
const KNOCKBACK_UP := 3.8
const KNOCKBACK_TIME := 0.4

const MAX_HEALTH_BASE := 50
const MAX_MANA_BASE := 20.0
const MAX_STAMINA_BASE := 30.0

var max_health := MAX_HEALTH_BASE
var max_mana := MAX_MANA_BASE
var max_stamina := MAX_STAMINA_BASE

## --- "Soul" stats (Empower menu) ------------------------------------------
## Fixed values (5 base each), NOT the engine stats. Health/Magika/Stamina
## map onto max_health/max_mana/max_stamina per point; the Rylm stats are
## pure power for now. Rylms oppose in pairs (life<->death,
## matter<->spirit): every 2 points into one drains 1 from its opposite.
signal motes_changed(motes: int)

const MOTE_COST_BASE := 150.0
const MOTE_COST_GROWTH := 1.4

var motes := 0
var level := 1

## Inventory data model ----------------------------------------------------
## Bag slots (carry capacity — upgradable later), key items (no space),
## and known spells. Item dicts: name/description/tint (+lore for spells).
## Bag: a positional grid (Resident Evil style item shapes). Items carry
## gx/gy (grid cell) + w/h (cells spanned). Capacity = BAG_COLS x BAG_ROWS.
const BAG_COLS := 6
const BAG_ROWS := 4
var bag_capacity := BAG_COLS * BAG_ROWS
var bag: Array = []
var key_items: Array = []
var spells: Array = []

## Two weapon slots; an empty slot means FISTS (the default weapon).
## The active weapon is one of: "fists", "hip", "back".
var active_weapon_slot := "fists"


## Starter gear for testing the bag and equipping.
func _starter_items() -> void:
	if not bag.is_empty():
		return
	var tal := make_testing_talisman()
	tal["gx"] = 0
	tal["gy"] = 0
	bag.append(tal)
	var dag := make_testing_dagger()
	dag["gx"] = 2
	dag["gy"] = 0
	bag.append(dag)
	var sword := make_broken_greatsword()
	sword["gx"] = 0
	sword["gy"] = 3
	bag.append(sword)


## The Testing Talisman — our first equipment item.
func make_testing_talisman() -> Dictionary:
	return {
		"name": "Testing Talisman",
		"branch": "Equipment - Talisman",
		"slot": "talisman",
		"description": "A basic talisman for the performance of the much "
			+ "frowned upon sorceries of Rylmspace, simply holding it "
			+ "feels like blasphamy.",
		"requirements": {"life": 5, "death": 5, "matter": 5, "spirit": 5},
		"effects": [{"id": "bolster", "rank": 1, "kind": "buff"}],
		"icon_shader": "res://shaders/icon_talisman.gdshader",
		"tint": Color(0.55, 0.45, 0.2),
		"w": 1, "h": 1,
	}


## The Testing Dagger — first hip weapon (1x2 vertical in the bag).
func make_testing_dagger() -> Dictionary:
	return {
		"name": "Testing Dagger",
		"branch": "Equipment - Hip, Melee",
		"slot": "hip",
		"description": "A standard dagger, used by cutthroats and "
			+ "pickpockets everywhere, rust grits it's jagged edge.",
		"requirements": {"dexterity": 2, "death": 5},
		"damage": {"light": 5, "heavy": 7, "bonus": 3, "bonus_stat": "death"},
		"effects": [],
		"icon_shader": "res://shaders/icon_dagger.gdshader",
		"tint": Color(0.45, 0.42, 0.38),
		"w": 1, "h": 2,
		"lunge": true,
		"fast_windup": true,
		"reach": 0.55,
		"class": "light",
	}


## The Broken Greatsword — first back weapon (3x1 horizontal in the bag).
func make_broken_greatsword() -> Dictionary:
	return {
		"name": "Broken Greatsword",
		"branch": "Equipment - Back, Melee",
		"slot": "back",
		"description": "Broken Greatsword of a fallen soldier, only the "
			+ "most desperate would resort to weilding it.",
		"requirements": {"might": 4, "dexterity": 2},
		"damage": {"light": 5, "heavy": 10, "bonus": 0, "bonus_stat": ""},
		"effects": [],
		"icon_shader": "res://shaders/icon_greatsword.gdshader",
		"tint": Color(0.5, 0.5, 0.55),
		"w": 3, "h": 1,
		"class": "heavy",
	}


## --- Magic ---------------------------------------------------------------------
## Range scale: range 10 crosses the grey sandbox — 5 m per range point.
const SPELL_RANGE_UNIT := 5.0
## Five numbered spell slots; active index is the HUD's right box.
var spell_slots := [null, null, null, null, null]
var active_spell_index := 0
var casting: Dictionary = {}  # {"spell", "timer"}
## Hope (heal-over-time) state.
var _hope_time := 0.0
var _hope_rate := 0.0
var _hope_accum := 0.0  # fractional healing carried between frames
## Next damage instance reduced by this fraction (Hope's second gift).
var next_damage_reduct := 0.0
## Active Rootsheild walls: [{pos, normal, time, node}] — blocks damage
## arriving from the wall's outward side.
var active_walls: Array = []
## Projectile script for bolt/shard.
const SpellProjectile := preload("res://scripts/spell_projectile.gd")


func active_spell():
	return spell_slots[active_spell_index]


## Assign a spell to a numbered slot (1-5); clears the slot's old spell.
func assign_spell(spell: Dictionary, slot_1to5: int) -> void:
	var idx: int = clampi(slot_1to5, 1, 5) - 1
	# Unassign from any other slot first.
	for i in spell_slots.size():
		if spell_slots[i] == spell:
			spell_slots[i] = null
	spell_slots[idx] = spell


func spell_slot_of(spell) -> int:
	for i in spell_slots.size():
		if spell_slots[i] == spell:
			return i + 1
	return 0


## Universal spell timing: every spell charges 0.5 s before resolving
## (Rootsheild adds its 0.7 s root on top). Between casts, the same
## 2 s cooldown as weapon swaps — no spam.
const UNIVERSAL_CAST_TIME := 0.5
const CAST_COOLDOWN := 2.0
var _cast_cooldown := 0.0
var _spark_timer := 0.0


## Begin casting the active spell (right mouse button). Requires an
## equipped TALISMAN — the channel through which all magik flows.
func try_cast() -> void:
	if not casting.is_empty() or _attack_state != "" or not is_on_floor():
		return
	if _cast_cooldown > 0.0:
		return
	if equipped.talisman == null:
		return
	var spell = active_spell()
	if spell == null:
		return
	var cost: float = spell.get("cost", 1.0) * MANA_BAR
	if mana < cost:
		return
	casting = {"spell": spell, "timer": UNIVERSAL_CAST_TIME + spell.get("cast_time", 0.0)}


func _update_cast(delta: float) -> void:
	_cast_cooldown = maxf(_cast_cooldown - delta, 0.0)
	if casting.is_empty():
		return
	var spell: Dictionary = casting["spell"]
	# Rootsheild roots the caster for the whole channel.
	if spell.get("effect", "") == "wall":
		velocity.x = 0.0
		velocity.z = 0.0
	# Casting glamor: sparks of the spell's color flicker around the
	# caster while the spell charges.
	_spark_timer -= delta
	if _spark_timer <= 0.0:
		_spark_timer = 0.07
		_spawn_cast_spark(spell)
	casting["timer"] -= delta
	if casting["timer"] > 0.0:
		return
	casting = {}
	_cast_cooldown = CAST_COOLDOWN
	var cost: float = spell.get("cost", 1.0) * MANA_BAR
	if mana < cost:
		return
	mana = maxf(mana - cost, 0.0)
	_regen_delay = MANA_REGEN_DELAY
	mana_changed.emit(mana)
	_resolve_spell(spell)


## One spark: a tiny glowing mote of the spell's color that rises and
## fades around the caster's chest.
func _spawn_cast_spark(spell: Dictionary) -> void:
	if model == null:
		return
	var tint: Color = spell.get("proj_tint", spell.get("art_tint", Color(0.6, 0.5, 1.0)))
	var spark := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.045
	sm.height = 0.09
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = mat
	spark.mesh = sm
	var offset := Vector3(randf_range(-0.5, 0.5), randf_range(0.8, 1.6),
		randf_range(-0.5, 0.5))
	spark.position = model.global_position + offset
	get_parent().add_child(spark)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(spark, "position:y", spark.position.y + randf_range(0.2, 0.5), 0.45)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tw.chain().tween_callback(spark.queue_free)


func _resolve_spell(spell: Dictionary) -> void:
	match spell.get("effect", ""):
		"projectile":
			_launch_projectile(spell)
		"nova":
			_nova(spell)
		"heal":
			_cast_hope(spell)
		"wall":
			_cast_rootsheild(spell)


## Aim: camera forward, or toward the lock target when locked on.
func _aim_dir() -> Vector3:
	var game := get_tree().get_first_node_in_group("game")
	if game and game.get("lock_target") != null and is_instance_valid(game.lock_target):
		var d: Vector3 = game.lock_target.global_position - global_position
		d.y = 0.0
		return d.normalized() if d.length() > 0.01 else -global_transform.basis.z
	var cam := get_viewport().get_camera_3d()
	if cam:
		var f := -cam.global_transform.basis.z
		return f.normalized() if f.length() > 0.01 else -global_transform.basis.z
	return -global_transform.basis.z


func _launch_projectile(spell: Dictionary) -> void:
	var dir := _aim_dir()
	var p := Area3D.new()
	p.set_script(SpellProjectile)
	p.collision_layer = 0
	p.collision_mask = 1  # physical bodies on Base
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.35
	cs.shape = sph
	p.add_child(cs)
	var m := MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 0.22
	mm.height = 0.44
	var mat := StandardMaterial3D.new()
	mat.albedo_color = spell.get("proj_tint", Color(0.5, 0.4, 0.9))
	mat.emission_enabled = true
	mat.emission = spell.get("proj_tint", Color(0.5, 0.4, 0.9))
	mm.material = mat
	m.mesh = mm
	p.add_child(m)
	get_parent().add_child(p)
	p.setup(global_position + Vector3.UP * 1.3 + dir * 0.8, dir,
		spell.get("damage", 0), spell.get("range", 5) * SPELL_RANGE_UNIT,
		spell.get("school", "Void"), get_tree().get_first_node_in_group("game").lock_target
			if get_tree().get_first_node_in_group("game") else null,
		spell.get("keywords", []).has("Homing"),
		spell.get("keywords", []).has("Pierce"))


## Necrotic Wave: an instant sphere of death around the caster.
func _nova(spell: Dictionary) -> void:
	var radius: float = spell.get("range", 3) * SPELL_RANGE_UNIT
	var dmg: int = spell.get("damage", 0)
	for body in get_tree().get_nodes_in_group("enemies"):
		if not body.has_method("take_damage"):
			continue
		# Rylm-school immunity: never harm a Death-aligned being with
		# Death magik (hook for future Rylm-bound enemies).
		if body.get("rylm_alignment") == spell.get("school", ""):
			continue
		if body.global_position.distance_to(global_position) <= radius:
			body.take_damage(dmg, global_position)
	# Visual: an expanding SPHERE centered on the caster (no collision —
	# damage already resolved as a sphere pulse).
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.2, 0.7, 0.3, 0.45)
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.7, 0.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = mat
	sphere.mesh = sm
	sphere.position = global_position + Vector3.UP * 0.9
	get_parent().add_child(sphere)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sphere, "scale", Vector3.ONE * radius, 0.6)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.6)
	tw.chain().tween_callback(sphere.queue_free)


## Hope: heal 10% of max health over 5 s; the next damage instance is
## reduced by 25%. A faint golden glow wraps the player meanwhile.
func _cast_hope(spell: Dictionary) -> void:
	_hope_time = 5.0
	_hope_rate = max_health * 0.1 / 5.0
	next_damage_reduct = 0.25
	if model and model.get("mat_cloth") != null:
		var mat: StandardMaterial3D = model.mat_cloth
		mat.emission_enabled = true
		mat.emission = Color(0.8, 0.65, 0.2) * 0.5


func _update_hope(delta: float) -> void:
	if _hope_time <= 0.0:
		return
	_hope_time -= delta
	# Fractional healing accumulates so int() never eats it.
	_hope_accum += _hope_rate * delta
	if _hope_accum >= 1.0:
		health = mini(health + int(_hope_accum), max_health)
		_hope_accum = fmod(_hope_accum, 1.0)
		health_changed.emit(health, max_health)
	if _hope_time <= 0.0 and model and model.get("mat_cloth") != null:
		model.mat_cloth.emission_enabled = false


## Rootsheild: roots the caster through the channel (0.7 s extra), then
## raises a vine wall. An invisible line is drawn to max range first —
## the wall sprouts where it HITS terrain, so it can never spawn inside
## geometry or beyond it. Blocks damage from its outward side for 5 s
## and pricks anything it touches (1 dmg per tick).
func _cast_rootsheild(spell: Dictionary) -> void:
	var fwd := _aim_dir()
	# Ray from knee height out to max range; the wall roots at the hit
	# so the barrier doesn't tower overhead when it springs up.
	var from := global_position + Vector3.UP * 0.4
	var to := from + fwd * 4.0
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 32)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var wall_pos: Vector3 = hit.get("position", to) if not hit.is_empty() else to
	# The wall: a vine slab with real collision (blocks enemy bodies).
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 2.4, 0.4)
	cs.shape = box
	body.add_child(cs)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.0, 2.4, 0.4)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.35, 0.12)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = mat
	m.mesh = bm
	body.add_child(m)
	body.position = wall_pos + Vector3.UP * 1.2
	get_parent().add_child(body)
	body.look_at(body.position + fwd)
	var wall := {"pos": wall_pos + Vector3.UP * 1.2,
		"normal": fwd, "time": 5.0, "node": body, "tick": 0.5}
	active_walls.append(wall)
	# Vine tick damage: a small area around the wall pricks enemies.
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 1
	var acs := CollisionShape3D.new()
	var asph := SphereShape3D.new()
	asph.radius = 1.9
	acs.shape = asph
	area.add_child(acs)
	body.add_child(area)
	area.body_entered.connect(func(b) -> void:
		if b != self and b.has_method("take_damage") and wall["time"] > 0.0:
			b.take_damage(1, wall_pos))
	var tw := create_tween().set_loops(10)
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		if wall["time"] > 0.0:
			for b in area.get_overlapping_bodies():
				if b != self and b.has_method("take_damage"):
					b.take_damage(1, wall_pos))


## Walls tick down and dissolve when their 5 s is up.
func _update_walls(delta: float) -> void:
	for i in range(active_walls.size() - 1, -1, -1):
		var wall: Dictionary = active_walls[i]
		wall["time"] -= delta
		if wall["time"] <= 0.0:
			var node: Node3D = wall["node"]
			var tw := create_tween()
			tw.tween_property(node, "position:y", node.position.y - 2.4, 1.2)
			tw.parallel().tween_property(node, "visible", false, 0.0).set_delay(1.2)
			tw.tween_callback(node.queue_free)
			active_walls.remove_at(i)


## --- First spellbook ------------------------------------------------------------
func make_spells() -> Array:
	return [
		{
			"name": "Magika Bolt",
			"school": "Void",
			"cost": 0.5, "cast_time": 0.0, "range": 10,
			"damage": 10, "damage_type": "standard",
			"keywords": [], "effect": "projectile",
			"art_tint": Color(0.4, 0.3, 0.8),
			"proj_tint": Color(0.6, 0.45, 1.0),
			"description": "A simple bolt of raw magik sculpted and "
				+ "launched as a projectile.",
			"lore": "Before the Rylms were charted, all magik was Void. "
				+ "It is the ink, and every spell a word written with it.",
		},
		{
			"name": "Necrotic Wave",
			"short": "N. Wave",
			"school": "Death",
			"cost": 1.0, "cast_time": 0.0, "range": 3,
			"damage": 4, "damage_type": "death",
			"keywords": [], "effect": "nova",
			"art_tint": Color(0.1, 0.25, 0.15),
			"description": "A pulse of death that disrupts life around "
				+ "the caster, as detested as it is all things must "
				+ "eventually die.",
			"lore": "Gravediggers whistle while they work, it keeps the "
				+ "wave from listening for them.",
		},
		{
			"name": "Shard Strike",
			"short": "S. Strike",
			"school": "Physical",
			"cost": 1.0, "cast_time": 0.0, "range": 10,
			"damage": 10, "damage_type": "standard",
			"keywords": ["Homing"], "effect": "projectile",
			"art_tint": Color(0.45, 0.35, 0.2),
			"proj_tint": Color(0.8, 0.6, 0.3),
			"description": "Physical magic that manipulates the seen "
				+ "world, this spell gathers dust and loose dirt before "
				+ "hardening it into a piercing spike that is launched "
				+ "at the target.",
			"lore": "The earth resents being asked to fly, so it takes "
				+ "its resentment out on whatever it lands on.",
		},
		{
			"name": "Hope",
			"school": "Spiritual",
			"cost": 0.5, "cast_time": 0.0, "range": 1,
			"damage": 0, "damage_type": "",
			"keywords": [], "effect": "heal",
			"art_tint": Color(0.85, 0.75, 0.4),
			"description": "Fleeting and ephemeral, the swelling "
				+ "sensation of hope fills all living things in time. "
				+ "Restores 10% health over 5 s; the next instance of "
				+ "damage is reduced by 25%.",
			"lore": "It costs so little and is so hard to hold onto. "
				+ "Perhaps that is the lesson of the Spiritual Rylm.",
		},
		{
			"name": "Rootsheild",
			"school": "Life",
			"cost": 1.0, "cast_time": 0.7, "range": 1,
			"damage": 1, "damage_type": "physical",
			"keywords": [], "effect": "wall",
			"art_tint": Color(0.2, 0.5, 0.2),
			"description": "The living world is a complex microcosm of "
				+ "carefully balanced aspects, it is no surprise then "
				+ "that Life is the most disruptive of magiks. Roots "
				+ "the caster for 0.5 s, then raises a vine wall that "
				+ "blocks damage from that direction for 5 s.",
			"lore": "Ask a grove for shelter and it will ask what you "
				+ "have done for the soil lately.",
		},
	]


## --- Equipment & status effects ----------------------------------------------
## Equipped gear per slot: "hip", "back", "talisman" (item dicts or null).
var equipped := {"hip": null, "back": null, "talisman": null}
signal equipment_changed


## Weapon cycling: Fists + any equipped hip/back weapon. Left-box weapons
## (mouse wheel) replace each other.
func available_weapon_slots() -> Array:
	var out := ["fists"]
	if equipped.hip != null:
		out.append("hip")
	if equipped.back != null:
		out.append("back")
	return out


func active_weapon_item() -> Dictionary:
	var item = null
	match active_weapon_slot:
		"hip":
			item = equipped.hip
		"back":
			item = equipped.back
	if item == null:
		return {}
	return item


func active_weapon_name() -> String:
	var item: Dictionary = active_weapon_item()
	if item.is_empty():
		return "Fists"
	return item.get("name", "Fists")


func swap_weapon() -> void:
	var slots := available_weapon_slots()
	var idx := slots.find(active_weapon_slot)
	active_weapon_slot = slots[(idx + 1) % slots.size()]


## Is the player at DOUBLE a requirement (tooltip gold-outline rule)?
func stat_doubled(stat: String, need: int) -> bool:
	return stats.get(stat, 0) >= need * 2


## Overcharge: every point in a required stat above its requirement adds
## that fraction of damage (each stat counts progress toward double),
## capped at double damage. 3 Dex/5 Death vs req 2/5 = +50%.
func overcharge_mult(item: Dictionary) -> float:
	var reqs: Dictionary = item.get("requirements", {})
	var total := 0.0
	for stat in reqs:
		var need: int = reqs[stat]
		if need > 0:
			total += float(stats.get(stat, 0) - need) / float(need)
	return 1.0 + minf(total, 1.0)


## Damage for the current strike. Fists scale with Might; weapons use
## their own base/bonus scaled by the overcharge multiplier (floored).
func weapon_strike_damage(kind: String) -> int:
	var item: Dictionary = active_weapon_item()
	if item.is_empty() or not item.has("damage"):
		var base := LIGHT_DMG if kind == "light" else HEAVY_DMG
		return maxi(1, int(round(float(base) * might_damage_mult())))
	var dmg: Dictionary = item["damage"]
	var mult := overcharge_mult(item)
	var base: int = dmg.get("light" if kind == "light" else "heavy", 1)
	var bonus: int = int(float(dmg.get("bonus", 0)) * mult)
	return maxi(1, int(float(base) * mult)) + bonus

## Does the player meet the item's Rylm stat requirements?
func meets_requirements(item: Dictionary) -> bool:
	var reqs: Dictionary = item.get("requirements", {})
	for stat in reqs:
		if stats.get(stat, 0) < reqs[stat]:
			return false
	return true


## Equip into the item's slot. Returns "" on success or an error message.
func equip_item(item: Dictionary) -> String:
	var slot: String = item.get("slot", "")
	if slot == "" or not equipped.has(slot):
		return "Cannot be equipped."
	if not meets_requirements(item):
		return "You do not meet the requirements."
	var idx := bag.find(item)
	if idx < 0:
		return "Not in your bag."
	# Swap out anything already in the slot.
	var old = equipped[slot]
	if old != null:
		bag.append(old)
	bag.remove_at(idx)
	equipped[slot] = item
	equipment_changed.emit()
	return ""


## Unequip back to the bag (needs a free slot). Returns "" or an error.
func unequip_slot(slot: String) -> String:
	var item = equipped[slot]
	if item == null:
		return ""
	if bag.size() >= bag_capacity:
		return "Your bag is full."
	equipped[slot] = null
	bag.append(item)
	if slot == active_weapon_slot:
		active_weapon_slot = "fists"
	equipment_changed.emit()
	return ""


## Active status effects from all equipped gear: [{id, rank}].
func status_effects() -> Array:
	var out: Array = []
	for slot in equipped:
		var item = equipped[slot]
		if item == null:
			continue
		for eff in item.get("effects", []):
			out.append(eff)
	return out


## Bolster rank (0-5): makes that many first mana bars glow; a glowing
## bar refills twice as fast while it is the bar being refilled.
func bolster_rank() -> int:
	var best := 0
	for eff in status_effects():
		if eff.get("id", "") == "bolster":
			best = maxi(best, eff.get("rank", 1))
	return mini(best, 5)


var stats := {
	"health": 5,
	"magika": 5,
	"stamina": 5,
	"might": 2,
	"dexterity": 2,
	"life": 5,
	"death": 5,
	"matter": 5,
	"spirit": 5,
}

## Stats can never drop below 0: reductions past zero are HELD as debt and
## pin the stat at 0, absorbing future increases until repaid.
var stat_debt := {}


## Apply a stat change with the 0-floor + held-debt rule, then refresh.
func change_stat(stat: String, delta: int) -> void:
	var cur: int = stats.get(stat, 0)
	if delta < 0:
		var new_val: int = cur + delta
		if new_val < 0:
			stat_debt[stat] = stat_debt.get(stat, 0) - new_val
			stats[stat] = 0
		else:
			stats[stat] = new_val
	else:
		var debt: int = stat_debt.get(stat, 0)
		if debt > 0:
			var absorbed: int = mini(debt, delta)
			stat_debt[stat] = debt - absorbed
			delta -= absorbed
		stats[stat] = cur + delta
	apply_stats()


## Rylm shift upkeep: every 5 points in the matching Rylm stat discounts
## the drain by 0.05 mana/s — but shifting ALWAYS costs at least
## RYLM_UPKEEP_MIN (0.1/s), no matter the investment.
func rylm_upkeep(rylm_index: int) -> float:
	if rylm_index <= 0:
		return 0.0
	var stat_name: String = ["", "life", "death", "matter", "spirit"][rylm_index]
	var pts: int = stats.get(stat_name, 5)
	var upkeep := RYLM_DRAIN_RATE - RYLM_STAT_DISCOUNT * float(pts / 5)
	return maxf(upkeep, RYLM_UPKEEP_MIN)


## Might scales physical damage (might 2 = current values).
func might_damage_mult() -> float:
	return stats.get("might", 2) / 2.0


## Dexterity scales stamina costs (2 = current values) — higher dex,
## cheaper jumps/dashes/sprinting.
func dex_cost_mult() -> float:
	return 2.0 / maxf(float(stats.get("dexterity", 2)), 0.5)


## Dexterity extends dash distance (2 = current values).
func dex_dash_time() -> float:
	return DASH_TIME * (maxf(float(stats.get("dexterity", 2)), 0.5) / 2.0)


func mote_cost_at_level(lvl: int) -> int:
	return int(round(MOTE_COST_BASE * pow(MOTE_COST_GROWTH, lvl - 1)))


## Recompute engine stats from soul stats (call after any stat change).
## Per-point gains are deliberately modest: 5 HP / 2 mana / 2.5 stamina.
func apply_stats() -> void:
	max_health = MAX_HEALTH_BASE + 5 * (stats.health - 5)
	max_mana = MAX_MANA_BASE + 2.0 * (stats.magika - 5)
	max_stamina = MAX_STAMINA_BASE + 2.5 * (stats.stamina - 5)
	health = mini(health, max_health)
	mana = minf(mana, max_mana)
	stamina = minf(stamina, max_stamina)

## Stamina: dash costs 5, jump costs 30% of max, sprint drains 1% of max
## per second. Regen (3/s after a 0.5 s pause) is a provisional default —
## the regen rule wasn't specified yet.
const DASH_STAMINA := 5.0
const JUMP_STAMINA_PCT := 0.15
const SPRINT_DRAIN_PCT := 0.01
const SPRINT_SPEED_MULT := 1.25
const STAMINA_REGEN := 3.0
const STAMINA_REGEN_DELAY := 0.5

## Mana: base 20, four 5-mana bars. Being in a Rylm costs 1 per 1 s at
## base (doubled — shifts stay brief early on); every 5 points in the
## matching Rylm stat discounts upkeep by 0.05/s, NEVER below 0.1/s.
## The physical world regens 1 per 3 s after a 1 s pause, capped by the
## consumption rule (see mana_cap()).
const MANA_BAR := 5.0
const RYLM_DRAIN_RATE := 1.0
const RYLM_UPKEEP_MIN := 0.1
const RYLM_STAT_DISCOUNT := 0.05
## Mana regen: a normal bar fully recovers in 6 s; a Bolstered bar in 3 s.
const MANA_REGEN_RATE := 5.0 / 6.0
const MANA_BOLSTER_REGEN_RATE := 5.0 / 3.0
const MANA_REGEN_DELAY := 1.0

var health := MAX_HEALTH_BASE
var mana := MAX_MANA_BASE
var stamina := MAX_STAMINA_BASE
## Cumulative mana consumed (never reduced by regen) — sets the regen cap.
var _mana_consumed := 0.0
var _regen_delay := 0.0
var _stam_delay := 0.0

## True between reaching 0 health and respawning — suppresses further
## damage/knockback and gates the death sequence.
var is_dead := false

var _dash_timer := 0.0
var _dash_cd := 0.0
var _knockback_timer := 0.0
var _flash_tween: Tween

## Attack state: "" idle / "charge" / "windup" / "strike".
var _attack_state := ""
var _attack_kind := ""
var _attack_timer := 0.0
var _charge_timer := 0.0
var _attack_damage := 0
var _attack_hits: Array = []
var attack_volume: Area3D

@onready var mesh: MeshInstance3D = $PlayerMesh
@onready var model: Node3D = $Model


func _ready() -> void:
	add_to_group("player")
	apply_stats()
	# Starter gear for testing the bag and equipping.
	_starter_items()
	spells.assign(make_spells())
	# Attack volume: a sphere in front of the body, monitored only during
	# the strike frames. Detects physical bodies on Base.
	attack_volume = Area3D.new()
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.1
	shape.shape = sphere
	attack_volume.add_child(shape)
	attack_volume.position = Vector3(0, 1.2, -0.9)
	attack_volume.collision_layer = 0
	attack_volume.collision_mask = 1
	attack_volume.monitoring = false
	add_child(attack_volume)
	attack_volume.body_entered.connect(_on_attack_body)


## The active weapon's class (light/finesse/simple/heavy); Fists = simple.
func weapon_class() -> String:
	var wclass: String = active_weapon_item().get("class", "simple")
	return wclass if wclass in WEAPON_CLASS_STAM else "simple"


## Stamina cost of the next attack: 5% of max stamina as a flat int,
## scaled by weapon class.
func attack_stamina_cost() -> int:
	return maxi(1, int(round(max_stamina * ATTACK_STAMINA_PCT
		* WEAPON_CLASS_STAM[weapon_class()])))


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _attack_state == "" and is_on_floor() and _attack_cooldown <= 0.0:
				if event.ctrl_pressed:
					if stamina >= attack_stamina_cost():
						_begin_charge()
				elif stamina >= attack_stamina_cost():
					_begin_attack("light", weapon_strike_damage("light"))
		elif _attack_state == "charge":
			# Button released: the heavy swings almost immediately.
			_release_heavy()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT \
			and event.pressed and input_enabled:
		try_cast()


func _physics_process(delta: float) -> void:
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_update_hope(delta)
	_update_cast(delta)
	_update_walls(delta)
	# Heavier gravity: armored characters should fall like they weigh something.
	velocity.y += get_gravity().y * GRAVITY_MULT * delta

	if _knockback_timer > 0.0:
		# Being knocked back: control suspended so the shove isn't
		# cancelled by input and the player lands clear of the attacker.
		_knockback_timer -= delta
		move_and_slide()
		return

	if in_water:
		# Being washed: no ground control, no jumps — the current steers.
		velocity.x *= 1.0 - 2.0 * delta
		move_and_slide()
		return

	if is_on_floor() and Input.is_action_just_pressed("jump"):
		# Jumps cost 15% of max stamina, cheaper with Dexterity.
		var jump_cost := max_stamina * JUMP_STAMINA_PCT * dex_cost_mult()
		if stamina >= jump_cost:
			_use_stamina(jump_cost)
			velocity.y = JUMP_SPEED

	if _dash_timer > 0.0:
		# Mid-dash: keep the burst velocity, ignore input and steering.
		_dash_timer -= delta
		move_and_slide()
		return

	if is_on_floor():
		if Input.is_action_just_pressed("dash") and _dash_cd == 0.0 \
				and stamina >= DASH_STAMINA * dex_cost_mult():
			_use_stamina(DASH_STAMINA * dex_cost_mult())
			_start_dash()
			move_and_slide()
			return
		var want_dir := _move_dir()
		# Holding Shift while moving = sprint: a fifth faster, draining
		# 1% of max stamina per second (cheaper with Dexterity).
		var sprinting := want_dir != Vector3.ZERO \
			and Input.is_action_pressed("dash") and stamina > 0.0
		if sprinting:
			_use_stamina(delta * max_stamina * SPRINT_DRAIN_PCT * dex_cost_mult())
		var speed := SPEED * SPRINT_SPEED_MULT if sprinting else SPEED
		var target := want_dir * speed
		velocity.x = move_toward(velocity.x, target.x, ACCEL)
		velocity.z = move_toward(velocity.z, target.z, ACCEL)
	# Airborne (non-dash): momentum is NEARLY locked — direction keys nudge
	# the arc at ~10% effect, just enough to carry over a ledge lip.
	var air_target := _move_dir() * SPEED
	velocity.x = move_toward(velocity.x, air_target.x, AIR_ACCEL)
	velocity.z = move_toward(velocity.z, air_target.z, AIR_ACCEL)
	_update_attack(delta)
	_regen_stamina(delta)
	move_and_slide()


## --- Attacks ---------------------------------------------------------------

func _begin_attack(kind: String, dmg: int) -> void:
	_attack_kind = kind
	_attack_damage = maxi(1, int(round(float(dmg) * might_damage_mult()))) \
		if active_weapon_item().is_empty() else dmg
	_attack_state = "windup"
	var windup: float = HEAVY_RELEASE_WINDUP if kind == "heavy" else LIGHT_WINDUP
	# Daggers strike quick: half the heavy windup.
	if kind == "heavy" and active_weapon_item().get("fast_windup", false):
		windup *= 0.5
	_attack_timer = windup
	_attack_hits.clear()
	# Stamina drain + attack interval, scaled by the weapon class.
	_use_stamina(float(attack_stamina_cost()))
	_attack_cooldown = ATTACK_COOLDOWN * WEAPON_CLASS_CD[weapon_class()]


func _begin_charge() -> void:
	_attack_kind = "heavy"
	_attack_state = "charge"
	_charge_timer = 0.0
	_attack_hits.clear()


## Release the charged heavy: damage scales with how long it was held
## (30% on a tap, 100% at the 3 s cap), then a quick windup to the swing.
func _release_heavy() -> void:
	var frac := clampf(_charge_timer / HEAVY_CHARGE_TIME, 0.0, 1.0)
	var pct := HEAVY_MIN_PCT + (1.0 - HEAVY_MIN_PCT) * frac
	var item: Dictionary = active_weapon_item()
	_begin_attack("heavy", maxi(1, int(round(float(weapon_strike_damage("heavy")) * pct))))
	# A dagger heavy is a committed thrust: step forward on release,
	# no matter how long it was charged.
	if not item.is_empty() and item.get("lunge", false):
		velocity += -global_transform.basis.z * DAGGER_LUNGE_SPEED


func _update_attack(delta: float) -> void:
	if _attack_state == "":
		return
	if _attack_state == "charge":
		_charge_timer += delta
		if _charge_timer >= HEAVY_CHARGE_TIME + 0.2:
			# Held past full charge: auto-release at 100%.
			_release_heavy()
		return
	_attack_timer -= delta
	if _attack_state == "windup" and _attack_timer <= 0.0:
		# Strike: enable the volume, aim it where the camera looks, lunge.
		_attack_state = "strike"
		_attack_timer = STRIKE_TIME
		var cam := get_viewport().get_camera_3d()
		var fwd := -global_transform.basis.z
		if cam:
			fwd = -cam.global_transform.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized() if fwd.length() > 0.01 else fwd
		# The damage hitbox rides the weapon's tip when a weapon is
		# drawn (dagger/greatsword) — plus the weapon's bonus reach so
		# dagger strikes out-range the sentinel auras. Fists float ahead.
		var witem: Dictionary = active_weapon_item()
		if model and model.has_method("get_weapon_tip") and model.get_weapon_tip() != null:
			attack_volume.position = to_local(
				model.get_weapon_tip().global_position + fwd * witem.get("reach", 0.0))
		else:
			attack_volume.position = Vector3(0, 1.2, 0) + fwd * STRIKE_REACH
		attack_volume.monitoring = true
		attack_started.emit(_attack_kind)
		velocity.x += fwd.x * LUNGE_SPEED
		velocity.z += fwd.z * LUNGE_SPEED
	elif _attack_state == "strike" and _attack_timer <= 0.0:
		_attack_state = ""
		attack_volume.monitoring = false


## Bodies found by the attack volume during strike frames take the hit.
func _on_attack_body(body: Node3D) -> void:
	if _attack_state != "strike" or body == self or body in _attack_hits:
		return
	if body.has_method("take_damage"):
		_attack_hits.append(body)
		# Rylm-empowered: the same value again on top while shifted.
		var dmg := _attack_damage * (2 if rylm > 0 else 1)
		body.take_damage(dmg, global_position)


## Hide/show the humanoid model (Reality Tear parking).
func set_model_visible(v: bool) -> void:
	model.visible = v


## Camera-relative WASD unit direction (Vector3.ZERO when idle).
func _move_dir() -> Vector3:
	var input_dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_dir == Vector2.ZERO:
		return Vector3.ZERO
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.ZERO
	var cam_basis := cam.global_transform.basis
	var forward := -cam_basis.z
	var right := cam_basis.x
	forward.y = 0.0
	right.y = 0.0
	# NOTE: get_vector yields -1 for "up"/W, so flip the Y axis —
	# multiplying forward by raw input_dir.y inverted W/S.
	return (forward * -input_dir.y + right * input_dir.x).normalized()


func _start_dash() -> void:
	_dash_timer = dex_dash_time()
	_dash_cd = DASH_COOLDOWN
	var dir := _move_dir()
	if dir == Vector3.ZERO:
		# No direction held: BACKPEDAL — dash backward relative to the
		# camera instead of forward.
		var cam := get_viewport().get_camera_3d()
		var back: Vector3 = cam.global_transform.basis.z if cam \
			else -global_transform.basis.z
		back.y = 0.0
		dir = back.normalized()
	velocity.x = dir.x * DASH_SPEED
	velocity.z = dir.z * DASH_SPEED


## Called by enemies/areas that land a hit on this player.
func take_damage(amount: int, from_position: Vector3) -> void:
	if is_dead:
		return
	# Rootsheild walls block damage arriving from their outward side.
	for wall in active_walls:
		if wall["time"] > 0.0 \
				and (from_position - wall["pos"]).dot(wall["normal"]) > 0.0:
			return
	# Hope's second gift: the next damage instance is reduced by 25%.
	if next_damage_reduct > 0.0:
		amount = maxi(1, int(round(float(amount) * (1.0 - next_damage_reduct))))
		next_damage_reduct = 0.0
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health <= 0:
		# DEATH: no knockback, no damage box — hand off to the controller.
		is_dead = true
		var game := get_tree().get_first_node_in_group("game")
		if game and game.has_method("player_died"):
			game.player_died()
		return
	# Knockback: shoved AWAY from the strike point, lofted like a
	# backwards jump — far enough to exit the attacker's damage volume.
	var away := global_position - from_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -global_transform.basis.z
	velocity = away * KNOCKBACK_SPEED + Vector3.UP * KNOCKBACK_UP
	_knockback_timer = KNOCKBACK_TIME
	_dash_timer = 0.0
	_flash_red()


## Brief red flash across the character model — the only damage feedback
## on the model itself (no damage numbers).
func _flash_red() -> void:
	if model and model.has_method("flash_red"):
		model.flash_red()
		return
	var mat := mesh.get_active_material(0) as StandardMaterial3D
	if mat == null:
		return
	var orig := mat.albedo_color
	mat.albedo_color = Color(1.0, 0.12, 0.12)
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_property(mat, "albedo_color", orig, 0.45)


## Full restore — used by Reality Tear activation (and later, any full
## heal): tops up vitals and reopens every emptied mana bar.
func restore_vitals() -> void:
	health = max_health
	mana = max_mana
	stamina = max_stamina
	_regen_delay = 0.0
	health_changed.emit(health, max_health)
	mana_changed.emit(mana)
	stamina_changed.emit(stamina)


## --- Stamina ---------------------------------------------------------------

func _use_stamina(amount: float) -> void:
	stamina = maxf(stamina - amount, 0.0)
	_stam_delay = STAMINA_REGEN_DELAY
	stamina_changed.emit(stamina)


func _regen_stamina(delta: float) -> void:
	if _stam_delay > 0.0:
		_stam_delay -= delta
		return
	if stamina < max_stamina:
		stamina = minf(stamina + STAMINA_REGEN * delta, max_stamina)
		stamina_changed.emit(stamina)


## --- Mana -----------------------------------------------------------------

## Spend mana (Rylm upkeep). Returns false when the pool ran dry — the
## caller forces a return to the physical world.
func consume_mana(amount: float) -> bool:
	_regen_delay = MANA_REGEN_DELAY
	if mana <= 0.0:
		return false
	mana = maxf(mana - amount, 0.0)
	mana_changed.emit(mana)
	return mana > 0.0


## Regain mana while in the physical world, after the regen delay.
## Bar-aligned rule: a bar the player has not fully emptied regenerates
## up to its own top; fully-emptied bars stay empty (only a Reality
## Tear restores them). A BOLSTERED bar — the LAST bars of the ring,
## a low-mana safety net — regenerates faster (4 s vs 6 s per bar).
func regen_mana(delta: float) -> void:
	if _regen_delay > 0.0:
		_regen_delay -= delta
		return
	var cap := mana_cap()
	if mana < cap:
		var bar_being_refilled: int = clampi(
			int((max_mana - mana) / MANA_BAR), 0, int(max_mana / MANA_BAR) - 1)
		var rate := MANA_BOLSTER_REGEN_RATE if bar_is_bolstered(bar_being_refilled) \
			else MANA_REGEN_RATE
		mana = minf(mana + rate * delta, cap)
		mana_changed.emit(mana)


## Regen cap: the top of the bar mana currently sits in. Bars fully
## emptied below it do NOT regenerate.
func mana_cap() -> float:
	var emptied := int((max_mana - mana) / MANA_BAR)  # fully-emptied bars
	return clampf(max_mana - MANA_BAR * float(emptied), 0.0, max_mana)


## Bolstered bars are the LAST bars of the ring (Bolster I = the final
## bar; higher ranks add more from the bottom up) — a safety net that
## regenerates fast for low-mana moments.
func bar_is_bolstered(bar_index: int) -> bool:
	var bar_count := int(max_mana / MANA_BAR)
	return bar_index >= bar_count - bolster_rank()
