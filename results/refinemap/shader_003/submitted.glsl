// Orbiting collection of solids
const float PI=3.14159265359;
const float F=460., H=5., HH=235., ORBIT=13.75, SPEED=.158;
const int N=20;
vec3 C[N];
float R[N];
vec2 rot(vec2 p,float a){float c=cos(a),s=sin(a);return vec2(c*p.x-s*p.y,s*p.x+c*p.y);}
float cp(){return inversesqrt(1.+(HH/F)*(HH/F));}
vec2 ground(float x,float y){float c=cp(),d=H*F/(c*(y+55.));return vec2((x-320.)*d/F,d/c-H*HH/F-ORBIT);}
void put(int i,float x,float y,float mid,float r){vec2 g=ground(x,y);C[i]=vec3(g.x,mid,g.y);R[i]=r;}
void setup(){
 put(0,28.,167.,.64,1.31); // pyramid
 put(1,167.,173.,.82,1.27); // faceted red gem
 put(2,298.,175.,.83,1.25); // triangular prism
 put(3,424.,161.,.77,.91); // blue ellipsoid
 put(4,471.,234.,.85,.86); // sphere
 put(5,656.,225.,.98,1.18); // rounded lozenge
 put(6,550.,157.,1.02,1.38); // flat purple horseshoe
 put(7,499.,118.,.79,1.03); // round mint horseshoe
 put(8,462.,91.,.83,.97); // gold ring
 put(9,397.,123.,.83,1.43); // cube frame
 put(10,296.,130.,.74,1.22); // red cone
 put(11,194.,131.,.88,1.28); // gold frustum
 put(12,88.,127.,.56,1.10); // inverted cone
 put(13,121.,101.,.84,1.05); // hexagonal prism
 put(14,209.,99.,.82,.99); // wine cylinder
 put(15,145.,78.,.88,1.12); // copper octagon
 put(16,224.,74.,.80,1.05); // tilted teal cylinder
 put(17,288.,74.,.69,1.07); // tilted violet cone
 put(18,285.,97.,.8,1.15); // ivory capsule
 put(19,379.,92.,.84,1.2); // cyan box
}
vec3 E[2];
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float ext(float d,float z){return length(max(vec2(d,z),0.))+min(max(d,z),0.);}
float seg(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));}
float taper(vec3 p,float h,float r1,float r2){
 vec2 q=vec2(length(p.xz),p.y);vec2 k=vec2(r2,h),v=vec2(r2-r1,2.*h);
 vec2 a=vec2(q.x-min(q.x,q.y<0.?r1:r2),abs(q.y)-h);
 vec2 b=q-k+v*clamp(dot(k-q,v)/dot(v,v),0.,1.);
 return sqrt(min(dot(a,a),dot(b,b)))*((b.x<0.&&a.y<0.)?-1.:1.);
}
float ngon(vec2 p,float n,float r,float a){float w=2.*PI/n;float b=atan(p.y,p.x)-a;return length(p)*cos(b-w*floor(b/w+.5))-r*cos(PI/n);}
float signedBox(vec3 q){return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float frame(vec3 p,vec3 b,float w){p=abs(p)-b;vec3 q=abs(p+w)-w;vec3 a=vec3(p.x,q.y,q.z),c=vec3(q.x,p.y,q.z),d=vec3(q.x,q.y,p.z);return min(min(signedBox(a),signedBox(c)),signedBox(d));}
vec3 tilt(vec3 p,vec2 lean,float angle){vec3 d=vec3(lean.x,0,lean.y);float q=dot(p,d),s=sin(angle),c=cos(angle);return p+d*((c-1.)*q-s*p.y)+vec3(0,s*q+(c-1.)*p.y,0);}
float horse(vec3 p,bool flatProfile){
 float r=flatProfile?.45:.46, h=flatProfile?1.13:.61;
 vec2 v=vec2(abs(p.x),p.y);
 if(flatProfile){float d=v.y<0.?abs(length(v)-r):seg(v,vec2(r,0),vec2(r+.18,h+.08));return max(ext(d-.105,abs(p.z)-.25),p.y-h);}
 float d=v.y<0.?abs(length(v)-r):seg(v,vec2(r,0),vec2(r+.07,h));return length(vec2(d,p.z))-.139;
}
float shape(int i,vec3 p){
 if(i==0){p.xz=rot(p.xz,-.10);return max(-p.y-.64,(max(abs(p.x),abs(p.z))+.55*(p.y-.70))*.876);}
 if(i==1){p.xz=rot(p.xz,.68);float q=max(abs(p.x),abs(p.z));return max(-p.y-.82,max((q+.69*(p.y-.96))*.823,(q-.90-.78*(p.y+.25))*.789));}
 if(i==2){p.xz=rot(p.xz,1.63);return ext(max(-p.y-.83,(abs(p.x)+.51*(p.y-.87))*.89),abs(p.z)-.154);}
 if(i==3){p.xz=rot(p.xz,1.48);vec3 b=vec3(.62,.80,.18);float a=length(p/b),k=length(p/(b*b));return a*(a-1.)/max(k,.00001);}
 if(i==4)return length(p)-.85;
 if(i==5){p.xz=rot(p.xz,1.52);return ext(ngon(p.xy,4.,.91,0.05),abs(p.z)-.18)-.08;}
 if(i==6){p.xz=rot(p.xz,.55);p.y+=.48;return horse(p,true);}
 if(i==7){p.xz=rot(p.xz,.83);p.y+=.19;return horse(p,false);}
 if(i==8){p.xz=rot(p.xz,1.05);p.x*=1.10;return (length(vec2(length(p.xy)-.708,p.z))-.121)*.91;}
 if(i==9){p.xz=rot(p.xz,1.30);return frame(p,vec3(.795,.83,.795),.077);}
 if(i==10)return taper(p,.74,.99,.009);
 if(i==11)return taper(p,.88,.76,.31);
 if(i==12)return taper(p,.56,.003,.821);
 if(i==13){p.xz=rot(p.xz,1.42);return ext(ngon(p.xy,6.,.86,PI/6.),abs(p.z)-.175);}
 if(i==14)return taper(p,.82,.46,.46);
 if(i==15){p.xz=rot(p.xz,1.63);return ext(ngon(p.xy,8.,.89,PI/8.+.10),abs(p.z)-.18);}
 if(i==16){p=tilt(p,vec2(.04,-.9992),.36);return taper(p,.78,.25,.25);}
 if(i==17){p=tilt(p,vec2(.56,-.8285),.49);return taper(p,.72,.40,.10)-.045;}
 if(i==18){p=tilt(p,vec2(.79,.6131),.57);p.y-=clamp(p.y,-.65,.65);return length(p)-.245;}
 if(i==19){p.xz=rot(p.xz,1.36);return box(p,vec3(.80,.84,.37));}
 if(i==20){p=tilt(p,vec2(.79,-.6131),.46);vec3 q=p;q.y+=.33;float a=length(q)-.385;float b=taper(p,.57,.34,.10)-.067;float h=max(.16-abs(a-b),0.)/.16;return min(a,b)-h*h*.04;}
 p=tilt(p,vec2(.35,.937),.19);vec3 q=p;q.y+=.32;float a=length(q)-.47;float b=taper(p,.60,.405,.155)-.075;float h=max(.22-abs(a-b),0.)/.22;return min(a,b)-h*h*.055;
}
vec3 center(int i){
 float phase=.147*iTime;
 float drift=cos(phase+.125);
 if(i==4)return C[i]+vec3(.74,0.,-.59)*drift;
 if(i==5)return C[i]+vec3(.64,0.,-.35)*drift;
 if(i<20)return C[i];return E[i-20];
}
float radius(int i){if(i<20)return R[i];return 1.10;}
vec2 trace(vec3 ro,vec3 rd,float endT){
 vec2 res=vec2(endT,-1);
 for(int i=0;i<22;i++){
  vec3 o=ro-center(i);float b=dot(o,rd),r=radius(i),k=b*b-dot(o,o)+r*r;
  if(k<0.)continue;float sq=sqrt(k),t=max(.005,-b-sq),e=min(res.x,-b+sq);if(t>=e)continue;
  for(int j=0;j<58;j++) {float d=shape(i,o+rd*t);if(d<.00125){res=vec2(t,float(i));break;}t+=max(.001,d*.94);if(t>=e)break;}
 }
 return res;
}
float shadow(vec3 p,vec3 rd,int skip){float vis=1.;
 for(int i=0;i<22;i++){
  if(i==skip)continue;
  vec3 o=p-center(i);float b=dot(o,rd),r=radius(i)+.25,k=b*b-dot(o,o)+r*r;
  if(k<=0.)continue;float sq=sqrt(k),t=max(.035,-b-sq),endT=min(8.,-b+sq);if(t>=endT)continue;
  for(int j=0;j<27;j++){
   float d=shape(i,o+rd*t);vis=min(vis,11.*d/max(.16,t));if(vis<=.025)return 0.;t+=max(.035,d*.85);if(t>=endT)break;
  }
 }
 return clamp(vis,0.,1.);
}
vec3 paint(int i){
 if(i==0)return vec3(1.,.68,.291);
 if(i==1)return vec3(.81,.36,.32);
 if(i==2||i==13)return vec3(.26,.62,.73);
 if(i==3)return vec3(.063,.35,.55);
 if(i==4)return vec3(.54,.056,.268);
 if(i==5||i==9)return vec3(.94,.51,.10);
 if(i==6)return vec3(.245,.17,.48);
 if(i==7||i==16||i==19)return vec3(.53,.80,.79);
 if(i==8||i==11)return vec3(1.,.676,.252);
 if(i==10)return vec3(.79,.31,.28);
 if(i==12)return vec3(.30,.156,.45);
 if(i==14)return vec3(.56,.105,.248);
 if(i==15)return vec3(.67,.257,.136);
 if(i==17)return vec3(.28,.26,.56);
 if(i==18)return vec3(.98,.927,.63);
 if(i==20)return vec3(.91,.412,.209);
 return vec3(.18,.48,.70);
}
vec3 normalAt(int i,vec3 p){vec2 e=vec2(.0015,0.);return normalize(vec3(shape(i,p+e.xyy)-shape(i,p-e.xyy),shape(i,p+e.yxy)-shape(i,p-e.yxy),shape(i,p+e.yyx)-shape(i,p-e.yyx)));}
const float orbitRadius=15., orbitRate=.147;
float integ(float x){float h=fract(x*.5);return 4.*max(h-.5,0.)-2.*h;}
vec3 floorColor(vec2 u,vec2 fw){
 vec2 a=u-fw*.5,b=u+fw*.5;vec2 k=vec2(integ(b.x)-integ(a.x),integ(b.y)-integ(a.y))/fw;
 return vec3(.560,.545,.559)+.036*k.x*k.y;
}
vec3 anchor(float x,float y,float height,float frameId,float mid){
 float c=cp(),h=H-height,d=h*F/(c*(y+55.));
 vec2 p=rot(vec2((x-320.)*d/F,d/c-h*HH/F-orbitRadius),-orbitRate*frameId/12.);
 return vec3(p.x,mid,p.y);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 setup();
 C[0]=anchor(534.,176.,1.34,118.,.64);
 C[1]=anchor(484.,106.,1.60,118.,.64);
 C[2]=anchor(450.,123.,0.,118.,.78);
 C[3]=anchor(430.,74.,.77,118.,.77);
 C[4]=anchor(519.,76.,.85,118.,.85);
 C[5]=anchor(500.,56.,.98,118.,.98);
 C[6]=anchor(420.,52.,.94,118.,1.02);
 C[7]=anchor(427.,69.,.78,65.,.79);
 C[8]=anchor(270.,51.,.83,118.,.83);
 C[9]=anchor(344.,74.,.83,118.,.83);
 C[10]=anchor(345.,79.,1.48,118.,.74);
 C[11]=anchor(349.,103.,1.76,118.,.88);
 C[12]=anchor(350.,233.,0.,118.,.56);
 C[13]=anchor(176.,201.,.84,118.,.84);
 C[14]=anchor(213.,102.,1.64,118.,.82);
 C[15]=anchor(95.,242.,.88,142.,.88);
 C[16]=anchor(97.,128.,.80,118.,.80);
 C[17]=anchor(147.,91.,.69,118.,.69);
 C[18]=anchor(238.,95.,.8,118.,.8);
 C[19]=anchor(257.,74.,.84,118.,.84);
 E[0]=anchor(169.,75.,.76,118.,.76);
 E[1]=anchor(197.,53.,.79,118.,.79);
 vec2 uv=(fragCoord/iResolution.xy-.5)*vec2(640.,360.);
 float c=cp(),s=c*HH/F, ang=-orbitRate*iTime;
 vec3 ro=vec3(0,H,-orbitRadius), rd=normalize(vec3(uv.x,-s*F+c*uv.y,c*F+s*uv.y));
 ro.xz=rot(ro.xz,ang);rd.xz=rot(rd.xz,ang);
 float den=max(.001,s*F-c*uv.y);
 vec2 plane=vec2(uv.x,c*F+s*uv.y)*H/den;
 vec2 tile=rot(ro.xz,-.12)+rot(plane,ang-.12);
 vec2 gradX=rot(vec2(H/den,0.),ang-.12)*640./iResolution.x;
 vec2 gradY=rot((plane*c+vec2(0.,s*H))/den,ang-.12)*360./iResolution.y;
 const float cell=1.52;
 vec2 cellCoord=tile/cell-vec2(.69,.36);
 vec3 floorBase=floorColor(cellCoord,max((abs(gradX)+abs(gradY))/cell,vec2(.0001)));
 float floorDepth=length(vec3(plane,H));
 float farTint=1.-exp(-.029*max(0.,floorDepth-8.));
 floorBase=mix(floorBase,vec3(.727,.748,.898),farTint);
 #define floorColor(p,t) floorBase
 vec3 sun=normalize(vec3(-.98,.85,-1.36));
 vec3 sky=vec3(.733,.748,.862);
 float tf=rd.y<0.?-H/rd.y:1e4;
 vec2 hit=trace(ro,rd,tf);
 vec3 p=ro+rd*hit.x,col=sky;
 int i=int(hit.y);
 if(i>=0){
  vec3 n=normalAt(i,p-center(i));vec3 base=paint(i);float l=max(0.,dot(n,sun)),up=max(n.y,0.),down=max(-n.y,0.);
  bool isFlat=i==0||i==1||i==2||i==5||i==6||i==9||i==13||i==15||i==19;
  float sh=l>0.?shadow(p+n*.018,sun,i):1.;
  vec3 amb=vec3(.34,.35,.43)+up*vec3(.24,.28,.37)+down*vec3(.01,.003,0.);
  if(i==1||i==0||i==12)amb*=.85;
  if(i==6)amb+=.11;
  float hot=pow(max(0.,dot(n,normalize(sun-rd))),i==4?19.:32.);
  float rim=pow(1.-max(0.,dot(n,-rd)),3.);
  col=base*(amb+sh*l*vec3(.95,.86,.69));
  if(!isFlat)col+=vec3(1.,.80,.65)*hot*(i==4?.25:.19)*sh+rim*up*vec3(.09,.11,.21);
  if(i==12&&n.y>.8)col=mix(col,vec3(.36,.28,.58),.75);
  if((i==11||i==14)&&n.y>.8)col=mix(col,i==11?vec3(1.,.80,.72):vec3(.67,.53,.75),.85);
  if(i==19&&n.y>.8)col+=vec3(.08,.14,.16);
  if(i==1&&n.y<-.3)col*=.54+sh*l*.5;
  col*=.81+.19*smoothstep(0.,.23,p.y);
 }else if(tf<300.){
  vec3 fc=floorColor(p,tf);
  float sh=shadow(p,sun,-1);col=fc*mix(vec3(.55,.585,.70),vec3(1.),sh);
  float ao=0.;vec3 stain=vec3(0.);
  for(int j=0;j<22;j++){
   vec3 ce=center(j);float r=radius(j);vec2 q=p.xz-ce.xz;float d=length(q);ao=max(ao,.26*exp(-4.*d*d/(r*r)));
   vec2 v=normalize(ro.xz-ce.xz);float dv=dot(q,v);float ds=dot(q,vec2(-v.y,v.x));float w=exp(-3.8*ds*ds/(r*r)-2.9*(dv-.65)*(dv-.65)/(r*r));
   stain+=w*(vec3(.074,.066,.040)+.021*(1.-paint(j)));
  }
  col=col*(1.-ao)-stain*.41;
 }
 float fog=exp(-max(0.,hit.x-5.)*.018-max(0.,hit.x-27.)*.015);
 if(i>=0)fog=exp(-max(0.,hit.x-8.)*.0035);
 col=mix(sky,col,fog);
 fragColor=vec4(clamp(col,0.,1.),1.);
}