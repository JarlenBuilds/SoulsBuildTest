extends SceneTree
# Concept art study only — The Verdant Maw arrival vista (Options A, B, C).
# No gameplay edits, no map placement. Renders 3 full plates + 1600x900 board to /data/concepts/verdant_maw/.

const OUT_DIR := "/data/concepts/verdant_maw"
const BONE_SHADER := preload("res://agents/assets/verdant_maw_bone.gdshader")
const TREE_BUILDER := preload("res://agents/assets/forest_trees.gd")
const FONT_BOLD := preload("res://references/fonts/Cinzel-Bold.ttf")
const FONT_BODY := preload("res://references/fonts/Cormorant-Medium.ttf")

var _noise := FastNoiseLite.new()
var _fg_spire: Node3D
var _fg_snag: Node3D

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600, 900)
	DirAccess.make_dir_recursive_absolute(OUT_DIR)

	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.08
	_noise.fractal_octaves = 4

	# Build real dark-fantasy foreground pine & snag prototypes from our approved vegetation set
	var tb := TREE_BUILDER.new()
	_fg_spire = tb.build("A", 13)
	_fg_snag = tb.build("C", 19)

	var plates: Array[Image] = []
	var names := ["A_sunken_crown", "B_broken_profile", "C_overgrown_hollow"]

	for variant in 3:
		var world := _build_variant_scene(variant)
		root.add_child(world)
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [OUT_DIR, names[variant]])
		plates.append(img.duplicate())
		root.remove_child(world)
		world.queue_free()
		await process_frame

	await _compose_board(plates)
	_fg_spire.queue_free()
	_fg_snag.queue_free()
	quit(0)

func _make_mat(mode: int, moss: float, blood_y: float, fog_col: Color, fog_dens: float, mist_y: float, mist_str: float, warmth: float = 0.45) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = BONE_SHADER
	m.set_shader_parameter("surface_mode", mode)
	m.set_shader_parameter("moss_amount", moss)
	m.set_shader_parameter("blood_stain_y", blood_y)
	m.set_shader_parameter("fog_color", Vector3(fog_col.r, fog_col.g, fog_col.b))
	m.set_shader_parameter("fog_density", fog_dens)
	m.set_shader_parameter("mist_height", mist_y)
	m.set_shader_parameter("mist_strength", mist_str)
	m.set_shader_parameter("bone_warmth", warmth)
	return m

func _build_variant_scene(variant: int) -> Node3D:
	var scene := Node3D.new()

	# Cohesive dark-fantasy deep-emerald atmosphere across all 3 options, with distinct composition/mood
	var fog_col: Color
	var sky_top: Color
	var sky_hor: Color
	var sky_gnd: Color
	var sun_col: Color
	var sun_energy: float
	var sun_rot: Vector3
	var amb_col: Color
	var amb_energy: float
	var moss_amt: float
	var fog_dens: float
	var mist_y: float
	var mist_str: float

	if variant == 0:
		# A: The Sunken Crown — upright half-buried titan, braided Bloodfalls, overcast emerald sky
		fog_col = Color(0.075, 0.23, 0.19)
		sky_top = Color(0.028, 0.11, 0.095)
		sky_hor = Color(0.14, 0.37, 0.29)
		sky_gnd = Color(0.025, 0.08, 0.07)
		sun_col = Color(0.84, 0.96, 0.88)
		sun_energy = 2.15
		sun_rot = Vector3(deg_to_rad(-32.0), deg_to_rad(36.0), 0.0)
		amb_col = Color(0.13, 0.28, 0.23)
		amb_energy = 0.65
		moss_amt = 0.60
		fog_dens = 0.0040
		mist_y = -18.0
		mist_str = 0.70
	elif variant == 1:
		# B: The Broken Profile — three-quarter horned behemoth jutting over chasm, dramatic rim-lit emerald rift
		fog_col = Color(0.065, 0.24, 0.20)
		sky_top = Color(0.022, 0.085, 0.090)
		sky_hor = Color(0.17, 0.44, 0.34)
		sky_gnd = Color(0.022, 0.075, 0.072)
		sun_col = Color(0.86, 0.98, 0.90)
		sun_energy = 2.35
		sun_rot = Vector3(deg_to_rad(-28.0), deg_to_rad(-42.0), 0.0)
		amb_col = Color(0.12, 0.27, 0.24)
		amb_energy = 0.64
		moss_amt = 0.54
		fog_dens = 0.0038
		mist_y = -18.0
		mist_str = 0.66
	else:
		# C: The Overgrown Hollow — tilted cranium draped in moss, vines & dense miniature pines
		fog_col = Color(0.08, 0.25, 0.19)
		sky_top = Color(0.032, 0.12, 0.092)
		sky_hor = Color(0.14, 0.38, 0.27)
		sky_gnd = Color(0.028, 0.09, 0.068)
		sun_col = Color(0.84, 0.96, 0.84)
		sun_energy = 2.10
		sun_rot = Vector3(deg_to_rad(-38.0), deg_to_rad(-24.0), 0.0)
		amb_col = Color(0.14, 0.31, 0.22)
		amb_energy = 0.72
		moss_amt = 0.82
		fog_dens = 0.0044
		mist_y = -15.0
		mist_str = 0.76

	# Environment & Sky
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = sky_top
	smat.sky_horizon_color = sky_hor
	smat.sky_curve = 0.24
	smat.ground_bottom_color = sky_gnd
	smat.ground_horizon_color = sky_hor * 0.68
	smat.sun_angle_max = 16.0
	smat.sun_curve = 0.25
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = amb_col
	env.ambient_light_energy = amb_energy
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	we.environment = env
	scene.add_child(we)

	# Key Directional Light (strong 3D sculptural relief on bone ridges & road)
	var key := DirectionalLight3D.new()
	key.light_color = sun_col
	key.light_energy = sun_energy
	key.rotation = sun_rot
	key.shadow_enabled = true
	scene.add_child(key)

	# Rim / Violet-Emerald Magic Fill Light
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.62, 0.42, 0.86) if variant == 1 else Color(0.34, 0.66, 0.56)
	fill.light_energy = 0.56 if variant == 1 else 0.44
	fill.rotation = Vector3(deg_to_rad(18.0), deg_to_rad(152.0), 0.0)
	scene.add_child(fill)

	# Crimson bounce light illuminating the jaw & cliff behind the Bloodfalls
	var blood_light := OmniLight3D.new()
	blood_light.light_color = Color(0.95, 0.14, 0.12)
	blood_light.light_energy = 4.2
	blood_light.omni_range = 48.0
	blood_light.position = Vector3(6.0, -10.0, -48.0) if variant != 1 else Vector3(-6.0, -8.0, -44.0)
	scene.add_child(blood_light)

	# Materials
	var bone_mat := _make_mat(0, moss_amt, -6.5 if variant != 2 else -9.0, fog_col, fog_dens, mist_y, mist_str, 0.48 if variant != 1 else 0.36)
	var cliff_mat := _make_mat(1, moss_amt, -40.0, fog_col, fog_dens, mist_y, mist_str)
	var road_mat := _make_mat(2, moss_amt, -40.0, fog_col, fog_dens, mist_y, mist_str)
	var blood_mat := _make_mat(3, 0.0, 0.0, fog_col, fog_dens, mist_y, mist_str)

	# Skull placement per variant (consistent colossal titan anatomy, distinct posture/angle)
	var skull_root := Node3D.new()
	var skull_pos: Vector3
	var skull_rot: Vector3
	var skull_scale := Vector3.ONE
	if variant == 0:
		skull_pos = Vector3(7.0, 14.0, -78.0)
		skull_rot = Vector3(deg_to_rad(6.0), deg_to_rad(-9.0), deg_to_rad(-5.0))
	elif variant == 1:
		skull_pos = Vector3(-11.0, 16.0, -74.0)
		skull_rot = Vector3(deg_to_rad(8.0), deg_to_rad(44.0), deg_to_rad(-8.0))
		skull_scale = Vector3(1.06, 1.05, 1.12)
	else:
		skull_pos = Vector3(5.0, 11.0, -78.0)
		skull_rot = Vector3(deg_to_rad(-8.0), deg_to_rad(-20.0), deg_to_rad(24.0))
		skull_scale = Vector3(1.10, 1.03, 1.08)

	skull_root.position = skull_pos
	skull_root.rotation = skull_rot
	skull_root.scale = skull_scale
	scene.add_child(skull_root)

	# Build Gargantuan Skull
	var tree_anchors: Array[Dictionary] = []
	_build_skull_assembly(skull_root, variant, bone_mat, tree_anchors)

	# Build Mountain Massif & Sheer Cliff Behind the Bloodfalls
	_build_mountain_backdrop(scene, variant, cliff_mat)

	# Build Prominent Cascading Bloodfalls + Crimson Plunge Pool
	_build_bloodfalls(scene, skull_root, variant, blood_mat, fog_col)

	# Scatter hundreds of truly tiny dwarfed pines on the skull & flanking crests
	_scatter_dwarfed_pines(scene, skull_root, variant, tree_anchors, fog_col)

	# Build Sculpted Mountainside Arrival Road + Real Foreground Pines + Traveller + Tear
	_build_mountainside_road(scene, variant, road_mat, cliff_mat, fog_col)

	# Build Layered Emerald Cloud Strata + Luminous Purple Arcane Sparks
	_build_sky_atmosphere(scene, variant, fog_col)

	# Camera framing per variant
	var cam := Camera3D.new()
	cam.fov = 48.0 if variant != 2 else 50.0
	cam.near = 0.3
	cam.far = 600.0
	scene.add_child(cam)
	if variant == 0:
		cam.look_at_from_position(Vector3(-13.0, 6.2, 23.0), Vector3(6.0, 5.5, -74.0), Vector3.UP)
	elif variant == 1:
		cam.look_at_from_position(Vector3(17.5, 7.2, 22.0), Vector3(-9.0, 8.5, -70.0), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(-11.0, 16.0, 23.0), Vector3(4.0, 2.5, -76.0), Vector3.UP)
	cam.current = true

	return scene

func _eval_cranium(theta: float, phi: float, variant: int) -> Vector3:
	var ux := sin(theta) * cos(phi)
	var uy := sin(phi)
	var uz := cos(theta) * cos(phi)

	var r_base := 23.5
	var sx := 1.02
	var sy := 1.12
	var sz := 1.16 if variant != 1 else 1.28

	# Taper lower face into maxilla
	var lower := smoothstep(0.12, -0.58, uy)
	var front := smoothstep(-0.15, 0.45, uz)
	sx *= lerpf(1.0, 0.65, lower * (0.4 + 0.6 * front))
	sz *= lerpf(1.0, 1.15 if variant != 1 else 1.22, lower * front)

	var p := Vector3(ux * sx, uy * sy, uz * sz) * r_base

	if p.y < -12.0 and uz > 0.0:
		p.y = lerpf(p.y, -12.2, smoothstep(0.0, 0.35, uz) * 0.72)

	# Heavy sculpted supraorbital brow ridge
	if uz > 0.35:
		var brow_y := exp(-pow((uy - 0.25) / 0.105, 2.0))
		var brow_x := smoothstep(0.68, 0.10, absf(ux))
		var brow_bump := brow_y * brow_x * smoothstep(0.35, 0.72, uz) * 4.2
		p.z += brow_bump
		p.y += brow_bump * 0.16

	# Deep hollowed eye sockets with sharp bony orbital rims
	if uz > 0.28:
		var ex := (absf(ux) - 0.31) / 0.185
		var ey := (uy - 0.03) / 0.155
		var d_eye := sqrt(ex * ex + ey * ey)
		var orbit_depth := smoothstep(1.00, 0.20, d_eye) * smoothstep(0.28, 0.62, uz)
		p.z -= orbit_depth * 9.2
		p.x += signf(ux) * orbit_depth * 0.7
		var rim := exp(-pow((d_eye - 1.07) / 0.14, 2.0)) * smoothstep(0.32, 0.68, uz)
		p.z += rim * 1.85

	# Crisp nasal bridge & deep triangular piriform nasal cavity
	if uz > 0.42:
		var bridge := exp(-pow(ux / 0.09, 2.0)) * exp(-pow((uy - 0.12) / 0.12, 2.0))
		p.z += bridge * 2.5
		if uy < 0.02 and uy > -0.35:
			var t_n := clampf((0.02 - uy) / 0.33, 0.0, 1.0)
			var half_w := lerpf(0.045, 0.155, pow(t_n, 0.75))
			var d_nose := absf(ux) / half_w
			var nose_cut := smoothstep(1.08, 0.24, d_nose) * smoothstep(-0.35, -0.25, uy) * smoothstep(0.02, -0.05, uy)
			p.z -= nose_cut * 7.4

	# Prominent zygomatic cheekbones & deep sub-malar cheek hollows
	if uz > 0.05:
		var z_arch := exp(-pow((absf(ux) - 0.54) / 0.15, 2.0)) * exp(-pow((uy + 0.09) / 0.11, 2.0))
		p.x += signf(ux) * z_arch * 3.8
		p.z += z_arch * 2.6
		var hollow := exp(-pow((absf(ux) - 0.46) / 0.15, 2.0)) * exp(-pow((uy + 0.32) / 0.13, 2.0)) * smoothstep(0.15, 0.55, uz)
		p.z -= hollow * 4.0
		p.x -= signf(ux) * hollow * 2.2

	# Sunken temples
	var temple := exp(-pow((absf(ux) - 0.80) / 0.15, 2.0)) * exp(-pow((uy - 0.18) / 0.20, 2.0)) * smoothstep(-0.25, 0.35, uz)
	p.x -= signf(ux) * temple * 2.6

	# Geological-scale craggy weathering & fractures
	var n1 := _noise.get_noise_3d(p.x * 0.85 + variant * 17.0, p.y * 0.85, p.z * 0.85)
	var n2 := _noise.get_noise_3d(p.x * 2.4, p.y * 2.4, p.z * 2.4)
	p += Vector3(ux, uy, uz) * (n1 * 2.3 + n2 * 0.72)
	return p

func _build_weathered_tooth(height: float, width: float, is_canine: bool, bone_mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var segs := 8
	var pts: Array[Vector3] = []
	pts.resize((rings + 1) * (segs + 1))
	for r in rings + 1:
		var t := float(r) / float(rings)
		var y := -t * height
		var taper := lerpf(1.0, 0.22 if is_canine else 0.58, pow(t, 1.3))
		var curve_z := sin(t * 2.2) * width * 0.22
		for s in segs + 1:
			var a := float(s) / float(segs) * TAU
			var rx := width * taper * (1.0 if is_canine else 0.92)
			var rz := width * taper * (0.95 if is_canine else 0.62)
			var chip := _noise.get_noise_3d(cos(a) * 4.0 + height, y * 1.4, sin(a) * 4.0) * width * 0.16
			pts[r * (segs + 1) + s] = Vector3(cos(a) * rx + chip, y, sin(a) * rz + curve_z)
	for r in rings:
		for s in segs:
			var a := r * (segs + 1) + s
			var b := a + 1
			var c := (r + 1) * (segs + 1) + s
			var d := c + 1
			st.add_vertex(pts[a]); st.add_vertex(pts[c]); st.add_vertex(pts[b])
			st.add_vertex(pts[b]); st.add_vertex(pts[c]); st.add_vertex(pts[d])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = bone_mat
	return mi

func _build_skull_assembly(parent: Node3D, variant: int, bone_mat: Material, tree_anchors: Array[Dictionary]) -> void:
	# 1. Sculpted Cranium + Maxilla mesh
	var cols := 92
	var rows := 62
	var grid: Array[Vector3] = []
	grid.resize((rows + 1) * (cols + 1))

	for r in rows + 1:
		var v := float(r) / float(rows)
		var phi := lerpf(PI * 0.49, -PI * 0.42, v)
		for c in cols + 1:
			var u := float(c) / float(cols)
			var theta := u * TAU
			grid[r * (cols + 1) + c] = _eval_cranium(theta, phi, variant)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows:
		for c in cols:
			var i00 := r * (cols + 1) + c
			var i10 := i00 + 1
			var i01 := (r + 1) * (cols + 1) + c
			var i11 := i01 + 1
			var p00 := grid[i00]
			var p10 := grid[i10]
			var p01 := grid[i01]
			var p11 := grid[i11]
			st.add_vertex(p00); st.add_vertex(p10); st.add_vertex(p01)
			st.add_vertex(p10); st.add_vertex(p11); st.add_vertex(p01)

			if r > 2 and r < rows - 12 and (r % 2 == 0) and (c % 2 == 0):
				var nrm := (p01 - p00).cross(p10 - p00).normalized()
				if nrm.y > 0.54 and p00.y > -2.5:
					var in_eye := (absf(p00.x) > 2.8 and absf(p00.x) < 12.0 and p00.y > -4.5 and p00.y < 6.0 and p00.z > 13.5)
					if not in_eye:
						tree_anchors.append({"pos": p00, "nrm": nrm})

	st.generate_normals()
	var cranium_mi := MeshInstance3D.new()
	cranium_mi.mesh = st.commit()
	cranium_mi.material_override = bone_mat
	parent.add_child(cranium_mi)

	# 2. Dark cavernous interior backing
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color(0.008, 0.016, 0.015)
	dark_mat.roughness = 1.0
	var inner_mi := MeshInstance3D.new()
	var inner_s := SphereMesh.new()
	inner_s.radius = 17.8
	inner_s.height = 35.6
	inner_mi.mesh = inner_s
	inner_mi.material_override = dark_mat
	inner_mi.position = Vector3(0.0, -1.8, 4.8)
	parent.add_child(inner_mi)

	# 3. Sculpted Weathered Upper Teeth (varied incisors, canines, molars + broken gaps)
	var tooth_angles := [-1.05, -0.82, -0.60, -0.40, -0.22, -0.07, 0.08, 0.24, 0.42, 0.62, 0.84, 1.06]
	for idx in tooth_angles.size():
		if variant == 0 and idx == 6:
			continue
		if variant == 2 and (idx == 4 or idx == 8):
			continue
		var ang: float = tooth_angles[idx]
		var is_canine := (idx == 2 or idx == 9)
		var t_h := 5.4 if is_canine else (3.4 + fmod(float(idx * 37), 1.3))
		var t_w := 1.45 if is_canine else 1.25
		var t_mi := _build_weathered_tooth(t_h, t_w, is_canine, bone_mat)
		t_mi.position = Vector3(sin(ang) * 11.4, -11.4, 12.2 + cos(ang) * 12.0)
		t_mi.rotation = Vector3(deg_to_rad(5.0), ang, -ang * 0.10)
		parent.add_child(t_mi)

	# 4. Parted / Cracked Lower Mandible overhanging the Bloodfalls
	var jaw_root := Node3D.new()
	jaw_root.position = Vector3(0.0, -10.8, 5.2)
	jaw_root.rotation = Vector3(deg_to_rad(25.0 if variant != 2 else 30.0), 0.0, deg_to_rad(-3.0 if variant == 1 else 2.0))
	parent.add_child(jaw_root)

	var jaw_st := SurfaceTool.new()
	jaw_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var j_segs := 30
	var j_ring := 10
	var j_pts: Array[Vector3] = []
	j_pts.resize((j_segs + 1) * (j_ring + 1))
	for s in j_segs + 1:
		var t := float(s) / float(j_segs)
		var ang := lerpf(-1.42, 1.42, t)
		var cx := sin(ang) * 13.8
		var cz := cos(ang) * 17.8 + 1.5
		var cy := lerpf(-1.5, -10.8, cos(ang * 0.72))
		if absf(ang) < 0.18:
			cy -= (0.18 - absf(ang)) * 8.0
		var rad_x := lerpf(3.3, 2.3, absf(ang) / 1.42)
		var rad_y := lerpf(4.0, 2.5, absf(ang) / 1.42)
		var tang := Vector3(cos(ang) * 13.8, 0.0, -sin(ang) * 17.8).normalized()
		var out_n := Vector3(tang.z, 0.0, -tang.x).normalized()
		for k in j_ring + 1:
			var ka := float(k) / float(j_ring) * TAU
			var p := Vector3(cx, cy, cz) + out_n * (cos(ka) * rad_x) + Vector3.UP * (sin(ka) * rad_y)
			var jn := _noise.get_noise_3d(p.x * 1.1, p.y * 1.1, p.z * 1.1)
			j_pts[s * (j_ring + 1) + k] = p + out_n * (jn * 1.2)
	for s in j_segs:
		for k in j_ring:
			var a := s * (j_ring + 1) + k
			var b := a + 1
			var c := (s + 1) * (j_ring + 1) + k
			var d := c + 1
			jaw_st.add_vertex(j_pts[a]); jaw_st.add_vertex(j_pts[b]); jaw_st.add_vertex(j_pts[c])
			jaw_st.add_vertex(j_pts[c]); jaw_st.add_vertex(j_pts[b]); jaw_st.add_vertex(j_pts[d])
	jaw_st.generate_normals()
	var jaw_mi := MeshInstance3D.new()
	jaw_mi.mesh = jaw_st.commit()
	jaw_mi.material_override = bone_mat
	jaw_root.add_child(jaw_mi)

	# Lower teeth
	for ang in [-0.85, -0.58, -0.34, -0.14, 0.16, 0.38, 0.62, 0.88]:
		var lt := _build_weathered_tooth(3.1, 1.05, false, bone_mat)
		lt.position = Vector3(sin(ang) * 12.8, lerpf(-1.0, -7.2, cos(ang * 0.72)) + 2.6, cos(ang) * 17.0 + 1.5)
		lt.rotation = Vector3(PI, ang, 0.0)
		jaw_root.add_child(lt)

	# 5. Option B: Fractured Behemoth Horn Roots
	if variant == 1:
		for side in [-1.0, 1.0]:
			var h_st := SurfaceTool.new()
			h_st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var h_segs := 18
			var h_ring := 9
			var h_pts: Array[Vector3] = []
			h_pts.resize((h_segs + 1) * (h_ring + 1))
			var max_len := 25.0 if side < 0.0 else 15.0
			for s in h_segs + 1:
				var t := float(s) / float(h_segs)
				var center := Vector3(
					side * (16.5 + t * max_len * 0.72 + sin(t * 2.2) * 3.5),
					12.5 + t * max_len * 0.60 - pow(t, 2.0) * 5.0,
					-3.5 - t * max_len * 0.75
				)
				var rad := lerpf(5.4, 1.1 if side < 0.0 else 2.7, t)
				for k in h_ring + 1:
					var ka := float(k) / float(h_ring) * TAU
					var off := Vector3(cos(ka) * rad, sin(ka) * rad, sin(ka + 1.1) * rad * 0.4)
					var hn := _noise.get_noise_3d(center.x + off.x, center.y + off.y, center.z + off.z)
					h_pts[s * (h_ring + 1) + k] = center + off * (1.0 + hn * 0.28)
			for s in h_segs:
				for k in h_ring:
					var a := s * (h_ring + 1) + k
					var b := a + 1
					var c := (s + 1) * (h_ring + 1) + k
					var d := c + 1
					h_st.add_vertex(h_pts[a]); h_st.add_vertex(h_pts[c]); h_st.add_vertex(h_pts[b])
					h_st.add_vertex(h_pts[b]); h_st.add_vertex(h_pts[c]); h_st.add_vertex(h_pts[d])
			h_st.generate_normals()
			var h_mi := MeshInstance3D.new()
			h_mi.mesh = h_st.commit()
			h_mi.material_override = bone_mat
			parent.add_child(h_mi)

	# 6. Option C: Hanging Moss & Vine Curtains draping over brow and cheekbones
	if variant == 2:
		var vine_mat := StandardMaterial3D.new()
		vine_mat.albedo_color = Color(0.10, 0.24, 0.10)
		vine_mat.roughness = 0.96
		var rng := RandomNumberGenerator.new()
		rng.seed = 909
		for _v in 26:
			var vx := rng.randf_range(-17.0, 17.0)
			var vy := rng.randf_range(4.0, 14.0)
			var vz := rng.randf_range(16.0, 25.0)
			var vlen := rng.randf_range(4.5, 11.5)
			var vm := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = rng.randf_range(0.32, 0.65)
			cm.bottom_radius = 0.08
			cm.height = vlen
			cm.radial_segments = 5
			vm.mesh = cm
			vm.material_override = vine_mat
			vm.position = Vector3(vx, vy - vlen * 0.5, vz)
			vm.rotation = Vector3(0.0, 0.0, deg_to_rad(-24.0)) # Hang vertically in world space!
			parent.add_child(vm)

func _build_cliff_ridge(width: float, depth: float, height: float, seed_off: float, cliff_mat: Material) -> MeshInstance3D:
	var cols := 36
	var rows := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	pts.resize((rows + 1) * (cols + 1))
	for r in rows + 1:
		var v := float(r) / float(rows) - 0.5
		for c in cols + 1:
			var u := float(c) / float(cols) - 0.5
			var x := u * width
			var z := v * depth
			var falloff := clampf(1.0 - pow(u * 2.0, 2.0) * 0.85 - pow(v * 2.0, 2.0) * 0.85, 0.0, 1.0)
			var n1 := _noise.get_noise_2d(x * 0.05 + seed_off, z * 0.05)
			var n2 := _noise.get_noise_2d(x * 0.16 - seed_off, z * 0.16)
			var y := (pow(falloff, 0.65) * height) * (0.78 + 0.35 * n1 + 0.14 * n2) - 42.0
			pts[r * (cols + 1) + c] = Vector3(x, y, z)
	for r in rows:
		for c in cols:
			var a := r * (cols + 1) + c
			var b := a + 1
			var cc := (r + 1) * (cols + 1) + c
			var d := cc + 1
			st.add_vertex(pts[a]); st.add_vertex(pts[b]); st.add_vertex(pts[cc])
			st.add_vertex(pts[cc]); st.add_vertex(pts[b]); st.add_vertex(pts[d])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = cliff_mat
	return mi

func _build_mountain_backdrop(scene: Node3D, variant: int, cliff_mat: Material) -> void:
	# Main mountain massif cradling the back of the skull
	var main_cliff := _build_cliff_ridge(195.0, 110.0, 66.0 if variant != 2 else 58.0, 11.0 + variant * 19.0, cliff_mat)
	main_cliff.position = Vector3(10.0 if variant != 1 else -18.0, -4.0, -104.0)
	scene.add_child(main_cliff)

	# Sheer dark cliff drop seated BEHIND the jaw so Bloodfalls cascade cleanly in front of it
	var drop_cliff := _build_cliff_ridge(82.0, 38.0, 44.0, 43.0 + variant * 7.0, cliff_mat)
	drop_cliff.position = Vector3(7.0 if variant != 1 else -12.0, -12.0, -86.0)
	scene.add_child(drop_cliff)

	# Flanking distant valley shoulders
	var left_ridge := _build_cliff_ridge(135.0, 95.0, 70.0, 71.0 + variant * 5.0, cliff_mat)
	left_ridge.position = Vector3(-82.0, 0.0, -116.0)
	scene.add_child(left_ridge)

	var right_ridge := _build_cliff_ridge(140.0, 95.0, 66.0, 93.0 + variant * 13.0, cliff_mat)
	right_ridge.position = Vector3(92.0, -2.0, -110.0)
	scene.add_child(right_ridge)

	# Deep chasm floor
	var floor_mi := _build_cliff_ridge(260.0, 200.0, 10.0, 121.0, cliff_mat)
	floor_mi.position = Vector3(0.0, -18.0, -45.0)
	scene.add_child(floor_mi)

func _build_bloodfalls(scene: Node3D, skull_root: Node3D, variant: int, blood_mat: Material, fog_col: Color) -> void:
	# Prominent arterial crimson cataracts spilling directly from the open jaw & teeth down the cliff
	var streams: Array[Dictionary] = []
	if variant == 0:
		streams = [
			{"orig": Vector3(-5.2, -13.0, 24.0), "w": 3.2, "drop": 48.0, "fwd": 10.5},
			{"orig": Vector3(0.2, -13.5, 25.2), "w": 6.4, "drop": 50.0, "fwd": 12.8},
			{"orig": Vector3(5.6, -12.8, 23.6), "w": 3.6, "drop": 47.0, "fwd": 10.0},
			{"orig": Vector3(9.6, -12.0, 20.8), "w": 2.2, "drop": 44.0, "fwd": 8.0},
		]
	elif variant == 1:
		streams = [
			{"orig": Vector3(1.8, -13.2, 25.0), "w": 7.2, "drop": 52.0, "fwd": 13.5},
			{"orig": Vector3(7.4, -12.5, 22.4), "w": 4.4, "drop": 50.0, "fwd": 11.2},
			{"orig": Vector3(-3.6, -13.4, 24.2), "w": 3.0, "drop": 48.0, "fwd": 9.8},
		]
	else:
		streams = [
			{"orig": Vector3(-6.2, -13.0, 23.8), "w": 4.2, "drop": 46.0, "fwd": 10.8},
			{"orig": Vector3(-0.8, -13.6, 25.0), "w": 6.6, "drop": 48.0, "fwd": 13.0},
			{"orig": Vector3(4.8, -12.8, 23.4), "w": 3.8, "drop": 45.0, "fwd": 9.6},
		]

	var xform := skull_root.transform
	var pool_center := Vector3.ZERO
	for s_idx in streams.size():
		var info: Dictionary = streams[s_idx]
		var start_w: Vector3 = xform * info["orig"]
		var w: float = info["w"]
		var drop: float = info["drop"]
		var fwd: float = info["fwd"]
		if s_idx == 1 or (variant == 1 and s_idx == 0):
			pool_center = Vector3(start_w.x, start_w.y - drop * 0.78, start_w.z + fwd + 4.0)

		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var segs := 24
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for i in segs + 1:
			var t := float(i) / float(segs)
			var y := start_w.y - t * drop
			var z := start_w.z + 2.2 + pow(t, 0.58) * fwd
			var x := start_w.x + sin(t * 5.2 + s_idx * 1.4) * 1.0
			# Stepped ledge kick for Option C
			if variant == 2:
				z += smoothstep(0.35, 0.55, t) * 3.2 + smoothstep(0.68, 0.85, t) * 2.5
			var half_w := w * (0.48 + 0.62 * t)
			var p_l := Vector3(x - half_w, y, z + 0.45)
			var p_r := Vector3(x + half_w, y, z - 0.45)
			if i > 0:
				# Front-facing winding (+Z toward camera)
				st.add_vertex(prev_l); st.add_vertex(prev_r); st.add_vertex(p_l)
				st.add_vertex(prev_r); st.add_vertex(p_r); st.add_vertex(p_l)
			prev_l = p_l
			prev_r = p_r
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = blood_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scene.add_child(mi)

		# Crimson-stained mist plume at base of each cataract
		var plume := _make_soft_disc(13.0 + w * 2.0, Color(0.68, 0.14, 0.14, 0.44).lerp(Color(fog_col.r, fog_col.g, fog_col.b, 0.36), 0.25))
		plume.position = Vector3(start_w.x, start_w.y - drop * 0.72, start_w.z + fwd + 3.5)
		scene.add_child(plume)

	# Glowing crimson plunge-river ribbon in the chasm below
	var river := MeshInstance3D.new()
	var rm := PlaneMesh.new()
	rm.size = Vector2(28.0, 26.0)
	river.mesh = rm
	river.material_override = blood_mat
	river.position = pool_center + Vector3(0.0, -2.0, 6.0)
	scene.add_child(river)

func _make_soft_disc(radius: float, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	for i in segs:
		var a0 := float(i) / float(segs) * TAU
		var a1 := float(i + 1) / float(segs) * TAU
		st.set_color(col)
		st.add_vertex(Vector3.ZERO)
		st.set_color(Color(col.r, col.g, col.b, 0.0))
		st.add_vertex(Vector3(cos(a0) * radius, sin(a0) * radius * 0.55, 0.0))
		st.set_color(Color(col.r, col.g, col.b, 0.0))
		st.add_vertex(Vector3(cos(a1) * radius, sin(a1) * radius * 0.55, 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _build_tiny_pine_prototype(col_dark: Color) -> ArrayMesh:
	# Irregular 4-tier conifer silhouette for microscopic dwarfed pines on the mountain skull
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := [
		{"y0": 0.14, "y1": 0.44, "r": 0.28},
		{"y0": 0.34, "y1": 0.66, "r": 0.23},
		{"y0": 0.54, "y1": 0.86, "r": 0.17},
		{"y0": 0.74, "y1": 1.06, "r": 0.10},
	]
	var segs := 7
	for t_i in tiers.size():
		var tier: Dictionary = tiers[t_i]
		var y0: float = tier["y0"]
		var y1: float = tier["y1"]
		var rad: float = tier["r"]
		var tip := Vector3(0.0, y1, 0.0)
		for i in segs:
			var a0 := float(i) / float(segs) * TAU + t_i * 0.4
			var a1 := float(i + 1) / float(segs) * TAU + t_i * 0.4
			var r0 := rad * (0.85 if i % 2 == 0 else 1.12)
			var r1 := rad * (1.12 if i % 2 == 0 else 0.85)
			var p0 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p1 := Vector3(cos(a1) * r1, y0, sin(a1) * r1)
			st.set_color(col_dark * 0.72)
			st.add_vertex(p0)
			st.set_color(col_dark * 0.72)
			st.add_vertex(p1)
			st.set_color(col_dark * 1.32)
			st.add_vertex(tip)
	st.generate_normals()
	return st.commit()

func _scatter_dwarfed_pines(scene: Node3D, skull_root: Node3D, variant: int, tree_anchors: Array[Dictionary], fog_col: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4091 + variant * 777

	var xforms: Array[Transform3D] = []
	var sx := skull_root.transform

	# 1. Hundreds of MICROSCOPIC dwarfed pines (0.55–1.35 m tall against a 48 m skull!)
	var density := 3 if variant != 2 else 4
	for anc in tree_anchors:
		var lp: Vector3 = anc["pos"]
		for _d in density:
			if rng.randf() > (0.62 if variant != 2 else 0.82):
				continue
			var jitter := Vector3(rng.randf_range(-1.0, 1.0), -0.15, rng.randf_range(-1.0, 1.0))
			var wp := sx * (lp + jitter)
			var sc := rng.randf_range(0.55, 1.35)
			var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc * 0.82, sc * 1.45, sc * 0.82))
			xforms.append(Transform3D(b, wp))

	# 2. Distant cliff-crest pine stands flanking the skull massif
	for _i in 220:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var x := side * rng.randf_range(28.0, 96.0)
		var z := rng.randf_range(-114.0, -72.0)
		var y := rng.randf_range(3.0, 19.0)
		var sc := rng.randf_range(1.2, 2.5)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sc * 0.85, sc * 1.45, sc * 0.85))
		xforms.append(Transform3D(b, Vector3(x, y, z)))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _build_tiny_pine_prototype(Color(0.055, 0.14, 0.075).lerp(fog_col, 0.22))
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var pmat := StandardMaterial3D.new()
	pmat.vertex_color_use_as_albedo = true
	pmat.roughness = 0.95
	mmi.material_override = pmat
	scene.add_child(mmi)

func _build_mountainside_road(scene: Node3D, variant: int, road_mat: Material, cliff_mat: Material, fog_col: Color) -> void:
	# Multi-column sculpted winding mountainside road + organic uphill bank & cliffside drop
	var road_st := SurfaceTool.new()
	road_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bank_st := SurfaceTool.new()
	bank_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var segs := 36
	var r_cols := 6
	var road_grid: Array[Vector3] = []
	road_grid.resize((segs + 1) * (r_cols + 1))

	var bank_offsets := [-26.0, -14.0, -6.5, 6.5, 14.0, 26.0]
	var traveller_pos := Vector3.ZERO
	var road_centers: Array[Vector3] = []

	for i in segs + 1:
		var t := float(i) / float(segs)
		var z := lerpf(28.0, -34.0, t)
		var cx: float
		var cy: float
		if variant == 0:
			cx = lerpf(-13.5, 3.0, pow(t, 0.88)) + sin(t * 4.4) * 4.8
			cy = lerpf(3.0, -8.5, t)
		elif variant == 1:
			cx = lerpf(16.0, -1.5, pow(t, 0.85)) - sin(t * 4.0) * 4.4
			cy = lerpf(4.2, -7.8, t)
		else:
			cx = lerpf(-11.5, -1.0, pow(t, 0.82)) + sin(t * 4.8) * 5.0
			cy = lerpf(12.2, -3.5, t)
		road_centers.append(Vector3(cx, cy, z))

		var half_w := lerpf(4.8, 3.5, t)
		for c in r_cols + 1:
			var u := float(c) / float(r_cols) * 2.0 - 1.0 # -1..+1
			var x := cx + u * half_w
			var crown := (1.0 - u * u) * 0.25
			var rut := -0.14 * exp(-pow((absf(u) - 0.38) / 0.18, 2.0))
			var rough_y := _noise.get_noise_2d(x * 0.35, z * 0.35) * 0.22
			road_grid[i * (r_cols + 1) + c] = Vector3(x, cy + crown + rut + rough_y, z)

		if i == 8:
			traveller_pos = Vector3(cx + (0.4 if variant != 1 else -0.4), cy + 0.18, z)

	for i in segs:
		for c in r_cols:
			var a := i * (r_cols + 1) + c
			var b := a + 1
			var cc := (i + 1) * (r_cols + 1) + c
			var d := cc + 1
			road_st.add_vertex(road_grid[a]); road_st.add_vertex(road_grid[cc]); road_st.add_vertex(road_grid[b])
			road_st.add_vertex(road_grid[b]); road_st.add_vertex(road_grid[cc]); road_st.add_vertex(road_grid[d])

	road_st.generate_normals()
	var road_mi := MeshInstance3D.new()
	road_mi.mesh = road_st.commit()
	road_mi.material_override = road_mat
	scene.add_child(road_mi)

	# Uphill rocky bank on outer side + steep craggy cliff dropping into chasm on inner side
	var prev_l0 := Vector3.ZERO
	var prev_l1 := Vector3.ZERO
	var prev_l2 := Vector3.ZERO
	var prev_r0 := Vector3.ZERO
	var prev_r1 := Vector3.ZERO
	var prev_r2 := Vector3.ZERO
	for i in segs + 1:
		var p_l0 := road_grid[i * (r_cols + 1)]
		var p_r0 := road_grid[i * (r_cols + 1) + r_cols]
		var n_l := _noise.get_noise_2d(p_l0.x * 0.15, p_l0.z * 0.15) * 2.5
		var n_r := _noise.get_noise_2d(p_r0.x * 0.15, p_r0.z * 0.15) * 2.5
		var left_uphill := (variant != 1)
		var p_l1 := p_l0 + Vector3(-5.5, (2.6 if left_uphill else -4.2) + n_l, 0.0)
		var p_l2 := p_l0 + Vector3(-22.0, (9.5 if left_uphill else -24.0) + n_l * 1.8, 0.0)
		var p_r1 := p_r0 + Vector3(5.5, (-4.2 if left_uphill else 2.6) + n_r, 0.0)
		var p_r2 := p_r0 + Vector3(22.0, (-24.0 if left_uphill else 9.5) + n_r * 1.8, 0.0)
		if i > 0:
			bank_st.add_vertex(prev_l1); bank_st.add_vertex(p_l1); bank_st.add_vertex(prev_l0)
			bank_st.add_vertex(prev_l0); bank_st.add_vertex(p_l1); bank_st.add_vertex(p_l0)
			bank_st.add_vertex(prev_l2); bank_st.add_vertex(p_l2); bank_st.add_vertex(prev_l1)
			bank_st.add_vertex(prev_l1); bank_st.add_vertex(p_l2); bank_st.add_vertex(p_l1)

			bank_st.add_vertex(prev_r0); bank_st.add_vertex(p_r0); bank_st.add_vertex(prev_r1)
			bank_st.add_vertex(prev_r1); bank_st.add_vertex(p_r0); bank_st.add_vertex(p_r1)
			bank_st.add_vertex(prev_r1); bank_st.add_vertex(p_r1); bank_st.add_vertex(prev_r2)
			bank_st.add_vertex(prev_r2); bank_st.add_vertex(p_r1); bank_st.add_vertex(p_r2)
		prev_l0 = p_l0; prev_l1 = p_l1; prev_l2 = p_l2
		prev_r0 = p_r0; prev_r1 = p_r1; prev_r2 = p_r2

	bank_st.generate_normals()
	var bank_mi := MeshInstance3D.new()
	bank_mi.mesh = bank_st.commit()
	bank_mi.material_override = cliff_mat
	scene.add_child(bank_mi)

	# Roadside mossy kerb boulders anchoring the road naturally into the mountain
	var rng := RandomNumberGenerator.new()
	rng.seed = 505 + variant * 41
	for i in range(3, 28, 3):
		var rc: Vector3 = road_centers[i]
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.35:
				continue
			var bm := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = rng.randf_range(0.65, 1.45)
			sm.height = sm.radius * rng.randf_range(1.1, 1.6)
			sm.radial_segments = 8
			sm.rings = 5
			bm.mesh = sm
			bm.material_override = cliff_mat
			bm.position = rc + Vector3(side * rng.randf_range(3.8, 5.6), rng.randf_range(-0.3, 0.4), rng.randf_range(-1.2, 1.2))
			bm.scale = Vector3(1.2, 0.72, 1.0)
			scene.add_child(bm)

	# Real high-detail dark-fantasy foreground pines & dead snag from forest_trees.gd!
	var fg_specs: Array[Dictionary]
	if variant == 0:
		fg_specs = [
			{"pos": Vector3(-23.0, 3.2, 11.0), "sc": 0.44, "yaw": 0.4, "snag": false},
			{"pos": Vector3(-19.5, 0.2, -3.0), "sc": 0.38, "yaw": 2.1, "snag": false},
			{"pos": Vector3(13.5, -5.5, 2.0), "sc": 0.34, "yaw": 1.2, "snag": true},
		]
	elif variant == 1:
		fg_specs = [
			{"pos": Vector3(25.0, 4.5, 10.0), "sc": 0.44, "yaw": 1.1, "snag": false},
			{"pos": Vector3(20.5, 1.0, -4.0), "sc": 0.36, "yaw": 2.7, "snag": false},
			{"pos": Vector3(-14.5, -5.0, 4.0), "sc": 0.32, "yaw": 0.5, "snag": true},
		]
	else:
		fg_specs = [
			{"pos": Vector3(-21.0, 12.0, 10.0), "sc": 0.42, "yaw": 0.8, "snag": false},
			{"pos": Vector3(14.5, 5.5, 6.0), "sc": 0.36, "yaw": 2.3, "snag": false},
			{"pos": Vector3(-16.0, 7.5, -5.0), "sc": 0.32, "yaw": 1.7, "snag": true},
		]
	for spec in fg_specs:
		var inst: Node3D = (_fg_snag if spec["snag"] else _fg_spire).duplicate()
		inst.position = spec["pos"]
		var s: float = spec["sc"]
		inst.scale = Vector3(s, s, s)
		inst.rotation = Vector3(0.0, spec["yaw"], 0.0)
		scene.add_child(inst)

	# Lone hooded traveller silhouette on the worn road (instant human scale anchor)
	var fig := Node3D.new()
	fig.position = traveller_pos
	var fig_mat := StandardMaterial3D.new()
	fig_mat.albedo_color = Color(0.11, 0.08, 0.07)
	fig_mat.roughness = 0.94
	var cloak := MeshInstance3D.new()
	var cloak_m := CylinderMesh.new()
	cloak_m.top_radius = 0.20
	cloak_m.bottom_radius = 0.46
	cloak_m.height = 1.52
	cloak.mesh = cloak_m
	cloak.position = Vector3(0.0, 0.76, 0.0)
	cloak.material_override = fig_mat
	fig.add_child(cloak)
	var hood := MeshInstance3D.new()
	var hood_m := SphereMesh.new()
	hood_m.radius = 0.24
	hood_m.height = 0.48
	hood.mesh = hood_m
	hood.position = Vector3(0.0, 1.66, 0.0)
	hood.material_override = fig_mat
	fig.add_child(hood)
	scene.add_child(fig)

	# Subtle Realm Tear arrival shimmer beside the start of the road
	var tear_pos := traveller_pos + Vector3(-4.0 if variant != 1 else 4.0, 2.2, 3.8)
	var tear_glow := _make_soft_disc(2.8, Color(0.68, 0.34, 0.98, 0.48))
	tear_glow.position = tear_pos
	scene.add_child(tear_glow)
	var tear_core := _make_soft_disc(0.95, Color(1.0, 0.88, 0.65, 0.88))
	tear_core.position = tear_pos + Vector3(0.0, 0.0, 0.1)
	scene.add_child(tear_core)

	# Layered emerald chasm mist separating foreground road from skull massif
	for m_i in 7:
		var mist := _make_soft_disc(32.0 + m_i * 5.0, Color(fog_col.r * 1.30, fog_col.g * 1.30, fog_col.b * 1.24, 0.22 if variant != 2 else 0.30))
		mist.position = Vector3(-52.0 + m_i * 18.0, -15.0 + sin(m_i * 1.3) * 4.5, -40.0 - m_i * 2.5)
		scene.add_child(mist)

func _build_sky_atmosphere(scene: Node3D, variant: int, fog_col: Color) -> void:
	# Painterly layered emerald storm-cloud strata
	var rng := RandomNumberGenerator.new()
	rng.seed = 8821 + variant * 313
	for i in 18:
		var c_col: Color
		if i % 3 == 0:
			c_col = Color(0.03, 0.12, 0.10, 0.52)
		elif i % 3 == 1:
			c_col = Color(0.14, 0.40, 0.31, 0.30)
		else:
			c_col = Color(0.24, 0.58, 0.44, 0.26 if variant != 1 else 0.38)
		var cloud := _make_soft_disc(rng.randf_range(42.0, 96.0), c_col)
		cloud.position = Vector3(rng.randf_range(-170.0, 170.0), rng.randf_range(24.0, 86.0), rng.randf_range(-230.0, -145.0))
		scene.add_child(cloud)

	# Luminous purple arcane sparks (bright lavender core + soft amethyst halo)
	var spark_count := 36 if variant == 0 else (64 if variant == 1 else 52)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.albedo_color = Color(0.95, 0.80, 1.0)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(0.84, 0.48, 1.0)
	spark_mat.emission_energy_multiplier = 3.2

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var quad := SphereMesh.new()
	quad.radius = 0.18
	quad.height = 1.15 if variant == 1 else 0.48
	quad.radial_segments = 6
	quad.rings = 4
	mm.mesh = quad
	mm.instance_count = spark_count

	for i in spark_count:
		var sx := rng.randf_range(-58.0, 58.0)
		var sy := rng.randf_range(-12.0, 44.0)
		var sz := rng.randf_range(-92.0, 4.0)
		var sc := rng.randf_range(0.55, 1.45)
		var rot := Basis(Vector3.FORWARD, rng.randf_range(-0.45, 0.45)).scaled(Vector3(sc * 0.60, sc * (1.85 if variant == 1 else 1.1), sc * 0.60))
		mm.set_instance_transform(i, Transform3D(rot, Vector3(sx, sy, sz)))
		# Add soft purple glow halo to the brighter sparks
		if i % 3 == 0:
			var halo := _make_soft_disc(sc * (3.2 if variant == 1 else 2.2), Color(0.68, 0.28, 0.98, 0.34))
			halo.position = Vector3(sx, sy, sz)
			scene.add_child(halo)

	var smi := MultiMeshInstance3D.new()
	smi.multimesh = mm
	smi.material_override = spark_mat
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(smi)

func _add_label(parent: Node, text: String, pos: Vector2, font: Font, size: int, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.modulate = col
	parent.add_child(l)

func _compose_board(plates: Array[Image]) -> void:
	var ui := Node2D.new()
	var bg := ColorRect.new()
	bg.size = Vector2(1600, 900)
	bg.color = Color("101618")
	ui.add_child(bg)

	var rule := ColorRect.new()
	rule.position = Vector2(24, 76)
	rule.size = Vector2(1552, 2)
	rule.color = Color("8F7444")
	ui.add_child(rule)

	_add_label(ui, "THE VERDANT MAW   /   ARRIVAL VISTA CONCEPT STUDY", Vector2(24, 18), FONT_BOLD, 30, Color("ECD28F"))
	_add_label(ui, "LIFE PLANE  —  MOUNTAIN SKULL, DWARFED PINES, BLOODFALLS, MOUNTAINSIDE ROAD, EMERALD SKY & VIOLET SPARKS", Vector2(24, 52), FONT_BODY, 19, Color("BCC8BE"))

	var titles := [
		"A   THE SUNKEN CROWN",
		"B   THE BROKEN PROFILE",
		"C   THE OVERGROWN HOLLOW",
	]
	var notes := [
		"Upright half-buried titan facing the arrival road.\nBraided crimson Bloodfalls pouring between teeth.\nMoody emerald overcast + rising violet spores.",
		"Three-quarter horned behemoth jutting over chasm.\nThunderous side-jaw Bloodfalls curtain down cliff.\nRim-lit emerald sky rift + active violet crackle.",
		"Tilted cranium draped in moss, vines & tiny pines.\nStepped crimson Bloodfalls spilling into mist.\nHeavy valley fog bands + hovering violet motes.",
	]

	for i in 3:
		var px := 24 + i * 521
		var py := 124
		var frame := ColorRect.new()
		frame.position = Vector2(px - 2, py - 2)
		frame.size = Vector2(514, 544)
		frame.color = Color("8F7444")
		ui.add_child(frame)

		var src: Image = plates[i]
		var crop := src.get_region(Rect2i(140, 0, 1320, 900))
		crop.resize(510, 540, Image.INTERPOLATE_LANCZOS)
		var sp := Sprite2D.new()
		sp.centered = false
		sp.position = Vector2(px, py)
		sp.texture = ImageTexture.create_from_image(crop)
		ui.add_child(sp)

		_add_label(ui, titles[i], Vector2(px, 90), FONT_BOLD, 22, Color("ECD28F"))
		_add_label(ui, notes[i], Vector2(px, 680), FONT_BODY, 22, Color("EAE6D6"))

	_add_label(ui, "CONCEPT MOCKUPS ONLY (NO MESH/MAP INTEGRATION) — FULL 1600x900 PLATES: A_sunken_crown.png, B_broken_profile.png, C_overgrown_hollow.png", Vector2(24, 856), FONT_BODY, 18, Color("9EA89D"))

	root.add_child(ui)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/board.png" % OUT_DIR)
	root.remove_child(ui)
	ui.queue_free()
