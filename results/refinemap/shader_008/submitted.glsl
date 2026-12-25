// Hangar study. World units are metres, +Z points out of the hangar.
#define PI 3.14159265359
const float PERIOD=37.;
const float FOCAL=1.56;
const float DOOR_HALF=2.34;
const float DOOR_TOP=3.77;
float T, rise, liftGun, doorZ, swing, exterior, lightOn;
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float ease(float a,float b){return smoothstep(a,b,T);}
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float rect(vec2 p,vec2 b){vec2 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,q.y),0.);}
float cyl(vec3 p,float r,float h){vec2 q=vec2(length(p.xy)-r,abs(p.z)-h);return length(max(q,0.))+min(max(q.x,q.y),0.);}
float rod(vec3 p,vec3 a,vec3 b,float r){vec3 v=b-a;float l=length(v);v/=l;p-=(a+b)*.5;float z=dot(v,p);return cyl(vec3(length(p-z*v),0,z),r,l*.5);}
void add(inout vec2 h,float d,float m){if(d<h.x)h=vec2(d,m);}
vec3 doorCoord(vec3 p){float sg=p.x<0.?-1.:1.;vec2 q=rot(-swing)*vec2(DOOR_HALF-sg*p.x,p.z-doorZ);return vec3(q.x,p.y,q.y);}
float panel(vec2 p){return rect(vec2(abs(p.x-DOOR_HALF*.5)-.558,abs(p.y-1.88)-.884),vec2(.355,.733));}
vec2 scene(vec3 p){
 vec2 h=vec2(p.y,1.);add(h,p.z+5.75,2.);
 vec3 w=vec3(abs(p.x),p.y,p.z-doorZ);
 float aperture=min(DOOR_HALF-w.x,DOOR_TOP-w.y);
 add(h,max(abs(w.z+.09)-.095,aperture),3.);
 add(h,box(vec3(w.x-(DOOR_HALF+.087),w.y-DOOR_TOP*.5,w.z),vec3(.095,DOOR_TOP*.5,.125)),4.);
 add(h,box(vec3(p.x,w.y-DOOR_TOP,w.z),vec3(DOOR_HALF+.18,.098,.128)),4.);
 vec3 d=doorCoord(p);float pan=panel(d.xy);float recess=.018*smoothstep(.014,-.006,pan);
 add(h,box(d-vec3(DOOR_HALF*.5,DOOR_TOP*.5,0),vec3(DOOR_HALF*.5-.013,DOOR_TOP*.5-.027,.067-recess)),5.);
 float bound=box(p-vec3(0,1.78,.09),vec3(1.84,1.78,1.13));if(bound>h.x+.13)return h;
 vec3 q=vec3(abs(p.x),p.y-rise,p.z);
 // Upper shell, with bevels on the front quarters and a rolled-under chin.
 float yy=q.y-2.413;
 float wx=.794+.25*min(yy,.23);
 float chin=max(.044-yy,0.);
 float fz=.686-.32*chin-1.10*chin*chin-.068*q.x*q.x;
 float chamfer=q.x*.63+abs(q.z+.025)*.84-(.903+.34*min(yy,0.));
 float side=max(q.x-wx,max(abs(q.z+.03)-(fz+.03),chamfer));
 float hull=length(max(vec2(side+.072,abs(yy)-.272+.072),0.))+min(max(side+.072,abs(yy)-.272+.072),0.)-.072;
 // Recess the full width of each slot, leaving two tapered uprights.
 float face=max(q.z-fz,chamfer);
 float slotY=abs(mod(q.y-2.409,.062)-.031)-.017;
 float jamb=abs(q.x-(.408-.27*(q.y-2.52)))-.034;
 float slot=max(max(slotY,max(2.424-q.y,q.y-2.639)),max(q.x-.714,-jamb));
 float cut=max(max(slot,-face-.093),.40-q.z);
 hull=max(hull,-cut);
 add(h,hull,6.);
 // Curved, carbon-fibre canopy with faceted front and side transitions.
 float hy=q.y-2.679;
 float capX=.795-.16*max(hy,0.)-.30*hy*hy;
 float capZ=.643-.25*max(hy,0.)-.65*hy*hy;
 float top=2.679+.492-.120*pow(clamp(q.x/.81,0.,1.5),2.)-.116*pow(clamp(abs(q.z+.04)/.72,0.,1.5),2.);
 float shell=max(max(q.x-capX,abs(q.z+.047)-(capZ+.047)),q.x*.61+abs(q.z+.047)*.85-(.879-.18*max(hy,0.)));
 shell=max(shell,max(-hy,q.y-top));add(h,shell,7.);
 add(h,box(q-vec3(.782,2.694,-.22),vec3(.026,.119,.065))-.009,8.);
 // Industrial bellows, horizontal hip axle and concentric washers.
 vec3 b=p-vec3(0,1.994+rise,.015);
 float fin=.021*cos(137.*b.y);
 add(h,box(b,vec3(.425+fin,.155,.358+fin))-.016,9.);
 vec3 a=q-vec3(0,1.635,.006);
 add(h,cyl(a.yzx,.252,.426),10.);
 vec3 ring=a-vec3(.509,0,0);
 add(h,cyl(ring.yzx,.261+.017*cos(242.*ring.x),.092),9.);
 vec3 hip=a-vec3(.768,0,0);
 add(h,cyl(hip.yzx,.267,.195),10.);
 add(h,cyl((hip-vec3(.199,0,0)).yzx,.213,.012),8.);
 add(h,cyl((hip-vec3(.215,0,0)).yzx,.077,.014),9.);
 // Shoulder wing, trunnion, and the paired cylindrical pods.
 float gY=2.165+liftGun;
 float sy=mix(2.561,gY+.337,clamp((q.x-.73)/.70,0.,1.));
 add(h,box(vec3(q.x-1.046,q.y-sy,q.z+.013),vec3(.354,.045,.309))-.008,8.);
 add(h,cyl((q-vec3(1.006,gY+.022,-.069)).yzx,.169,.275),10.);
 vec3 g=q-vec3(1.354,gY,.060);g.yz=rot(.22*liftGun/.22)*g.yz;
 float gr=length(g.xy);
 add(h,cyl(g-vec3(0,0,-.027),.307,.480),10.);
 float bevel=max(g.z-.583,.401-g.z);float rf=mix(.321,.225,clamp((g.z-.409)/.174,0.,1.));
 add(h,max(bevel,(gr-rf)*.87),8.);
 add(h,cyl(g-vec3(0,0,.581),.224,.012),11.);
 // Ribbed casing underneath each pod.
 float ribs=.012*cos(77.*g.z);
 vec3 gg=g;gg.xy=rot(-.47)*gg.xy;
 add(h,box(gg-vec3(-.01,-.292,-.006),vec3(.166,.048+ribs,.303))-.012,9.);
 vec3 nib=g-vec3(0,.294,.435);add(h,box(vec3(nib.x,nib.y+.44*nib.z,nib.z),vec3(.057,.018,.122)),8.);
 for(int j=0;j<2;j++){
  float jf=float(j);vec3 k=vec3(abs(g.x)-(.105-.013*jf),g.y+.005+.143*jf,g.z-(.704-.050*jf));
  float tube=cyl(k,.066,.138-.043*jf);float bore=cyl(k-vec3(0,0,.11-.046*jf),.040,.055);
  add(h,max(tube,-bore),12.);
  add(h,cyl(k-vec3(0,0,.060-.044*jf),.039,.006),9.);
 }
 // Short knee links, twin exposed piston rails and armoured shins.
 vec3 l=vec3(abs(p.x),p.y,p.z);
 vec3 knee=vec3(.781,1.183+rise,-.057), ankle=vec3(.941,.455,.350), shinTop=vec3(.819,1.135,-.087);
 add(h,box(l-knee-vec3(0,.008,0),vec3(.189,.042,.142))-.009,8.);
 for(int j=0;j<2;j++){
 float dx=(float(j)-.5)*.186;
 add(h,rod(l,knee+vec3(dx,.013,0),vec3(.777+dx,1.52+rise,-.017),.061),10.);
 add(h,rod(l,knee+vec3(dx,-.013,0),shinTop+vec3(dx,-.065,.052),.046),13.);
 }
 vec3 sh=l-(shinTop+ankle)*.5;
 vec3 up=normalize(shinTop-ankle), zz=normalize(cross(vec3(1,0,0),up)), xx=cross(up,zz);
 sh=vec3(dot(sh,xx),dot(sh,up),dot(sh,zz));
 float shin=box(sh,vec3(.195+.053*sh.y,.364,.132))-.021;
 add(h,shin,14.);
 add(h,box(sh-vec3(0,-.316,.019),vec3(.207,.066,.141))-.016,8.);
 add(h,box(sh-vec3(0,.293,-.011),vec3(.202,.043,.121))-.013,8.);
 add(h,cyl((l-ankle+vec3(0,.102,.042)).yzx,.138,.198),9.);
 // Three splayed, faceted toes on each foot.
 vec3 ft=l-vec3(.940,0,.258);
 float toeWidth=.206-.066*clamp((ft.z+.07)/.67,0.,1.);
 float toe=max(max(abs(ft.x)-toeWidth,abs(ft.z-.263)-.411),max(.029-ft.y,ft.y-(.393-.51*max(0.,ft.z+.006))));
 toe=max(toe,(abs(ft.x)*.69+ft.y*.68)-.319+.095*ft.z);
 add(h,toe-.013,14.);
 vec3 st=vec3(abs(ft.x)-.298,ft.y,ft.z+.194);st.xz=rot(ft.x>0.?-.44:.44)*st.xz;
 float sideToe=max(max(abs(st.x)-.363,abs(st.z)-(.205-.23*max(0.,st.x+.08))),max(.031-st.y,st.y-(.260-.50*max(0.,st.x+.03))));
 sideToe=max(sideToe,st.y*.76+abs(st.z)*.65-.272);add(h,sideToe-.013,14.);
 return h;
}
vec3 norm(vec3 p){vec2 e=vec2(.0017,-.0017);return normalize(e.xyy*scene(p+e.xyy).x+e.yyx*scene(p+e.yyx).x+e.yxy*scene(p+e.yxy).x+e.xxx*scene(p+e.xxx).x);}
float octa(vec2 q){q=abs(q);return max(max(q.x,q.y),.714*(q.x+q.y));}
float shadowFloor(vec3 p){
 float x=p.x+.35*max(0.,.3-p.z);float z=p.z;
 float s=exp(-2.0*pow((x+.27)/1.52,4.)-.92*pow((z+.70)/1.22,2.));
 float feet=exp(-10.*pow(abs(p.x)-.94,2.)-6.*pow(z-.34,2.));
 vec3 d=doorCoord(p);float ds=exp(-12.*abs(d.z))*smoothstep(-.2,.2,d.x)*smoothstep(DOOR_HALF+.2,DOOR_HALF-.2,d.x);
 return (1.-.46*s)*(1.-.55*feet)*(1.-.48*ds);
}
vec3 shade(vec3 p,vec3 n,vec3 rd,float m){
 vec3 key=normalize(vec3(.53,.72,.48));vec3 fill=normalize(vec3(-.58,.35,.54));
 float df=max(dot(n,key),0.), fl=max(dot(n,fill),0.);float vn=max(0.,dot(n,-rd));vec3 r=reflect(rd,n);
 if(m<5.5){
  float glow=exp(-.105*pow(p.x-2.05,2.)-.089*pow(p.y-3.1,2.));
  if(m<1.5){float ext=smoothstep(doorZ-.25,doorZ+.5,p.z)*exterior;float b=(.078+.086*ext)+(.075+.068*ext)*exp(-.11*dot(p.xz-vec2(1.3,1.),p.xz-vec2(1.3,1.)));return vec3(1.045,.98,.987)*b*shadowFloor(p);}
  if(m<3.5){
   bool back=m<2.5;float v=back?(.073+.087*glow):(.19+.39*glow);
   if(back){vec2 op=(p.xy-vec2(0,2.75))/vec2(1.39,1.43);float o=octa(op);float sym=max(step(.78,o)*step(o,1.),step(.53,o)*step(o,.75));sym*=1.-smoothstep(.01,.045,abs(op.y)+.21-op.x);float ring=exp(-80.*abs(o-.907));v*=1.-.09*ring;return mix(vec3(1.07,.985,.987)*v,vec3(.105,.125,.14),sym*.59);}
   v*=.62+.38*smoothstep(.0,.15,p.y);v*=1.-.35*exp(-6.*abs(abs(p.x)-DOOR_HALF-.15))*smoothstep(DOOR_TOP+.19,DOOR_TOP,p.y);
   float wallShadow=exp(-3.8*pow(p.x+2.7-.22*p.y,2.))*smoothstep(3.7,2.39,p.y);v*=1.-.52*wallShadow;return vec3(1.045,.978,.998)*v;
  }
  if(m<4.5)return vec3(.071,.065,.073)*(.65+.76*df)+.025*pow(1.-vn,3.);
  vec3 d=doorCoord(p);float a=panel(d.xy);float groove=1.-.73*exp(-abs(a+.018)*88.);float line=exp(-abs(a-.017)*166.);float ip=1.-.14*smoothstep(-.034,-.017,a);
  float right=step(0.,p.x);float b=(.084+.054*glow)*(.73+.43*df)*groove*ip;
  b*=mix(1.,.51+ .49*(1.-exterior),right);b*=.69+.31*smoothstep(.022,.38,p.y);
  return vec3(1.04,.969,1.03)*(b+line*.047*(.32+.68*df)+.014*pow(max(dot(n,normalize(key-rd)),0.),12.));
 }
 float horizon=exp(-pow((r.y-.20-.12*r.x)*4.4,2.));
 float soft=exp(-pow((r.y-.56+.22*r.x)*3.2,2.));
 float strip=exp(-pow((r.y-.64+.26*r.x)*14.,2.))*smoothstep(-.70,.27,r.x+.34);
 float hot=pow(max(dot(r,key),0.),35.);
 float rim=pow(1.-vn,3.5);
 vec3 silver=vec3(.965,.975,1.025);
 if(m==7.){
   vec3 v=p-vec3(0,2.70+rise,0);float u=v.x+(v.z-.50)*.72*sign(v.x);float w=v.y-.65*v.z;
   float A=(u+w)*138., B=(u-w)*138.;float weave=(.50+.50*cos(A))*(.49+.51*cos(B));
   float twill=.5+.5*cos(.50*A+.25*B);float hf=.56+.44*cos(1.9*B+.45*cos(A));
   float fade=1.-smoothstep(1.,4.6,max(fwidth(A),fwidth(B)));
   float carbon=(.095+.037*df+.019*fl+.024*soft)+fade*((weave-.26)*(.120+.079*df)*(.51+.49*twill)+.019*(hf-.5));
   return vec3(1.04,.982,.979)*carbon;
 }
 if(m==9.||m==12.){
  float v=.026+.052*df+.022*fl+.058*soft+.04*rim+.086*strip;
  if(m==12.)v*=.79;return silver*v;
 }
 if(m==10.){
  float dark=smoothstep(-.39,.05,r.y);float v=.044+.152*dark+.111*horizon+.126*soft+.385*strip+.20*hot+.060*rim;
  return silver*v;
 }
 if(m==13.)return vec3(1.08,1.01,1.)*(.144+.18*df+.15*fl+.43*soft+.52*strip);
 if(m==11.)return silver*(.161+.072*df+.125*soft+.062*strip+.051*rim);
 if(m==14.)return silver*(.151+.18*df+.099*fl+.152*soft+.225*strip+.11*hot+.05*rim);
 if(m==8.)return silver*(.157+.15*df+.105*fl+.184*soft+.31*strip+.20*hot+.06*rim);
 // The frontal panel is satin painted, with polished edges along the grille.
 float y=p.y-rise;float yslot=abs(abs(mod(y-2.409,.062)-.031)-.017);
 float grille=smoothstep(2.410,2.435,y)*(1.-smoothstep(2.661,2.679,y))*smoothstep(.40,.65,p.z);
 vec3 col=silver*(.178+.115*df+.090*fl+.09*soft+.075*strip+.08*rim);
 col+=silver*grille*(.055+.055*fl+.23*exp(-yslot*410.)*smoothstep(-.10,.6,n.y));
 return col;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 T=mod(iTime,PERIOD);
 float phase=ease(7.03,8.15), settle=ease(32.0,34.6);
 rise=.293*phase-.243*settle;liftGun=.198*ease(8.35,9.53)-.029*ease(10.,11.3)-.040*ease(31.,32.3)-.112*settle;
 float approach=.34*ease(15.68,16.88)+.34*ease(16.82,18.44)+.32*ease(18.10,19.76);
 approach+=.028*ease(16.87,17.16)*(1.-ease(17.20,17.67));
 exterior=ease(17.49,19.00);
 doorZ=mix(1.83,-3.83,approach);
 swing=1.62*ease(.76,3.16)-.187*ease(3.25,4.85)-.125*approach;
 lightOn=.84+.16*ease(3.1,4.88);
 vec3 eye=vec3(0.,1.76,7.17), target=vec3(-.062,1.738,0.);
 float roll=0.;
 if(T>=12.08&&T<25.14){
  float reveal=ease(15.75,16.82)*(1.-ease(17.18,18.25));
  float orbit=.031-.157*cos((T-12.46)*.94)+.061*ease(22.5,24.0);
  orbit+=.075*ease(16.15,17.20)*(1.-ease(18.55,20.0));
  float elev=ease(18.40,24.05);
  float radius=3.96+.13*elev;
  eye=vec3(sin(orbit)*radius,2.81-1.43*elev,cos(orbit)*radius);
  target=vec3(-.055-.038*reveal,2.542-.045*elev+.018*ease(17.97,18.19),0.);
  roll=-.018*sin((T-12.4)*1.29)+.013*reveal;
  liftGun-=.115-.040*elev;
 }
 if(T>=25.14&&T<29.23){
  float az=-.64-.023*ease(25.3,27.1);
  eye=vec3(sin(az)*4.58,3.25+.11*ease(25.3,27.5),cos(az)*4.58);
  target=vec3(-.065,2.57,0.);
 }
 if(T>=29.23){
  float az=.334;eye=vec3(sin(az)*6.59,1.94,cos(az)*6.59);
  target=vec3(-.014-.105*settle,1.754-.075*settle,.04);
 }
 float fade=smoothstep(.025,.65,T)*(1.-.92*ease(36.14,37.0));
 fade*=T<12.08?1.-ease(11.44,11.99):ease(12.025,12.35);
 fade*=1.-.97*ease(24.49,25.12)*(1.-ease(25.15,25.54));
 fade*=1.-.95*ease(28.40,29.19)*(1.-ease(29.23,29.64));
 if(fade<.001){fragColor=vec4(0,0,0,1);return;}
 vec2 uv=(fragCoord-.5*iResolution.xy)/iResolution.y;uv=rot(roll)*uv;
 vec3 fw=normalize(target-eye), rt=normalize(cross(fw,vec3(0,1,0))), up=cross(rt,fw);
 vec3 rd=normalize(fw*FOCAL+rt*uv.x+up*uv.y);
 float d=.025;vec2 hit=vec2(0.);bool ok=false;
 for(int i=0;i<145;i++){hit=scene(eye+d*rd);if(hit.x<.00067+ d*.000092){ok=true;break;}d+=max(.00055,hit.x*.75);if(d>36.)break;}
 vec3 c=vec3(.057,.053,.057);
 if(ok){vec3 p=eye+d*rd;vec3 n=norm(p);c=shade(p,n,rd,hit.y);
  if(hit.y>5.5){float ao=1.;float z=.023;for(int i=0;i<3;i++){float dd=scene(p+n*z).x;ao-=max(z-dd,0.)*(2.60-float(i)*.57);z*=2.17;}c*=clamp(ao,.48,1.);c*=lightOn;}
 }
 float vig=1.-.36*smoothstep(.19,1.0,length(uv*vec2(.94,1.17)));
 float grain=fract(sin(dot(fragCoord,vec2(12.9898,78.233)))*43758.5453)-.5;
 fragColor=vec4(clamp((c*vig+grain*.003)*fade,0.,1.),1.);
}
