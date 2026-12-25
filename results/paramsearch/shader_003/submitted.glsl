// A turn around a collection of solids on a tiled plane.
const float PI=3.14159265359;
const int COUNT=22;
const float FOCAL=455.0, HORIZON=-31.0, CAMERA_Y=4.17;
const float ORBIT=14.18, START=1.554, SPEED=.155;
const vec2 PIVOT=vec2(-.70,-.70);
const float TILE=1.50;
const vec3 SUN=vec3(.699,.459,.548);
const vec3 HAZE=vec3(.754,.767,.882);
struct Solid { vec3 p; vec3 a; vec3 col; vec4 d; float yaw; float bound; int kind; };
Solid obj[COUNT];
void put(int i,int k,vec3 p,vec4 d,float yaw,vec3 tilt,float bound,vec3 c){obj[i]=Solid(p,tilt,c,d,yaw,bound,k);}
void setup(){
 // d contains the half sizes (or the radii and half height) of each primitive.
 put(0,0,vec3(3,.718,6),vec4(.625,.718,0,0),0.,vec3(0),1.17,vec3(1.,.638,.255));
 put(1,1,vec3(0,.465,6),vec4(.008,.718,.465,0),0.,vec3(0),.88,vec3(.330,.190,.515));
 put(2,2,vec3(-3,.647,6),vec4(.748,.115,6.,0),.04,vec3(0),.80,vec3(.335,.692,.800));
 put(3,2,vec3(-6,.665,6),vec4(.716,.125,8.,0),.10,vec3(0),.77,vec3(.748,.294,.143));
 put(4,3,vec3(3,.388,3),vec4(.760,.388,1.21,.435),.76,vec3(0),1.37,vec3(.860,.368,.335));
 put(5,1,vec3(0,.823,3),vec4(.721,.284,.823,0),0.,vec3(0),1.11,vec3(1.,.625,.233));
 put(6,1,vec3(-3,.835,3),vec4(.450,.450,.835,0),0.,vec3(0),.98,vec3(.583,.112,.275));
 put(7,1,vec3(-5.90,.801,3),vec4(.241,.241,.795,0),0.,vec3(.484,.873,-.055),.87,vec3(.470,.774,.787));
 put(8,4,vec3(3,.806,-.132),vec4(.800,.806,.161,0),.018,vec3(0),1.18,vec3(.318,.659,.786));
 put(9,1,vec3(0,.765,0),vec4(.998,.006,.765,0),0.,vec3(0),1.27,vec3(.809,.329,.322));
 put(10,5,vec3(-2.97,.766,-.015),vec4(.245,.674,0,0),0.,vec3(-.491,.810,-.321),.93,vec3(1.,.922,.592));
 put(11,1,vec3(-6.0,.773,.02),vec4(.408,.100,.784,0),0.,vec3(.555,.791,-.258),.94,vec3(.333,.304,.626));
 put(12,6,vec3(6,.744,-3.26),vec4(.744,0,0,0),0.,vec3(0),.765,vec3(.555,.073,.288));
 put(13,7,vec3(3,.790,-3.04),vec4(.561,.790,.204,0),-.213,vec3(0),.83,vec3(.117,.483,.711));
 put(14,8,vec3(0,.755,-3.055),vec4(.680,.680,.680,.075),.046,vec3(0),1.33,vec3(.998,.562,.133));
 put(15,9,vec3(-3,.764,-3.04),vec4(.785,.764,.543,0),0.,vec3(0),1.24,vec3(.588,.823,.808));
 put(16,10,vec3(-6,.739,-3.14),vec4(.343,.126,.536,0),0.,vec3(.463,.817,-.344),.94,vec3(.944,.410,.196));
 put(17,2,vec3(6,.734,-6.08),vec4(.747,.189,6.,.38),-.50,vec3(0),.83,vec3(.971,.518,.106));
 put(18,11,vec3(3,.622,-6.04),vec4(.453,.132,.975,.227),-.58,vec3(0),1.17,vec3(.330,.263,.620));
 put(19,12,vec3(0,.818,-6.02),vec4(.555,.130,1.13,.0),-.36,vec3(0),1.08,vec3(.562,.863,.811));
 put(20,13,vec3(-3,.851,-6.03),vec4(.715,.114,0,0),-.301,vec3(0),.86,vec3(1.,.724,.329));
 put(21,10,vec3(-6,.735,-6.06),vec4(.430,.224,.549,0),0.,vec3(.062,.996,.058),1.01,vec3(.244,.580,.777));
}
float box(vec3 p,vec3 r){vec3 q=abs(p)-r;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float cone(vec3 p,float b,float a,float h){vec2 q=vec2(length(p.xz),p.y),k=vec2(a-b,2.*h),u=vec2(a,h);vec2 ca=vec2(q.x-min(q.x,q.y<0.?b:a),abs(q.y)-h);vec2 cb=q-u+k*clamp(dot(u-q,k)/dot(k,k),0.,1.);return (cb.x<0.&&ca.y<0.?-1.:1.)*sqrt(min(dot(ca,ca),dot(cb,cb)));}
float rcone(vec3 p,float r,float s,float h){vec2 q=vec2(length(p.xz),p.y+h*.5);float b=(r-s)/h,a=sqrt(1.-b*b),k=dot(q,vec2(-b,a));if(k<0.)return length(q)-r;if(k>a*h)return length(q-vec2(0,h))-s;return dot(q,vec2(a,b))-r;}
float seg(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));}
vec3 local(vec3 p,Solid o){p-=o.p;if(dot(o.a,o.a)>.5){vec3 x=normalize(cross(o.a,vec3(0,0,1)));p=vec3(dot(p,x),dot(p,o.a),dot(p,cross(x,o.a)));}if(abs(o.yaw)>.001){float c=cos(o.yaw),s=sin(o.yaw);p.xz=mat2(c,s,-s,c)*p.xz;}return p;}
float shape(vec3 p, Solid o){vec4 d=o.d;int k=o.kind;
 if(k==0){return max(-p.y-d.y,(max(abs(p.x),abs(p.z))+(p.y-d.y)*d.x/(2.*d.y))*inversesqrt(1.+pow(d.x/(2.*d.y),2.)));}
 if(k==1)return cone(p,d.x,d.y,d.z);
 if(k==2){float a=d.w;if(a!=0.)p.xy=mat2(cos(a),sin(a),-sin(a),cos(a))*p.xy;vec2 v=abs(p.xy);float r=d.x;if(d.z<7.)return max(abs(p.z)-d.y,max(v.y,dot(v,vec2(.8660254,.5)))-r*.8660254);return max(abs(p.z)-d.y,max(max(v.x,v.y),dot(v,vec2(.7071068)))-r*.9238795);}
 if(k==3){float x=max(abs(p.x),abs(p.z));return max(-p.y-d.y,max((x+(p.y-d.z)*d.x/d.z)*.847,(x-d.x-p.y*(d.x-d.w)/d.y)*.766));}
 if(k==4)return max(abs(p.z)-d.z,max(-p.y-d.y,(abs(p.x)+(p.y-d.y)*d.x/(2.*d.y))*.895));
 if(k==5)return length(vec3(p.x,p.y-clamp(p.y,-d.y,d.y),p.z))-d.x;
 if(k==6)return length(p)-d.x;
 if(k==7){float k0=length(p/d.xyz),k1=length(p/(d.xyz*d.xyz));return k0*(k0-1.)/max(k1,1e-5);}
 if(k==8){p=abs(p)-d.xyz;vec3 q=abs(p+d.w)-d.w;return min(box(vec3(p.x,q.y,q.z),vec3(0)),min(box(vec3(q.x,p.y,q.z),vec3(0)),box(vec3(q.x,q.y,p.z),vec3(0))));}
 if(k==9)return box(p,d.xyz);
 if(k==10)return rcone(p,d.x,d.y,d.z);
 if(k==11){vec2 q=vec2(abs(p.x),p.y);float v=q.y<0.?abs(length(q)-d.x):seg(q,vec2(d.x,0),vec2(d.x+.082,d.z));return max(v-d.y,abs(p.z)-d.w);}
 if(k==12){vec2 q=vec2(abs(p.x),p.y+.10);float a=atan(q.y,q.x),b=min(a,.64);vec2 e=d.x*vec2(cos(b),sin(b));return length(vec3(q-e,p.z))-d.y;}
 return length(vec2(length(p.xy)-d.x,p.z))-d.y;
}
vec2 interval(vec3 ro,vec3 rd,vec3 c,float r){vec3 v=c-ro;float b=dot(v,rd);vec3 e=v-b*rd;float h=r*r-dot(e,e);if(h<0.)return vec2(1,-1);h=sqrt(h);return vec2(b-h,b+h);}
float castSolid(vec3 ro,vec3 rd,Solid o,float near,float far){
 vec2 it=interval(ro,rd,o.p,o.bound);float t=max(near,it.x),end=min(far,it.y);
 if(t>end)return far;
 vec3 orig=local(ro,o),dir=local(ro+rd,o)-orig;
 for(int j=0;j<66;j++){float d=shape(orig+dir*t,o);if(d<.00043)return t;t+=max(.00024,d*.94);if(t>end)break;}
 return far;
}
float shadeShadow(vec3 p,int self){
 float res=1.;
 for(int i=0;i<COUNT;i++){if(i==self)continue;Solid o=obj[i];vec2 it=interval(p,SUN,o.p,o.bound+.21);float t=max(.035,it.x),end=min(5.,it.y);if(t>=end)continue;vec3 org=local(p,o),dir=local(p+SUN,o)-org;
  for(int j=0;j<27;j++){float d=shape(org+dir*t,o);res=min(res,8.0*d/max(t,.16));if(res<.012)return 0.;t+=clamp(d,.022,.26);if(t>end)break;}
 }return smoothstep(0.,1.,res);
}
vec3 normalAt(vec3 q,Solid o){float e=.0012;return normalize(vec3(shape(local(q+vec3(e,0,0),o),o)-shape(local(q-vec3(e,0,0),o),o),shape(local(q+vec3(0,e,0),o),o)-shape(local(q-vec3(0,e,0),o),o),shape(local(q+vec3(0,0,e),o),o)-shape(local(q-vec3(0,0,e),o),o)));}
float wave(float x){return 1.-2.*mod(floor(x),2.);}
float integ(float x){return 1.-abs(1.-mod(x,2.));}
float check(vec2 p,vec2 w){w=max(w,vec2(.002));vec2 a=p-w*.5,b=p+w*.5;vec2 c=vec2(integ(b.x)-integ(a.x),integ(b.y)-integ(a.y))/w;return c.x*c.y;}
vec3 colorRay(vec3 ro,vec3 rd,vec2 widths){
 float ground=rd.y<0.?-ro.y/rd.y:1e4;float hit=min(ground,10000.);int id=-1;
 for(int i=0;i<COUNT;i++){float t=castSolid(ro,rd,obj[i],.001,hit);if(t<hit){hit=t;id=i;}}
 if(hit>440.)return HAZE;
 vec3 p=ro+rd*hit,c;
 if(id<0){
  float ch=check((p.xz+vec2(.035,.035))/TILE,widths);float sh=1.;float ao=1.;float warm=0.;
  if(length(p.xz)<13.){sh=shadeShadow(p+vec3(0,.008,0),-1);for(int i=0;i<COUNT;i++){vec2 v=p.xz-obj[i].p.xz;float a=dot(v,v);ao=min(ao,1.-.33*exp(-a*5.));warm=max(warm,.065*exp(-a*.88));}}
  c=mix(vec3(.549,.527,.550),vec3(.621,.599,.625),.5+.5*ch);c=mix(c,vec3(.307,.352,.453)*(.94+.09*ch),.89*(1.-sh));c*=ao;c-=warm*vec3(.30,.50,.88);
 }else{
  Solid o=obj[id];vec3 n=normalAt(p,o);float sh=shadeShadow(p+n*.008,id);float nl=max(dot(n,SUN),0.);float top=max(n.y,0.);float spec=pow(max(0.,dot(n,normalize(SUN-rd))),id==12?15.:27.);vec3 rim=reflect(rd,n);
  float smoothMat=(o.kind==1||o.kind==5||o.kind==6||o.kind==7||o.kind==10||o.kind==12||o.kind==13)?1.:0.;
  vec3 amb=mix(vec3(.279,.249,.251),vec3(.455,.453,.625),top);
  c=o.col*(amb+sh*nl*vec3(.896,.852,.714));
  c+=smoothMat*(vec3(1.,.752,.585)*(.195+float(id==12)*.123)*spec*sh+vec3(.205,.235,.371)*(.15+.42*float(id==12))*pow(max(rim.y,0.),.8)*(.35+.65*pow(1.-max(dot(-rd,n),0.),3.)));
  if(top>.985 && (id==5||id==6||id==7||id==1||id==15||id==14)){
   vec3 cap=id==5?vec3(.948,.707,.710):id==6?vec3(.716,.585,.815):id==7?vec3(.510,.765,.837):id==1?vec3(.355,.281,.616):id==14?vec3(.947,.693,.498):vec3(.693,1.,1.);c=mix(c,cap,.81);
  }
  c*=mix(.69,1.,smoothstep(0.,.22,p.y));
 }
 float fog=1.-exp(-.013*max(hit-7.,0.)-.00048*pow(max(hit-18.,0.),2.));if(id>=0)fog*=.47;
 return mix(c,HAZE,fog);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 setup();float a=START-SPEED*iTime;vec3 right=vec3(cos(a),0,-sin(a));vec3 back=vec3(sin(a),0,cos(a));
 vec3 ro=vec3(PIVOT.x,CAMERA_Y,PIVOT.y)+back*ORBIT;
 float pitch=atan((180.-HORIZON)/FOCAL);vec3 fw=-back*cos(pitch)-vec3(0,sin(pitch),0);vec3 up=-back*sin(pitch)+vec3(0,cos(pitch),0);
 vec2 uv=(fragCoord-.5*iResolution.xy)*(360./iResolution.y)/FOCAL;vec3 rd=normalize(fw+right*uv.x+up*uv.y);
 vec2 tilePos=(ro-rd*ro.y/min(rd.y,-.0001)).xz/TILE;vec2 w=fwidth(tilePos)*1.08;
 fragColor=vec4(clamp(colorRay(ro,rd,w),0.,1.),1.);
}