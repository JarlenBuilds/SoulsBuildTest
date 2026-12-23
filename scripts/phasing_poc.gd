## PhasingPoC — Rylm-shifting Souls-like combat PoC. Godot 4.8, 3D.
##
## Physics layers (project.godot):
##   1 = Base                (the Real Rylm — physical world)
##   2 = Rylm_Life           (growth and vitality, green)
##   3 = Rylm_Death          (death, decay, rot, blackened)
##   4 = Rylm_Substance      (stone/rock + energized matter, earthy red)
##   5 = Rylm_Spirit         (auras and the divine, white/yellow/blue)
##
## CORE DESIGN: the player's BODY never leaves Base. Physics and visuals
## stay in the Real Rylm. What shifts is the HITBOX (child Area3D) plus
## the body's collision MASK (so Rylm-only test geometry becomes solid
## only in its matching Rylm).
##
## Controls: Ctrl+Up Life, Ctrl+Down Death, Ctrl+Left Substance, Ctrl+Right Spirit.
## Tapping the combo for the Rylm you are IN returns you to the Real Rylm.
## (Shift is the player's ground dash — see player.gd; it has no i-frames.)
class_name PhasingPoC
extends Node3D

enum Rylm { REAL = 0, LIFE = 1, DEATH = 2, SUBSTANCE = 3, SPIRIT = 4 }

const BASE_BIT := 1

## Screen-edge tint per Rylm. Alpha drives vignette strength.
const RYLM_EDGE_COLORS: Dictionary = {
	Rylm.REAL: Color(0.0, 0.0, 0.0, 0.0),
	Rylm.LIFE: Color(0.15, 0.75, 0.25, 0.5),
	Rylm.DEATH: Color(0.02, 0.0, 0.04, 0.75),
	Rylm.SUBSTANCE: Color(0.6, 0.25, 0.08, 0.5),
	Rylm.SPIRIT: Color(1.0, 0.92, 0.55, 0.45),
}

const RYLM_NAMES: Dictionary = {
	Rylm.REAL: "REAL RYLM",
	Rylm.LIFE: "LIFE RYLM",
	Rylm.DEATH: "DEATH RYLM",
	Rylm.SUBSTANCE: "RYLM OF SUBSTANCE",
	Rylm.SPIRIT: "RYLM OF SPIRIT",
}

## Input action -> Rylm it enters (pressing the ACTIVE one returns to Real).
const RYLM_ACTIONS: Dictionary = {
	"rylm_life": Rylm.LIFE,
	"rylm_death": Rylm.DEATH,
	"rylm_substance": Rylm.SUBSTANCE,
	"rylm_spirit": Rylm.SPIRIT,
}

var current_rylm: Rylm = Rylm.REAL

## NOTE: intentionally untyped — cross-class_name references require the
## editor's global class cache, which headless runs don't build.
@onready var player = $Player
## The player's damage hitbox — child Area3D named "Hitbox".
@onready var hitbox: Area3D = $Player/Hitbox
## Screen-edge vignette (CanvasLayer > ColorRect with rylm_vignette shader).
@onready var vignette: ColorRect = $RylmVignette/VignetteRect
## Debug HUD label.
@onready var rylm_label: Label = $HUD/RylmLabel
## Health orb (red circle draining as damage accumulates).
@onready var health_orb: ColorRect = $HUD/HealthOrb


func _ready() -> void:
	# Body LAYER permanently stays Base (physics + visuals never shift).
	player.collision_layer = BASE_BIT
	player.collision_mask = BASE_BIT
	player.health_changed.connect(_on_health_changed)
	_apply_rylm(Rylm.REAL)


func _unhandled_input(event: InputEvent) -> void:
	for action: String in RYLM_ACTIONS:
		if event.is_action_pressed(action):
			var target: Rylm = RYLM_ACTIONS[action]
			# Toggle: same combo exits back to the Real Rylm.
			_apply_rylm(Rylm.REAL if current_rylm == target else target)
			return


func _on_health_changed(new_health: int, max_health: int) -> void:
	health_orb.material.set_shader_parameter("fill", float(new_health) / float(max_health))


## Shift the HITBOX into a Rylm. Body stays in Base; its mask gains the
## Rylm bit so Rylm-only geometry is solid only in that Rylm.
func _apply_rylm(rylm: Rylm) -> void:
	current_rylm = rylm
	var rylm_bit := BASE_BIT if rylm == Rylm.REAL else 1 << rylm
	hitbox.collision_layer = rylm_bit
	hitbox.collision_mask = rylm_bit
	player.collision_mask = BASE_BIT if rylm == Rylm.REAL else BASE_BIT | rylm_bit
	vignette.material.set_shader_parameter("edge_color", RYLM_EDGE_COLORS[rylm])
	rylm_label.text = RYLM_NAMES[rylm]
