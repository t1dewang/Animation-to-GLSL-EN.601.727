#define PI 3.14159265359
float E(float a,float b,float x){return smoothstep(a,b,x);}
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
vec3 hsv(float h){return clamp(abs(mod(h*6.+vec3(0.,4.,2.),6.)-3.)-1.,0.,1.);}
vec3 pal(float k){if(k<.5)return vec3(0); if(k<1.5)return vec3(1.,.266,0.); if(k<2.5)return vec3(1.,.624,0.); if(k<3.5)return vec3(1.,.818,0.); return hsv(.1667+(k-4.)*.0305);}
// Mirror lines unfold the central group into the lattice.
float fractal(vec2 p,vec4 b,float a,vec4 sizes){
 float n=0.; mat2 m=rot(a);mat2 mi=rot(-a);
 vec2 lo=b.xz, w=b.yw-lo;
 for(int j=0;j<104;j++){
  vec2 v=mi*p, u=(v-lo)/w;
  vec2 k=floor(u);
  float count=min(abs(k.x),20000.)+min(abs(k.y),20000.);
  if(count>.5){
   vec2 folded=lo+w*(1.-abs(mod(u,2.)-1.));
   if(k.x!=0.)v.x=folded.x;
   if(k.y!=0.)v.y=folded.y;
   n+=count;p=m*v;
  }
  vec2 c=2.*step(vec2(0.),p)-1.;vec2 d=p-c;float rr=dot(d,d);
  vec2 rs=mix(sizes.xz,sizes.yw,step(0.,p.x));
  float rad=mix(rs.x,rs.y,step(0.,p.y));
  if(rr>=rad*rad || rad<.0001)break;
  n+=1.;p=c+d*(rad*rad/max(rr,1e-12));
 }
 return n;
}
float lengthAnim(float f){
 if(f<19.)return 169.7;
 if(f<24.)return mix(169.7,110.7,E(19.,24.,f));
 if(f<26.)return f<25.?mix(110.7,87.,f-24.):mix(87.,62.8,f-25.);
 return mix(62.8,26.8,E(26.,32.,f));
}
void mainImage(out vec4 fragColor,in vec2 coord){
 float f=mod(iTime,20.)*12.;vec2 pix=(coord/iResolution.xy-.5)*vec2(640.,360.);
 float R=26.8, cam=0., a=0.;vec2 center=vec2(0);vec4 b=vec4(-1e5,1e5,-1e5,1e5), sz=vec4(1);
 if(f<33.){
  R=lengthAnim(f);
  cam=PI*.25*(1.-E(14.,22.,f));
  if(f>=22. && f<32.)cam=-.078+max(f-24.,0.)*.559; 
  if(f>=26.)cam=mix(-.531,0.,E(26.,32.,f)) - PI*.5*(1.-E(26.,32.,f));
  float q=E(9.8,14.5,f);float r=E(10.9,15.8,f);float s=E(15.7,20.,f);
  sz=vec4(q,s, r,E(5.7,10.4,f));
  // At the start the diamond points right, top, left, bottom.
  sz=vec4(s,E(5.7,10.4,f),q,r);
  if(f>=20.)sz=vec4(1);
 }
 if(f>=32. && f<57.){
  b.y=mix(120.,2.,E(32.,35.5,f));
  b.x=-2.-(f<37.?6.56*exp(clamp(1.1*(37.-f),0.,9.)):f<38.?mix(6.56,2.35,f-37.):2.35*(1.-E(38.,39.,f)));
  if(f>=39.)b.x=-2.;
  a=PI*.5*E(40.,50.,f);
  if(f>=48.) b.w=2.+(f<50.?5.4*exp((50.-f)*1.7):5.4*(1.-E(50.,51.2,f)));
 }
 if(f>=57. && f<77.){
  b=vec4(-2.,2.,-1e5,2.);
  a=-.5*PI*(1.-E(57.,62.,f))+.026*E(61.,62.,f)*(1.-E(62.,63.,f));
  if(f>=63.)b.z=-2.-95.*(1.-E(63.,64.,f));
  a+=PI*.5*E(67.,76.,f);
 }
 if(f>=77. && f<132.){
  R=mix(26.8,72.7,E(78.,94.,f));
  b=vec4(-2.,2.,-2.,2.);
  if(f<91.) a=-PI*.5*(1.-E(78.,91.,f));
  else a=.48*sin((f-91.)*.255)*E(91.,95.,f)*(1.-E(117.,122.,f))+.12*sin((f-98.)*.49)*E(104.,109.,f)*(1.-E(116.,122.,f));
  if(f>=124.)a+=.78*E(125.,132.,f);
 }
 if(f>=132. && f<195.){
  b=vec4(-2.,2.,-2.,2.);
  float enter=E(130.,136.,f), leave=E(189.,195.,f);
  center=vec2(1.,-1.)*enter*(1.-leave);
  cam=.7854*enter*(1.-leave);
  a=.035*sin(f*1.1)*E(141.,145.,f)*(1.-E(152.,155.,f));
  float zoom=E(141.,178.5,f)*(1.-E(182.,190.,f));
  float push=E(163.,181.,f)*(1.-E(182.,189.,f));
  R=mix(72.7,120.5,enter)*exp(zoom*3.63+1.32*push);
  R=mix(R,50.1,leave);
  cam+=.15*sin((f-140.)*.66)*E(140.,150.,f)*(1.-E(177.,185.,f));
  cam+=(.52-.18*(f-175.))*E(167.,175.,f)*(1.-E(178.,188.,f));
 }
 if(f>=195. && f<219.){
  R=50.1;b=vec4(-2.,2.,-2.,2.);
  a=PI*.5*E(204.,213.,f);
  float retreat=E(214.,220.,f);b=sign(b)*(2.+retreat*80.);
  cam=.19*E(216.,219.,f);
 }
 if(f>=219.){
  R=50.1;cam=.80*E(219.,229.,f);float shrink=exp(-.5*(f-221.));
  sz=vec4(min(1.,shrink)*(1.-E(228.,231.,f)));
 }
 vec2 p=rot(-cam)*pix/R+center;
 fragColor=vec4(pal(fractal(p,b,a,sz)),1.);
}