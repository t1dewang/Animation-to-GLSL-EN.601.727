// Graphite walker.  Coordinates: floor y=0, front +z.
const float PI=3.14159265359;
const float FOC=625.;
const float HINGE=2.57, PORTAL=2.50, DH=4.38, REAR=-4.55;
float T, rise, aim, travel, sa, ca, twist, stride, lightUp;
vec3 eye;
float S(float a,float b){return smoothstep(a,b,T);}
mat2 rot(float a){float s=sin(a),c=cos(a);return mat2(c,s,-s,c);}
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float bx2(vec2 p,vec2 b){vec2 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,q.y),0.);}
float cyl(vec3 p,float r,float h){vec2 q=vec2(length(p.xy)-r,abs(p.z)-h);return length(max(q,0.))+min(max(q.x,q.y),0.);}
float smx(float a,float b,float k){return max(a,b)+pow(max(k-abs(a-b),0.),2.)/(4.*k);}
void put(inout vec2 h,float d,float m){if(d<h.x)h=vec2(d,m);}
vec3 torso(vec3 p){p.y-=3.00+.31*rise;p.xz=rot(twist)*p.xz;p.yz=rot(-.065*aim+.035*sin(T*1.5)*stride)*p.yz;
 // Stretch the hood above the radiator without lowering its crown.
 float drop=.16+.035*stride-.095*smoothstep(23.,28.,T);
 p.y=(p.y+drop)/(p.y+drop>.10?1.+drop/.47:1.);
 return p;}
float face(vec3 q){return q.z+.46*max(0.,abs(q.x)-.56);}
float toe(vec3 p,float w,float l,float h){float d=box(p-vec3(0.,.13,0.),vec3(w,.137,l));d=max(d,(p.y+.40*p.z-h)*.92);d=max(d,(abs(p.x)+.14*p.z-w*.91)*.98);d=max(d,-p.y-.004);return d-.007;}
vec2 bot(vec3 p){
 vec2 h=vec2(30.,0.);float walk=sin(T*6.4)*stride;
 float side=sign(p.x);vec3 b=p;b.x=abs(b.x);
 float legZ=walk*side*.31;
 float lift=.09*stride*max(0.,side*cos(T*6.4));
 float hip=1.86+.32*rise;
 if(p.y<1.49){
  vec3 f=b-vec3(.94,lift,.24+legZ);
  put(h,toe(f-vec3(0.,0.,.25),.188,.42,.225),4.);
  vec3 u=f-vec3(.22,0.,-.13);u.xz=rot(.96)*u.xz;
  put(h,toe(u,.174,.385,.21),4.);
  u=f-vec3(-.235,0.,-.13);u.xz=rot(-1.06)*u.xz;
  put(h,toe(u,.155,.38,.204),4.);
  vec3 k=b-vec3(.90,.69+lift,.065+legZ);k.x-= -.19*k.y;k.yz=rot(-.28)*k.yz;
  float w=.233+.038*k.y;
  put(h,box(k,vec3(w,.382,.184))-.018,4.);
  put(h,box(k-vec3(0.,-.339,.032),vec3(w+.003,.075,.179))-.012,6.);
  put(h,box(k-vec3(0.,.035,.175),vec3(w-.033,.278,.018))-.008,4.);
  put(h,box(k-vec3(0.,.422,-.031),vec3(.195,.075,.153))-.008,4.);
  put(h,cyl((k-vec3(0.,.477,-.072)).yzx,.084,.215),2.);
 }else h.x=min(h.x,p.y-1.48+.075);
 if(p.y>.83 && p.y<2.65){
  vec3 j=b-vec3(.805,hip,-.115);
  put(h,cyl(j.yzx,.253,.222)-.009,3.);
  put(h,cyl((j-vec3(.223,0.,0.)).yzx,.215,.018),6.);
  float dn=1e3;
  for(int i=0;i<3;i++){dn=min(dn,cyl((j+vec3(.232+.051*float(i),0.,0.)).yzx,.211-.008*float(i),.018)-.004);}
  put(h,dn,2.);
  put(h,cyl(vec3(p.y-hip,p.z+.115,p.x),.251,.425)-.007,3.);
  vec3 r=b-vec3(.812,hip-.31,-.13);
  put(h,box(r,vec3(.214,.13,.14))-.008,2.);
  put(h,box(r+vec3(0.,.126,-.025),vec3(.232,.022,.157))-.008,6.);
  r.x=abs(r.x)-.103;
  put(h,cyl(r.xzy,.066,.12),3.);
  vec3 A=vec3(.779,hip-.382,-.124),B=vec3(.831,1.045+lift,-.042+legZ);
  vec3 l=B-A;float ll=length(l);vec3 Y=l/ll,X=normalize(cross(vec3(0.,0.,1.),Y)),Z=cross(Y,X);
  vec3 v=b-(A+B)*.5;v=vec3(dot(v,X),dot(v,Y),dot(v,Z));
  v.x=abs(v.x)-.083;
  put(h,box(v,vec3(.053,ll*.5,.065))-.005,5.);
  put(h,box(v-vec3(.037,0.,.008),vec3(.016,ll*.48,.067))-.003,6.);
  vec3 g=p-vec3(0.,hip+.304,-.105);
  put(h,box(g,vec3(.425,.265,.304))-.025,2.);
  float cy=clamp(floor(g.y/.049+.5),-4.,5.)*.049;
  put(h,box(g-vec3(0.,cy,0.),vec3(.458,.016,.339))-.013,2.);
 }else h.x=min(h.x,max(.83-p.y,p.y-2.65)+.10);
 vec3 q=torso(p);
 if(q.y>-.97){
  float ax=abs(q.x);
  float crossd=max(ax-(.88+.16*min(q.y,0.)-.20*max(q.y,0.)),(-q.z-.69+.18*max(q.y,0.)));
  float F=face(q);
  float shell=smx(crossd,(F-.847+max(0.,-.23-q.y)*.43)*.90,.065);
  shell=smx(shell,-q.y-.605+.095*abs(q.z-.08)+.08*ax*ax,.095);
  shell=max(shell,q.y-.102);
  put(h,shell,1.);
  float top=smx(crossd,(F-.844+.40*max(q.y-.10,0.))*.90,.045);
  top=smx(top,q.y-.568+.24*q.z*q.z+.235*q.x*q.x,.054);
  top=max(top,.105-q.y);
  put(h,top,7.);
  // Recessed black radiator and the independent silver slats.
  float vf=q.y+.07;
  float vhalf=.79+.17*q.y;
  float plate=max(max(abs(vf)-.195,ax-vhalf),abs(F-.848)-.019);
  put(h,plate,2.);
  float hor=1.;
  for(int i=0;i<5;i++){
   float v=.092-float(i)*.078;
   float full=(i==0||i==2||i==4)?1.:0.;
   float wi=mix(.50,.79,full)+.21*v;
   float yr=v-.13*max(0.,ax-.54);
   float d=max(max(abs(q.y-yr)-mix(.015,.022,full),ax-wi),abs(F-.872)-.021);
   hor=min(hor,d-.003);
  }
  float upr=max(max(abs(ax-(.484+.24*q.y))-.024,abs(vf)-.163),abs(F-.875)-.023);
  put(h,min(hor,upr-.003),6.);
  // Outboard shoulder wings and ribbed nacelles.
  vec3 a=q;a.x=abs(a.x);
  float gy=-.525+.31*aim;
  vec3 w=a-vec3(1.075,gy+.131,-.202);
  put(h,cyl(w.yzx,.146,.465),3.);
  vec3 w2=a-vec3(1.123,gy+.297,-.258);w2.y+=.16*w2.x;
  put(h,box(w2,vec3(.414,.052,.325))-.013,6.);
  vec3 c=a-vec3(1.477,gy,.07);c.yz=rot(-.13*aim+.12*(1.-aim))*c.yz;
  float rr=length(c.xy);
  float nac= max(rr-(.336+.026*cos(c.z*4.)),abs(c.z)-.479);
  put(h,nac-.014,3.);
  float rim=max(max(.455-c.z,c.z-.667),rr-(.357-.33*max(c.z-.505,0.)));
  put(h,rim-.006,6.);
  put(h,cyl(c-vec3(0.,0.,.677),.264,.017),4.);
  float fl=max(max(abs(c.x)-(.108+.30*(c.y-.28)),abs(c.z-.548)-.098),abs(c.y-.345)-.018);
  put(h,fl,6.);
  vec3 e=c;e.y+=.243;e.xz=rot(-.37)*e.xz;
  float iz=clamp(floor(e.z/.087+.5),-4.,4.)*.087;
  put(h,box(e-vec3(-.105,-.017,iz),vec3(.159,.067,.036))-.008,2.);
  // Four short circular openings on each forward assembly.
  vec3 m=c;m.x+=.022;
  float up=step(-.044,m.y);
  m.x=abs(m.x)-mix(.101,.114,up);m.y-=mix(-.119,.015,up);
  float front=mix(.794,.927,up);
  float tube=cyl(m-vec3(0.,0.,(.672+front)*.5),mix(.072,.075,up),(front-.672)*.5)-.004;
  tube=max(tube,-cyl(m-vec3(0.,0.,front-.025),.043,.055));
  put(h,tube,8.);
 }else h.x=min(h.x,-.92-q.y+.06);
 return h;
}
vec2 scene(vec3 p){
 vec2 h=vec2(p.y,10.);
 put(h,p.z-REAR,11.);
 put(h,5.65-p.y,11.);
 vec3 w=vec3(abs(p.x),p.y,p.z-PORTAL);
 float hole=max(w.x-HINGE,w.y-DH);
 float wall=max(abs(w.z+.06)-.115,-hole);
 put(h,wall,12.);
 put(h,box(w-vec3(HINGE+.088,DH*.5,0.),vec3(.092,DH*.5,.19))-.007,13.);
 put(h,box(w-vec3(0.,DH+.105,0.),vec3(HINGE+.17,.113,.19))-.008,13.);
 vec3 d=w-vec3(HINGE,0.,.095);
 d.xz=vec2(-ca*d.x+sa*d.z,sa*d.x+ca*d.z);
 if(d.x>-.16&&d.x<HINGE+.17&&abs(d.z)<.21&&d.y<DH+.14){
  float leaf=box(d-vec3(HINGE*.5,DH*.5,0.),vec3(HINGE*.5-.016,DH*.5-.027,.061))-.009;
  vec2 pp=vec2(d.x-(d.x<HINGE*.5?.66:1.92),d.y-(d.y<DH*.5?1.17:3.21));
  float pn=bx2(pp,vec2(.454,.802));
  float rim=max(abs(pn)-.044,abs(abs(d.z)-.061)-.033);
  leaf=max(leaf,-max(pn+.036,.036-abs(d.z)));
  put(h,leaf,14.);
  put(h,rim-.004,13.);
  put(h,max(abs(pn+.056)-.013,abs(abs(d.z)-.039)-.019),15.);
 }else put(h,max(max(max(-.16-d.x,d.x-HINGE-.17),abs(d.z)-.21),d.y-DH-.14)+.105,14.);
 vec3 r=p-vec3(.070,0.,travel);
 float bound=box(r-vec3(0.,1.97,.025),vec3(1.94,1.99,1.15));
 if(bound<.24){vec2 b=bot(r);put(h,b.x,b.y);}else put(h,bound+.035,1.);
 return h;
}
vec3 norm(vec3 p){vec2 e=vec2(.0017,0.);return normalize(vec3(scene(p+e.xyy).x-scene(p-e.xyy).x,scene(p+e.yxy).x-scene(p-e.yxy).x,scene(p+e.yyx).x-scene(p-e.yyx).x));}
float shadow(vec3 p,vec3 dir,float lim){float s=1.,t=.038;for(int i=0;i<25;i++){float d=scene(p+dir*t).x;s=min(s,12.*d/t);t+=clamp(d,.025,.65);if(s<.015||t>lim)break;}return clamp(s,0.,1.);}
float oct(vec2 p){p=abs(p);return max(max(p.x,p.y),(p.x+p.y)*.7071068);}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
vec3 shade(vec3 p,vec3 n,vec3 rd,float m){
 vec3 sky=mix(vec3(-1.10,5.2,6.5),vec3(1.6,5.65,8.9+travel),lightUp);
 vec3 L=normalize(sky-p), R=reflect(rd,n);
 float nl=max(dot(n,L),0.);
 float sh=shadow(p+n*.009,L,length(sky-p));
 float ao=1.;for(int i=1;i<4;i++){float h=.051*float(i);ao-=max(h-scene(p+n*h).x,0.)*(1.35/float(i));}
 ao=clamp(ao,.36,1.);
 if(m>=10.){
  vec3 c=vec3(.125,.112,.112);
  if(m==10.){
   float outer=smoothstep(PORTAL-.1,PORTAL+.5,p.z);
   float d=length((p.xz-vec2(.0,travel))*vec2(.58,.29));
   c=mix(vec3(.091,.083,.083),vec3(.196,.173,.173),outer);
   c*=.69+.29*exp(-.19*d*d)+(.2+.17*outer)*sh*nl;
   vec2 feet=vec2(abs(p.x-.07)-.94,p.z-travel-.25);
   c*=1.-.62*exp(-dot(feet*vec2(2.0,1.55),feet*vec2(2.0,1.55)));
   c*=.72+.28*sh;
  }
  if(m==11.){
   float glow=exp(-.048*dot(p.xy-vec2(2.0,3.45),p.xy-vec2(2.0,3.45)));
   c=vec3(.088,.078,.079)+vec3(.057,.051,.050)*glow;
   if(p.z<REAR+.02){
    vec2 v=(p.xy-vec2(.07,3.51));float a=oct(v);
    float lines=max(max(1.-smoothstep(.018,.031,abs(a-1.099)-.103),1.-smoothstep(.017,.029,abs(a-.842)-.088)),1.-smoothstep(.015,.027,abs(a-.528)-.095));
    if(v.x>.21&&abs(v.y)<.095)lines*=step(.69,a);
    c=mix(c,vec3(.125,.143,.155),lines*.71);
   }
   c*=.84+.16*smoothstep(0.,.16,p.y);
  }
  if(m==12.){
   float glow=exp(-.071*dot(p.xy-vec2(2.2,4.1),p.xy-vec2(2.2,4.1)));
   c=vec3(.14,.124,.126)+vec3(.46,.41,.41)*glow;
   c*=.67+.33*sh;
   c*=.80+.20*smoothstep(0.,.19,p.y);
  }
  if(m>=13.){
   float g=exp(-.19*dot(p.xy-vec2(1.4,3.5),p.xy-vec2(1.4,3.5)));
   c=vec3(.088,.080,.088)*(m==14.?1.:m==13.?.53:.76);
   c*=.55+.66*nl+1.33*g*max(n.z,0.);
   c+=vec3(.037)*pow(max(dot(R,normalize(vec3(.33,.68,.39))),0.),13.);
   c*=mix(.73,1.,sh)*(.61+.39*smoothstep(0.,1.,p.y));
  }
  return c*mix(.82,1.,ao);
 }
 vec3 c=vec3(.29,.296,.324);float metal=.60;float dark=0.;
 if(m==2.){c=vec3(.057,.052,.055);metal=.31;dark=.4;}
 if(m==3.){c=vec3(.193,.195,.217);metal=1.10;}
 if(m==4.){c=vec3(.338,.343,.374);metal=.51;}
 if(m==5.){c=vec3(.37,.329,.334);metal=.85;}
 if(m==6.){c=vec3(.345,.349,.384);metal=1.04;}
 if(m==7.){
  vec3 u=torso(p-vec3(.07,0.,travel));
  vec2 uv=vec2(u.x+u.z*.52,u.y+u.z*.78);
  vec2 f=rot(.72)*uv*151.;
  float pat=sin(f.x)*sin(f.y),alt=sin(f.x*.50)*sin(f.y*.50);
  float weave=.56+.27*pat+.15*alt;
  weave=mix(weave,.58,smoothstep(3.,10.,length(eye-p))*.48);
  c=mix(vec3(.064,.058,.058),vec3(.179,.165,.166),weave);
  metal=.15+max(pat,0.)*.16;dark=.12;
 }
 if(m==8.){c=vec3(.064,.057,.056);metal=.27;dark=.22;}
 vec3 H=normalize(L-rd);
 float hot=pow(max(dot(n,H),0.),64.);
 float win=exp(-44.*pow(R.y-.64-R.x*.16,2.))*smoothstep(-.78,.38,R.z);
 float strip=exp(-155.*pow(R.y-.42+.38*R.x,2.))*smoothstep(-.3,.58,R.z);
 float rim=pow(clamp(1.+dot(rd,n),0.,1.),3.);
 float soft=pow(max(dot(R,normalize(vec3(.50,.70,.48))),0.),5.);
 float refl=.142*win+.125*strip+.19*soft+.36*hot*sh+.044*rim;
 if(m==3.)refl*=1.38;
 float illum=(.51-dark*.36)+.41*nl*(.31+.69*sh)+.14*max(n.y,0.);
 vec3 col=c*illum+metal*refl*vec3(.95,.96,1.04);
 if(m==2.||m==8.)col*=.77+.23*sh;
 if(m==1.)col*=.94+.10*smoothstep(2.6,3.4,p.y);
 return col*(.63+.37*ao)*mix(.97,1.40,lightUp);
}
void timeline(out vec3 target,out float focal,out float fade){
 float opening=S(.78,3.43);
 float angle=1.62*opening;sa=sin(angle);ca=cos(angle);
 rise=S(6.88,8.52)-.79*S(32.1,35.08);
 aim=S(8.49,9.65)-.19*S(10.2,10.65)+.13*S(13.,14.)-.65*S(31.25,34.6);
 travel=5.13*S(15.88,24.42);
 stride=S(16.02,17.3)*(1.-S(24.,24.65));
 lightUp=S(16.85,20.);
 twist=.065*sin((T-13.)*.75)*S(12.1,13.)*(1.-S(24.,25.));
 float view=0., dist=8.52, height=2.52, look=1.93;
 focal=FOC;
 if(T>=12.25 && T<25.18){
  view=mix(-.176,.205,S(12.25,16.15))-.228*S(16.5,18.9)+.105*sin((T-19.4)*1.23)*S(19.4,20.5);
  dist=5.56+.04*sin(T*1.35);height=mix(3.10,1.46,S(16.48,23.7));look=mix(2.78,2.91,S(17.,23.3));focal=698.;
 }
 if(T>=25.18 && T<29.22){
  view=-.675-.06*S(25.18,28.7);dist=6.64;height=mix(3.91,4.14,S(25.18,28.4));look=2.83;focal=708.;twist=.025;lightUp=1.;
 }
 if(T>=29.22){
  view=.318;dist=8.15;height=2.19;look=2.022;focal=682.;twist=.033;lightUp=1.;travel=8.25;stride=0.;
 }
 eye=vec3(.07+sin(view)*dist,height,travel+cos(view)*dist);
 target=vec3(.009,look,travel+.12);
 if(T>=25.18&&T<29.22)target.x+=.19;
 fade=S(0.,.69)*(1.-.94*S(24.52,25.15))*mix(1.,S(25.18,25.60),step(25.18,T));
 // Short fades at the two perspective cuts and at the end of the reel.
 if(T>=25.18)fade=S(25.19,25.62);
 if(T>=28.15&&T<29.22)fade*=1.-.98*S(28.18,29.20);
 if(T>=29.22)fade=S(29.22,29.57);
 fade*=1.-.96*S(36.18,37.);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 T=mod(iTime,37.);vec3 target;float focal,fade;timeline(target,focal,fade);
 if(fade<.001){fragColor=vec4(0.,0.,0.,1.);return;}
 vec2 uv=(fragCoord-.5*iResolution.xy)/iResolution.y;
 vec3 forward=normalize(target-eye),right=normalize(cross(forward,vec3(0.,1.,0.))),up=cross(right,forward);
 vec3 rd=normalize(forward*(focal/360.)+right*uv.x+up*uv.y);
 float t=0.;vec2 hit=vec2(1.,0.);
 for(int i=0;i<138;i++){hit=scene(eye+t*rd);if(hit.x<max(.00055,t*.000105)||t>37.)break;t+=max(.00055,hit.x*.76);}
 vec3 c=vec3(.10,.09,.094);
 if(t<37.){vec3 p=eye+t*rd;c=shade(p,norm(p),rd,hit.y);}
 vec2 vig=uv*vec2(1.08,1.38);c*=1.-.28*smoothstep(.28,1.14,length(vig));
 c+=(hash(fragCoord)-.5)*.005;
 fragColor=vec4(clamp(c*fade,0.,1.),1.);
}