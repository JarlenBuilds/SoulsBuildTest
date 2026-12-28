shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float speed = 2.4;
uniform float half_width = 5.;
uniform vec3 rocks[8];
uniform int count;
varying vec2 river;
varying float wake;
varying float swell;

void vertex(){
	river = VERTEX.xz;
	wake = 0.;
	for(int i=0;i<count;i++){
		vec2 q = (river-rocks[i].xy)/max(.1,rocks[i].z);
		float tail = max(q.y,0.);
		float d = abs(q.x)-.9-.21*tail;
		wake += exp(-abs(d)*2.8-tail*.31)*smoothstep(-1.,0.,q.y)+exp(-abs(length(q)-.87)*3.);
	}
	wake = min(wake,1.);
	float t = TIME*speed;
	float z = river.y-t;
	swell = .048*sin(4.3*z+1.6*sin(river.x*2.1))+.028*sin(7.4*z+river.x*3.2+t*.94);
	VERTEX.y += swell + wake*(.049+.035*sin(z*8.));
}
float n(vec2 p){return texture(grain,p/16.).r-.5;}
void fragment(){
	vec2 p = river;
	vec2 flow = p-vec2(0.,TIME*speed);
	float bend = n(p*.62);
	float shore = abs(p.x)+bend*1.3;
	float fringe = smoothstep(.55, .94, shore/half_width);
	float riffle = n(flow*vec2(2.,6.))+.48*n((flow+.18*p)*vec2(7.,22.));
	float stream = n(vec2(p.x*5.+bend*2.7+riffle*.85,flow.y*.86));
	float fleck = n(flow*24.);
	float tongue = 1.-smoothstep(.05,.39,abs(p.x/half_width-.14-.1*sin(p.y*1.35)-.21*bend));
	float froth = stream+.76*riffle+.31*fleck+.21*fringe+.52*wake+.18*n(flow*vec2(1.3,3.));
	float race = n(vec2(p.x*2.4+bend,flow.y*.27))+.36*fleck;
	float lace = smoothstep(.06,.37,race+.33*stream+.24*wake);
	float crest = smoothstep(.06,.28,riffle+.36*bend+swell);
	float foam = max(smoothstep(.17,.43,froth),min(.94,.84*tongue*(lace+.66*crest)+.42*wake*lace));
	// Broken treeline in reflected sky, with live environment specular and cast shadows.
	float sky = smoothstep(.05,.32,bend*.35+riffle+.12-.041*shore);
	float branch = n(vec2(p.x*2.+riffle*1.6,p.y*.13));
	vec3 water = mix(vec3(.084,.114,.165),vec3(.22,.255,.196),fringe*.65);
	water += vec3(.61,.73,.84)*sky*(.55+branch)*.58;
	vec3 col = mix(water,vec3(.79,.84,.82),foam);
	NORMAL = normalize(cross(dFdx(VERTEX),dFdy(VERTEX)));
	if(dot(NORMAL,VIEW)<0.) NORMAL = -NORMAL;
	ROUGHNESS = mix(.32,.84,foam);
	ALBEDO = col*.82;
	EMISSION = col*.38;
}
