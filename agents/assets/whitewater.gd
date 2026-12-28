extends RefCounted
## Centred at mean water level. Local +Z downstream. Visual only; preserve river trigger.
## Rocks are local (x,z,radius) in metres, up to eight per reach.
const WATER = preload('res://agents/assets/whitewater.gdshader')
static var grain: ImageTexture

static func build(width: float, length_m: float, rocks: Array[Vector3], speed := 2.4) -> MeshInstance3D:
	assert(width > 0 and length_m > 0 and rocks.size() <= 8)
	if not grain:
		var noise := FastNoiseLite.new()
		noise.frequency = .033
		noise.fractal_octaves = 5
		var image := noise.get_seamless_image(1024,1024)
		image.generate_mipmaps()
		grain = ImageTexture.create_from_image(image)
	var grid := PlaneMesh.new()
	grid.size = Vector2(width,length_m)
	grid.subdivide_width = ceili(width * 6.)
	grid.subdivide_depth = ceili(length_m * 7.)
	var mat := ShaderMaterial.new()
	mat.shader = WATER
	mat.set_shader_parameter('grain',grain)
	mat.set_shader_parameter('speed',speed)
	mat.set_shader_parameter('half_width',width*.5)
	var wakes := PackedVector3Array(rocks)
	wakes.resize(8)
	mat.set_shader_parameter('rocks',wakes)
	mat.set_shader_parameter('count',rocks.size())
	var surface := MeshInstance3D.new()
	surface.mesh = grid
	surface.extra_cull_margin = .2
	surface.material_override = mat
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return surface
