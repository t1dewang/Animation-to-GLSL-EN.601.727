const float PI=3.14159265359;
float cover(float d){return 1.0-smoothstep(-0.65,0.65,d);}
float sq(float x){return x*x;}
float phaseDist(float x){return abs(fract(x+.5)-.5);}
vec3 sky(vec2 p){
 vec3 c=vec3(9.,34.,40.)/255.;
 float d=length(p-vec2(185.,110.));
 c+=vec3(.28,.116,.023)*exp(-sq(d/72.));
 c+=vec3(.073,.066,.035)*exp(-sq(d/92.));
 c+=vec3(.015,.25,.18)*exp(-max(217.-p.y,0.)/12.);
 return c;
}
vec3 sun(vec3 c,vec2 p,float t){
 float disk=cover(length(p-vec2(185.,110.))-53.3);
 float width=clamp((p.y-74.5)*.110,0.,11.3);
 float gap=phaseDist((p.y-89.9-36.55*t)/11.25)*11.25;
 float m=mix(1.,smoothstep(-.5,.55,gap-width*.5),smoothstep(75.,80.,p.y));
 vec3 ink=mix(vec3(1.,.822,.396),vec3(1.,.418,.178),clamp((p.y-56.5)/103.,0.,1.));
 return mix(c,ink,disk*m);
}
vec3 mountain(vec3 c,vec2 p,float t){
 float x=max(abs(p.x-455.)-36.2,0.);
 float y=73.0+.667*x-.00000194*x*x*x;
 float d=(y-p.y)*.87;
 float snow=108.8+9.05*cos((p.x+18.*t-390.5)*(1./9.));
 vec3 rock=vec3(.009,.085,.105)+vec3(0.,.626,.402)*(1.-smoothstep(111.,199.,p.y));
 rock=mix(rock,vec3(.989,.95,.834),cover(p.y-snow));
 c=mix(c,rock,cover(d));
 c=mix(c,vec3(1.,.95,.80),.94*cover(abs(d)-.63));
 return c;
}
float travel(float t,float x,float a,float f,float ph){return x+18.*t+a*(sin(f*t+ph)-sin(ph));}
float pill(vec2 p,float l,float r,float y){return length(vec2(p.x-clamp(p.x,l+13.5,r-13.5),p.y-y))-13.5;}
float cloudSDF(vec2 p,float l,float r,float l2,float r2,float nx,float y){
 float a=pill(p,l,r,y),b=pill(p,l2,r2,y+45.);
 float u=abs(p.x-nx), v=abs(p.y-y-22.5);
 float d=0.;
 if(v<9.){
   float edge=15.2-sqrt(max(0.,64.-sq(max(v-1.,0.))));
   d=(u-edge)*sqrt(max(.04,1.-sq(max(v-1.,0.)/8.)));
   if(u>15.2)d=min(a,b);
   else d=min(d,min(a,b));
 } else {
   d=min(a,b);
   if(u<15.2)d=-max(abs(d),.9);
 }
 if(v>20.)d=min(a,b);
 return d;
}
vec3 cloudPaint(vec3 c,vec2 p,float d,float y){
 c+=vec3(.115,.121,.064)*exp(-max(d,0.)/5.);
 vec3 fill=mix(vec3(.215,.371,.370),vec3(.072,.204,.219),clamp((p.y-y+13.5)/72.,0.,1.));
 fill+=vec3(.057,.073,.054)*exp(min(d,0.)/3.5);
 c=mix(c,fill,cover(d));
 return mix(c,vec3(1.,.868,.609),cover(abs(d)-.83));
}
vec3 clouds(vec3 c,vec2 p,float t){
 float a=travel(t,10.,17.5,.46,-.98),b=travel(t,73.,-20.2,.412,-.31);
 float w=39.7+.9*cos(.44*t+.9),v=98.+1.8*sin(.36*t-1.3);
 float x=mod(p.x-a+355.,720.)-355.+a;
 c=cloudPaint(c,p,cloudSDF(vec2(x,p.y),a-w,a+w,b-v,b+v,a,118.75),118.75);
 float l=travel(t,412.,-19.,.43,-1.98),r=travel(t,573.,17.5,.46,-.85);
 float ll=travel(t,507.5,-20.2,.412,-.31),rr=ll+94.+10.*sin(.43*t-1.3);
 float n=travel(t,540.4,8.5,.49,-2.0);
 x=mod(p.x-l+250.,720.)-250.+l;
 return cloudPaint(c,p,cloudSDF(vec2(x,p.y),l,r,ll,rr,n,136.75),136.75);
}
float neon(float d){return .65*exp(-sq(d/.77))+.33*exp(-d/1.9);}
vec3 ground(vec3 c,vec2 p,float t){
 float h=p.y-216.8;
 if(h>0.){
   float z=h+5.;
   float q=(p.x-320.)/(z*.344)+.5;
   float dx=phaseDist(q)*z*.344*inversesqrt(1.+sq((p.x-320.)/z));
   float k=495.;
   float f=k/z+4.2*t-.30;
   float fy=k/(z*z);
   float dy=phaseDist(f)/fy;
   float rays=neon(dx)*(.73+.27*inversesqrt(1.+sq((p.x-320.)/z)));
   float rows=neon(max(dy,phaseDist(f)*2.9));
   float fog=exp(-h/10.);
   c=vec3(.016,.063,.079)+vec3(.023,.119,.106)*fog;
   c+=vec3(.30,.89,.72)*max(rays,rows)+vec3(.20,.48,.39)*min(rays,rows);
 }
 float bl=exp(-abs(h-1.)/4.9),core=exp(-sq((h-1.)/2.30));
 c+=vec3(.19,.43,.37)*bl;
 c=mix(c,vec3(1.,1.,.96),.96*core);
 return c;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 p=vec2(fragCoord.x,iResolution.y-fragCoord.y)*vec2(640.,360.)/iResolution.xy;
 float t=iTime;
 vec3 c=sky(p);c=sun(c,p,t);c=mountain(c,p,t);c=clouds(c,p,t);c=ground(c,p,t);
 fragColor=vec4(clamp(c,0.,1.),1.);
}