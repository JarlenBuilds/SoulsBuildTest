shader_type spatial;
uniform float stone_value = 1.0;
uniform int kind;
varying vec3 pos;
varying float up;
void vertex(){pos=VERTEX; up=NORMAL.y;}
float hash(vec3 p){
 p=fract(p*.1031); p+=dot(p,p.yzx+33.33); return fract((p.x+p.y)*p.z);
}
float grain(vec3 p){
 vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 vec3 x=vec3(1,0,0),y=x.zxy,z=x.yzx;
 return mix(mix(mix(hash(i),hash(i+x),f.x),mix(hash(i+y),hash(i+x+y),f.x),f.y),
 mix(mix(hash(i+z),hash(i+x+z),f.x),mix(hash(i+y+z),hash(i+x+y+z),f.x),f.y),f.z);
}
void fragment(){
 vec3 p=pos; p.y+=p.x*(kind==1?-.31:.14);
 float grit=grain(p*109.);
 float chip=grain(p*33.);
 float bed=grain(p*vec3(2.,7.,2.));
 float fold=grain(p*vec3(.85,3.8,.85)+bed*.29+chip*.055);
 float fissure=1.-smoothstep(.002,.034,abs(fold-.45));
 float blot=grain(pos*1.6)+bed*.36+chip*.35+grit*.22;
 float moss=kind==1?0.:smoothstep(1.,1.18,blot+up*.35);
 if(kind==2) moss=smoothstep(.65,.94,blot)*(1.-smoothstep(.44,.84,up));
 vec3 rock=mix(vec3(.33,.37,.41),vec3(.52,.44,.34),bed);
 vec3 growth=mix(vec3(.115,.16,.085),vec3(.44,.48,.21),chip*grit+.24*bed);
 float value=.46+grit*.47+chip*.3+fold*.27-fissure*.37;
 ALBEDO=mix(rock,growth,moss)*stone_value*value*(.52+.48*smoothstep(-.04,.42,pos.y));
 ROUGHNESS=.85+.13*moss;
 float relief=bed*.023+chip*.004+grit*.001-fissure*.009;
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 a=cross(dy,NORMAL), b=cross(NORMAL,dx);
 float det=dot(dx,a);
 NORMAL=normalize(NORMAL-sign(det)*(a*dFdx(relief)+b*dFdy(relief))/max(abs(det),.0000001));
}
