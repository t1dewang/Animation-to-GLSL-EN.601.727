#define N 22
const float PI=3.14159265;
struct Obj {vec3 p; vec3 c; int k; vec3 s; vec3 up; float ang; float R;};
Obj ob[N];
void put(int i,vec3 p,vec3 c,int k,vec3 s,vec3 up,float ang,float R){ob[i]=Obj(p,c,k,s,normalize(up),ang,R);}
void scene(){
 vec3 Y=vec3(0,1,0);
 vec3 gold=vec3(1.,.63,.245),cyan=vec3(.295,.638,.745),red=vec3(.79,.355,.329),pur=vec3(.30,.223,.53),mint=vec3(.57,.83,.80);
 put(0,vec3(-6,.0,0),gold,0,vec3(.76,1.43,0),Y,0.,1.30);
 put(1,vec3(-3,0,0),red,1,vec3(1.,1.64,.34),Y,.0,1.44);
 put(2,vec3(0,0,0),cyan,2,vec3(.86,1.66,.15),Y,1.5708,1.32);
 put(3,vec3(3,.81,0),vec3(.10,.42,.625),3,vec3(.62,.81,.105),Y,1.57,1.07);
 put(4,vec3(6,1.02,0),pur,4,vec3(.49,.93,.22),Y,-.53,1.29);
 put(5,vec3(-6,0,-3),vec3(.33,.22,.53),5,vec3(.82,.86,.20),Y,0.,1.03);
 put(6,vec3(-3,0,-3),gold,6,vec3(.73,1.65,.32),Y,0.,1.29);
 put(7,vec3(0,0,-3),vec3(.74,.315,.34),6,vec3(.91,1.49,.025),Y,0.,1.29);
 put(8,vec3(3,.785,-3),vec3(.96,.55,.134),7,vec3(.72,.785,.075),Y,0.,1.45);
 put(9,vec3(6,.95,-3),mint,8,vec3(.50,.53,.128),Y,-.72,1.04);
 put(10,vec3(-6,.67,-6),cyan,9,vec3(.70,.68,.185),Y,1.57,1.02);
 put(11,vec3(-3,0,-6),vec3(.584,.16,.30),6,vec3(.47,1.65,.47),Y,0.,1.20);
 put(12,vec3(0,.775,-6),vec3(.99,.914,.63),10,vec3(.224,.64,0),vec3(.51,.85,-.26),0.,1.06);
 put(13,vec3(3,.745,-6),mint,11,vec3(.62,.745,.53),Y,0.,1.22);
 put(14,vec3(6,.845,-6),vec3(1.,.722,.31),12,vec3(.54,.69,.11),Y,1.10,1.01);
 put(15,vec3(-6,.60,-9),vec3(.65,.29,.195),9,vec3(.66,.62,.18),Y,1.57,1.01);
 put(16,vec3(-3,.755,-9),mint,13,vec3(.255,.79,0),vec3(.12,.939,.46),0.,1.10);
 put(17,vec3(0,.03,-9),vec3(.255,.244,.53),6,vec3(.425,1.52,.09),vec3(.45,.881,-.147),0.,1.14);
 put(18,vec3(3,.70,-9),vec3(.87,.378,.173),14,vec3(.395,.94,.10),vec3(.53,.80,-.27),0.,1.04);
 put(19,vec3(6,.67,-9),vec3(.155,.466,.67),14,vec3(.53,1.05,.20),vec3(.13,.98,.12),0.,1.09);
 put(20,vec3(3.28,.86,2.68),vec3(.58,.115,.345),15,vec3(.86,0,0),Y,0.,.865);
 put(21,vec3(6.46,.93,2.68),vec3(.91,.476,.091),9,vec3(.88,.93,.16),Y,1.95,1.33);
}
vec2 rot(vec2 p,float a){return mat2(cos(a),sin(a),-sin(a),cos(a))*p;}
vec3 local(vec3 p,Obj o){vec3 X=normalize(cross(o.up,vec3(0,0,1)));vec3 Z=cross(X,o.up);p=vec3(dot(p,X),dot(p,o.up),dot(p,Z));p.xz=rot(p.xz,o.ang);return p;}
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(0.,max(q.x,max(q.y,q.z)));}
float cap(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));}
float cone(vec3 p,float r,float h,float u){vec2 q=vec2(length(p.xz),p.y);vec2 a=vec2(r,0),b=vec2(u,h);float d=cap(q,a,b);d=min(d,cap(q,vec2(0,0),a));if(u>.001)d=min(d,cap(q,vec2(0,h),b));return (p.y>=0.&&p.y<=h&&q.x<=mix(r,u,p.y/h))?-d:d;}
float ell(vec3 p,vec3 r){float a=length(p/r),b=length(p/(r*r));return a*(a-1.)/max(b,.00001);}
float sd(vec3 p,Obj o){vec3 s=o.s;int k=o.k;
 if(k==0||k==1){float w=max(abs(p.x),abs(p.z));if(k==1)w=(abs(p.x)+abs(p.z))*.7071068;float a=(w+(p.y-(k==1?s.z:0.))*s.x/(s.y-(k==1?s.z:0.))-s.x)*.79; if(k==1)return max(a,max((w-p.y*s.x*.78/s.z-s.x*.22)*.39,-p.y));return max(a,-p.y);}
 if(k==2)return max(abs(p.z)-s.z,max(-p.y,(abs(p.x)+p.y*s.x/s.y-s.x)*.88));
 if(k==3)return ell(p,s);
 if(k==4||k==8){bool solid=k==4;vec2 q=vec2(abs(p.x),p.y);float a=s.x;float h=s.y;float cy=-.41*h;float d=1e3;vec2 prev=vec2(0,cy-a);for(int j=1;j<=9;j++){float t=float(j)*.174532925;vec2 v=vec2(a*sin(t),cy-a*cos(t));d=min(d,cap(q,prev,v));prev=v;}d=min(d,cap(q,prev,vec2(a+(solid?-.015:.015),h)));return solid?max(d-.125,abs(p.z)-s.z):length(vec2(d,p.z))-s.z;}
 if(k==5){float d1=cone(p,s.x,s.y,s.x);float side=(length(p.xz)-p.y*s.x/s.y)*.723;float top=ell(vec3(p.x,p.y-s.y,p.z),vec3(s.x,s.z,s.x));return max(side,min(d1,top));}
 if(k==6)return cone(p,s.x,s.y,s.z);
 if(k==7){vec3 q=abs(p);return min(box(q-vec3(0,s.y-s.z,s.x-s.z),vec3(s.x,s.z,s.z)),min(box(q-vec3(s.x-s.z,0,s.x-s.z),vec3(s.z,s.y,s.z)),box(q-vec3(s.x-s.z,s.y-s.z,0),vec3(s.z,s.z,s.x))));}
 if(k==9){vec2 q=abs(p.xy/s.xy);float d=max(q.y,q.x*.866+q.y*.5-.866+1.)-1.;if(s.x<.68)d=max(max(q.x,q.y),(q.x+q.y)*.707107)-1.;return max(d*min(s.x,s.y),abs(p.z)-s.z);}
 if(k==10)return length(p-vec3(0,clamp(p.y,-s.y,s.y),0))-s.x;
 if(k==11)return box(p,s);
 if(k==12){vec2 q=p.xy;float d=(length(q/s.xy)-1.)*.60;return length(vec2(d,p.z))-s.z;}
 if(k==13)return box(vec3(length(p.xz),p.y,0),vec3(s.x,s.y,1.));
 if(k==14){vec2 q=vec2(length(p.xz),p.y);vec2 a=vec2(0,-.28),b=vec2(0,s.y-s.z);float t=clamp((q.y-a.y)/(b.y-a.y)+(s.z-s.x)*q.x/((b.y-a.y)*(b.y-a.y)),0.,1.);return length(q-mix(a,b,t))-mix(s.x,s.z,t);}
 return length(p)-s.x;
}
vec3 ctr(Obj o){float y=0.;if(o.k==0||o.k==1||o.k==2||o.k==6)y=o.s.y*.48;if(o.k==5)y=.49;return o.p+o.up*y;}
vec2 bounds(vec3 p,vec3 d,vec3 c,float r){vec3 q=c-p;float t=dot(q,d),h=r*r-dot(q,q)+t*t;if(h<0.)return vec2(1,-1);h=sqrt(h);return vec2(t-h,t+h);}
float traceObjects(vec3 p,vec3 d,float end,out int id){id=-1;for(int i=0;i<N;i++){Obj o=ob[i];vec2 bb=bounds(p,d,ctr(o),o.R);float t=max(.002,bb.x);float far=min(end,bb.y);if(t>far)continue;vec3 q=local(p-o.p,o),v=local(d,o);for(int j=0;j<52;j++){float h=sd(q+t*v,o);if(h<.0011){end=t;id=i;break;}t+=max(.001,h*.87);if(t>far)break;}}return end;}
float shadow(vec3 p,vec3 d,int self){float sh=1.;for(int i=0;i<N;i++){if(i==self)continue;Obj o=ob[i];vec3 c=ctr(o);float r=o.R+.08+.055*length(p-c);vec2 bb=bounds(p,d,c,r);float t=max(.031,bb.x);if(t>bb.y)continue;vec3 q=local(p-o.p,o),v=local(d,o);for(int j=0;j<30;j++){float h=sd(q+t*v,o);sh=min(sh,18.*max(0.,h)/t);if(sh<.012)return 0.;t+=max(.012,h*.84);if(t>bb.y)break;}}return smoothstep(0.,1.,sh);}
vec3 norm(vec3 p,Obj o){vec2 e=vec2(.0015,0);return normalize(vec3(sd(local(p+e.xyy-o.p,o),o)-sd(local(p-e.xyy-o.p,o),o),sd(local(p+e.yxy-o.p,o),o)-sd(local(p-e.yxy-o.p,o),o),sd(local(p+e.yyx-o.p,o),o)-sd(local(p-e.yyx-o.p,o),o)));}
float checkI(float x){return abs(fract(x*.5)*2.-1.);}
vec3 draw(vec2 coord){
 float a=-.043-iTime*.160;float pitch=.397;vec3 dir=vec3(sin(a),0.,cos(a)),ux=vec3(dir.z,0,-dir.x);vec3 eye=vec3(.62,4.92,-3.42)+15.05*dir;vec3 f=-dir*cos(pitch)-vec3(0,sin(pitch),0),uy=cross(ux,f);vec2 uv=(coord-iResolution.xy*.5)/iResolution.y;vec3 d=normalize(f+(uv.x*ux+uv.y*uy)*.722);
 vec3 haze=vec3(.726,.747,.861);if(d.y>=0.)return haze;
 float t=-eye.y/d.y;int id;t=traceObjects(eye,d,t,id);vec3 p=eye+t*d;vec3 L=normalize(vec3(-.91,.68,.83));vec3 c;float fog=0.;
 if(id<0){vec2 w=max(vec2(.001),vec2(t/iResolution.y*.80,t/iResolution.y*.76/max(-d.y,.018)));vec2 q=p.xz+vec2(.50,.50);vec2 v=vec2(checkI(q.x+w.x*.5)-checkI(q.x-w.x*.5),checkI(q.y+w.y*.5)-checkI(q.y-w.y*.5))/w;float ck=.5+.5*v.x*v.y;
 vec3 base=mix(vec3(.525,.511,.535),vec3(.598,.579,.600),ck);float ao=0.;for(int i=0;i<N;i++){vec3 delta=p-ob[i].p;float dist=length(delta.xz);ao+=exp(-2.8*dist*dist)*.16;}
 float sh=shadow(p,L,-1);c=(base*(vec3(.58,.66,.86)+vec3(.42,.34,.14)*sh))*(1.-ao);fog=1.-exp(-.00056*max(0.,t-6.)*max(0.,t-6.));
 }else{Obj o=ob[id];vec3 n=norm(p,o);float nl=max(0.,dot(n,L));float sh=nl>.001?shadow(p+n*.007,L,id):0.;float up=n.y*.5+.5;
 vec3 amb=mix(vec3(.155,.128,.169),vec3(.54,.55,.76),up);vec3 base=o.c;
 float gloss=.0;if(o.k==3||o.k==5||o.k==6||o.k==8||o.k==10||o.k>=12)gloss=.13;if(id==20)gloss=.285;
 float spec=pow(max(0.,dot(n,normalize(L-d))),id==20?13.:25.);float rim=pow(1.-max(0.,dot(n,-d)),4.)*max(0.,n.y)*.15;
 if(o.k==6&&dot(n,o.up)>.95)base=mix(base,vec3(.89,.65,.80),.65);
 c=base*(amb+nl*sh*vec3(.91,.80,.62))+vec3(1.,.82,.72)*gloss*spec*sh+vec3(.49,.6,.91)*rim;
 fog=.009+max(0.,t-12.)*.003;
 }
 return clamp(mix(c,haze,fog),0.,1.);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){scene();fragColor=vec4(draw(fragCoord),1.);}
