## PhasingPoC — Souls-like combat built on 4 layered phase states
## instead of a dodge roll.
##
## Phase layers (project.godot physics layers):
##   1 = World_Shared  (terrain, static geometry — exists in ALL phases)
##   2 = Phase_1 (default player plane)
##   3 = Phase_2
##   4 = Phase_3
##   5 = Phase_4
##
## PoC goal: demonstrate that switching the player's collision layer/mask
## between Phase_1..4 grants i-frames-style evasion ("phasing out") and
## reveals/hides enemies and geometry per phase.
class_name PhasingPoC
extends Node

enum Phase { PHASE_1 = 1, PHASE_2 = 2, PHASE_3 = 3, PHASE_4 = 4 }

## Seconds the player spends phased out before snapping back to Phase_1.
const PHASE_DURATION := 0.75
## Layer bit for World_Shared — always kept on.
const WORLD_SHARED_BIT := 1

@export var starting_phase: Phase = Phase.PHASE_1

var _phase_timer := 0.0
var _phased_out := false

@onready var player: CharacterBody2D = $Player


func _ready() -> void:
	_apply_phase(starting_phase)


func _unhandled_input(event: InputEvent) -> void:
	# Q/E cycle phases; Space phases OUT (evasion) then auto-return.
	if event.is_action_pressed("cycle_phase_next"):
		_apply_phase((_current_phase() % 4) + 1)
	elif event.is_action_pressed("cycle_phase_prev"):
		_apply_phase(4 if _current_phase() == 1 else _current_phase() - 1)
	elif event.is_action_pressed("phase_out") and not _phased_out:
		_phase_out()


func _physics_process(delta: float) -> void:
	if _phased_out:
		_phase_timer -= delta
		if _phase_timer <= 0.0:
			_phased_out = false
			_apply_phase(Phase.PHASE_1)


## Player collides with World_Shared + its own phase layer only.
func _apply_phase(phase: Phase) -> void:
	_phased_out = false
	var phase_bit := 1 << phase  # Phase_1 -> layer 2 bit, etc.
	player.collision_layer = WORLD_SHARED_BIT | phase_bit
	player.collision_mask = WORLD_SHARED_BIT | phase_bit


## Full evasion: drop all phase bits (world still collides so we don't
## fall through floors, but enemies in any phase can't touch us).
func _phase_out() -> void:
	_phased_out = true
	_phase_timer = PHASE_DURATION
	player.collision_layer = WORLD_SHARED_BIT
	player.collision_mask = WORLD_SHARED_BIT


func _current_phase() -> int:
	# Recover phase index from the collision layer bits (2..5).
	for i in range(4):
		if player.collision_layer & (1 << (i + 1)):
			return i + 1
	return 1
