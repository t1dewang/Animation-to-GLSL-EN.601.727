float sat(float x){return clamp(x,0.,1.);}
float aa(float d,float w){return 1.-smoothstep(-w,w,d);}
vec3 rgb(float r,float g,float b){return vec3(r,g,b)/255.;}
float cap(vec2 p,float x,float y,float h){return length(vec2(max(0.,abs(p.x-x)-h+13.5),p.y-y))-13.5;}
float form(vec2 p,float x,float h,float bx,float bh,float j,float y){
 float dx=abs(p.x-j); float dy=p.y-y-22.5;
 float bridge=max(max(dx-16.2,abs(dy)-12.7),9.-length(vec2(dx-16.2,dy)));
 return min(bridge,min(cap(p,x,y,h),cap(p,bx,y+45.,bh)));
}
vec3 cloud(vec3 c, vec2 p,float d,float y){
 float f=sat((p.y-y+13.5)/72.);
 vec3 body=mix(rgb(53.,92.,91.),rgb(18.,50.,53.),smoothstep(.15,.96,f));
 body+=rgb(15.,25.,23.)*exp(-max(-d,0.)/3.5);
 c+=rgb(51.,55.,33.)*exp(-max(d,0.)/5.4);
 c=mix(c,body,aa(d,.83));
 c=mix(c,rgb(255.,222.,146.),aa(abs(d)-.91,.58));
 return c;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 p=vec2(fragCoord.x/iResolution.x,1.-fragCoord.y/iResolution.y)*vec2(640.,360.);
 float t=iTime, y=p.y;
 vec3 c=rgb(9.,33.,39.);
 float hor=217.4;
 c+=rgb(18.,99.,79.)*exp(-max(0.,hor-y)/16.)*smoothstep(173.,191.,y);
 float rs=length(p-vec2(184.9,109.8));
 c+=rgb(92.,50.,24.)*exp(-pow(rs/72.,2.)*1.35);
 float band=mod(y-78.4-36.*t,11.2);
 float gap=clamp((y-72.)*.114,0.,10.6);
 float gapStart=smoothstep(-.44,.44,band)-smoothstep(10.76,11.64,band);
 float cut=aa(band-gap,.46)*gapStart;
 cut=max(cut,smoothstep(10.76,11.64,band)*smoothstep(70.,79.,y));
 cut=max(cut,smoothstep(152.0,158.0,y));
 float sun=aa(rs-53.0,.65)*(1.-cut);
 c=mix(c,mix(rgb(255.,213.,105.),rgb(255.,117.,52.),sat((y-56.)/104.)),sun);
 float v=max(abs(p.x-455.)-36.2,0.); v=min(v,330.);
 float ridge=72.95+.670*v-.00000192*v*v*v;
 float md=(ridge-y)/sqrt(1.+pow(.670-.00000576*v*v,2.));
 vec3 mt=mix(rgb(0.,191.,137.),rgb(3.,22.,29.),smoothstep(104.,204.,y));
 float snow=108.85-9.05*cos((p.x-418.6)*.11111+1.97*t);
 mt=mix(mt,rgb(252.,242.,213.),aa(y-snow,.53));
 c=mix(c,mt,aa(md,.55));
 c=mix(c,rgb(253.,244.,212.),aa(abs(md)-.63,.55));
 float sw=sin(.45*(t-1.93))+sin(.45*1.93);
 float ca=9.75+18.15*t+17.46*sw;
 float cb=72.35+18.72*t-16.65*(sin(.49*(t-1.83))+sin(.49*1.83));
 float ha=39.6+.55*sin(.53*t+.7), hb=97.65+2.35*sin(.35*t-.2);
 float ax=mod(p.x-ca+365.,730.)-365.;
 c=cloud(c, p,form(vec2(ax,y),0.,ha,cb-ca,hb,0.,118.8),118.8);
 float l=411.9+17.45*t-17.6*(sin(.442*(t-5.05))+sin(.442*5.05));
 float r=573.3+18.6*t+17.5*(sin(.442*(t-2.0))+sin(.442*2.0));
 float lb=507.6+18.15*t+20.5*(sin(.48*(t-6.65))+sin(.48*6.65));
 float rb=591.55+19.9*t+14.5*(sin(.50*(t-5.5))+sin(.50*5.5));
 float j=clamp((lb+rb)*.5-9.3+12.*sin(.47*t),l+12.,r-12.);
 float qx=mod(p.x-j+365.,730.)-365.;
 c=cloud(c,p,form(vec2(qx,y),.5*(l+r)-j,.5*(r-l),.5*(lb+rb)-j,.5*(rb-lb),0.,136.8),136.8);
 float D=y-hor;
 if(D>0.){
   float X=p.x-320.;
   float u=X/(.3586*D);
   float n=floor(u)+.5;
   float dx=abs(X-n*.3586*D)*inversesqrt(1.+n*n*.3586*.3586);
   float z=567./(y-204.)+4.2*t-.608;
   float z0=floor(z+.5)-4.2*t+.608;
   float dy=abs(y-(204.+567./max(z0,.03)));
   float gx=aa(dx-.43,.59);
   float gy=aa(dy-.43,.56);
   float glowx=exp(-dx*dx/7.5), glowy=exp(-dy*dy/5.6);
   c=rgb(4.,16.,21.);
   c+=rgb(22.,110.,99.)*(.60*glowx+.63*glowy);
   c+=rgb(76.,218.,185.)*(gx+gy-.46*gx*gy);
   c+=rgb(33.,139.,114.)*exp(-D/17.);
 }
 float hd=abs(D);
 c+=rgb(109.,208.,171.)*exp(-hd/4.4)+rgb(130.,166.,152.)*exp(-hd*hd/4.3);
 fragColor=vec4(clamp(c,0.,1.),1.);
}