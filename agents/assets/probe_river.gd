extends SceneTree
const Stones = preload('res://agents/assets/old_stones.gd')
const Trees = preload('res://agents/assets/forest_trees.gd')
const Brush = preload('res://agents/assets/forest_obstacles.gd')
const OUT = '/data/concepts/river/'

func _initialize() -> void:
	run.call_deferred()

func place(node: Node3D,x: float,y: float,z: float) -> void:
	node.position=Vector3(x,y,z)
	root.add_child(node)

func run() -> void:
	seed(456)
	DirAccess.make_dir_recursive_absolute(OUT)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1600,900)
	var cam:=Camera3D.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color('83949b')
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color('bdcfe2')
	env.ambient_light_energy=.47
	env.fog_enabled=true
	env.fog_density=.032
	env.fog_light_color=Color('778892')
	cam.environment=env
	cam.fov=54
	root.add_child(cam)
	cam.look_at_from_position(Vector3(-3.6,3.3,7),Vector3(.5,0,-1))
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-32,148,0)
	sun.shadow_enabled=true
	sun.light_color=Color('fff1d5')
	sun.light_energy=1.14
	root.add_child(sun)
	var pine:=Trees.new().build('A',43)
	var fern:=Brush.new().build('G',13)
	for s in [-1.,1.]:
		for i in 20:
			var z:=8.-i*3.3
			place(Stones.build(0,9.,5.,randf_range(1.5,2.4),i+26),s*8.6,-1.25,z)
			var bank := Stones.build(1,randf_range(1.4,2.6),2.,randf_range(.9,2.),i+5+int(s)*4)
			bank.rotation = Vector3(randf_range(-.2,.2),randf()*TAU,randf_range(-.22,.22))
			place(bank,s*randf_range(4.25,5.2),-.84,z+randf_range(-1.,1.))
			place(fern.duplicate(),s*6.6,.5,z)
			var tree:=pine.duplicate() as Node3D
			tree.rotation.y=randf()*TAU
			place(tree,s*randf_range(6.,10.),0,z)
	pine.free()
	fern.free()
	for p in [Vector2(-2,2),Vector2(2.9,-4),Vector2(-2.7,-9)]:
		place(Stones.build(1,1.45,1.6,1.1,abs(int(p.y))*13),p.x,-.72,p.y)
	if '--production' not in OS.get_cmdline_user_args():
		var log_prop:=Brush.new().build('D',12)
		log_prop.scale.x=10./log_prop.get_node('Brush').mesh.get_aabb().size.x
		place(log_prop,0,.14,-2.)
	else:
		var rocks: Array[Vector3] = [Vector3(-2,2,.69),Vector3(2.9,-4,.72),Vector3(-2.7,-9,.7)]
		var bridge := preload('res://agents/assets/river_crossings.gd')
		var span := bridge.windfall()
		span.position.z = -2.
		root.add_child(span)
		var steps := bridge.shelves(rocks,-2.)
		steps.position.z = -2.
		await physics_frame
		await physics_frame
		var space := root.world_3d.direct_space_state
		for x in [-4.75,4.75]:
			var ray := PhysicsRayQueryParameters3D.create(Vector3(x,3,-2),Vector3(x,0,-2))
			var hit := space.intersect_ray(ray)
			print('bank ',x,' support ',hit.get('position'))
		var low := INF
		for v in span.mesh.get_faces():
			var p := span.to_global(v)
			if absf(p.x)<4.1:
				low=minf(low,p.y)
		print('lowest open span vertex ',low,' vs maximum crest 0.160')
		var water := preload('res://agents/assets/whitewater.gd').build(11.,120.,rocks)
		root.add_child(water)
		water.material_override.set_shader_parameter('count',3)
		for shot in ['r2_log','r2_clearance','r2_stones','r2_approach']:
			if shot == 'r2_clearance':
				cam.look_at_from_position(Vector3(0,1.06,5.4),Vector3(0,.75,-2))
			if shot == 'r2_stones':
				cam.look_at_from_position(Vector3(-3.6,3.3,7),Vector3(.5,0,-1))
				span.hide()
				root.add_child(steps)
				water.material_override.set_shader_parameter('count',8)
			if shot == 'r2_approach':
				cam.look_at_from_position(Vector3(-4,2.45,-.9),Vector3(1,.1,-2))
			await process_frame
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			if frame.save_png(OUT+shot+'.png') != OK:
				quit(1)
				return
			frame.resize(640,360)
			frame.save_png(OUT+shot+'_small.png')
		quit()
		return
	var sheet:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(15,130)
	sheet.mesh=plane
	var mat:=ShaderMaterial.new()
	mat.shader=preload('res://agents/assets/river_study.gdshader')
	var noise:=FastNoiseLite.new()
	noise.frequency=.033
	noise.fractal_octaves=5
	var img:=noise.get_seamless_image(1024,1024)
	img.generate_mipmaps()
	mat.set_shader_parameter('grain',ImageTexture.create_from_image(img))
	sheet.material_override=mat
	root.add_child(sheet)
	for i in 3:
		mat.set_shader_parameter('take',float(i))
		await process_frame
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		if image.save_png(OUT+['A','B','C'][i]+'.png')!=OK:
			quit(1)
			return
		image.resize(640,360)
		image.save_png(OUT+str(i)+'.png')
	quit()
