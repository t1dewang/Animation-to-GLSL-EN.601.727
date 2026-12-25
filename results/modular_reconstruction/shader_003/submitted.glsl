const float PI=3.14159265359;
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float capsule(vec3 p,vec3 a,vec3 b,float r){vec3 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.))-r;}
float cone(vec3 p,float h,float b,float t){vec2 q=vec2(length(p.xz),p.y);vec2 k=vec2(t,h),v=vec2(t-b,h);vec2 ca=vec2(q.x-min(q.x,q.y<h*.5?b:t),max(-q.y,q.y-h));vec2 cb=q-k+v*clamp(dot(k-q,v)/dot(v,v),0.,1.);return (cb.x<0.&&ca.y<0.?-1.:1.)*sqrt(min(dot(ca,ca),dot(cb,cb)));}
float pyr(vec3 p,float h,float w,bool diamond){float r=diamond?(abs(p.x)+abs(p.z)):max(abs(p.x),abs(p.z));return max(-p.y,(r+w*p.y/h-w)/sqrt((diamond?2.:1.)+w*w/(h*h)));}
float poly(vec2 p,float r,float n,float phase){float ang=atan(p.y,p.x)-phase;float stepA=2.*PI/n;return length(p)*cos(mod(ang+stepA*.5,stepA)-stepA*.5)-r*cos(PI/n);}
float prism(vec3 p,float r,float depth,float n,float phase){return max(poly(p.zy,r,n,phase),abs(p.x)-depth);}
float ell(vec3 p,vec3 r){float k=length(p/r);return (k-1.)*min(r.x,min(r.y,r.z));}
float cage(vec3 p){p=abs(p);return min(box(p-vec3(0,.57,.57),vec3(.62,.052,.052)),min(box(p-vec3(.57,0,.57),vec3(.052,.62,.052)),box(p-vec3(.57,.57,0),vec3(.052,.052,.62))));}
float horseshoe(vec3 p,float r,float lengthArm,float thick,bool planar){vec2 q=vec2(abs(p.x),p.y);float d=q.y<0.?abs(length(q)-r):length(vec2(q.x-r,max(q.y-lengthArm,0.)));if(!planar)return length(vec2(d,p.z))-thick;return max(d-thick,abs(p.z)-.13);}
float drop(vec3 p,float h,float r,float tilt){p.xy=rot(tilt)*p.xy;vec3 a=vec3(0,r,0),b=vec3(0,h-r*.34,0);float f=clamp(dot(p-a,b-a)/dot(b-a,b-a)+.09,0.,1.);return (length(p-mix(a,b,f))-mix(r,r*.34,f))*.88;}
vec2 best;
void add(float d,float id){if(d<best.x)best=vec2(d,id);}
vec2 scene(vec3 p){best=vec2(p.y,0.);vec3 q;
// four rows across the field, plus the two closest solids
q=p-vec3(-5.78,0,4.15);if(length(q.xz)<1.55+best.x)add(pyr(q,1.22,.655,false),1.);
q=p-vec3(-3.,0,4.42);if(length(q.xz)<1.6+best.x){float a=abs(q.x)+abs(q.z);add(max(-q.y,max((a+.84*(q.y-.22)-1.01)*.60,(a-1.40*q.y-.70)*.48)),2.);}
q=p-vec3(0.,.735,4.5);if(length(q.xz)<1.5+best.x)add(prism(q,.94,.15,3.,-PI*.5),3.);
q=p-vec3(-6.,0,1.5);if(length(q.xz)<1.5+best.x){float d=cone(vec3(q.x,1.01-q.y,q.z),1.01,.82,.025);float e=ell(q-vec3(0,1.0,0),vec3(.82,.17,.82));add(min(d,e),4.);}
q=p-vec3(-3.,0,1.5);if(length(q.xz)<1.5+best.x)add(cone(q,1.48,.68,.29),5.);
q=p-vec3(0.,0,1.5);if(length(q.xz)<1.5+best.x)add(cone(q,1.34,.87,0.),6.);
q=p-vec3(3.,.83,1.5);if(length(q.xz)<1.5+best.x)add(cage(q-vec3(0,-.21,0)),7.);
q=p-vec3(5.85,.58,4.45);if(length(q.xz)<1.7+best.x){q.xz=rot(-.85)*q.xz;q.yz=rot(-.20)*q.yz;add(horseshoe(q,.44,.91,.087,true),8.);}
q=p-vec3(-6.,.62,-1.5);if(length(q.xz)<1.5+best.x)add(prism(q,.735,.16,6.,PI/6.),9.);
q=p-vec3(-3.,0,-1.5);if(length(q.xz)<1.5+best.x)add(cone(q,1.38,.43,.43),10.);
q=p-vec3(0.,0,-1.5);if(length(q.xz)<1.6+best.x)add(capsule(q,vec3(-.27,.21,.18),vec3(.28,1.24,-.14),.205),11.);
q=p-vec3(3.,.685,-1.5);if(length(q.xz)<1.5+best.x)add(box(q,vec3(.61,.685,.55)),12.);
q=p-vec3(6.,.56,-1.5);if(length(q.xz)<1.5+best.x){q.xz=rot(.77)*q.xz;q.yz=rot(-.16)*q.yz;add(horseshoe(q,.43,.53,.115,false),13.);}
q=p-vec3(-6.,.54,-4.5);if(length(q.xz)<1.5+best.x)add(prism(q,.59,.17,8.,PI/8.),14.);
q=p-vec3(-3.,0,-4.5);if(length(q.xz)<1.5+best.x){q.xy=rot(.20)*q.xy;q.yz=rot(-.29)*q.yz;add(cone(q-vec3(0,.054,0),1.28,.22,.22),15.);}
q=p-vec3(0.,0,-4.5);if(length(q.xz)<1.5+best.x)add(drop(q,1.38,.36,.37),16.);
q=p-vec3(3.,0,-4.5);if(length(q.xz)<1.5+best.x)add(drop(q,1.41,.34,.34),17.);
q=p-vec3(6.,0,-4.5);if(length(q.xz)<1.5+best.x)add(drop(q,1.53,.39,.04),18.);
q=p-vec3(3.,.83,4.5);if(length(q.xz)<1.5+best.x){q.xz=rot(.19)*q.xz;add(ell(q,vec3(.16,.83,.59)),19.);}
q=p-vec3(6.,.76,4.5);if(length(q.xz)<1.5+best.x){q.xz=rot(.17)*q.xz;add(length(vec2(length(q.yz*vec2(1.,1.16))-.65,q.x))-.092,20.);}
q=p-vec3(3.,.765,7.5);if(length(q.xz)<1.55+best.x)add(length(q)-.765,21.);
q=p-vec3(6.,.86,7.5);if(length(q.xz)<1.55+best.x){q.xz=rot(1.10)*q.xz;add(prism(q,.94,.18,6.,0.),22.);}
return best;}
vec3 material(float id){
if(id<1.5)return vec3(.99,.66,.29);
if(id<2.5)return vec3(.79,.36,.32);
if(id<3.5)return vec3(.29,.62,.72);
if(id<4.5)return vec3(.30,.22,.52);
if(id<5.5)return vec3(1.,.62,.23);
if(id<6.5)return vec3(.78,.31,.31);
if(id<7.5)return vec3(.96,.52,.11);
if(id<8.5)return vec3(.30,.24,.54);
if(id<9.5)return vec3(.32,.66,.75);
if(id<10.5)return vec3(.55,.13,.29);
if(id<11.5)return vec3(.98,.91,.62);
if(id<12.5)return vec3(.61,.81,.78);
if(id<13.5)return vec3(.55,.81,.78);
if(id<14.5)return vec3(.66,.29,.17);
if(id<15.5)return vec3(.48,.73,.73);
if(id<16.5)return vec3(.27,.27,.51);
if(id<17.5)return vec3(.92,.40,.18);
if(id<18.5)return vec3(.20,.52,.71);
if(id<19.5)return vec3(.13,.43,.64);
if(id<20.5)return vec3(.99,.72,.32);
if(id<21.5)return vec3(.60,.13,.37);
return vec3(.90,.46,.075);}
vec3 normal(vec3 p){vec2 e=vec2(.0015,0);return normalize(vec3(scene(p+e.xyy).x-scene(p-e.xyy).x,scene(p+e.yxy).x-scene(p-e.yxy).x,scene(p+e.yyx).x-scene(p-e.yyx).x));}
float shadow(vec3 p,vec3 l){float t=.025,s=1.;for(int j=0;j<42;j++){float h=scene(p+l*t).x;s=min(s,11.*h/t);if(s<.015||t>12.)break;t+=clamp(h,.018,.8);}return clamp(s,0.,1.);}
vec3 camera(float t){float a=.075-.163*t;return vec3(.45+13.6*sin(a),4.48,-.05+13.6*cos(a));}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
vec3 eye=camera(iTime);float a=.075-.163*iTime;float lean=.458-.039*smoothstep(0.,10.,iTime);float horiz=sqrt(1.-lean*lean);vec3 fw=vec3(-sin(a)*horiz,-lean,-cos(a)*horiz),rt=vec3(cos(a),0,-sin(a)),up=cross(rt,fw);
vec2 uv=(fragCoord-.5*iResolution.xy)/iResolution.y;uv.x+=(25.*sin(clamp(iTime/15.,0.,1.57)*1.65))/360.;vec3 ray=normalize(fw*(460./360.)+rt*uv.x+up*uv.y);
vec3 fog=vec3(.736,.752,.85),light=normalize(vec3(-.72,.57,.75));float ground=ray.y<0.?-eye.y/ray.y:220.;float t=.0,id=-1.;
for(int i=0;i<150;i++){vec2 h=scene(eye+t*ray);if(h.x<.0014*max(1.,t*.28)){id=h.y;break;}t+=max(h.x,.001);if(t>=ground||t>65.)break;}
vec3 col=fog;
if(id>0.){vec3 p=eye+t*ray,n=normal(p),base=material(id);float sh=shadow(p+n*.014,light);float nd=max(0.,dot(light,n));float sky=.5+.5*n.y;
vec3 dif=base*(vec3(.16,.155,.22)+vec3(.24,.24,.37)*sky+vec3(.73,.67,.54)*nd*sh);
float spec=pow(max(dot(n,normalize(light-ray)),0.),id==21.?24.:36.);float rim=pow(1.-max(0.,dot(n,-ray)),4.)*max(0.,.5+.5*n.y);
col=dif+(id==21.?.31:.19)*spec*sh*vec3(1.,.84,.74)+rim*vec3(.08,.11,.18);col=mix(col,fog,1.-exp(-.0011*t*t));
}else if(ground<220.){vec3 p=eye+ray*ground;vec2 v=p.xz+vec2(.0,.0);vec2 wid=clamp(abs(dFdx(v))+abs(dFdy(v)),vec2(.002),vec2(1.));vec2 o=abs(fract((v-.5*wid)*.5)-.5)-abs(fract((v+.5*wid)*.5)-.5);float cha=.5-.5*(2.*o.x/wid.x)*(2.*o.y/wid.y);vec3 tile=mix(vec3(.522,.500,.525),vec3(.615,.59,.612),cha);float sh=ground<44.?shadow(p+vec3(0,.015,0),light):1.;col=tile*mix(vec3(.51,.59,.76),vec3(1.),sh);col=mix(col,fog,1.-exp(-.00064*ground*ground));}
fragColor=vec4(col,1.);
}