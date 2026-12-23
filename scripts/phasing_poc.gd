## PhasingPoC — Souls-like combat built on 4 layered phase states
## instead of a dodge roll. 3D.
##
## Physics layers (project.godot):
##   1 = Base     (the physical game world — terrain, walls, props)
##   2 = Phase_1
##   3 = Phase_2
##   4 = Phase_3
##   5 = Phase_4
##
## CORE DESIGN: the player's BODY never leaves Base. Feet always touch
## Base floors, mesh always renders — physical and visual medium stay in
## the original layer. What shifts is the player's HITBOX (an Area3D
## child of the body): reassigning its collision layer between
## Phase_1..4 moves the damage-relevant hitbox across phase planes.
## Phase_out (the dodge-roll replacement) drops all phase bits so no
## enemy attack can register while the body keeps walking on Base.
class_name PhasingPoC
extends Node3D

enum Phase { PHASE_1 = 1, PHASE_2 = 2, PHASE_3 = 3, PHASE_4 = 4 }

## Seconds the hitbox spends fully phased out before snapping to Phase_1.
const PHASE_DURATION := 0.75
const BASE_BIT := 1

@export var starting_phase: Phase = Phase.PHASE_1

var _phase_timer := 0.0
var _phased_out := false

@onready var player: CharacterBody3D = $Player
## The player's damage hitbox — expected as a child Area3D named "Hitbox".
@onready var hitbox: Area3D = $Player/Hitbox

var current_phase: Phase = Phase.PHASE_1


func _ready() -> void:
	# Body permanently lives in Base: physics + visuals never shift.
	player.collision_layer = BASE_BIT
	player.collision_mask = BASE_BIT
	_apply_phase(starting_phase)


func _unhandled_input(event: InputEvent) -> void:
	# Q/E cycle which phase the hitbox occupies; Space phases OUT.
	if event.is_action_pressed("cycle_phase_next"):
		_apply_phase(_next_phase())
	elif event.is_action_pressed("cycle_phase_prev"):
		_apply_phase(_prev_phase())
	elif event.is_action_pressed("phase_out") and not _phased_out:
		_phase_out()


func _physics_process(delta: float) -> void:
	if _phased_out:
		_phase_timer -= delta
		if _phase_timer <= 0.0:
			_apply_phase(Phase.PHASE_1)


## Shift the HITBOX into a phase. Body stays in Base untouched.
func _apply_phase(phase: Phase) -> void:
	_phased_out = false
	current_phase = phase
	var phase_bit := 1 << phase          # Phase_1 -> layer 2 bit, etc.
	hitbox.collision_layer = phase_bit   # enemies attacking in this phase can hit us
	hitbox.collision_mask = phase_bit    # we detect attacks that share this phase


## Full evasion: hitbox leaves every phase. No attack anywhere can
## register, but the body still collides with the Base world normally.
func _phase_out() -> void:
	_phased_out = true
	_phase_timer = PHASE_DURATION
	hitbox.collision_layer = 0
	hitbox.collision_mask = 0


func _next_phase() -> Phase:
	return Phase.PHASE_1 if current_phase == Phase.PHASE_4 else current_phase + 1


func _prev_phase() -> Phase:
	return Phase.PHASE_4 if current_phase == Phase.PHASE_1 else current_phase - 1
