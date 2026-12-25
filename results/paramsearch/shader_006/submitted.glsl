// Four circular mirrors, with independently moving sides of the reflection chamber.
const float PI=3.14159265359;
const vec3 BG=vec3(0.009,0.006,0.006);
float E(float a,float b,float t){return smoothstep(a,b,t);}
float M(float a,float b,float t){return clamp((t-a)/(b-a),0.,1.);}
mat2 rot(float a){float s=sin(a),c=cos(a);return mat2(c,s,-s,c);}
float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec3 hue(float h){return clamp(abs(fract(h+vec3(0.,.66666667,.33333333))*6.-3.)-1.,0.,1.);}
float track(float t,float a,float b,float x,float y){return mix(x,y,E(a,b,t));}
float cameraAngle(float f){
 if(f<20.5)return -45.;
 if(f<24.)return track(f,20.5,24.,-45.,-85.5);
 if(f<25.)return mix(-85.5,-117.5,f-24.);
 if(f<32.)return track(f,25.,32.,-117.5,-180.);
 if(f<38.5)return track(f,30.,32.,-163.,-180.);
 if(f<44.)return track(f,38.5,44.,-180.,-199.);
 if(f<49.)return track(f,44.,49.,-199.,-270.);
 if(f<54.)return track(f,49.,54.,-270.,-268.);
 if(f<62.)return track(f,54.,62.,-268.,-360.);
 if(f<65.)return -360.;
 if(f<71.)return track(f,65.,71.,-360.,-431.);
 if(f<76.)return track(f,71.,76.,-431.,-450.);
 if(f<82.)return track(f,76.,82.,-450.,-544.);
 if(f<91.)return track(f,83.,91.,-544.,-540.);
 if(f<110.)return -540.+3.9*(E(99.,103.,f)-E(104.,108.5,f));
 if(f<119.)return -540.-34.*(E(110.,115.,f)-E(115.4,119.,f));
 if(f<128.)return -540.+2.*(E(119.,120.,f)-E(120.,121.,f))-1.2*(E(123.,126.,f)-E(126.,128.,f));
 if(f<160.)return -540.+91.*E(139.,154.,f)+14.*(E(140.,146.,f)-E(146.,154.,f));
 if(f<194.)return -450.;
 if(f<201.)return -450.-2.7*(E(193.,196.,f)-E(196.,198.,f));
 if(f<215.)return -450.-17.*(E(201.,209.,f)-E(209.,215.,f));
 return -450.-12.*(E(217.,223.,f))-59.*E(223.,226.5,f);
}
float discSize(float f){
 if(f<21.)return 169.706;
 if(f<24.)return track(f,21.,24.,169.706,110.8);
 if(f<25.)return mix(110.8,87.,f-24.);
 if(f<30.)return 26.8+60.2*pow(clamp((30.-f)/5.,0.,1.),2.1);
 if(f<83.)return 26.8;
 if(f<93.)return track(f,83.5,91.5,26.8,72.73);
 if(f<127.)return 72.73;
 if(f<137.)return 72.73*exp2(1.77*E(127.,137.,f));
 if(f<148.)return 248.*exp2(1.16*E(137.,148.,f));
 if(f<159.)return 554.*exp2(2.6*E(148.,159.,f));
 if(f<187.2)return 3360.;
 if(f<190.)return 3360.*exp2(-4.12*E(187.2,190.,f));
 if(f<191.)return mix(193.,111.5,f-190.);
 if(f<196.)return track(f,191.,195.,111.5,51.5);
 if(f<198.)return track(f,196.,198.,51.5,50.1);
 return 50.1;
}
// Fold an interval, keeping the number of reflections for the spectrum.
float fold(inout float v,float lo,float hi){
 if(v<=hi && v>=-lo)return 0.;
 float w=hi+lo;
 float n=floor((v+lo)/w);
 float x=(v+lo)-n*w;
 v=(mod(n,2.)>.5 ? w-x:x)-lo;
 return abs(n);
}
vec3 palette(float n,vec2 p){
 if(n<.5)return BG;
 if(n<1.5)return vec3(1.,.265,0.);
 if(n<2.5)return vec3(1.,.625,0.);
 if(n<3.5)return vec3(1.,.817,0.);
 if(n<4.5)return vec3(1.,.977,0.);
 float h=.163+.0415*(n-4.);
 vec3 col=hue(h);
 float grain=hash(floor(p));
 if(n>30.){
   float j=hash(floor(p)+mod(n,817.));
   vec3 field=hue(.46+.40*j);
   col=mix(col,field,.63);
 }
 return col*(.985+.015*grain);
}
vec3 mirrors(vec2 q,vec2 px,float f,float R){
 vec2 pos=vec2(1.); vec4 sizes=vec4(1.);
 vec2 low=vec2(1.e10),high=low;
 if(f<20.8){
   pos=vec2(1.);
   sizes=min(vec4(1.), exp2((f-vec4(16.0,14.20,12.40,17.8))*1.083));
 }
 if(f>29.5 && f<41.){
   high.x=mix(2.,1.e6,exp(-1.30*max(f-28.5,0.)))*1.;
   low.x=2.+max(0.,(296./26.8-2.)*exp(-1.03*(f-31.)))*(1.-E(34.,37.,f));
   if(f<31.)low.x+=130.*(1.-E(29.75,31.,f));
   high.x=2.+(146./26.8-2.)*exp(-.97*(f-37.))*(1.-E(38.,40.6,f));
 }
 if(f>=41.){low.x=2.;high.x=2.;}
 if(f>=47.){
   high.y=2.+70.*(1.-E(47.,55.,f));
   low.y=2.+95.*(1.-E(59.5,69.,f));
 }
 if(f>=52. && f<56.)high.y=2.;
 if(f>=60. && f<65.) { high.y=2.; low.y=2.+100.*(1.-E(64.,69.,f)); }
 if(f>=69.) {low=vec2(2.);high=vec2(2.);}
 if(f>=214.){
   float w=2.+.55*E(214.,219.,f)+27.*E(219.25,223.,f);
   low=vec2(w);high=vec2(w);
   float size=1.-.02*E(216.,219.,f)-.347*E(219.4,223.,f)-.38*E(223.,224.,f)-.254*E(224.,228.,f);
   sizes=vec4(max(size,.000001));
 }
 float stage=E(96.,103.,f)*(1.-E(126.,130.,f));
 float second=E(109.45,110.,f)*(1.-E(116.,120.,f));
 float mid=E(131.,138.,f)*(1.-E(192.,199.,f));
 float late=E(192.,197.,f)*(1.-E(207.,218.,f));
 float n=0.;
 for(int i=0;i<72;i++){
   float qx=q.x, qy=q.y;
   float nx=fold(qx,low.x,high.x);
   float ny=fold(qy,low.y,high.y);
   q=vec2(qx,qy);
   n+=nx+ny;
   vec2 s=step(vec2(0.),q);
   int id=int(s.x)+2*int(s.y);
   vec2 d=q-(2.*s-1.)*pos;
   float d2=dot(d,d), r=sizes[id];
   if(d2>=r*r){
      float aux=.23*late*(.4+.6*(1.-E(199.,208.,f)));
      if(dot(q,q)<aux*aux && aux>.004){q*=aux*aux/max(dot(q,q),1.e-12);n++;continue;}
      break;
   }
   n+=1.;
   float power=1.;
   if(stage>.001){
      vec4 p=mix(vec4(.86,1.02,1.09,1.28),vec4(1.31,1.08,.99,.95),E(111.,116.,f));
      power+=stage*(p[id]-1.)+second*(.22+.14*float(id));
      float twist=stage*(.19*(E(96.,100.,f)-E(119.,125.,f))+.33*second);
      d=rot(twist*(1.-sqrt(d2)/r)*(id==3?1.:-.7))*d;
   }
   power+=mid*.06+late*.13;
   float k=r*r/max(d2,1.e-12);
   q=(2.*s-1.)*pos+d*pow(k,.5+.5*power);
   if(n>6000.||any(greaterThan(abs(q),vec2(1.e8)))){n=50.+floor(66.*hash(px));break;}
 }
 return palette(n,px);
}
// At the center of a mirror the reflected square lattice is seen through
// an inverse polar projection; resolve its increasingly fine spectrum.
vec3 bloom(vec2 p,vec2 pixel,float f){
 float z=E(171.5,180.,f);
 float S=track(f,157.,166.,.24,1.)+2.33*z;
 S*=1.-.69*E(187.1,189.8,f);
 float a=atan(p.y,p.x)+PI;
 float r=length(p);
 float leaf=abs(sin(2.*a));
 float u=r/max(S,.04);
 float pet=pow(max(leaf,.001),.58);
 float shape=mix(pet,.70+.30*pet,E(12.,40.,u));
 float v=u/max(shape,.009);
 float k=4.35*log2(1.+max(0.,v-12.5)*.16);
 float quad=floor(a/(.5*PI));
 vec3 col=hue(.956+.041*cos(quad*1.55)-k*.565);
 float rad=u/(.88+.12*pet);
 float h=hash(floor(pixel));
 float j=hash(floor(pixel)+vec2(19,63));
 vec2 xy=rot(.05*sin(a*4.)*E(31.,66.,rad))*p;
 xy*=mix(1880.,5980.,z)/max(r*r,1.);
 vec2 ij=floor(xy+.5), cell=xy-ij;
 float d=length(cell);
 float cr=.37+.035*sin(ij.x*3.1+ij.y*.5);
 float cells=1.-smoothstep(cr-.04,cr+.04,d);
 float phase=.87-.105*log2(1.+rad*rad*.014);
 vec3 chunks=hue(phase+.11*hash(ij)+.05*floor(3.*d));
 vec3 conf=hue(h+.24*j);
 vec3 bed=mix(hue(phase+.52+.25*j),conf,.68);
 vec3 outc=mix(bed,chunks,cells*.84);
 float m=E(14.,55.,rad);
 col=mix(col, mix(col,conf,.80),m*(.25+.75*h));
 col=mix(col,outc,E(43.,82.,rad));
 return col;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 float f=mod(iTime,20.)*12.;
 vec2 p=(fragCoord-iResolution.xy*.5)*360./iResolution.y+vec2(.5,.5);
 if(f<3.0||f>=228.1){fragColor=vec4(BG,1.);return;}
 float R=discSize(f);
 float ang=radians(cameraAngle(f));
 vec2 q=rot(-ang)*p/R;
 vec2 center=vec2(0.);
 center+=vec2(-1.,-1.)*(E(127.,136.,f)-E(190.,194.,f));
 q+=center;
 vec3 color;
 float b=E(157.,165.,f)*(1.-E(188.,189.95,f));
 if(b<.999)color=mirrors(q,fragCoord,f,R);
 else color=vec3(0.);
 if(b>.001){
    vec2 pp=rot(.23*(E(172.,175.,f)-E(176.,180.,f)))*p;
    color=mix(color,bloom(pp,fragCoord,f),b);
 }
 fragColor=vec4(color,1.);
}