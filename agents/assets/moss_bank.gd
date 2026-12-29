@tool
extends RefCounted

# Positive relief buries roots rather than exposing their flat bases. Fade to
# datum at the original bank edges, arena floor, entry ramp and crossing.
static func build(forest: Node3D, left: int, right: int, arena: Vector3, radius: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7319
	noise.frequency = 0.19
	noise.fractal_octaves = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := (right - left) * 2 + 1
	for row in 341:
		var z := row * 0.5 - 85.0
		for col in width:
			var x := left + col * 0.5
			var lane := absf(z - forest.road_z(x))
			var edge := minf(minf(x - left, right - x), 85.0 - absf(z))
			var rim := Vector2(x - arena.x, z - arena.z).length() - radius
			var weight := smoothstep(0.0, 4.0, minf(edge, rim)) * smoothstep(57.0, 62.0, x)
			var n := noise.get_noise_2d(x, z)
			var height := weight * lerpf(0.018, 0.32, smoothstep(1.6, 5.0, lane)) * clampf(0.46 + n, 0.0, 1.0)
			var wear := (1.0 - smoothstep(1.3, 3.2, lane + n)) * smoothstep(57.0, 61.0, x) * smoothstep(0.0, 5.0, rim)
			st.set_color(Color(wear, clampf(n + 0.5, 0, 1), 0))
			st.add_vertex(Vector3(x, height, z))
			if row and col:
				var i := row * width + col
				for index in [i-width-1, i-width, i, i-width-1, i, i-1]:
					st.add_index(index)
	st.generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/terrain_moss_underlay.gdshader")
	mat.set_shader_parameter("forest_wear", true)
	surface.material_override = mat
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.collision_layer = 33
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	cs.shape = surface.mesh.create_trimesh_shape()
	body.add_child(cs)
	body.add_child(surface)
	# Preserve vertical bank faces and side collision without a coplanar lid.
	var walls := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners := [Vector3(left, 0, -85), Vector3(right, 0, -85),
		Vector3(right, 0, 85), Vector3(left, 0, 85)]
	for j in 4:
		var a: Vector3 = corners[j]
		var b: Vector3 = corners[(j+1)%4]
		for v in [a, a+Vector3.DOWN, b, b, a+Vector3.DOWN, b+Vector3.DOWN]:
			walls.add_vertex(v)
	walls.generate_normals()
	var soil := MeshInstance3D.new()
	soil.mesh = walls.commit()
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(0.22, 0.16, 0.11)
	soil.material_override = earth
	body.add_child(soil)
	var hull := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(right-left, 0.96, 170)
	hull.shape = box
	hull.position = Vector3((left+right)*0.5, -0.5, 0)
	body.add_child(hull)
	forest.add_child(body)
