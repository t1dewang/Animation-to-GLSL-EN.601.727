float aa(float d){return 1.-smoothstep(-.65,.65,d);}
float capsule(vec2 p, float y, vec2 span){float cx=clamp(p.x,span.x+13.5,span.y-13.5);return length(p-vec2(cx,y))-13.5;}
vec3 cloud(vec3 col,vec2 p,float y,vec2 top, vec2 bot,float neck){
 float off=abs(p.y-y-22.5);
 float xc=abs(p.x-neck)-15.8;
 float d3=xc<0. ? 8.5-length(vec2(xc,max(off-.5,0.))) : length(vec2(xc,max(9.-off,0.)));
 d3=max(d3,off-17.);
 float d=min(min(capsule(p,y,top),capsule(p,y+45.,bot)),d3);
 vec3 cream=vec3(1.,.876,.588);
 col+=vec3(.65,.65,.28)*(.12*exp(-max(d,0.)*.24)+.037*exp(-max(d,0.)*.095));
 vec3 fill=mix(vec3(.204,.354,.354),vec3(.058,.174,.184),smoothstep(y-1.,y+58.,p.y));
 fill+=vec3(.06,.101,.078)*exp(min(d,0.)*.23);
 col=mix(col,fill,aa(d));
 col=mix(col,cream,aa(abs(d)-.86));
 return col;
}
float interp(float t,float a[13]){
 float f=clamp(t,0.,11.9999); int k=int(f); f=fract(f);
 float l=a[k],r=a[k+1],m=(r-a[max(k-1,0)])*.5,n=(a[min(k+2,12)]-l)*.5;
 if(k==0)m=r-l; if(k==11)n=r-l;
 return mix(l,r,f*f*(3.-2.*f))+f*(1.-f)*(m*(1.-f)-n*f);
}
float drift(float t,float a[13],float sp,float ph){
 if(t<12.)return interp(t,a);
 return a[12]+18.*(t-12.)+17.5*(sin(sp*t+ph)-sin(sp*12.+ph));
}
float gridStroke(float d,float w){return .62*exp(-pow(d/(.75*w),2.))+.34*exp(-d/(1.67*w))+.095*exp(-d/(3.5*w));}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 p=vec2(fragCoord.x,iResolution.y-fragCoord.y)*(360./iResolution.y);p.x+=320.-iResolution.x*180./iResolution.y;
 float t=iTime, y=p.y;
 vec3 col=vec3(.034,.129,.15);
 col+=vec3(.035,.35,.276)*smoothstep(177.,221.,y);
 vec2 sp=p-vec2(185.,110.);
 float sr=length(sp);
 col+=vec3(.46,.224,.073)*exp(-sr*sr/(2.*46.*46.));
 float q=fract((y-84.3-36.55*t)/11.25+.5)-.5;
 float ss=abs(q)*11.25;
 float wid=3.28-.0565*(y-110.);
 float sun=aa(sr-53.2)*aa(ss-wid)*smoothstep(.38,1.03,wid);
 col=mix(col,mix(vec3(1.,.821,.393),vec3(1.,.411,.175),clamp((y-56.7)/106.4,0.,1.)),sun);
 float dx=419.-(455.-abs(p.x-455.));
 float mountain=73.2+max(0.,.679*dx+.000065*dx*dx-.00000225*dx*dx*dx);
 mountain-=2.1*pow(sin(clamp(dx/274.,0.,1.)*3.141593),2.);
 if(dx>300.)mountain=224.+(dx-300.)*.3;
 float md=(mountain-y)*.84;
 float snow=109.+9.*cos((p.x-390.5+18.*t)*.1111);
 vec3 hill=mix(vec3(0.,.711,.50),vec3(.011,.083,.109),smoothstep(107.,203.,y));
 hill=mix(hill,vec3(.989,.951,.837),aa(y-snow));
 col=mix(col,hill,aa(md));
 col=mix(col,vec3(.99,.953,.847),aa(abs(md)-.68)*(1.-aa(y-snow)));
 float a=drift(t,float[13](49.7,73.2,98.5,124.2,148.2,169.2,187.1,201.,212.,222.5,233.4,246.7,263.5),.49,-1.10);
 float b=drift(t,float[13](170.,180.,190.5,202.,217.,235.2,256.8,281.1,307.,332.8,357.,378.2,396.),.454,2.69);
 float bl=drift(t,float[13](-20.,-11.5,-2.,7.8,20.1,36.6,57.,81.7,108.2,135.,159.5,180.3,197.),.50,2.23);
 float c=drift(t,float[13](412.,432.5,449.5,463.7,475.,485.4,496.,508.,523.,541.,562.,586.,611.8),.44,1.0);
 float cr=drift(t,float[13](573.1,597.6,623.5,650.,674.,695.,709.4,720.7,731.6,742.,753.5,768.,785.5),.49,-1.1);
 float e=drift(t,float[13](507.6,516.5,527.,540.8,559.4,582.5,607.8,635.,661.,684.8,704.,716.,726.5),.50,3.0);
 float f=drift(t,float[13](591.5,605.,622.,642.,664.,689.,715.,741.9,764.4,783.5,799.2,811.6,822.3),.449,3.93);
 float nc=drift(t,float[13](540.5,557.,574.4,591.4,612.3,636.2,662.,689.,711.,727.1,728.,742.,755.5),.48,2.27);
 float aa0=a-39.5;
 float n1=drift(t,float[13](14.,33.4,58.8,84.5,108.4,129.6,147.6,162.1,173.4,184.1,196.5,213.5,229.6),.49,-1.1);
 float wx=mod(p.x-aa0+360.,720.)-360.+aa0;
 col=cloud(col,vec2(wx,y),118.8,vec2(a-79.3-.95*sin(.75*t-1.),a),vec2(bl,b),n1);
 wx=mod(p.x-cr+360.,720.)-360.+cr;
 col=cloud(col,vec2(wx,y),136.8,vec2(c,cr),vec2(e,f),min(nc,cr-20.));
 float h=y-216.8;
 if(h>=0.){
  float k=max(h,.12);
  float u=(p.x-320.)/(.3575*k)-.5;
  float dxg=abs(fract(u+.5)-.5)*(.3575*k);
  float phase=t*4.2+.927;
  float z=448./k+phase;
  float iz=floor(z+.5)-phase;
  float dyg=abs(k-448./max(iz,.1));
  float horizScale=mix(.20,1.15,smoothstep(2.,59.,k));
  float vertScale=mix(.43,1.20,smoothstep(1.,31.,k))*(.82+.48*exp(-abs(p.x-320.)/165.));
  float wy=gridStroke(dyg,horizScale);
  float wxg=gridStroke(dxg,vertScale);
  col=vec3(.013,.069,.083)+vec3(.39,.99,.785)*(wxg+wy*.86);
  col+=vec3(.026,.38,.284)*exp(-h/12.);
 }
 col+=vec3(.88,1.03,.92)*exp(-pow((y-216.8)/3.85,2.));
 col+=vec3(.076,.23,.185)*exp(-abs(y-216.8)/7.);
 fragColor=vec4(col,1.);
}