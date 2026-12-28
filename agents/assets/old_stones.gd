extends RefCounted
# Local X along bank, Y=0 soil. Rebuild at size rather than scaling physics.
enum Kind { RIDGE, FANG, SHELF }
const ROCK = preload("res://agents/assets/old_stones.gdshader")
var noise := FastNoiseLite.new()
var surface := SurfaceTool.new()
var shelf: bool

static func build(kind: Kind, width: float, depth: float, height: float, variant: int = 1) -> StaticBody3D:
	var builder = new()
	return builder._make(kind, maxf(width, 2), maxf(depth, 1.25), height, variant)

func _make(kind: Kind, w: float, d: float, h: float, variant: int) -> StaticBody3D:
	noise.seed = variant
	noise.frequency = 1.25
	noise.fractal_octaves = 3
	shelf = kind == Kind.SHELF
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		Kind.RIDGE:
			h = maxf(h, 2.15)
			# Continuous spine under the interlocking fractured crowns.
			_block(0, 0, w, d*.79, -.42, h*.87, .035)
			var count := maxi(2, roundi(w/2.6))
			var span := w/count
			for i in count:
				var x := (i+.5)*span-w*.5
				var r := noise.get_noise_2d(x, 7)
				_block(x, d*(.04+.1*r), span*1.16, d*(.9+.19*r), -.29, h*(1+.25*r), -.105+.14*r)
		Kind.FANG:
			h = maxf(h, 2.4)
			_block(0, 0, w, d, -.4, h*.43, -.08)
			_block(-w*.22, d*.06, w*.50, d*.81, -.26, h*.8, .18, .12)
			_block(w*.19, -d*.04, w*.55, d*.87, -.27, h, .13, .34)
		Kind.SHELF:
			h = clampf(h, .32, .8)
			_block(-.04*w, .04*d, w*.94, d, -.27, h*.55, 0)
			_block(.045*w, -.06*d, w*.91, d*.88, h*.27, h, 0)
	surface.generate_normals()
	surface.index()
	var model := MeshInstance3D.new()
	model.mesh = surface.commit()
	var mat := ShaderMaterial.new()
	mat.shader = ROCK
	mat.set_shader_parameter('kind', int(kind))
	model.material_override = mat
	var body := StaticBody3D.new()
	body.name = ['Ridgeback','SplitFang','FoldedShelf'][kind]
	body.collision_layer = 1 | 32
	body.add_child(model)
	var collider := CollisionShape3D.new()
	collider.shape = model.mesh.create_trimesh_shape()
	body.add_child(collider)
	return body

# Six welded grids clipped to oblique fracture planes. Inner top of C stays level.
func _block(x: float, z: float, w: float, d: float, bottom: float, top: float, tilt: float, lean := 0.0) -> void:
	var size := Vector3(w, top-bottom, d)
	var center := Vector3(x, (top+bottom)*.5, z)
	for axis in 3:
		var u := (axis+1)%3
		var v := (axis+2)%3
		var cols := clampi(ceili(size[u]*5), 5, 64)
		var rows := clampi(ceili(size[v]*5), 5, 64)
		for side in [-1,1]:
			var grid := PackedVector3Array()
			for j in rows+1:
				for i in cols+1:
					var q := Vector3.ZERO
					q[axis] = side
					q[u] = 2.0*i/cols-1
					q[v] = 2.0*j/rows-1
					var a := q.abs()
					var factor := maxf(1, (a.x+a.z+.14*q.x-.07*q.z)/1.62)
					factor = maxf(factor, (a.y+a.x+.08*q.y)/(1.98 if shelf else 1.84))
					factor = maxf(factor, (a.y+a.z-.09*q.z)/1.81)
					var p := q/factor
					var sample_pos := center+p*size*.5
					var r := noise.get_noise_3dv(sample_pos)
					p.x += lean*p.y + .064*r + .053*p.z
					p.z += .14*r - .076*p.x
					if not shelf:
						p.y += tilt*p.x + .108*r - .07*p.z
					grid.append(center+p*size*.5)
					if i>0 and j>0:
						var k := grid.size()-1
						var left := k-1
						var above := k-cols-1
						var diag := above-1
						for idx in ([diag,left,k,diag,k,above] if side>0 else [diag,above,k,diag,k,left]):
							surface.add_vertex(grid[idx])
