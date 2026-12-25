#define PI 3.14159265359
float hash(float x){return fract(sin(x*127.17+13.71)*43758.5453);}
float h2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 a=floor(p),b=fract(p); b=b*b*(3.-2.*b);return mix(mix(h2(a),h2(a+vec2(1,0)),b.x),mix(h2(a+vec2(0,1)),h2(a+1.),b.x),b.y);}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
float sq(float x){return x*x;}
vec3 stars(vec2 uv,float scale,float seed){vec2 p=uv*scale; vec2 id=floor(p),f=fract(p);vec3 c=vec3(0); for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 d=vec2(x,y),k=id+d+seed;float r=h2(k),s=h2(k+17.);vec2 off=vec2(h2(k+3.),h2(k+9.));float l=length(f-d-off); float m=exp(-sq(l/(.022+.030*r)))+s*.20*exp(-sq(l/(.062+.103*r)));c+=m*pow(r,7.)*mix(vec3(.27,.55,.85),vec3(1.,.49,.19),step(.54,s));}return c;}
vec3 space(vec2 p,float t){vec3 c=vec3(.022,.024,.038);c+=.023*vec3(.25,.61,.9)*noise(p*7.+4.); c+=.025*vec3(.31,.48,1.)*noise(p*3.+1.);
 float y=.48-.53*sin(t*.285);float a=p.y-y+.075*p.x*cos(t*.54);c+=vec3(.042,.087,.19)*exp(-sq(a/.075));float X=.72*sin(1.6*t+.31)+.075;float b=p.x-X-.19*p.y*sin(t*1.37);c+=vec3(.36,.15,.054)*exp(-sq(b/.070))* (.70-.37*p.y);
 float x2=.65*sin(t*1.15-1.8);float b2=p.x-x2+.16*p.y*cos(t*.9);c+=vec3(.022,.121,.225)*exp(-sq(b2/.27))*(.55+.45*sin(t*.94));
 vec2 sun=vec2(.63*sin(1.26*t-1.65),.34+.06*sin(t)); float light=pow(.5+.5*cos(1.78*t+2.66),12.);c+=vec3(.76,.69,.63)*light*exp(-dot(p-sun,p-sun)/.021); c+=stars(p,63.,3.)*.66+stars(p,142.,37.)*.56+stars(p,29.,67.)*.51; return c;}
struct Hit {float z;vec3 p;vec3 n; float edge;float side;float R;float L;float cap;float seed;vec3 wp;vec3 wn;vec3 back;};
void prism(vec3 ro,vec3 rd,vec3 base,vec3 ax,float r,float L,float cap,float tail,float twist,float seed,inout Hit hit){
 vec3 u=normalize(cross(ax,vec3(0.,0.,1.))); vec3 v=cross(ax,u);vec3 U=u*cos(twist)+v*sin(twist),V=cross(ax,U);
 vec3 q=ro-base;vec3 o=vec3(dot(q,U),dot(q,V),dot(q,ax)),d=vec3(dot(rd,U),dot(rd,V),dot(rd,ax));
 float near=0.,far=hit.z+20.; vec3 fn=vec3(0);float fi=0.;
 for(int j=0;j<6;j++){float a=float(j)*PI/3.;vec2 w=vec2(cos(a),sin(a));float aa=dot(w,o.xy),bb=dot(w,d.xy);
 for(int k=0;k<3;k++){float m=k==0?0.:(k==1?r/cap:-r/tail);float b=k==0?r:(k==1?r+m*L:r);float dn=bb+m*d.z;float nv=b-aa-m*o.z;if(abs(dn)<.000001){if(nv<0.)return;}else{float z=nv/dn;if(dn<0.){if(z>near){near=z;fn=vec3(w,m);fi=float(j+6*k);}}else far=min(z,far);} if(near>far || near>hit.z)return;}}
 if(near<=.001||near>=hit.z)return;
 vec3 p=o+d*near;float edge=1e3; for(int j=0;j<6;j++){float a=float(j)*PI/3.;float dd=dot(vec2(cos(a),sin(a)),p.xy);for(int k=0;k<3;k++){if(float(j+k*6)==fi)continue;float m=k==0?0.:(k==1?r/cap:-r/tail);float b=k==1?r+m*L:r;edge=min(edge,abs(b-dd-m*p.z)/sqrt(1.+m*m));}}
 hit=Hit(near,p,normalize(fn),edge,fi,r,L,cap,seed,ro+rd*near,normalize(U*fn.x+V*fn.y+ax*fn.z),o+d*far);
}
float schedule(float t,float values[13]){int k=int(clamp(floor(t),0.,11.));float f=clamp(t-float(k),0.,1.);float a=values[k], b=values[k+1],m=.5*(b-values[max(0,k-1)]),n=.5*(values[min(12,k+2)]-a); return mix(a,b,f*f*(3.-2.*f))+f*(1.-f)*(m*(1.-f)-n*f);}
vec3 spin(vec3 p,float a,float pitch,float roll){p.xz=rot(a)*p.xz;p.yz=rot(pitch)*p.yz;p.xy=rot(roll)*p.xy;return p;}
void cluster(vec3 ro,vec3 rd,float t,inout Hit hit){
 float T=t; if(T>12.)T=12.-2.*sin((T-12.)*.51)*sin((T-12.)*.51);
 float scale=schedule(T,float[13](.84,.87,1.08,1.28,1.30,1.35,1.42,1.36,1.19,1.29,1.26,1.23,1.27));
 float fan=schedule(T,float[13](.49,.59,.79,1.02,1.25,1.31,1.51,1.41,1.13,1.26,1.19,1.19,1.28));
 float bx=schedule(T,float[13](-.005,-.025,-.04,-.018,-.006,.044,.034,-.044,-.12,-.087,-.045,.018,.033));
 float by=schedule(T,float[13](-.356,-.398,-.416,-.285,-.235,-.212,-.296,-.285,-.328,-.318,-.293,-.246,-.218));
 float yaw=.14-1.17*t+.19*sin(t*1.5);float pitch=schedule(T,float[13](-.03,.01,.035,-.16,-.26,-.32,-.40,-.25,-.09,-.18,-.19,-.27,-.29));float roll=-.085+.075*sin(t*1.18-1.);
 vec3 root=vec3(bx,by,0.);
 for(int i=0;i<46;i++){
 float id=float(i), s=hash(id+7.),e=hash(id+76.),f=hash(id+23.);float az=id*2.39996+.45*e;
 vec3 center,axis;float H,R,C,B;
 if(i<22){float incline,len,rad;
 if(i==0){az=1.06;incline=.30;len=.995;rad=.115;}else if(i<5){incline=.30+.37*s;len=.63+.24*f;rad=.079+.041*e;}else if(i<12){incline=.77+.43*s;len=.54+.29*f;rad=.067+.034*e;}else if(i<17){incline=1.01+.37*s;len=.39+.29*f;rad=.054+.031*e;}else{incline=1.24+.38*s;len=.35+.28*f;rad=.040+.035*e;}
 float spread=smoothstep(.49,1.48,fan);float th=incline*mix(.64,1.30,spread);vec3 outward=vec3(cos(az),0.,sin(az));axis=vec3(outward.x*sin(th),cos(th),outward.z*sin(th));center=outward*(.033+.093*f)*mix(.78,1.20,spread)+vec3(0.,.046*(s-.4),0.);H=len*.82*mix(.94,1.02,spread);R=rad*(i<5?.94:(.68+.20*f));C=R*(1.52+.72*s);B=.060+R*.65;
 }else if(i<30){vec3 outw=vec3(cos(az),0.,sin(az)); center=outw*(.026+.048*s)+vec3(0.,-.013-.045*f,0.);axis=normalize(vec3(outw.x,.6+e,outw.z));H=.038+.043*s;R=.043+.040*f;C=.034+.022*s;B=.05+.022*e;
 }else{float grow=smoothstep(.1,5.6,t);float rad=(.19+.45*e)*fan*(.55+.46*grow); az+=.31*t*(s-.24)+.14*sin(t*.93+id);vec3 outw=vec3(cos(az),0.,sin(az));center=outw*rad;center.y=(-.15+.34*f)*(.61+.75*grow)+.038*sin(t*1.5+id);axis=normalize(vec3(outw.x*sin(id+t*.85),cos(id+t*.85),outw.z*sin(id+t*.85)));H=(.04+.17*s)*(.34+.72*grow);R=(.015+.038*f)*(.48+.62*grow);C=R*.83;B=R*.88;}
 center=spin(center*scale,yaw,pitch,roll)+root;axis=spin(axis,yaw,pitch,roll);float d=dot(center-ro,rd);float bound=max(H+C,B)*scale+R*scale; if(length(ro+d*rd-center)>bound)continue;
 prism(ro,rd,center,axis,R*scale,H*scale,C*scale,B*scale,az*.66+s*5.+yaw*.43,id,hit);
 }
}
vec3 glass(Hit h,vec3 rd,float t){
 float i=h.seed;float j=h.side;float a=mod(j,6.)*PI/3.;float x=dot(h.p.xy,vec2(-sin(a),cos(a)))/h.R;float y=h.p.z/max(h.L,.06); vec2 uv=vec2(x,y);float fr=pow(1.-abs(dot(h.wn,rd)),3.);float hue=hash(i*4.+j*.19+12.); float nv=noise(vec2(x*1.5,y*4.4)+i*9.);float band=sin(y*6.8+3.*nv+.6*i+t*.53);vec3 dark=vec3(.021,.037,.071);vec3 cyan=vec3(.074,.325,.48);vec3 violet=vec3(.15,.21,.47);vec3 warm=vec3(.49,.208,.15);
 vec3 rr=reflect(rd,h.wn);float K=sin(rr.x*5.+rr.y*4.+rr.z*3.+t*.61+i*.89);float L=cos(rr.x*7.-rr.y*4.+t*.77+.27*i);float ref=pow(.5+.5*K,2.2);float blaze=pow(.5+.5*L,10.);vec3 col=mix(dark,mix(cyan,violet,smoothstep(.34,.75,hue)),.15+.75*ref);col*=.50+.48*nv+.36*band;
 col=mix(col,warm,blaze*.88*smoothstep(.0,.79,.5+.5*sin(y*5.+t*1.05+i)));col+=vec3(.21,.29,.34)*pow(max(0.,sin(y*8.5+t*.76+.7*i)),7.)*(.16+.59*ref);
 float fl=sin(18.*h.back.x/h.R+2.7*h.back.z/h.L+.7*i);float plane=step(.25,cos(6.*h.back.x/h.R-3.*h.back.z/h.L+i));col=mix(col,col*vec3(.44,.67,1.07)+vec3(.018,.028,.073),plane*.32);col+=fl*.008;
 float pane=hash(i*17.+mod(j,6.)*8.7);vec3 pigment=mix(vec3(.09,.43,.62),vec3(.36,.32,.59),smoothstep(.34,.72,pane));pigment=mix(pigment,vec3(.61,.35,.30),smoothstep(.78,.99,pane));
 float flow=.5+.5*sin(y*5.9+2.2*x+rr.x*4.+t*.82+i*.54);
 float facet=.15+.85*pow(.5+.5*sin(rr.x*4.2-rr.y*3.+rr.z*2.1+t*.48+i*.61),1.3);
 vec3 trans=pigment*(.42+.58*flow)*facet;
 float slab=smoothstep(-.015,.025,h.back.x/h.R+.33*h.back.z/h.L+.31*sin(i*3.));
 trans*=.73+.40*slab;col=col*.62+trans;
 col+=vec3(.40,.42,.50)*pow(.5+.5*sin(rr.x*5.+rr.y*3.7-t*.5),9.)*smoothstep(.64,.95,flow)*.65;
 if(j>=6.){float q=abs(h.p.z-h.L)/h.cap; float inn=step(.2,sin(q*5.+x*3.7+i));col*=.53+.35*inn;col+=mix(cyan,warm,step(.62,hue))*.37*inn*ref;col=mix(col,vec3(.62,.72,.82),pow(max(0.,dot(rr,normalize(vec3(-.6,.8,.5)))),5.)*.46);}
 float str=sin(x*193.+y*18.+noise(uv*vec2(19.,7.))*3.)*.5+.5; float salt=h2(floor(uv*vec2(255.,700.))+i*11.);col*=.87+.20*str;col+=(salt-.47)*.052;col+=pow(salt,30.)*vec3(.12,.18,.23);
 vec2 v=uv*vec2(12.,13.); float vein=abs(fract(v.y+noise(vec2(v.x*2.4,v.y*.26)+i*5.)*.69+.11*sin(v.x*24.))-.5);float gold=(1.-smoothstep(.018,.067,vein))*smoothstep(.62,.86,noise(v*vec2(2.1,.7)+17.+i))*smoothstep(.25,.66,noise(v*2.9));col+=gold*vec3(.83,.49,.20)*(.58+.42*str);
 float wid=.0013*h.z;float rim=exp(-h.edge/(wid*.65));float glow=exp(-h.edge/(wid*2.6));col+=vec3(.54,.72,.89)*(rim*(.43+.45*ref)+glow*.11);col+=fr*vec3(.052,.114,.174);return max(col,0.);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){vec2 p=(fragCoord-.5*iResolution.xy)/iResolution.y;float t=iTime;vec3 c=space(p,t);vec3 ro=vec3(0.,0.,2.7),rd=normalize(vec3(p,-2.68));Hit hit;hit.z=100.;cluster(ro,rd,t,hit);if(hit.z<99.)c=glass(hit,rd,t);fragColor=vec4(clamp(c,0.,1.),1.);}
