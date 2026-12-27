extends SceneTree
# Painted relief studies only. No geometry, collision or map dependencies.
const OUT = "/data/concepts/boulders"
var n := FastNoiseLite.new()
var board := Image.create(1600,900,false,Image.FORMAT_RGB8)

func _initialize() -> void:
	paint.call_deferred()

func grain(x: float,y: float,period: float) -> float:
	return n.get_noise_2d(x/period,y/period)

# Image-space chisel planes. x measured from centre, h above soil.
func relief(k: int,x: float,h: float) -> float:
	var d: float
	match k:
		0:
			d = min(188+x-.27*h,198-x-.09*h,160-h-.16*x,212-h+.52*x,239-h-.76*x,109+.18*x-.04*h)
		1:
			d = min(148+x-.35*h,142-x-.08*h,253-h+.31*x,333-h-1.14*x,118+.21*x-.12*h,157-.62*x+.12*h)
			d -= maxf(0,27-absf(x-.29*h+55)*2.3)*smoothstep(64,190,h)
		_:
			d = maxf(min(208+x-.23*h,172-x-.46*h,113-h+.15*x,129-h-.29*x,75-.08*x),min(128+x-.33*h,199-x-.21*h,203-h-.36*x,184-h+.61*x,58+.07*x)-16)
	return d

func study(k: int) -> void:
	var heights := PackedFloat32Array()
	heights.resize(500*320)
	for j in 320:
		for i in 500:
			var x := i-250.0
			var h := 291.0-j
			var u := i+831*k
			var a := grain(u,j,58)
			var b := grain(u,j,11)
			var v := h+x*(.18 if k!=1 else -.32)+a*12+b*3
			var seam := absf(grain(u,v*3,100))
			var d := relief(k,x+a*17,h+b*5+a*12)
			d += 10*a+3*b+grain(u,j,3)*1.3-5*exp(-seam*45)
			heights[j*500+i] = d if h>6*a+3*b else -50
	for j in range(1,319):
		for i in range(1,499):
			var p := j*500+i
			var d := heights[p]
			var u := i+831*k
			var a := grain(u,j,80)
			var b := grain(u,j,14)
			var fleck := grain(u,j,2)
			var dx := (heights[p+1]-heights[p-1])*.5
			var dy := (heights[p+500]-heights[p-500])*.5
			var light := Vector3(dx,dy,.88).normalized().dot(Vector3(.48,.82,.31))
			var slope := clampf((heights[p+5000]-heights[p-5000])/20,-1,1) if j>10 and j<309 else 0.0
			for row in 2:
				var color := Color('20282b').lerp(Color('657478'),smoothstep(10,285,j)+a*.09)
				color = color.lerp(Color('191b19'),smoothstep(255,300,j)+b*.05)
				color *= 1-.85*exp(-pow((j-291)/12.0,2)-pow((i-265)/169.0,4))
				if d>0:
					var moss := smoothstep(.21,.38,a*.84+b*.51+fleck*.25+slope*.39+(j-180)*.0008+.14-row*1.4)
					var stone := Color('829098').lerp(Color('ae9476'),.37+a*.7+b*.28)
					color = stone.lerp(Color('758043').lerp(Color('384628'),.42-a-b*.6-fleck*.8),moss)
					color *= (.68+light*.63+a*.18+b*.24+fleck*.33)*(.3+.7*smoothstep(0,80,303-j))
				else:
					color *= 1+fleck*.07
				color.a = 1
				board.set_pixel(30+520*k+i,140+row*342+j,color)

func caption(s: String,x: int,y: int,size: int) -> void:
	var label := Label.new()
	label.text = s
	label.position = Vector2(x,y)
	label.add_theme_font_override('font',load('res://references/fonts/Cinzel-Bold.ttf'))
	label.add_theme_font_size_override('font_size',size)
	label.modulate = Color('e5ce97')
	root.add_child(label)

func paint() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600,900)
	n.frequency = 1
	n.fractal_octaves = 4
	board.fill(Color('111719'))
	for k in 3:
		study(k)
	var canvas := Sprite2D.new()
	canvas.centered = false
	canvas.texture = ImageTexture.create_from_image(board)
	root.add_child(canvas)
	caption('Dark Forest    /    The Old Stones',30,14,34)
	caption('01    Moss mantle         02    Exposed stone',952,26,21)
	for k in 3:
		caption(['A     Ridgeback','B     Split fang','C     Folded shelf'][k],32+520*k,89,24)
		caption(['Long boundary runs','Blind turns and landmarks','Overlapping bank edges'][k],32+520*k,823,19)
		for row in 2:
			caption('0'+str(row+1),46+520*k,151+342*row,16)
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(OUT)
	quit(root.get_texture().get_image().save_png(OUT+'/old_stones.png'))
