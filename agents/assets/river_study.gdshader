shader_type spatial;
// Still colour study only. Painted sky and treeline, not scene reflections.
render_mode unshaded;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float take = 0.0;
varying vec2 river;
void vertex(){river=VERTEX.xz;}
float n(vec2 p){return texture(grain,p/16.0).r-.5;}
void fragment(){
 vec2 p=river;
 float bend=n(p*.62);
 float shore=abs(p.x)+bend*1.3;
 float wake=0.;
 for(int i=0;i<3;i++){
  vec2 q=p-(i==0?vec2(-2.,2.):(i==1?vec2(2.9,-4.):vec2(-2.7,-9.)));
  float tail=max(q.y,0.);
  float d=abs(q.x)-.65-.19*tail+.48*bend;
  wake+=exp(-abs(d)*4.-tail*.46)*smoothstep(-.9,0.,q.y)+exp(-length(q)*1.65);
 }
 float riffle=n(p*vec2(2.,6.))+.48*n(p*vec2(7.,22.));
 float sky=smoothstep(.05,.32,bend*.35+riffle+.12-.041*shore);
 float branch=n(vec2(p.x*2.+riffle*1.6,p.y*.13));
 float fringe=smoothstep(2.65,4.55,shore);
 vec3 deep=take<.5?vec3(.044,.085,.096):(take<1.5?vec3(.052,.154,.164):vec3(.084,.114,.165));
 vec3 col=mix(deep,vec3(.22,.255,.196),fringe*.65);
 col+=vec3(.61,.73,.84)*sky*(.55+branch)*(.9-.16*take);
 float stream=n(vec2(p.x*5.+bend*2.7+riffle*.85,p.y*.86));
 float fleck=n(p*24.);
 float froth=stream+.44*riffle+.31*fleck+.28*fringe+.49*wake;
 if(take>1.5) froth+=.18*n(p*vec2(1.3,3.))+.32*riffle;
 col=mix(col,vec3(.79,.84,.82),smoothstep(.34-.084*take,.59-.08*take,froth));
 // Broken standing waves over the fast tongue, shelter under the log.
 float tongue=1.-smoothstep(.24,1.9,abs(p.x-.76-.48*sin(p.y*1.35)-bend));
 float race=n(vec2(p.x*2.4+bend,p.y*.27))+.36*fleck;
 float lace=smoothstep(.06,.37,race+.33*stream+.24*wake);
 float crest=smoothstep(.06,.28,riffle+.36*bend);
 col=mix(col,vec3(.69,.77,.78),clamp((.19+.31*take)*tongue*(lace+.66*crest)+.42*wake*lace,0.,.9));
 col*=1.-.42*exp(-abs(p.y+1.85+riffle*.22)*2.4);
 ALBEDO=col;
}
