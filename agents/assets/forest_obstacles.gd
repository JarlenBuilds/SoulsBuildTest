extends RefCounted
## Ground-centred, local X along the lane. Reuse generated meshes by seed.
const UP = Vector3.UP
const X = Vector3.RIGHT
const Z = Vector3.BACK
var rng := RandomNumberGenerator.new()
var surface := SurfaceTool.new()

func build(kind: String, variant: int) -> Node3D:
	rng.seed = variant
	var root := Node3D.new()
	root.name = kind + str(variant)
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"F":
			# Vary the crown only: preserve the sealed five-metre footprint.
			_thorns(variant % 2 == 0, u(0.91,1.09))
			_block(root, Vector3(0,1.3,0), Vector3(5.04,2.8,1.1))
		"E":
			for side in [-1,1]:
				var center := X * float(side) * u(1.48,1.87) + Z * u(-0.42,0.42)
				var form := posmod(variant + side,3)
				var size := u(0.8,1.2)
				_holly(center,form,size,u(-PI,PI))
				_block(root, center + UP * 0.55 * size, Vector3(1.43,1.3,0.97) * size)
		"G":
			_bracken()
		"D":
			_windfall()
			_block(root, Vector3(-1.9,0.55,0), Vector3(0.82,1.3,0.84))
			_block(root, Vector3(0.46,0.49,0), Vector3(3.96,0.76,0.72), -0.13)
		_:
			root.free()
			push_error("Expected D, E, F or G")
			return null
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://agents/assets/brush.gdshader")
	surface.set_material(mat)
	surface.generate_normals()
	surface.index()
	var visual := MeshInstance3D.new()
	visual.name = "Brush"
	visual.mesh = surface.commit()
	root.add_child(visual)
	return root

func _block(root: Node3D, center: Vector3, size: Vector3, slope := 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 32
	body.position = center
	body.rotation.z = slope
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	root.add_child(body)

func u(a: float,b: float) -> float:
	return rng.randf_range(a,b)

func radial() -> Vector3:
	return X.rotated(UP,u(0,TAU))

func tri(a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	surface.set_color(tint)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)

func twig(a: Vector3,b: Vector3,r: float,end: float,tint: Color,n := 4) -> void:
	var axis := a.direction_to(b)
	var start := axis.cross(Z if absf(axis.z)<0.9 else UP).normalized()
	for i in n:
		var p := start.rotated(axis,TAU*i/n)
		var q := start.rotated(axis,TAU*(i+1)/n)
		var shade := tint.darkened(u(0,0.29))
		tri(a+p*r,b+p*end,a+q*r,shade)
		if end > 0:
			tri(a+q*r,b+p*end,b+q*end,shade)
		if n >= 10:
			tri(a,a+p*r,a+q*r,Color('ae8056'))
			tri(b,b+q*end,b+p*end,Color('ae8056'))

func blade(a: Vector3,d: Vector3,w: float,tint: Color) -> void:
	var wing := d.cross(UP).normalized()*w
	var mid := a+d*0.47
	var ridge := mid+UP*w*0.52
	for side in [-1,1]:
		var edge := mid+wing*float(side)
		tri(a,edge,ridge,tint.darkened(0.18))
		tri(ridge,edge,a+d,tint)

func _thorns(reverse: bool, height: float) -> void:
	# Interwoven horizontal canes behind a screen of hooked shoots.
	for i in 17:
		var a := Vector3(-2.55,i*0.113,u(-0.24,0.24))
		for j in 10:
			var b := Vector3(-2.55+(j+1)*0.51,i*0.113+u(-0.11,0.11),u(-0.25,0.25))
			twig(a,b,0.145,0.14,Color('493639'),6)
			a = b
	for i in 86:
		var base := Vector3(u(-2.45,2.45),-0.15,u(-0.55,0.55))
		var drift := radial()*u(0.36,0.89)
		var flank := -base.x if reverse else base.x
		var crest := absf(flank) if reverse else flank + 1.2
		var h := maxf(2.05, (u(1.95,2.76)+0.29*crest)*height)
		if i % 19 == 0:
			h = u(4.15,4.95)*height
			drift += X * (0.69 if reverse else -0.69)
		var a := base
		var bark := Color('885858').darkened(u(0,0.48))
		var twist := radial()*0.19
		for j in 11:
			var t := (j+1)/11.0
			var b := base+UP*h*t+drift*sin(t*3.9)+twist*sin(t*10.0)
			twig(a,b,0.119*(1.0-t)+0.014,0.119*(1.0-t),bark,6)
			var tip := a.lerp(b,u(0.1,0.9))
			var spur := radial()*u(0.13,0.35)
			var elbow := tip+spur+UP*u(0.04,0.18)
			twig(tip,elbow,0.049,0.022,bark)
			twig(elbow,elbow+spur*0.42+UP*u(0.12,0.39),0.024,0,bark.lightened(0.18))
			a = b

func _holly(center: Vector3, form: int, size: float, yaw: float) -> void:
	var lean := X.rotated(UP,yaw)
	for i in 36:
		var reach := radial()*u(0.12,0.81)
		var base := center+reach*0.36*size
		var height := u(1.33,1.68)-reach.length_squared()
		match form:
			0: # Squat, wind-swept
				height *= 0.78
				reach = reach*1.19+lean*0.32
			1: # A single high leader
				height += 0.57*maxf(0,1-reach.length()*1.7)
				reach += lean*0.18
			2: # Split crown
				var side := signf(reach.dot(lean))
				reach += lean*side*0.27
				height += side*0.23
		var top := center+(reach+UP*height)*size
		twig(base,top,0.038,0.009,Color('705238'))
		for j in 8:
			var a := base.lerp(top,0.13+j*0.12)
			var b := a+radial()*0.21+UP*0.09
			twig(a,b,0.014,0,Color('879049'),3)
			var tint := Color('9bb664').darkened(u(0.05,0.43))
			for k in 5:
				blade(a.lerp(b,k*0.25),radial()*u(0.14,0.26)+UP*u(-0.09,0.14),0.082,tint)

func _bracken() -> void:
	# Broken buried limbs across the drift, never a continuous front rail.
	for i in 4:
		var start := Vector3(u(-1.9,1.9),0.035,u(-0.76,0.76))
		var end := start + radial()*u(0.46,1.17) - UP*0.065
		twig(start,end,0.092,0.04,Color('634c37'),10)
		twig(start.lerp(end,0.36),start+radial()*0.37+UP*0.14,0.052,0.009,Color('806245'))
	var heart := Vector3(u(-0.85,0.85),-0.03,u(-0.45,0.45))
	var drift := radial()
	for i in 15:
		var base := heart + radial()*u(0.11,0.85)
		var vigor := 1.0
		if i >= 8:
			base += drift * (1.35 if i < 13 else -1.6)
			vigor = 0.76 if i < 13 else 0.48
		for j in 6:
			var reach := radial()*u(0.44,0.96)
			var h := u(0.69,1.31)*vigor
			var a := base
			var tint := Color('b2af57').darkened(u(0.04,0.39))
			for k in 10:
				var t := (k+1)*0.1
				var b := base+reach*t*t+UP*h*sin(2.0*t)
				twig(a,b,0.014,0.008,tint,3)
				if k>1:
					for side in [-1,1]:
						var d := reach.cross(UP)*float(side)*(1.13-t)*0.48+(b-a)*0.83
						blade(a,d,0.061*(1.25-t),tint)
				a = b

func _windfall() -> void:
	var bark := Color('79563c')
	var stump := X*-1.9
	twig(stump-UP*0.08,stump+UP*1.16,0.58,0.43,bark,18)
	var a := Vector3(-1.52,0.77,0)
	var b := Vector3(2.48,0.25,0)
	twig(a,b,0.47,0.34,bark,22)
	for i in 38:
		var d := radial()
		twig(stump+d*0.32+UP,stump+d*0.41+UP*u(1.2,1.77),0.097,0,Color('bc9361'))
		twig(stump+d*0.28+UP*0.73,stump+d*u(0.61,1.01),0.14,0,bark)
		var r := Z.rotated(X,u(0,TAU))
		twig(a+r*0.46,b+r*0.33,0.035,0.02,bark.darkened(u(0,0.41)))
		var limb := a.lerp(b,u(0.1,0.9))
		if i%3 == 0:
			twig(limb,limb+UP*u(0.51,0.96)+radial()*0.57,0.108,0.022,bark)
	for i in 260:
		var t := u(0,1)
		var r := UP.rotated(X,u(-0.96,0.96))
		blade(a.lerp(b,t)+r*(0.457-0.13*t),X*u(0.07,0.22)+r*0.053,0.063,Color('9baf51').darkened(u(0,0.43)))
