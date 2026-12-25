#define PI 3.14159265359
float sm(float a,float b,float t){float x=clamp((t-a)/(b-a),0.,1.);return x*x*(3.-2.*x);}
float ramp(float a,float b,float t){return clamp((t-a)/(b-a),0.,1.);}
float ea(float a,float b,float t){float x=ramp(a,b,t);return x<.5? .5*(exp2(11.*(x-.5))-exp2(-5.5))/(1.-exp2(-5.5)):1.-.5*(exp2(-11.*(x-.5))-exp2(-5.5))/(1.-exp2(-5.5));}
vec2 rot(vec2 p,float a){float s=sin(a),c=cos(a);return vec2(c*p.x-s*p.y,s*p.x+c*p.y);}
vec3 hsv(float h){return clamp(abs(fract(h+vec3(0.,.6666667,.3333333))*6.-3.)-1.,0.,1.);}
vec3 palette(float n){if(n<.5)return vec3(0.);if(n<1.5)return vec3(1.,.265,0.);if(n<2.5)return vec3(1.,.619,0.);if(n<3.5)return vec3(1.,.815,0.);if(n<4.5)return vec3(1.,.975,0.);float h;
 if(n<18.5){float hh[15]=float[15](.166,.192,.218,.252,.295,.359,.409,.449,.478,.506,.545,.590,.650,.747,.837);h=hh[int(n)-4];}
 else h=.87+(n-19.)*.071;
 vec3 c=hsv(h);
 if(n>=19.)c=mix(c,n<32.?vec3(.40,1.,.88):vec3(.57,.92,.91),n<32.?.49:.63);
 return c;}
float iterate(vec2 p,vec4 rr,vec4 bands,float ang,vec2 ex,float er){
 float n=0.,si=sin(ang),co=cos(ang);mat2 m=mat2(co,si,-si,co);
 for(int j=0;j<145;j++){
  vec2 k=sign(p)*.5;int id=p.x>0.?(p.y>0.?1:0):(p.y>0.?2:3);
  vec2 d=p-k;float r=rr[id];float dd=dot(d,d),ed=dot(p-ex,p-ex);
  if(ed<er){p=ex+(p-ex)*er/max(ed,1e-24);}
  else if(dd<r){p=k+d*(r/max(dd,1.e-24));}
  else {
   vec2 q=p*m;
   if(q.x>bands.x)q.x=2.*bands.x-q.x;
   else if(q.x< -bands.y)q.x=-2.*bands.y-q.x;
   else if(q.y>bands.z)q.y=2.*bands.z-q.y;
   else if(q.y< -bands.w)q.y=-2.*bands.w-q.y;
   else break;
   p=m*q;
  }
  n++;
 }
 return n;
}
float specialEarly(vec2 p,vec4 rr){float n=0.;for(int j=0;j<120;j++){
 vec2 k;int id;
 if(abs(p.x)>=abs(p.y)){k=vec2(sign(p.x)*.70710678,0.);id=p.x>0.?0:2;}
 else {k=vec2(0.,sign(p.y)*.70710678);id=p.y<0.?1:3;}
 vec2 q=p-k;float dd=dot(q,q);float r=rr[id];if(dd>=r)break;p=k+q*r/max(dd,1e-24);n++;
 }return n;}
float introAngle(float f){float a[14]=float[14](0.,-.019,-.133,-.35,-.71,-1.268,-2.261,-3.50,-4.974,-4.558,-4.445,-4.025,-3.935,-3.927);float x=clamp(f-20.,0.,13.);int i=min(12,int(x));return mix(a[i],a[i+1],x-float(i));}
float introRadius(float f){float a[13]=float[13](169.706,168.2,155.5,134.3,111.0,86.9,62.6,35.1,31.1,29.0,27.6,27.0,26.79);float x=clamp(f-20.,0.,12.);int i=min(11,int(x));return mix(a[i],a[i+1],x-float(i));}
float turn(float f){float a[12]=float[12](0.,.027,.074,.157,.282,.503,1.129,1.32,1.432,1.506,1.551,1.571);float x=clamp(f,0.,11.);int i=min(10,int(x));return mix(a[i],a[i+1],x-float(i));}
float laterTurn(float f){float a[16]=float[16](0.,0.,.026,.066,.139,.259,.431,-.288,-.221,-.078,-.031,0.,0.,0.,0.,0.);float x=clamp(f,0.,15.);int i=min(14,int(x));return mix(a[i],a[i+1],x-float(i));}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 float f=mod(iTime,20.)*12.;
 vec2 px=(fragCoord/iResolution.xy-.5)*vec2(640.,-360.)+vec2(.5,-.5);
 float rad=26.79;
 vec4 rr=vec4(.25),b=vec4(1e9);
 float a=0.;vec2 ex=vec2(0.);float er=0.;
 if(f<29.8){
  rad=introRadius(f);vec2 q=rot(px,-introAngle(f))/(2.*rad);
  vec4 s=vec4(exp(.748*(f-12.)),exp(.743*(f-13.25)),exp(.748*(f-15.59)),exp(.765*(f-17.56)));s=min(s,vec4(1.));
  fragColor=vec4(palette(specialEarly(q,.25*s*s)),1.);return;
 }
 float t1=turn(f-39.),t2=1.5707963-turn(63.-f);
 if(f<39.){
  float x=clamp(f-30.,0.,3.),y=clamp(f-35.,0.,4.);
  float ar[5]=float[5](7.20,5.32,2.690,1.,1.);
  float al[5]=float[5](8.,5.54,4.275,2.182,1.);
  int k=min(3,int(x)),l=min(3,int(y));
  b.x=mix(ar[k],ar[k+1],x-float(k));b.y=mix(al[l],al[l+1],y-float(l));
  a=mix(-.197,0.,sm(30.,32.3,f));
 } else if(f<49.){b.xy=vec2(1.);a=t1;}
 else if(f<64.){
  a=t1+t2;b.xy=vec2(1.);
  b.z=f<50.?mix(5.36,2.69,fract(f)):mix(2.69,1.,ramp(50.,51.,f));
  b.w=f<63.5?1e9:1.;
 } else {
  b=vec4(1.);a=f<81.?turn(f-66.3):turn(f-81.);
 }
 float zx=clamp(f-81.,0.,11.);int zi=min(int(zx),10);
 float zooms[12]=float[12](26.79,26.9,27.6,29.3,32.5,39.,49.7,57.7,63.6,68.2,71.1,72.73);
 rad=mix(zooms[zi],zooms[zi+1],zx-float(zi));
 if(f>=94.&&f<131.){
  a=turn(f-94.);if(f>=110.)a=turn(f-110.);if(f>=125.)a=turn(f-125.);
  float sc=sm(93.,95.,f)*(1.-sm(125.,129.,f));
  ex=f<110.?vec2(.5,-.5):vec2(-.5,.5);
  er=.55*sc;
  if(f>=127.){ex=vec2(0.);er=.031*exp2((f-130.)*2.55);rad=mix(72.73,93.,sm(126.,130.,f));}
 }
 if(f>=131.&&f<192.){
  float x=clamp(f-131.,0.,6.);int k=min(int(x),5);
  float r[7]=float[7](157.,230.,304.,378.,439.,483.,496.);
  float sz[7]=float[7](70.,132.,190.,253.,306.,345.,355.);
  rad=mix(r[k],r[k+1],fract(x));if(f>=137.)rad=496.;
  float cr=f>=137.?355.:mix(sz[k],sz[k+1],fract(x));
  float kf[52]=float[52](127.,127.,127.,127.,128.,134.,146.,160.,175.,196.,228.,277.,361.,436.,480.,504.,509.,509.,509.,509.,521.,565.,649.,791.,1017.,1230.,1450.,1730.,1900.,2010.,2035.,2035.,2035.,2035.,2035.,2040.,2140.,2370.,2870.,3600.,4490.,5350.,6100.,6550.,6550.,6550.,6550.,6550.,6550.,1860.,1860.,490.);
  if(f>=137.){
   float v=clamp(f-137.,0.,51.);int i=min(50,int(v));float gain=mix(kf[i],kf[i+1],v-float(i));
   float tail[4]=float[4](340.,194.,112.,0.);
   if(f>=188.){float ft=min(f-188.,2.999);int j=int(ft);gain=mix(tail[j],tail[j+1],fract(ft));}
   rad=mix(496.,223.,sm(189.,191.,f));cr=sqrt(max(0.,gain*2.*rad));if(f>=191.)cr=mix(cr,75.,ramp(191.,192.,f));
  }
  er=pow(cr/(2.*rad),2.);
  a=turn(f-140.)+turn(f-156.)+turn(f-171.);
  if(f>=187.)a=turn(f-186.)-.5*PI;
  if(f>=191.)a=mix(0.,PI*.25,ramp(191.,192.,f));
 }
 if(f>=192.){
  rad=mix(100.4,50.2,sm(192.,198.,f));a=1.5707963-turn(f-188.);
  if(f>=203.)a=turn(f-202.);if(f>=213.)a=0.;
  er=pow(.375*(1.-sm(202.,211.,f)),2.);
  if(f>=217.){
   float x=clamp(f-216.,0.,13.);int k=min(12,int(x));
   float r[14]=float[14](50.2,50.2,50.,49.8,48.5,46.,40.3,22.,12.7,7.3,3.2,1.45,.65,.27);
   float ang[14]=float[14](0.,0.,.003,.04,.125,.23,.313,.55,.79,1.011,1.30,1.47,1.56,1.57);
   float ba[14]=float[14](1.,1.01,1.07,1.27,1.62,2.24,3.,4.,7.,11.,20.,33.,63.,90.);
   rr=vec4(pow(mix(r[k],r[k+1],fract(x))/(2.*rad),2.));
   b=vec4(mix(ba[k],ba[k+1],fract(x)));
   float ca=mix(ang[k],ang[k+1],fract(x));px=rot(px,-ca);a=-ca;
  }
 }
 vec2 p=px/(2.*rad);
 float n=iterate(p,rr,b,a,ex,er);
 vec3 col=palette(n);
 if(n>=6. && f>31. && f<224.){
  float d=.36/(2.*rad);
  col=(col+palette(iterate(p+vec2(.7,-1.)*d,rr,b,a,ex,er))+palette(iterate(p+vec2(-1.,-.4)*d,rr,b,a,ex,er))+palette(iterate(p+vec2(.1,1.)*d,rr,b,a,ex,er)))*.25;
 }
 fragColor=vec4(col,1.);
}