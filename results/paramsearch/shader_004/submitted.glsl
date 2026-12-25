#define PI 3.14159265359
#define TAU 6.28318530718
const float SPIN = 0.89;
const float CAMDIST = 8.4;
const int MAIN_COUNT = 22;
const int TOTAL_COUNT = 44;
float hash(float x){return fract(sin(x*127.1+19.7)*43758.5453);}
vec3 hash3(float x){return vec3(hash(x+0.19),hash(x+2.37),hash(x+6.13));}
float h21(vec2 p){vec3 q=fract(p.xyx*vec3(.1031,.11369,.13787));q+=dot(q,q.yzx+19.19);return fract((q.x+q.y)*q.z);}
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float nz(vec2 p){vec2 i=floor(p), f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+1.),f.x),f.y);}
float cloud(vec2 p){return .57*nz(p)+.27*nz(2.07*p+7.)+.11*nz(4.21*p-5.)+.05*nz(8.43*p);}
float sq(float a){return a*a;}
vec2 polar(float a){return vec2(cos(a),sin(a));}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
vec3 stars(vec2 p,float grid,float key){
 vec2 q=p*grid,i=floor(q), f=fract(q);float s=h21(i+key);
 vec2 o=.15+.7*vec2(h21(i+13.6+key),h21(i+72.4+key));
 float d=length(f-o);float m=exp(-sq(d/(.032+.028*s)));float glow=exp(-sq(d/(.078+.11*s)));
 vec3 c=mix(vec3(.17,.53,.86),vec3(1.,.48,.22),smoothstep(.28,.8,h21(i-4.6+key)));
 return c*(m*.64+glow*.085)*smoothstep(.63,.99,s);
}
vec3 backdrop(vec2 p,float t){
 vec2 q=p+vec2(-.069*t,.025*sin(t*.8));
 float n=cloud(q*5.2+vec2(8.5,-7.));float n2=cloud(q*3.7-10.);
 vec3 c=vec3(.009,.012,.021)+vec3(.020,.060,.087)*pow(n,2.4)+vec3(.029,.016,.072)*pow(n2,3.);
 float y=.162+.326*cos(.89*t+.28);float dy=p.y-y+.126*sin(t*.33+.55)*p.x+.019*sin(8.*p.x+.3*t);
 c+=vec3(.035,.092,.225)*exp(-sq(dy/.069))*(.42+.68*n);
 float x=-.72+ .96*sin(t*1.46-.38);float dd=p.x-x-.29*p.y;
 c+=vec3(.043,.116,.186)*exp(-sq(dd/.266))*(.67+.33*n2);
 float ang=.34+.17*sin(t*.75);float wr=p.x-(-.84+1.82*fract((t+.78)/4.83))-ang*p.y;
 float wm=smoothstep(.05,.25,fract((t+.78)/4.83))*(1.-smoothstep(.84,1.,fract((t+.78)/4.83)));
 c+=vec3(.34,.143,.058)*exp(-sq(wr/.068))*wm*(.27+.73*smoothstep(.62,-.44,p.y));
 float u=mod(t+8.15,9.30)-1.0; vec2 sun=vec2(-.09+.68*u,.54-.31*u);
 float ds=length(p-sun);float sunon=smoothstep(-.36,.03,u)*(1.-smoothstep(1.35,1.77,u));
 c+=sunon*(vec3(.70,.66,.65)*exp(-sq(ds/.114))+vec3(.29,.177,.109)*exp(-sq(ds/.285))+vec3(.13,.16,.22)*exp(-sq(ds/.45)));
 c+=stars(q,95.,3.)+stars(q+vec2(.02,-.05),45.,51.)*.62+stars(q,178.,12.)*.40;
 vec2 q2=q*16.;vec2 j=floor(q2);float hh=h21(j+102.);vec2 pp=fract(q2)-vec2(h21(j+109.),h21(j+43.));
 c+=vec3(.55,.58,.72)*exp(-dot(pp,pp)*52.)*smoothstep(.94,.999,hh)*.23;
 return c;
}
struct Gem {vec3 base;vec3 axis;float length;float rad;float crown;float foot;float taper;float turn;float id;};
Gem makeGem(int i,float t,float bloom){
 float f=float(i);vec3 h=hash3(f*8.318+4.5);float spin=t*SPIN+.15;
 float a,lean,l,r,foot,top,waist;vec3 b;
 if(i<4){
  a= f==0.?0.57:(f==1.?2.74:(f==2.?-.43:4.27));
  lean=f==0.?.13:(f==1.?.11:(f==2.?.29:.24));
  lean+=bloom*(f==0.? .025:.11);l=f==0.?3.29:(f==1.?2.92:(f==2.?2.79:2.64));
  r=f==0.?.448:(f==1.?.399:(f==2.?.407:.346));
  vec2 e=polar(a+spin);b=vec3(e.x*.24,-.017+f*.024,e.y*.24);top=r*(1.38+.30*h.y);foot=r*.83;waist=.68+.21*h.x;
 }else if(i<11){
  float j=f-4.;a=j*TAU/7.+.18*(h.x-.5)+.16;lean=.34+.20*h.y+bloom*(.20+.13*h.z);
  l=1.79+.79*h.z+.12*bloom;r=.277+.146*h.x; vec2 e=polar(a+spin);
  b=vec3(e.x*(.27+.15*bloom),.045+.18*h.y,e.y*(.27+.15*bloom));
  top=r*(1.31+.6*h.y);foot=r*(.61+.43*h.z);waist=.65+.28*h.x;
 }else if(i<18){
  float j=f-11.;a=j*TAU/7.+.34*(h.y-.5)+.66;
  lean=.62+.34*h.x+bloom*(.42+.22*h.z);l=1.04+.68*h.y+.32*bloom;r=.16+.12*h.x;
  vec2 e=polar(a+spin);b=vec3(e.x*(.31+.48*bloom),.025+.14*h.z,e.y*(.31+.48*bloom));
  top=r*(1.1+.7*h.z);foot=r*.94;waist=.77+.22*h.y;
 }else if(i<MAIN_COUNT){
  a=f*2.38;lean=(i==18?2.96:1.53+.8*h.x);l=(i==18?.69:.42+.51*h.y);r=(i==18?.39:.18+.15*h.x);
  vec2 e=polar(a+spin);b=vec3(e.x*(i==18?.05:.35),.035+.17*h.z,e.y*(i==18?.05:.35));top=r*.68;foot=r*.64;waist=.85;
 }else{
  a=f*2.39996+.27*sin(t*.76+f);float w=a+spin*.82;
  vec2 e=polar(w);float rad=.54+.36*h.x+bloom*(.70+1.42*h.x);
  b=vec3(e.x*rad,-.38+.74*h.y+bloom*(-.48+1.43*h.z)+.13*sin(t*1.4+f),e.y*rad);
  l=(.21+.47*h.z)*(.66+.68*bloom);r=(.065+.067*h.y)*(.68+.57*bloom);
  if(i<31){l*=1.24+.38*h.x;r*=1.21;}
  lean=.27+2.31*h.y+.44*sin(t*.87+1.24*f);a+=.98*sin(t*.72+f*1.6);top=r*(1.08+.58*h.x);foot=r*(.79+.46*h.z);waist=.9;
 }
 vec2 d=polar(a+spin);vec3 ax=vec3(d.x*sin(lean),cos(lean),d.y*sin(lean));
 if(i>=MAIN_COUNT)b-=ax*l*.47;
 Gem g;g.base=b;g.axis=ax;g.length=l;g.rad=r;g.crown=top;g.foot=foot;g.taper=waist;g.turn=TAU*h.z+t*(i>=MAIN_COUNT?.42*(h.x-.5):0.);g.id=f;return g;
}
mat3 frame(Gem g){
 vec3 x=normalize(cross(g.axis,vec3(0,0,1))),z=cross(x,g.axis);
 return mat3(x*cos(g.turn)+z*sin(g.turn),g.axis,-x*sin(g.turn)+z*cos(g.turn));
}
void clipPlane(vec3 ro,vec3 rd,vec3 n,float h,int k,inout float en,inout float ex,inout int ki,inout int ko){
 float dn=dot(rd,n);float v=h-dot(ro,n);
 float v2=v/(abs(dn)<1e-7?(dn<0.?-1e-7:1e-7):dn);
 if(dn<0.){if(v2>en){en=v2;ki=k;}}
 else if(v2<ex){ex=v2;ko=k;}
}
vec4 geo(Gem g){float cr=g.length-g.crown;float ks=g.rad*(1.-g.taper)/max(.065,cr-g.foot);return vec4(cr,ks,g.rad/g.crown,g.rad*g.taper/g.foot);}
void slab(Gem g,vec4 v,int k,out vec3 n,out float h){
 int j=k/3;int s=k-j*3;vec2 u=polar(float(j)*PI/3.);
 if(s==0){n=vec3(u.x,-v.y,u.y);h=g.rad-v.y*v.x;}
 else if(s==1){n=vec3(u.x,v.z,u.y);h=v.z*g.length;}
 else {n=vec3(u.x,-v.w,u.y);h=0.;}
}
void cut(Gem g,vec4 v,vec3 ro,vec3 rd,out float en,out float ex,out int ki,out int ko){
 en=-1e5;ex=1e5;ki=0;ko=0;
 for(int j=0;j<6;j++){
  vec2 u=polar(float(j)*PI/3.);vec3 n=vec3(u.x,-v.y,u.y);
  clipPlane(ro,rd,n,g.rad-v.y*v.x,j*3,en,ex,ki,ko);
  n.y=v.z;clipPlane(ro,rd,n,v.z*g.length,j*3+1,en,ex,ki,ko);
  n.y=-v.w;clipPlane(ro,rd,n,0.,j*3+2,en,ex,ki,ko);
  if(en>ex)break;
 }
}
float border(Gem g,vec4 v,vec3 p,int skip){
 float ed=1.;
 for(int k=0;k<18;k++)if(k!=skip){vec3 n;float h;slab(g,v,k,n,h);ed=min(ed,(h-dot(p,n))*inversesqrt(dot(n,n)));}
 return max(0.,ed);
}
vec3 prism(float f){
 vec3 c=mix(vec3(.052,.284,.65),vec3(.15,.69,.82),smoothstep(.12,.60,f));
 c=mix(c,vec3(.46,.35,.73),smoothstep(.57,.72,f));
 c=mix(c,vec3(.80,.33,.22),smoothstep(.72,.85,f));
 c=mix(c,vec3(.88,.75,.50),smoothstep(.93,1.,f));return c;
}
vec3 gemColor(Gem g,mat3 basis,vec3 p,vec3 d,int face,float t,float pix){
 vec4 v=geo(g);vec3 n;float hn;slab(g,v,face,n,hn);n=normalize(n);
 vec3 wn=basis*n;vec3 refl=basis*reflect(d,n);
 vec3 tr=refract(d,n,.684);float enter,exitT;int ia,ib;
 cut(g,v,p-.0001*n,tr,enter,exitT,ia,ib);
 exitT=clamp(exitT,0.,7.);vec3 inner=p+tr*exitT;
 vec3 en;slab(g,v,ib,en,hn);en=normalize(en);
 vec3 outR=refract(tr,-en,1.462);
 float tir=1.-step(.2,length(outR));vec3 bounce=reflect(tr,en);
 float enter2,ex2;int i2,j2;
 cut(g,v,inner-en*.0002,bounce,enter2,ex2,i2,j2);
 ex2=clamp(ex2,0.,7.);vec3 pp=inner+bounce*ex2;
 float warm=sin(t*1.43-.71);float phase=.39*t;
 vec3 L=normalize(vec3(cos(phase),.68,sin(phase)));
 float f=float(face/3), sid=g.id*21.21;
 float top=step(.5,mod(float(face),3.));
 vec3 a=prism(hash(sid+f*23.9+3.));
 vec3 b=prism(hash(sid+float(ib)*8.29+18.));
 vec3 bc=prism(hash(sid+float(j2)*3.91+9.));
 float hh=p.y/max(.1,g.length);float hi=inner.y/g.length;
 vec2 ux=vec2(dot(p.xz,vec2(.721,.693)),p.y);vec2 vx=vec2(dot(inner.xz,vec2(.61,-.79)),inner.y);
 float str=cloud(vec2(ux.x*42.,ux.y*3.7)+sid*.14);
 float str2=nz(vec2(ux.x*141.,ux.y*.83)+sid);
 float band=exp(-sq((hh-(.34+.2*sin(t*.92+f*.89+sid)))/.205));
 float band2=exp(-sq((hi-(.60+.21*sin(.69*t+float(ib)*.7+sid)))/.17));
 float beam=exp(-sq((dot(refl,L)-.86)/.135));
 float beam2=exp(-sq((dot(refl,normalize(vec3(-.5,.55,-.7)))-.84)/.17));
 float glint=pow(max(0.,dot(refl,L)),34.);
 float front=.12+.33*band+.18*band2+.14*str;
 float vals=hash(sid+f*7.41+2.);
 front*=mix(.28,1.35,smoothstep(.10,.9,vals));
 front*=mix(1.,.62,top);
 vec3 col=vec3(.014,.029,.071)+a*front;
 col+=b*(.055+.11*band2)*(.5+.5*str)*exp(-.61*exitT);
 col=mix(col,col*.68+bc*(.047+.12*band2)*exp(-.42*ex2),tir*.73);
 float gl=exp(-sq((hh-.56-.30*sin(t*.8+sid*.31+f*.43))/.18));
 float scan=pow(max(0.,.5+.5*sin(10.*refl.y+.38*t+f*.32)),3.);
 col+=vec3(.23,.49,.71)*(.12*scan+.12*gl)*(1.-.59*top);
 col+=mix(a,vec3(.36,.66,1.),.47)*beam*(.24+.15*gl);
 col+=mix(vec3(.22,.12,.20),vec3(1.,.59,.32),smoothstep(-.24,.79,warm))*beam2*(.23+.23*band);
 col+=vec3(.82,.86,.93)*glint*(.21+.24*band);
 float ed=border(g,v,p,face);
 float eid=border(g,v,inner,ib);
 float fres=pow(1.-clamp(-dot(d,n),0.,1.),4.1);
 col+=vec3(.33,.56,.76)*fres*.14;
 float rim=exp(-ed/max(.0015,pix*.56));float soft=exp(-ed/(.003+pix*.43));
 float highlight=.28+.36*max(0.,dot(wn,L))+.33*beam+.23*top;
 col+=vec3(.49,.69,.86)*(rim*highlight*.78+soft*.20*highlight);
 col+=b*exp(-eid/(.006+pix*.4))*(.13+.12*top)*(1.-.65*tir);
 float fog=cloud(vec2(vx.x*15.,vx.y*8.)+sid*.721);
 col+=vec3(.10,.22,.30)*pow(fog,3.)*(.22+band);
 float veins=0.;
 for(int j=0;j<3;j++){
  float jf=float(j);float stripe=.18+jf*.28+.105*(hash(sid+jf+float(ib))-.5);
  float jag=nz(vec2(vx.x*55.,sid+jf*7.))*.018+nz(vec2(vx.x*169.,sid+jf*11.))*.009;
  float vd=abs(hi-stripe-jag);float gate=cloud(vec2(vx.x*39.,hi*25.)+sid+jf*6.);
  veins+= exp(-vd/(.0015+.46*pix/g.length))*smoothstep(.53,.73,gate);
 }
 col+=vec3(.82,.407,.133)*veins*(.52+.24*top);
 vec3 grainP=vec3(ux*vec2(450.,294.),f*4.+g.id*17.);
 float speck=h31(floor(grainP));float speck2=h31(floor(vec3(vx*vec2(290.,420.),sid)));
 col*=.85+.22*str2+.23*(speck-.55);
 col+=vec3(.48,.64,.79)*pow(speck,19.)*.13+vec3(.95,.52,.23)*pow(speck2,39.)*.16;
 return max(col,0.);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 float t=iTime;
 vec2 p=(fragCoord-.5*iResolution.xy)/iResolution.y;
 float open=smoothstep(.52,3.42,t);
 float bloom=open*(.91+.09*cos(.75*t-4.4));
 float zoom=2.26+.59*smoothstep(1.,3.23,t)+.23*exp(-sq((t-6.11)/1.24))-.12*smoothstep(6.4,8.05,t)+.16*sin(.81*t-.2)*open;
 float baseY=-.402-.031*exp(-sq((t-1.35)/.59))+.109*smoothstep(1.65,3.64,t)+.067*smoothstep(8.6,11.36,t);
 float elev=.062-.157*smoothstep(1.54,3.74,t)+.065*sin(.95*t)*open;
 vec3 target=vec3(.036*sin(t*.72),-baseY*CAMDIST/zoom,0.);
 vec3 rd0=normalize(vec3(.018*sin(.74*t),-elev,-1.));
 vec3 rr=normalize(cross(rd0,vec3(0,1,0))), uu=cross(rr,rd0);
 vec3 ro=target-CAMDIST*rd0;
 vec3 rd=normalize(zoom*rd0+p.x*rr+p.y*uu);
 float best=1e4;Gem win;mat3 wb;vec3 wp,wd;int wf=0;
 for(int i=0;i<TOTAL_COUNT;i++){
  Gem g=makeGem(i,t,bloom);
  vec3 of=ro-(g.base+.5*g.length*g.axis);float st=-dot(of,rd);
  float br2=sq(.5*g.length)+sq(1.157*g.rad);
  if(dot(of,of)-st*st>br2||st-sqrt(br2)>best)continue;
  mat3 bs=frame(g);vec3 r=(ro-g.base)*bs;vec3 d=rd*bs;
  float en,ex;int ia,ib;cut(g,geo(g),r,d,en,ex,ia,ib);
  if(en>0.&&ex>en&&en<best){best=en;win=g;wb=bs;wp=r+en*d;wd=d;wf=ia;}
 }
 vec3 col=backdrop(p,t);
 if(best<1e3){
  vec3 m=gemColor(win,wb,wp,wd,wf,t,best/(zoom*iResolution.y));
  col=mix(m,col,.018);
 }
 float dither=h21(fragCoord)-.5;
 col+=dither*.012;
 fragColor=vec4(clamp(col,0.,1.),1.);
}