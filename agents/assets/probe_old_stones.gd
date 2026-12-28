extends SceneTree
const Stones = preload('res://agents/assets/old_stones.gd')
const OUT = '/data/concepts/boulders/'
var cam := Camera3D.new()
var failed := false

func _initialize() -> void:
	run.call_deferred()

func shot(title: String, eye: Vector3, target: Vector3) -> void:
	cam.look_at_from_position(eye,target)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(OUT+title+'.png') != OK:
		failed = true

func run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600,900)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color('354550')
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color('d0dfee')
	env.ambient_light_energy = .54
	env.fog_enabled = true
	env.fog_density = .009
	env.fog_light_color = Color('52646d')
	cam.environment = env
	cam.fov = 38
	root.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45,-39,0)
	sun.shadow_enabled = true
	sun.light_color = Color('fff1d5')
	sun.light_energy = 1.38
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120,120)
	ground.mesh = plane
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color('353831')
	ground.material_override = soil
	root.add_child(ground)
	for row in [[0,7.,3.,2.65,0.,0.],[0,5.,2.6,2.22,5.,0.],[1,4.,3.,4.,9.,0.],[2,5.,2.6,.8,0.,5.],[2,3.,2.,.39,-.8,6.7]]:
		var stone := Stones.build(row[0],row[1],row[2],row[3],int(5+row[4]+row[5]))
		stone.position = Vector3(row[4],0,row[5])
		root.add_child(stone)
		print(stone.name,' ',stone.get_child(0).mesh.get_aabb())
	await physics_frame
	await physics_frame
	var space := root.world_3d.direct_space_state
	for band in [[-3.,7.,0.,1.6,4.],[-1.75,1.75,5.,.79,.801]]:
		var lowest := INF
		var highest := -INF
		for i in 201:
			var pt := Vector3(lerpf(band[0],band[1],i/200.),0,band[2])
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pt+5*Vector3.UP,pt+Vector3.DOWN,32))
			if hit.is_empty():
				failed = true
				continue
			lowest = minf(lowest,hit.position.y)
			highest = maxf(highest,hit.position.y)
		print('201 rays ',band,' extrema ',lowest,' ',highest)
		if lowest<band[3] or highest>band[4]: failed = true
	await shot('ridge',Vector3(-3,3.6,7.5),Vector3(0,1.35,0))
	await shot('shelf',Vector3(2.5,3.3,10.4),Vector3(0,.38,5.65))
	await shot('turn',Vector3(13,4,7),Vector3(9,1.9,0))
	await shot('assembly',Vector3(6,9,15),Vector3(3.5,.85,2.35))
	quit(1 if failed else 0)
