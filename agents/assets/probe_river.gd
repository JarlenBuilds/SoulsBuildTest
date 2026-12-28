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
	var log_prop:=Brush.new().build('D',12)
	log_prop.scale.x=10./log_prop.get_node('Brush').mesh.get_aabb().size.x
	place(log_prop,0,.14,-2.)
	if '--production' in OS.get_cmdline_user_args():
		var rocks: Array[Vector3] = [Vector3(-2,2,.69),Vector3(2.9,-4,.72),Vector3(-2.7,-9,.7)]
		for i in 5:
			var x := (i-2)*1.98
			var z := -2.+.38*sin(i*1.7)
			var step := Stones.build(2,2.25,1.85,.8,i+3)
			step.rotation.y = randf_range(-.42,.42)
			place(step,x,-.39+randf_range(-.08,.08),z)
			step.hide()
			step.add_to_group('steps')
			rocks.append(Vector3(x,z,1.))
		var water := preload('res://agents/assets/whitewater.gd').build(11.,120.,rocks)
		root.add_child(water)
		water.material_override.set_shader_parameter('count',3)
		for shot in ['log','motion','stones','approach']:
			if shot == 'stones':
				log_prop.hide()
				call_group('steps','show')
				water.material_override.set_shader_parameter('count',8)
			if shot == 'approach':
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
