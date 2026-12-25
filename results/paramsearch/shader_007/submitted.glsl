// Christmas above the clouds. All screen coordinates are in 360-line units.
const vec2 MOON=vec2(194.,100.7);
const float PERIOD=21., FOCAL=380., HORIZON=205., EYE=4.5;
const vec3 INK=vec3(.004,.003,.006);
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float h12(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float h13(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h12(i),h12(i+vec2(1,0)),f.x),mix(h12(i+vec2(0,1)),h12(i+1.),f.x),f.y);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h13(i),h13(i+vec3(1,0,0)),f.x),mix(h13(i+vec3(0,1,0)),h13(i+vec3(1,1,0)),f.x),f.y),mix(mix(h13(i+vec3(0,0,1)),h13(i+vec3(1,0,1)),f.x),mix(h13(i+vec3(0,1,1)),h13(i+1.),f.x),f.y),f.z);}
float ga(float x){return exp(-x*x);}
float G(vec2 x){return exp(-dot(x,x));}
vec3 hue(float f){vec3 c=clamp(abs(fract(f+vec3(0.,.666667,.333333))*6.-3.)-1.,0.,1.);return .024+.976*c;}
vec3 sky(vec2 p){
 float k=sat(p.y/250.);vec3 col=mix(vec3(.043,.061,.125),vec3(.080,.119,.248),pow(k,1.23));
 for(int j=0;j<2;j++){
  float a=float(j),cell=mix(13.5,24.5,a);vec2 q=(p+vec2(7.,17.)*a)/cell,b=floor(q);
  for(int i=0;i<4;i++){
   vec2 idx=b+vec2(float(i%2),float(i/2))-step(fract(q),vec2(.5));
   vec2 center=(idx+vec2(h12(idx+7.9),h12(idx-21.1)))*cell-vec2(7.,17.)*a;
   float seed=h12(idx+32.4+a*71.);float r=mix(.48,1.30,pow(seed,3.));float bta=mix(.09,.48,pow(h12(idx-48.1),4.));
   col+=vec3(.83,.89,1.)*bta*G((p-center)/r)*mix(.69,1.5,a);
  }
 }
 vec2 s0=p-vec2(439,10.7),s1=p-vec2(107,47.8),s2=p-vec2(475,83),s3=p-vec2(358,182),s4=p-vec2(286,146);
 col+=vec3(.83,.9,1.)*(.91*G(s0/1.19)+.56*G(s1/1.24)+.84*G(s2/1.07)+.79*G(s3/1.2)+.73*G(s4/1.03));
 vec2 m=p-MOON;float d=length(m);float e=max(0.,d-43.8);
 col+=vec3(.56,.35,.16)*(.49*exp(-e*.084)+.28*exp(-e*.037)+.09*exp(-e*.016));
 if(d<45.5){
  vec2 u=m/44.6;
  float f=.55*n2(u*2.4+vec2(13.7,14.5))+.26*n2(u*5.1-11.2)+.13*n2(u*10.7+7.)+.06*n2(u*21.1-41.8);
  float mare=.038*G((u-vec2(.38,-.02))*vec2(2.1,4.1))+.022*G((u-vec2(-.67,.32))*vec2(3.4,3.));
  vec3 mc=vec3(.840,.672,.418)+vec3(.22,.17,.097)*(f-.53)-mare*vec3(1.,.84,.59);
  col=mix(col,mc,1.-smoothstep(44.0,45.05,d));
 }
 return col;
}
// The cloud bank is a world-space, illuminated volume with distant, middle and near swells.
float terrain(vec2 q,float t){
 float z=q.y; float a=q.x/max(6.,z); float X=320.+380.*a;
 float tend=.52*ga((X-250.)/137.)+.29*ga((X-437.)/71.)-.28*ga((X-548.)/67.);
 float back=3.05+tend+.32*sin(q.x*.27+1.4);
 float mid=2.39+.39*ga((X-118.)/86.)+.47*ga((X-294.)/113.)-.25*ga((X-533.)/62.);
 float front=2.33-.81*ga((X-201.)/58.)+.46*ga((X-46.)/89.)+.23*ga((X-365.)/76.)-.20*ga((X-631.)/84.);
 float h=-.75;
 h=max(h, back-1.7*sq((z-(40.5+3.7*sin(a*5.6)))/17.));
 h=max(h, mid-1.29*sq((z-(21.4+2.4*sin(a*5.+.5)))/8.3));
 h=max(h, front-1.38*sq((z-(9.3+1.34*sin(a*5.6-1.2)))/4.7));
 h=max(h, .64-1.26*sq((z-4.6)/4.8));
 vec2 u=q+vec2(.095*t,-.11*t);
 vec2 w=vec2(n2(u*.185+7.4),n2(u*.185-13.3));
 vec2 v=u+(w-.5)*2.9;
 float f=.94*(n2(v*.36+6.)-.51)+.52*(n2(v*.81-13.)-.49)+.26*(n2(v*1.68+4.)-.5)+.12*(n2(v*3.51-12.)-.5)+.059*(n2(v*7.17+22.)-.5);
 return h+f*mix(1.64,.94,smoothstep(11.,49.,z));
}
float fluff(vec3 w,float t){
 vec3 u=w+vec3(.095*t,0.,-.11*t);
 return .91*(n3(u*1.22+12.)-.52)+.40*(n3(u*2.66-7.)-.52)+.17*(n3(u*5.4+4.)-.51);
}
vec4 clouds(vec2 p,float t){
 if(p.y<192.)return vec4(0.);
 vec3 rd=vec3((p.x-320.)/FOCAL,(HORIZON-p.y)/FOCAL,1.);
 float z=2.9; float tr=1.;vec3 sum=vec3(0.);
 for(int j=0;j<112;j++){
  float dz=.120+.023*z;
  vec3 w=vec3(0.,EYE,0.)+rd*(z+.5*dz);
  float top=terrain(w.xz,t), d=top-w.y;
  if(d>-.67){
   d+=fluff(w,t);
   float den=smoothstep(-.27,.46,d);
   if(den>.002){
    vec3 l=vec3(-.69,.44,1.15);
    vec3 lpos=w+l;
    float sd=terrain(lpos.xz,t)-lpos.y;
    sd+=.92*(n3((lpos+vec3(.095*t,0,-.11*t))*1.22+12.)-.52);
    float lit=exp(-4.4*max(0.,sd+.22)-.42*max(d,0.));
    float face=sat(.62+.32*(d-sd));
    float left=mix(1.12,.72,smoothstep(100.,565.,p.x));
    vec3 shade=mix(vec3(.071,.105,.243),vec3(.145,.173,.293),sat(.47+.19*d-.008*z));
    vec3 white=mix(vec3(.67,.646,.637),vec3(.925,.857,.735),sat(.87-p.x*.00095));
    // Broad moonlit banks separated by the blue shadow of the nearer swell.
    float rimY=240.-21.*ga((p.x-265.)/146.);
    float ridge=ga((p.y-rimY)/16.)*ga((p.x-116.)/248.);
    float trough=G((p-vec2(218.,286.))/vec2(131.,45.));
    float foreground=ga((p.y-(293.+.0010*sq(p.x-375.)))/23.)*ga((p.x-392.)/211.);
    float energy=sat(lit*face*left*(.78+.29*ridge-.53*trough)+.12*ridge+.13*foreground);
    vec3 cc=mix(shade*vec3(.80,.87,1.04),white,energy);
    float alpha=1.-exp(-den*dz*2.35);
    sum+=tr*alpha*cc;tr*=1.-alpha;
   }
  }
  z+=dz;
  if(tr<.006||z>64.)break;
 }
 return vec4(sum,1.-tr);
}
float seg(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*sat(dot(p-a,v)/dot(v,v)));}
float el(vec2 p,vec2 c,vec2 r){return (length((p-c)/r)-1.)*min(r.x,r.y);}
float deer(vec2 p,float h){
 float d=el(p,vec2(-6.,3.1),vec2(5.9,1.74));
 d=min(d,seg(p,vec2(-2.5,3.3),vec2(-1.,.2))-.94);
 d=min(d,el(p,vec2(-.55,-.25),vec2(1.9,.85)));
 d=min(d,seg(p,vec2(-1.8,-.6),vec2(-2.75,-4.05))-.34);
 d=min(d,seg(p,vec2(-2.46,-2.7),vec2(-4.3,-4.55))-.27);
 d=min(d,seg(p,vec2(-1.85,-2.4),vec2(-.83,-4.95))-.24);
 d=min(d,seg(p,vec2(-1.66,-.7),vec2(-.58,-2.35))-.31);
 float r=sin(h),s=sin(h+2.5);
 vec2 a=vec2(-3.1,3.7),b=vec2(-2.7+1.6*r,6.),c=vec2(-1.9+3.5*r,9.7-.7*r);
 d=min(d,min(seg(p,a,b)-.55,seg(p,b,c)-.53));
 a=vec2(-9.6,3.85);b=vec2(-10.38+1.35*s,6.04);c=vec2(-11.+3.1*s,9.4+.73*s);
 d=min(d,min(seg(p,a,b)-.58,seg(p,b,c)-.48));
 d=min(d,seg(p,vec2(-11.,2.7),vec2(-13.4,1.78))-.36);
 return d;
}
vec3 sleigh(vec3 col,vec2 p,float t){
 vec2 q=p-vec2(18.*t-32.,97.-8.*sin(.167*t));
 if(q.x< -91.||q.x>12.||abs(q.y)>30.)return col;
 q.y-=2.48*sin(8.45*t)+.22*cos(t*3.);
 float d=200.;
 for(int i=0;i<4;i++){
  float k=float(i);vec2 a=vec2(-16.35*k,k*.95+1.15*sin(t*2.4+k)-1.15*sin(t*2.4));
  d=min(d,deer(q-a,14.*t-k*.96));
  d=min(d,seg(q,a+vec2(-2.7,1.9),a+vec2(-17.6,2.35))-.34);
 }
 vec2 r=q-vec2(-77.1,3.45+1.2*sin(t*2.4+3.8)-1.15*sin(t*2.4));
 d=min(d,el(r,vec2(-2.9,4.5),vec2(9.6,2.65)));
 d=min(d,el(r,vec2(-8.,.8),vec2(3.6,4.7)));
 d=min(d,el(r,vec2(-2.2,1.3),vec2(3.0,3.7)));
 d=min(d,el(r,vec2(-.9,-1.7),vec2(2.03,2.25)));
 d=min(d,seg(r,vec2(-1.8,-2.9),vec2(-4.2,-4.6))-.76);
 d=min(d,el(r,vec2(-5.,-4.5),vec2(.87,.83)));
 d=min(d,seg(r,vec2(-.3,.45),vec2(3.4,1.8))-.86);
 d=min(d,seg(r,vec2(3.4,1.8),vec2(6.3,.95))-.48);
 d=min(d,seg(r,vec2(-12.5,8.5),vec2(4.6,8.1))-.58);
 d=min(d,seg(r,vec2(4.6,8.1),vec2(8.1,5.1))-.61);
 d=min(d,seg(r,vec2(8.1,5.1),vec2(8.45,3.2))-.54);
 d=min(d,seg(r,vec2(-10.,5.7),vec2(-10.2,8.4))-.53);
 d=min(d,seg(r,vec2(1.8,5.6),vec2(2.9,8.2))-.5);
 d=min(d,seg(r,vec2(5.7,1.32),vec2(17.,.55))-.38);
 col=mix(col,INK,1.-smoothstep(-.43,.59,d));
 float b=length(q-vec2(.7,-.27));
 return col+vec3(1.,.095,.043)*(.96*ga(b/1.24)+.29*ga(b/2.6)+.09*ga(b/5.1))+vec3(.52,.68,.67)*ga(b/.74);
}
const int FONT[9]=int[9](23389,29471,23403,23403,18861,23213,23389,23530,29671);
const float HUES[9]=float[9](.007,.876,.685,.543,.399,.195,.047,.894,.737);
// Dot matrix, ordered with the low three bits at the top.
int rowMask(int g,int r){
 if(g==0||g==6){return r==1?7:5;}
 if(g==1){return (r==0||r==4)?7:(r==2?3:1);}
 if(g==2||g==3){return r==0?3:(r==1?5:(r==2?3:(r==3?5:5)));}
 if(g==4){return r<2?5:2;}
 if(g==5){return r==2?2:5;}
 if(g==7){return r==0?2:(r==2?7:5);}
 return r==0?6:(r==1?1:(r==2?2:(r==3?4:3)));
}
vec3 lightShow(vec3 col,vec2 p,float t,vec4 cloud){
 float build=smoothstep(4.75,8.03,t),breakup=smoothstep(17.23,20.85,t);
 float onCloud=(1.-build+breakup)*cloud.a;
 if(onCloud>.005){
  float tt=t<12.?t:5.+(t-17.25)*1.3;
  float hf=tt*.101;
  vec3 c0=hue(.705-hf),c1=hue(.99-hf*.90),c2=hue(.25-hf*.61),c3=hue(.066-hf*.70);
  if(t>15.){c0=hue(.82+(t-19.)*.22);c1=hue(.22-(t-19.)*.115);c2=hue(.43-(t-19.)*.175);c3=hue(.88-(t-19.)*.115);}
  float xshift=t<15.?3.*sin(t*1.4):-17.+(t-19.)*20.;
  vec2 warp=vec2(14.,11.)*(vec2(n2(p*.021+1.),n2(p*.026-3.))-.5);
  vec2 u=p+warp-vec2(xshift,0.);
  float sh=(.69+.51*smoothstep(.13,.59,cloud.r));
  col+=onCloud*sh*(c0*.34*G((u-vec2(113.,246.))/vec2(58.,23.))+c1*.60*G((u-vec2(213.,291.))/vec2(43.,26.))+c2*.37*G((u-vec2(378.,273.))/vec2(61.,22.))+c3*.60*G((u-vec2(522.,260.))/vec2(62.,27.)));
 }
 if(p.x<77.||p.x>608.||p.y<49.||p.y>343.)return col;
 bool formed=t>=8.05&&t<17.18;
 for(int g=0;g<9;g++){
  float k=float(g);float gx=319.+29.15*k+(g>=5?8.5:0.);
  if(formed&&abs(p.x-gx-7.5)>39.)continue;
  vec3 letter=hue(HUES[g]);
  for(int r=0;r<5;r++){
   int mask=rowMask(g,r);
   for(int c=0;c<3;c++){
    if((mask&(1<<c))==0)continue;
    vec2 id=vec2(float(3*g+c),float(r));float a=h12(id+12.37),b=h12(id-7.51),f=h12(id+78.34),v=h12(id-29.8);
    vec2 dst=vec2(gx+7.8*float(c),85.2+7.23*float(r));
    dst+=vec2(a-.5,b-.5)*2.58+.54*vec2(sin(t*3.7+v*32.),cos(t*4.2+f*41.));
    vec2 pos=dst;vec3 tint=letter;float visibility=1.;
    if(!formed){
     float start=4.62+2.63*f;
     float end=17.05+2.1*v;
     float u=t<12.?smoothstep(start,start+1.04+.49*a,t):1.-smoothstep(end,end+1.19+.43*a,t);
     float spin=t<12.?t:t-15.8;
     float xx=125.+414.*fract(a+.037*spin+.039*sin(spin*1.55+v*7.));
     float wave=.5+.5*cos((xx-200.)*.0278+spin*.23);
     float yy=173.+89.*pow(1.-wave,.92)+(b-.5)*27.;
     if(v<.39) yy+=37.+35.*f;
     yy+=6.*sin(spin*1.8+f*18.);
     vec2 free=vec2(xx,yy);
     vec2 arc=vec2(45.*(b-.36),-30.-45.*v);
     pos=mix(free,dst,u)+arc*sin(3.14159*u);
     tint=mix(hue(fract(.52+(xx-200.)*.0044-spin*.115+(.17*(b-.5)))),letter,smoothstep(.12,.94,u));
     visibility=mix(1.-.79*cloud.a*smoothstep(213.,312.,pos.y),1.,u);
     visibility*=mix(1.-smoothstep(.80,.98,f)*.84,1.,u);
    }
    vec2 delta=p-pos;float d2=dot(delta,delta);
    if(d2>1050.)continue;
    float pulse=.82+.20*sin(t*(3.7+3.8*f)+a*49.);
    float core=exp(-d2/(1.8+1.4*v));
    float gl=.51*exp(-d2/12.5)+.132*exp(-d2/49.)+.028*exp(-d2/228.);
    col+=visibility*pulse*(tint*(.85*core+gl)+.40*sqrt(tint)*core);
   }
  }
 }
 return col;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 p=(fragCoord-vec2(.5*iResolution.x,iResolution.y))*(360./iResolution.y);p=vec2(p.x+320.,-p.y);
 float t=mod(iTime,PERIOD);
 vec3 back=sky(p);
 vec4 cloud=clouds(p,t);
 vec3 col=back*(1.-cloud.a)+cloud.rgb;
 col=lightShow(col,p,t,cloud);
 col=sleigh(col,p,t);
 fragColor=vec4(clamp(col,0.,1.),1.);
}