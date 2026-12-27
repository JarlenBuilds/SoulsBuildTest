extends "res://agents/assets/forest_obstacles.gd"
## A spire / B vault / C snag. Ground pivot; duplicate a seeded prototype
## for repeated placements, varying yaw. Only the bole blocks the route.
var height: float
var radius: float
var bend: Vector3
var lean: Vector3
var bark: Color
var vault: bool

func build(kind: String, variant: int) -> Node3D:
	if kind not in ["A", "B", "C"]:
		push_error("Expected A, B or C")
		return null
	rng.seed = variant
	vault = kind == "B"
	var dead := kind == "C"
	height = (28.0 if dead else (37.0 if vault else 35.0)) * u(0.95,1.05)
	radius = (1.6 if vault else 0.8) * u(0.9,1.1)
	bend = radial() * radius * u(0.45,0.8)
	lean = X * 3.2 if dead else radial() * u(0.1,1.2)
	bark = Color('b3a28b') if dead else Color('876854')
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bole()
	for i in 29:
		var t := u(0.115,0.94 if dead else 0.68)
		var length := u(2.3,7.9) if dead else u(0.7,2.9)
		if dead:
			length = minf(length, (1.0-t)*height*0.65)
		_limb(_spine(t),radial()+UP*u(-0.32,0.78),length,2 if dead else 0)
	if not dead:
		var start := u(0.50,0.57) if vault else u(0.21,0.29)
		for i in 152:
			var t := lerpf(start,0.997,(i+u(0,1))/152.0)
			var reach := (17.2 if vault else 8.4)*minf(1.0,pow(3*(1-t),0.68))*u(0.43,1.0)
			_bough(_spine(t),X.rotated(UP,i*2.4+u(-0.42,0.42)),reach)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://agents/assets/brush.gdshader")
	surface.set_material(mat)
	surface.generate_normals()
	surface.index()
	var tree := StaticBody3D.new()
	tree.name = kind + str(variant)
	tree.collision_layer = 33
	var visual := MeshInstance3D.new()
	visual.name = "Tree"
	visual.mesh = surface.commit()
	tree.add_child(visual)
	# Follow the bent trunk with tapered collision sections, not a canopy box.
	for i in 8:
		var points := PackedVector3Array()
		for j in 2:
			var t := (i+j)/8.0
			for k in 10:
				points.append(_spine(t)+X.rotated(UP,k*TAU/10)*radius*pow(1-t,0.77)-UP*(0.16 if i+j==0 else 0.0))
		var shape := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		shape.shape = hull
		tree.add_child(shape)
	return tree

func _spine(t: float) -> Vector3:
	return UP*height*t + bend*sin(6*t) + lean*t

func _bole() -> void:
	var ring := PackedVector3Array()
	var flutes := PackedFloat32Array()
	for k in 36:
		flutes.append(u(0.88,1.1))
	for i in 21:
		var t := i/20.0
		var next := PackedVector3Array()
		for k in 36:
			var r := radius*pow(1-t,0.77)*flutes[k]*u(0.97,1.03)
			next.append(_spine(t)+X.rotated(UP,k*TAU/36+t*0.8)*r*(1.34 if i==0 else 1.0))
		if i>0:
			for k in 36:
				var tint := bark.darkened(0.37*(1.1-flutes[k])*4+u(0,0.1))
				tri(ring[k-1],next[k-1],ring[k],tint)
				if i<20:
					tri(ring[k],next[k-1],next[k],tint)
		ring = next
	for i in 11:
		var d := X.rotated(UP,i*TAU/11+u(-0.2,0.2))
		var knee := (d*1.35+UP*u(0.36,0.72))*radius
		var toe := (d*u(2.4,4.1)+radial()*0.54)*radius-UP*0.12
		twig(_spine(u(0.055,0.10))+d*radius*0.51,knee,radius*0.39,radius*0.5,bark,7)
		twig(knee,toe,radius*0.52,0.04,bark,7)
		twig(knee.lerp(toe,0.38),toe+radial()*radius,radius*0.23,0.0,bark)

func _limb(p: Vector3,d: Vector3,length: float,depth: int) -> void:
	for i in 4:
		d = (d+radial()*0.42+UP*u(-0.45,0.46)).normalized()
		var tip := p+d*length*0.25
		twig(p,tip,length*0.009*(4-i),length*0.009*(3-i),bark)
		if depth>0 and i>0:
			_limb(tip,d*0.55+radial()+UP*u(-0.32,1.1),length*u(0.32,0.56),depth-1)
		p = tip

func _bough(base: Vector3,d: Vector3,reach: float) -> void:
	var rise := u(0.13,0.42) if vault else u(-0.51,0.04)
	var p := base
	var side := d.cross(UP)
	var tint := Color('31594a').lerp(Color('6c8460'),u(0,0.76))
	for i in 4:
		var q := (i+1)*0.25
		var tip := base+reach*(d*q+UP*(rise*q-0.11*sin(PI*q))+side*u(-0.04,0.04))
		twig(p,tip,reach*0.006*(4-i),reach*0.006*(3-i),bark,3)
		for j in 5:
			var origin := p.lerp(tip,u(0,1))
			var span := minf(reach*0.49,2.6)*u(0.44,1.0)
			var shoot := (d*u(0.24,0.86)+side*u(-0.84,0.84)+UP*(u(-0.25,0.94) if vault else u(-1.1,0.22)))*span
			var wing := shoot.cross(UP).normalized()*span*0.29
			var mid := origin+shoot*0.46
			var shade := tint.darkened(u(0,0.31))
			for signum in [-1,1]:
				var edge := mid+wing*float(signum)-UP*span*0.16
				tri(origin,mid,edge,shade)
				tri(edge,mid,origin+shoot,shade)
				tri(edge,origin+shoot*0.72,edge+shoot*u(0.32,0.69)-UP*span*0.19,shade)
		p = tip
