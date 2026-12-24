## PhaseGeometry — a solid body that only exists in certain Rylms.
## `solid_rylms` lists where it blocks (0 = Real, 1-4 = Rylms); in every
## other Rylm it becomes passable (translucent, collision off). Used for
## ruins, plant blockages, Rylm-only platforms and the rotating walls.
extends StaticBody3D

## Rylm indices where this geometry is SOLID. 0 = Real.
@export var solid_rylms: Array[int] = [0]
## When not solid: show translucent (ruins) or vanish entirely (Rylm-only
## plants/platforms)?
@export var vanish_when_passthrough := false
## Meshes tinted by the controller when phase state changes.
@export var tint := Color(0.35, 0.32, 0.28)

var _mats: Array = []


func _ready() -> void:
	add_to_group("phase_geometry")
	collision_layer = 1 | 32
	collision_mask = 0
	_collect_mats(self)


func _collect_mats(node: Node) -> void:
	if node is MeshInstance3D:
		var mat := (node as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		if mat != null:
			_mats.append(mat)
	for child in node.get_children():
		_collect_mats(child)


## Called by the controller whenever the player shifts Rylms.
func apply_rylm(player_rylm: int) -> void:
	var solid: bool = player_rylm in solid_rylms
	collision_layer = (1 | 32) if solid else 0
	for node in _mats.size():
		var mat: StandardMaterial3D = _mats[node]
		if solid:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		elif vanish_when_passthrough:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.0)
		else:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.25)
	if not solid and vanish_when_passthrough:
		visible = false
	else:
		visible = true
