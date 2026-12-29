extends RefCounted
const Brush = preload('res://agents/assets/forest_obstacles.gd')
const Stones = preload('res://agents/assets/old_stones.gd')

# Visual only. Don't stretch the obstacle's blocking colliders across the river.
static func windfall() -> MeshInstance3D:
	var source := Brush.new().build('D',12)
	var trunk := source.get_node('Brush') as MeshInstance3D
	source.remove_child(trunk)
	source.free()
	trunk.scale.x = 2.45
	trunk.position = Vector3(-1.17,.75,0)
	return trunk

# Centre on the reach at mean water level. Keep the top faces level for landing.
# x, z, width, depth, thickness, tread elevation, yaw, wet stone value, seed
const LEDGES = [
	[-4.04,.19,2.65,1.62,.79,.56,-24,.68,17],
	[-2.15,-.35,2.04,1.45,.63,.33,112,1.11,61],
	[-.32,-.58,2.71,2.03,.76,.46,17,.81,39],
	[1.74,.24,2.12,1.32,.58,.28,-141,.56,92],
	[3.84,.42,2.55,1.84,.8,.52,156,.96,48],
]

static func shelves(wakes: Array[Vector3], z_offset: float) -> Node3D:
	var group := Node3D.new()
	for r in LEDGES:
		var step := Stones.build(Stones.Kind.SHELF,r[2],r[3],r[4],r[8])
		step.position = Vector3(r[0],r[5]-r[4],r[1])
		step.rotation.y = deg_to_rad(r[6])
		step.get_child(0).material_override.set_shader_parameter('stone_value',r[7])
		group.add_child(step)
		wakes.append(Vector3(r[0],r[1]+z_offset,.23*(r[2]+r[3])))
	return group
