// Image shader. All lengths in the camera track are in 360-line reference pixels.
const float PI=3.141592653589793;
const vec3 ORANGE=vec3(1.,.267,0.);
float ease(float x){x=clamp(x,0.,1.);return x*x*(3.-2.*x);}
float ramp(float f,float a,float b){return ease((f-a)/(b-a));}
vec2 rotate2(vec2 p,float a){return mat2(cos(a),sin(a),-sin(a),cos(a))*p;}
vec3 rainbow(float h){return clamp(abs(fract(h+vec3(0.,2./3.,1./3.))*6.-3.)-1.,0.,1.);}
vec3 ink(float n){if(n<.5)return vec3(.008);if(n<1.5)return ORANGE;return rainbow(.105+(.0308)*(n-2.));}
float rnd(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
// f, radius, angle, spacing between the circle centers in units of radius.
const vec4 cam[46]=vec4[46](
vec4(20,169.7,0,2.82843),vec4(22,169.7,0,2.82843),vec4(24,110.7,.707,2.82843),vec4(25,87.1,1.269,2.82843),vec4(30,28.1,3.642,2.82843),vec4(32,27.0,3.927,2.82843),vec4(39,26.85,3.927,2.82843),vec4(43,27.,3.645,2.82843),vec4(46,26.9,3.05,2.82843),vec4(50,26.8,2.45,2.82843),vec4(53,26.8,2.334,2.82843),vec4(56,26.8,2.356,2.82843),vec4(60,26.8,1.5,2.82843),vec4(63,26.8,.785,2.82843),vec4(68,26.8,.785,2.82843),vec4(73,26.85,.962,2.82843),vec4(77,27.,.785,2.82843),vec4(83,27.4,.699,2.82843),vec4(86,31.,.73,2.82843),vec4(90,63.,.86,2.82843),vec4(93,72.65,.785,2.82843),vec4(98,72.65,.785,2.82843),vec4(103,72.65,.845,2.82843),vec4(109,72.65,.785,2.82843),vec4(110,72.65,.785,2.82843),vec4(115,90.,.2,2.82843),vec4(120,72.65,.802,2.82843),vec4(121,72.65,.785,2.82843),vec4(126,73.3,.77,2.82843),vec4(129,74.,.785,2.82843),vec4(136,246.,.785,2.82843),vec4(140,280.,.785,2.82843),vec4(146,610.,.42,2.82843),vec4(151,1000.,.785,2.82843),vec4(156,2100.,.785,2.82843),vec4(166,6600.,.785,2.82843),vec4(186,6600.,.785,2.82843),vec4(190,194.,.785,2.82843),vec4(191,223.8,.785,2.82843),vec4(196,51.7,.742,2.82843),vec4(198,50.,.785,2.82843),vec4(205,50.,.785,2.82843),vec4(209,50.5,.49,2.82843),vec4(219,49.7,.746,2.82843),vec4(223,31.8,.2,4.46),vec4(227,.15,-1.2,900.) );
vec3 camera(float f){vec3 v=cam[0].yzw;for(int j=1;j<46;j++){vec4 a=cam[j-1],b=cam[j];float s=clamp((f-a.x)/(b.x-a.x),0.,1.); if(b.x-a.x>2.)s=mix(s,s*s*(3.-2.*s),.55);v=vec3(exp(mix(log(a.y),log(b.y),s)),mix(a.zw,b.zw,s));if(f<=b.x)break;}return v;}
vec4 sides(float f){ // the generators are introduced one direction at a time
float rr=1.+exp2(clamp(4.5-(f-31.)*1.75,-20.,20.));
float ll=1.+exp2(clamp(3.2-(f-37.)*1.82,-20.,20.));
float uu=1.+exp2(clamp(3.5-(f-50.)*1.45,-20.,20.));
float dd=1.+exp2(clamp(3.7-(f-68.)*1.55,-20.,20.));
return vec4(ll,rr,dd,uu);
}
float foldCount(vec2 z, float f, float angle, float spacing){
 float ht=2.+.55*ramp(f,213.,219.)+9.*ramp(f,220.,222.5);
 vec4 edge=ht*sides(f);if(f<30.5||f>222.)edge=vec4(1.e7);
 float turn=0.;
 // The mirror lattice sweeps while the four seed circles hold still.
 if(f>=42. && f<=51.){
   float target=mix(3.927,2.356,ramp(f,41.5,50.));
   if(f>=46. && f<=49.)target=mix(2.495,2.422,clamp(f-47.,0.,1.))+.16*max(0.,47.-f)-.04*max(0.,f-48.);
   turn=(target-angle)*ramp(f,42.,44.)*(1.-ramp(f,49.,51.));
 }
 if(f>=53.&&f<=63.){
   float target=f<56.?2.356-.251*ramp(f,53.,56.):f<58.?mix(2.105,1.34,ramp(f,56.,58.)):mix(1.34,.785,ramp(f,58.,63.));
   turn=target-angle;
 }
 if(f>=64.&&f<=74.){
   edge.z=2.+.83*exp(clamp(-2.15*(f-65.),-20.,20.));
   turn-=.18*ramp(f,65.5,69.)*(1.-ramp(f,69.,74.));
 }
 float first=max(0.,1.-abs(f-31.));
 z=rotate2(z,-.036*first);
 if(f<41.){
   edge.xy=edge.yx;
   edge.x=2.+(f<=32.?8.55*exp(-.94*(f-31.)):3.34*exp(-1.85*(f-32.)))-.31*first;
   edge.y=2.+9.05*exp(clamp(-1.50*(f-36.),-20.,20.));
 }
 if(f<30.7)edge=vec4(1.e9);
 float k=0.;
 float extent=mix(1.,.9999,ramp(f,24.,32.));
 vec2 spot=mix(vec2(1.),vec2(-1.),ramp(f,109.15,110.));
 float er=1.59*ramp(f,96.,103.)*(1.-ramp(f,109.,110.));
 er+=(f<112.?mix(2.98,2.32,clamp((f-110.)*.5,0.,1.)):mix(2.32,1.53,ramp(f,112.,116.)))*ramp(f,109.,110.)*(1.-ramp(f,124.,129.));
 float swing=.096*ramp(f,110.,112.)*(1.-ramp(f,112.5,115.));
 z=rotate2(z,-swing);
 float late=ramp(f,185.8,188.)*(1.-ramp(f,190.5,192.));
 float release=ramp(f,191.,192.);
 if(f>=191.&&f<196.){
   float g=release*(1.-ramp(f,194.,196.));
   z-=g*(1.-ramp(f,191.,195.))*vec2(1.);
   z*=1.+.63*g;
   turn-=.785*release*(1.-ramp(f,192.,194.6));
 }
 float cr=.895*ramp(f,190.9,192.)*(1.-ramp(f,204.,217.));
 if(late>0.){spot=vec2(1.);er=1.70*late;}
 float a=.034*ramp(f,212.,219.);
 vec2 span=edge.xz+edge.yw;
 for(int i=0;i<100;i++){
  vec2 q=rotate2(z,-turn);
  vec2 h=vec2(q.x>=0.?edge.y:edge.x,q.y>=0.?edge.w:edge.z);
  vec2 dist=abs(q)-h;
  vec2 m=ceil(max(vec2(0.),dist)/span);
  if(m.x+m.y>.5){
    vec2 u=clamp(dist-(m-1.)*span,vec2(0.),span);
    vec2 w=sign(q)*(h-mix(span-u,u,mod(m,2.)));
    q=mix(q,w,step(.5,m));
    z=rotate2(q,turn);k+=m.x+m.y;
  }
  vec2 e=z-spot;float ee=dot(e,e);
  if(ee<er*er && ee>1.e-12){z=spot+e*(er*er/ee);k+=1.;continue;}
  q=rotate2(z,a);
  vec2 c=vec2(q.x>=0.?1.:-1.,q.y>=0.?1.:-1.)*(spacing*.35355339);
  vec2 d=q-c;float r2=dot(d,d);
  if(r2<extent&&r2>1e-13){z=rotate2(c+d/r2,-a);k+=1.;continue;}
  float s=max(cr,.075*ramp(f,204.,211.)*(1.-ramp(f,219.,224.)));
  float ds=dot(q,q);
  if(ds<s*s&&ds>1e-12){z=q*s*s/ds;k+=1.;continue;}
  break;
 }
 return k;
}
vec3 blossom(vec2 p,float f,vec2 px){
 float g=ramp(f,171.5,180.);float sc=mix(9.,32.,g);
 float ang=.8*sin(PI*g)*(1.-g);
 vec2 q=rotate2(p,ang);float r=length(q)+.0001;float a=atan(q.y,q.x);
 float petal=.059+.941*abs(sin(2.*a));
 float j=r/(sc*petal);
 float bands=4.85*log(max(1.,j))/log(2.);
 float hue=.90+bands*.215;
 if(j<1.)hue=(q.x<0.&&q.y>0.)?.045:.905+ .06*step(0.,q.x*q.y);
 vec3 core=rainbow(hue);
 float flowerR=r/(.76+.24*abs(sin(2.*a)));
 float v=(sc*7.3)/r;
 vec2 ip=q/r*v*9.;
 ip+=.21*sin(ip.yx*.67);
 vec2 cell=floor(ip+.5),local=fract(ip+.5)-.5;
 float id=rnd(cell);float d=length(local);
 float h=.76+.32*sin(.37*v)+.24*cos(4.*a)+.12*id;
 vec3 dd=rainbow(h);vec3 nn=rainbow(rnd(px));
 float noiseMask=ramp(flowerR,sc*1.43,sc*4.9);
 vec3 soft=mix(core,mix(core,nn,.60),noiseMask);
 vec3 grid=mix(mix(vec3(.7,.73,.47),nn,.62),dd,1.-smoothstep(.25,.44,d));
 vec3 result=mix(soft,grid,ramp(flowerR,sc*3.4,sc*6.8));
 return result;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 float f=mod(iTime,20.)*12.;
 vec2 p=(fragCoord-iResolution.xy*.5)*360./iResolution.y+vec2(.5,-.5);
 vec3 rgb=vec3(.008);
 if(f<20.){
  if(f>3.)for(int i=0;i<4;i++){
   float st=i==0?10.:i==1?12.4:i==2?13.6:15.4;
   float r=min(169.7056,38.*exp(.752*(f-st)));
   vec2 c=rotate2(vec2(240.,0.),float(i)*PI*.5);
   vec2 z=p-c;float d=dot(z,z);
   if(d<r*r){
    float n=1.;vec2 q=p;
    for(int j=0;j<60;j++){
     bool hit=false;
     for(int ii=0;ii<4;ii++){
      float ss=ii==0?10.:ii==1?12.4:ii==2?13.6:15.4;
      float rr=min(169.7056,38.*exp(.752*(f-ss)));
      vec2 cc=rotate2(vec2(240.,0.),float(ii)*PI*.5);
      vec2 a=q-cc;float b=dot(a,a);
      if(b<rr*rr&&b>1e-13){q=cc+a*(rr*rr/b);hit=true;break;}
     }
     if(!hit)break;
     n+=1.;
    }
    rgb=ink(n);
   }
  }
 }else if(f<227.6){
  vec3 c=camera(f);
  // Hold the seed-square orientation separately through the quick camera moves.
  if(f>=84.&&f<=92.){
   vec2 key=f<87.?mix(vec2(camera(84.).x,camera(84.).y),vec2(48.7,1.221),ramp(f,84.,87.)):
       f<88.?mix(vec2(48.7,1.221),vec2(57.1,1.025),f-87.):
       mix(vec2(57.1,1.025),camera(92.).xy,ramp(f,88.,92.));
   c.xy=key;
  }
  if(f>=96.&&f<=104.){
   c.y=f<97.?mix(camera(96.).y,.652,f-96.):
       f<98.?mix(.652,.535,f-97.):mix(.535,.785398,ramp(f,98.,104.));
  }
  c.y=mix(c.y,.785398,ramp(f,103.,104.)*(1.-ramp(f,109.,110.)));
  if(f>=111.&&f<=115.){
   c.xy=f<113.?mix(camera(111.).xy,vec2(72.8,.610),ramp(f,111.,113.)):
       f<114.?mix(vec2(72.8,.610),vec2(73.3,.482),f-113.):
       mix(vec2(73.3,.482),camera(115.).xy,f-114.);
  }
  if(f>=193.&&f<=197.){
   c.xy=f<194.?mix(camera(193.).xy,vec2(57.5,.591),f-193.):
       f<195.?mix(vec2(57.5,.591),vec2(54.1,.682),f-194.):
       mix(vec2(54.1,.682),camera(197.).xy,ramp(f,195.,197.));
  }
  float ang=c.y-.78539816;
  float zoom=ramp(f,129.,135.)*(1.-ramp(f,191.,195.));
  vec2 z=rotate2(p,-ang)/c.x+zoom*vec2(1.,1.);
  float df=f+3.4*ramp(f,95.,97.)*(1.-ramp(f,98.,102.));
  float n=foldCount(z,df,c.y,c.z);
  rgb=ink(n);
  float dense=smoothstep(12.,31.,n);
  float soft=max(ramp(f,96.,100.)*(1.-ramp(f,129.,134.)),ramp(f,190.,194.)*(1.-ramp(f,212.,219.)));
  rgb=mix(rgb,vec3(.53,.85,.78),.62*dense*soft);
  if(f>=153.&&f<=188.7){
   float a=ramp(f,153.,166.)*(1.-ramp(f,187.,189.));
   vec3 c2=blossom(p,f,fragCoord);
   rgb=mix(rgb,c2,a);
  }
 }
 fragColor=vec4(rgb,1.);
}
