// Circle inversions and translating fundamental domains.
const float PI=3.141592653589793;
const float FAR=1e5;
float e(float a,float b,float t){return smoothstep(a,b,t);}
mat2 rot(float a){float s=sin(a),c=cos(a);return mat2(c,s,-s,c);}
float key(float t,float a,float b,float v,float w){return mix(v,w,clamp((t-a)/(b-a),0.,1.));}
float tween(float t,float a,float b,float v,float w){return mix(v,w,e(a,b,t));}
vec3 rainbow(float h){return clamp(abs(mod(h+vec3(0.,4.,2.),6.)-3.)-1.,0.,1.);}
vec3 palette(float n){if(n<.5)return vec3(0.);float h;
 if(n<1.5)h=.276;else if(n<2.5)h=.628;else if(n<3.5)h=.812;else h=1.+(n-4.)*.255;
 if(n>=9.){h+=.20*(n-8.); return mix(rainbow(h),vec3(.42,.87,.91),.87*(1.-exp(-.18*(n-8.))));}
 return rainbow(h);}
struct Shot {float r;float angle;float band;vec4 edge;vec4 rs;float center;vec2 blob;float blobR;};
Shot shot(float t){Shot s; s.r=26.8;s.angle=-PI*.25;s.band=0.;s.edge=vec4(FAR);s.rs=vec4(1);s.center=0.;s.blob=vec2(0.);s.blobR=0.;
 if(t<20.){s.r=169.7;s.angle=0.;s.rs=min(vec4(1),38.*exp(.75*(t-vec4(10.,11.4,13.6,16.5)))/s.r);return s;}
 if(t<33.){
 if(t<24.){s.r=tween(t,20.,24.,169.7,110.4);s.angle=tween(t,20.,24.,0.,-.71);}
 else if(t<27.){s.r=key(t,24.,27.,110.4,35.2);s.angle=key(t,24.,27.,-.71,-1.933);}
 else if(t<29.){s.r=tween(t,27.,29.,35.2,29.0);s.angle=key(t,27.,29.,-1.933,-1.74);}
 else {s.r=tween(t,29.,32.,29.,26.8);s.angle=tween(t,29.,32.,-1.74,-2.35619449);}
 }
 s.edge.x=key(t,31.,32.,285.,144.);if(t<31.)s.edge.x=key(t,30.,31.,710.,285.);if(t>32.)s.edge.x=tween(t,32.,33.,144.,53.6);
 s.edge.y=t<37.?key(t,35.,37.,430.,229.):tween(t,37.,39.,229.,53.6); if(t<35.)s.edge.y=FAR;
 if(t>=40. && t<65.){
  s.band=tween(t,40.,49.,0.,PI*.5)+tween(t,52.,63.,0.,PI*.5);
  s.edge.x=53.6; s.edge.y=53.6;
  s.edge.z=t<50.?key(t,49.,50.,540.,144.):tween(t,50.,52.,144.,53.6);
  s.edge.w=tween(t,63.,65.,300.,53.6); if(t<63.)s.edge.w=FAR;
 }
 if(t>=65.){
  s.r=26.8; s.band=0.; s.edge=vec4(2.*s.r);
  if(t<77.){s.band=PI*.5*e(65.,76.,t);s.angle+=PI*.5*e(66.,76.,t);}
  if(t>=82. && t<93.){float k=e(82.,92.,t);s.r=26.8*exp(log(72.6/26.8)*k);s.band=-PI*.5*k;s.angle+=s.band*.91;}
  if(t>=93. && t<128.){
    s.r=72.6;
    float a=e(94.,106.,t), b=e(112.,124.,t);
    s.band=PI*.5*(a+b);s.angle+=s.band;
    s.blob=mix(vec2(72.6,-72.6),vec2(-72.6,72.6),e(107.,119.,t));
    s.blobR=125.*e(93.,96.,t)*(1.-e(125.,129.,t));
  }
  if(t>=128. && t<194.){
    s.r=72.6*exp(1.77*e(128.,139.,t)+.72*e(142.,152.,t)+.62*e(157.,167.,t)+1.5*e(173.,179.,t)-5.00*e(186.,194.,t));
    s.band=PI*.5*e(128.,138.,t)-PI*.5*e(189.,195.,t)+PI*.5*e(142.,152.,t)+PI*.5*e(158.,168.,t)+PI*.5*e(173.,180.,t);
    s.angle+=s.band;s.center=s.r*.82*e(128.,134.,t)*(1.-e(190.,195.,t));
  }
  if(t>=194.){s.r=tween(t,194.,198.,60.,50.2);s.band=PI*.5*e(194.,198.,t)+PI*.5*e(202.,213.,t);s.angle+=s.band;s.center=s.r*.32*(1.-e(203.,213.,t));}
  s.edge=vec4(2.*s.r);
  if(t>217.){
    s.r=50.2;
    s.edge=vec4(100.4+8.6*pow(max(0.,t-217.2),2.));
    s.angle+=tween(t,220.,228.,0.,PI*.5);
    float k=t<223.?key(t,217.,223.,1.,.63):t<224.?key(t,223.,224.,.63,.253):.253*exp(-.6*(t-224.));
    s.rs=vec4(k*(1.-e(228.,230.,t)));
  }
 }
 return s;
}
float fractal(vec2 p,Shot s){
 mat2 band=rot(s.band),unband=rot(-s.band),circle=rot(s.angle),uncircle=rot(-s.angle);
 vec2 pr;float n=0.;
 for(int j=0;j<46;j++){
  vec2 u=unband*p;float count=0.;float pitchx=s.edge.x+s.edge.y,pitchy=s.edge.z+s.edge.w;
  if(u.x>s.edge.x){float k=max(1.,floor((u.x+s.edge.y)/pitchx));u.x-= (k-1.)*pitchx+2.*s.edge.x;count+=k;}
  else if(u.x < -s.edge.y){float k=max(1.,floor((s.edge.x-u.x)/pitchx));u.x+= (k-1.)*pitchx+2.*s.edge.y;count+=k;}
  if(u.y>s.edge.z){float k=max(1.,floor((u.y+s.edge.w)/pitchy));u.y-=(k-1.)*pitchy+2.*s.edge.z;count+=k;}
  else if(u.y < -s.edge.w){float k=max(1.,floor((s.edge.z-u.y)/pitchy));u.y+=(k-1.)*pitchy+2.*s.edge.w;count+=k;}
  if(count>0.){p=band*u;n+=count;}
  pr=uncircle*p; vec2 c;float r;
  if(abs(pr.x)>abs(pr.y)){if(pr.x>0.){c=vec2(1,0);r=s.rs.x;}else{c=vec2(-1,0);r=s.rs.z;}}
  else{if(pr.y<0.){c=vec2(0,-1);r=s.rs.y;}else{c=vec2(0,1);r=s.rs.w;}}
  c*=s.r*sqrt(2.);vec2 v=pr-c;float rr=s.r*r, d=dot(v,v);
  if(d<rr*rr){p=circle*(c+v*(rr*rr/max(d,1e-9)));n+=1.;}
  else if(dot(p,p)<s.center*s.center){p*=s.center*s.center/max(dot(p,p),1e-8);n+=1.;}
  else if(s.blobR>0. && n<5. && length(p-s.blob)<s.blobR){p=s.blob+(p-s.blob)*(s.blobR*s.blobR/max(dot(p-s.blob,p-s.blob),1e-8));n+=2.;}
  else break;
  if(n>130.){n=16.+mod(n,24.);break;}
 }
 return n;}
vec3 flower(vec2 p,float scale,float angle){
 p=rot(-angle)*p/scale;
 float a=atan(p.y,p.x),r=length(p),pet=abs(sin(2.*a)),d=r/(.32+.68*pow(pet,.62));
 float d2=r/(.73+.27*pow(pet,.85));
 float h=5.68+7.3*log(1.+pow(max(d-42.,0.)/7.8,1.04));
 vec3 c=rainbow(h);
 if(d<43. && r<43.*pet)c=vec3(1.,(p.x<0.&&p.y<0.)?.275:0.,(p.x<0.&&p.y<0.)?0.:.53);
 else if(d<43.)c=rainbow(5.6+3.*pow(clamp((d-43.*pet/(.32+.68*pow(pet,.62)))/max(1.,43.-43.*pet/(.32+.68*pow(pet,.62))),0.,1.),.35));
 float outer=smoothstep(65.,127.,d2);
 float R=d2*.94;
 float bh= R<123.? 1.2+(R-90.)*.094 : (R<172.?4.30-(R-123.)*.017:tween(R,172.,262.,3.47,1.10));
 float ch=5.24-.38*sin(R*.041)+.67*e(264.,344.,r);
 vec2 z=rot(PI*.25)*p*(5780./max(r*r,1.));
 vec2 v=fract(z+.5)-.5;
 float cell=length(v);
 float holes=1.-smoothstep(.265,.365,cell);
 float gran=fract(sin(dot(floor(p*1.23),vec2(17.17,47.3)))*41981.13);
 float grain=1.05*sin(31.*cell)+(gran-.5)*2.35;
 vec3 base=mix(rainbow(bh+grain),rainbow(bh),.31);
 base=mix(base,vec3(.76,.87,.46),.21);
 vec3 dots=mix(rainbow(ch+.85*pow(clamp(cell/.40,0.,1.),2.)),vec3(.81,.39,.74),.19);
 vec3 co=mix(base,dots,holes*smoothstep(126.,233.,R));
 c=mix(c,vec3(.69,.67,.58),.30*e(47.,114.,d2));
 return mix(c,co,outer);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 p=(fragCoord-.5*iResolution.xy)*vec2(1.,-1.)*360./iResolution.y-vec2(.5,-.5);
 float t=mod(iTime,20.)*12.;Shot s=shot(t);vec3 c=vec3(0);
 if(t>=160. && t<=188.){
   float scale=.29+.07*e(161.,166.,t)+.64*e(173.,180.,t)-.78*e(186.,188.,t);
   float a=.785*sin(PI*e(159.,168.,t))+.49*sin(PI*e(173.,180.,t));
   vec3 f=flower(p,scale,a);
   float m=e(160.,167.,t)*(1.-e(187.,188.,t));
   if(m>.997)c=f;else c=mix(palette(fractal(p,s)),f,m);
 } else if(t>=2. && t<=230.){c=palette(fractal(p,s));}
 fragColor=vec4(c,1.);
}