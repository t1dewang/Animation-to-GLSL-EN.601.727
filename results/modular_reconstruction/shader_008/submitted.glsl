float tm,lift,up,ang,advance; int shot;
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(0.,max(q.x,max(q.y,q.z)));}
float rb(vec3 p,vec3 b,float r){return box(p,b-r)-r;}
float cy(vec3 p,float r,float h){vec2 q=vec2(length(p.xy)-r,abs(p.z)-h);return length(max(q,0.))+min(max(q.x,q.y),0.);}
float oct(vec2 p){p=abs(p);return max(max(p.x,p.y),(p.x+p.y)*.7071068);}
float ell(vec3 p,vec3 r){return (length(p/r)-1.)*min(r.x,min(r.y,r.z));}
void U(inout vec2 a,float d,float m){if(d<a.x)a=vec2(d,m);}
vec3 along(vec3 p,vec3 a,vec3 b){vec3 v=normalize(b-a),x=normalize(cross(v,vec3(0,0,1))),z=cross(x,v);p-=(a+b)*.5;return vec3(dot(p,x),dot(p,v),dot(p,z));}
void doors(vec3 p,inout vec2 d){
 float side=sign(p.x);vec3 q=vec3(abs(p.x)-3.16,p.y,p.z-2.05);
 U(d,rb(q-vec3(.24,2.45,-.08),vec3(.235,2.46,.16),.016),2.);
 U(d,rb(vec3(p.x,p.y-4.79,p.z-1.97),vec3(3.64,.18,.16),.017),2.);
 q.xz=rot(ang)*q.xz; q.x+=1.575;
 float leaf=rb(q-vec3(0,2.31,0),vec3(1.572,2.30,.088),.012);
 vec3 v=vec3(abs(q.x)-.77,abs(q.y-2.38)-1.13,q.z);
 float inset=box(v,vec3(.515,.925,.15));
 U(d,max(leaf,-inset),2.);
 U(d,rb(v,vec3(.508,.917,.043),.014),3.);
 U(d,rb(v,vec3(.444,.85,.061),.016),2.);
 U(d,box(vec3(abs(p.x)-10.,p.y-4.,p.z-1.90),vec3(6.43,4.,.12)),1.);
 U(d,box(vec3(p.x,p.y-6.35,p.z-1.90),vec3(11.,1.44,.12)),1.);
}
void feet(vec3 p,inout vec2 d){
 vec3 f=p-vec3(1.10,.00,.48);
 vec3 toe=f-vec3(0,.15,.46);float tp=max(abs(toe.x)-(.24-.050*clamp(toe.z+.2,0.,.85)),abs(toe.z)-.48);
 float hy=.47-.58*(toe.z+.48);tp=max(tp,max(-f.y,(f.y-hy)*.86));U(d,tp-.005,4.);
 vec3 ff=f-vec3(0,0,-.12);float j=abs(ff.x)-.53;
 float wing=max(abs(ff.z)-(.255-.14*max(j,0.)),abs(j)-.52);wing=max(wing,max(-p.y,(p.y-(.34-.26*abs(j/.52)-.27*abs(ff.z)))*.85));U(d,wing-.009,4.);
 U(d,rb(f-vec3(0,.27,.01),vec3(.285,.27,.36),.075),4.);
 vec3 a=vec3(1.10,.40,.48),b=vec3(.99,1.35,.24);
 vec3 s=along(p,a,b);float len=length(b-a);
 U(d,rb(s,vec3(.279,len*.5,.255),.035),4.);
 U(d,rb(s-vec3(0,-.32,.024),vec3(.287,.105,.256),.023),4.);
 U(d,rb(s-vec3(0,.38,.003),vec3(.26,.115,.225),.024),4.);
 vec3 knee=vec3(.945,1.52+.31*lift,-.005-.24*lift);
 vec3 r=along(p,b,knee);float le=length(knee-b)*.5;
 U(d,rb(r-vec3(.0,0,-.025),vec3(.183,le,.115),.017),6.);
 U(d,rb(vec3(abs(r.x)-.102,r.y,r.z-.07),vec3(.065,le,.086),.012),7.);
 vec3 k=p-knee;U(d,rb(k,vec3(.28,.095,.23),.016),5.);
 U(d,cy(vec3(abs(k.x)-.107,k.z,k.y-.13),.087,.14),4.);
}
void pelvis(vec3 p,inout vec2 d){
 vec3 h=p-vec3(0,2.015+.365*lift,-.055-.23*lift);
 U(d,cy(h.yzx,.312,.55),4.);
 U(d,cy(h.yzx,.228,.99),5.);
 for(int i=0;i<4;i++) U(d,cy(vec3(h.y,h.z,abs(h.x)-(.54+.057*float(i))),.27+.011*float(i),.021),6.);
 U(d,cy(vec3(h.y,h.z,abs(h.x)-1.005),.317,.245),4.);
 U(d,cy(vec3(h.y,h.z,abs(h.x)-1.245),.29,.012),4.);
 vec3 r=h-vec3(0,.39,0);U(d,rb(r,vec3(.50,.255,.34),.035),6.);
 for(int i=0;i<6;i++) U(d,rb(r-vec3(0,-.144+.068*float(i),0),vec3(.52,.018,.36),.016),6.);
}
void chest(vec3 p,inout vec2 d){
 vec3 q=p-vec3(0,3.02+.34*lift,-.05-.22*lift); q.yz=rot(-.38*up)*q.yz;
 // driver's dark composite shell across the upper half
 vec3 c=q-vec3(0,.44,-.075);float canopy=rb(c,vec3(.99,.43,.80),.29);
 canopy=max(canopy,(abs(c.x)-(.99-.35*max(c.y,0.)))*.96);
 canopy=max(canopy,(c.z-.75+.42*max(c.y,0.))*.90);
 canopy=max(canopy,(c.y-.435+.15*c.x*c.x+.24*c.z*c.z)*.90);
 U(d,max(canopy,.165-q.y),8.);
 vec3 a=q-vec3(0,-.105,0);
 float hull=rb(a,vec3(1.05,.435,.82),.29);
 hull=max(hull,(abs(a.x)-(.88+.45*(a.y+.39)))*.91);
 hull=max(hull,(a.z-.79-.46*a.y)*.90);
 U(d,hull,4.);
 // Dark transverse inlet with an integrated metal grille
 vec3 g=q;g.z-=.815+.39*(g.y+.01)-.31*max(abs(g.x)-.55,0.);
 float wid=.72+.30*(g.y+.1);
 U(d,rb(g-vec3(0,.137,0),vec3(wid,.198,.058),.032),6.);
 for(int i=0;i<5;i++){
  float j=float(i);float y=-.043+j*.085;
  U(d,rb(g-vec3(0,y,.045),vec3(.65+.037*j,.020+(i==4?.035:0.),.022),.008),7.);
 }
 U(d,rb(vec3(abs(g.x)-(.447+.27*g.y),g.y-.127,g.z-.048),vec3(.034,.19,.024),.009),7.);
 vec3 w=vec3(abs(q.x),q.y,q.z);
 U(d,cy(vec3(w.y+.015,w.z+.045,w.x-1.19),.244,.49),4.);
 vec3 wi=w-vec3(1.32,.245,-.04);wi.y+=.18*wi.x;
 U(d,rb(wi,vec3(.55,.066-.066*wi.x,.30),.017),4.);
}
void pods(vec3 p,inout vec2 d){
 vec3 q=vec3(abs(p.x)-(1.72-.045*lift),p.y-(2.67+.37*lift+.11*up),p.z-(-.16-.22*lift));
 q.yz=rot(.34*up-.025)*q.yz;
 float rad=.397-.024*smoothstep(-.55,.4,q.z);
 U(d,cy(q,rad,.53),4.);
 float ring=max(length(q.xy)-(.395-.25*(q.z-.45)),abs(q.z-.527)-.10);
 U(d,ring*.96,7.);
 U(d,cy(q-vec3(0,0,.625),.291,.020),9.);
 vec3 w=q;w.xy=rot(-.40)*w.xy;w.x=abs(w.x);
 float rib=abs(mod(w.z+.043,.116)-.058);
 U(d,max(abs(w.z+.065)-.44,rb(vec3(w.x-.124,w.y+.326,rib),vec3(.114,.086,.047),.013)),6.);
 vec3 fin=q-vec3(0,.358,.45);U(d,rb(fin,vec3(.074,.072,.19),.016),7.);
 // Four dark optical apertures and their collars
 vec3 b=q;b.x=abs(b.x)-.125;b.y=abs(b.y+.048)-.084;
 float len=.107-.051*step(q.y,-.048);
 vec3 bc=b-vec3(0,0,.639+len);
 float tube=max(cy(bc,.083,len),-(length(bc.xy)-.047));
 U(d,tube,10.);U(d,cy(bc+vec3(0,0,.066),.049,len-.023),6.);
}
vec2 scene(vec3 p){
 vec2 d=vec2(p.y,0.);U(d,p.z+7.1,1.);doors(p,d);
 vec3 q=p-vec3(0,0,advance);
 if(abs(q.x)<2.5+d.x && abs(q.z)<1.6+d.x && q.y<4.55+d.x){feet(vec3(abs(q.x),q.yz),d);pelvis(q,d);chest(q,d);pods(q,d);}
 return d;
}
vec3 normal(vec3 p){vec2 e=vec2(.00125,0);return normalize(vec3(scene(p+e.xyy).x-scene(p-e.xyy).x,scene(p+e.yxy).x-scene(p-e.yxy).x,scene(p+e.yyx).x-scene(p-e.yyx).x));}
float shad(vec3 p,vec3 l){float t=.032,s=1.;for(int i=0;i<23;i++){float h=scene(p+l*t).x;s=min(s,10.*h/t);t+=clamp(h,.027,.48);if(s<.025||t>5.)break;}return clamp(s,0.,1.);}
vec3 metal(vec3 n,vec3 rd,vec3 p,float m){
 vec3 r=reflect(rd,n);float hor=exp(-abs(r.y-.20)*2.5);float sky=smoothstep(-.25,.82,r.y);
 float lamp=exp(-11.*pow(abs(r.y-.49+(.22*r.x)),2.)-3.1*pow(r.x-.62,2.));
 float lamp2=exp(-170.*pow(r.y-.63+.18*r.x,2.)-5.*pow(r.x+.45,2.));
 float blk=1.-.91*exp(-pow((r.y-.16)*9.,2.)-2.7*pow(r.x+.22,2.));
 float v=(.058+.14*sky+.105*hor+.31*lamp+.135*lamp2)*blk;
 if(m==7.)v=v*1.20+.060;
 if(m==9.)v=v*.65+.028;
 if(m==10.)v=v*.22+.011;
 if(m==6.)v=v*.30;
 return vec3(.94,.945,1.04)*v;
}
vec3 shade(vec3 p,vec3 n,vec3 rd,float m,vec2 uv){
 vec3 key=normalize(vec3(4.5,6.,advance+5.4)-p),fill=normalize(vec3(-4.,4.,3.));
 float dif=max(0.,dot(n,key)),fd=max(0.,dot(n,fill));
 if(m>=4.){
  if(m==8.){
   vec3 c=p-vec3(0,3.02+.34*lift,advance-.05-.22*lift);c.yz=rot(-.13*up)*c.yz;
   vec2 w=vec2(c.x+c.z*.53,c.y*.82-c.z*.8);w=rot(.60)*w*137.;
   float v=sin(w.x)*sin(w.y),f=sin(w.x*.5+w.y*.5)*.5+.5;
   float pat=.39+.41*smoothstep(-.45,.5,v)+.20*f;
   vec3 r=reflect(rd,n);float hi=pow(max(dot(r,key),0.),9.);
   return vec3(.15,.134,.135)*pat*(.48+.45*dif+.63*hi);
  }
  vec3 col=metal(n,rd,p,m);float rim=pow(1.-max(dot(n,-rd),0.),5.);
  float face= m==4.? .093 : (m==7.? .132:.019);
  col+=vec3(.99,.98,1.03)*face*(.51+.74*dif+.34*fd);
  col+=.055*rim*(.35+.65*dif);
  if(m==4.){
   float breast=(1.-smoothstep(.74,1.04,abs(p.x)))*smoothstep(2.48+.34*lift,2.62+.34*lift,p.y)*smoothstep(.12,.42,p.z-advance+.22*lift);
   col=mix(col,vec3(.304,.298,.324)*(.79+.36*dif+.18*fd),breast*.88);
   if(p.y<1.42)col=mix(col,vec3(.33,.323,.35)*(.49+.43*dif+.20*fd),.70);
  }
  return col;
 }
 bool outer=p.z>1.65;float sh=(m==0. || (m==1.&&outer))?shad(p+n*.013,key):1.;
 float amb=1.;
 if(m==0.){
  vec2 f=vec2(abs(p.x)-1.1,p.z-advance-.58);
  amb=1.-.78*exp(-4.2*f.x*f.x-2.8*f.y*f.y)-.12*exp(-.5*dot(f,f));
 }
 float lum=0.;
 if(m==0.)lum=(.085+.088*dif*sh)*amb*(outer?1.29:.77);
 if(m==1.)lum=outer?(.125+.34*dif*sh)*( .55+.45*exp(-.017*dot(p.xy-vec2(3.,3.),p.xy-vec2(3.,3.)))):(.094+.060*dif);
 if(m==2. || m==3.) lum=(m==2.?.081:.061)+.053*dif+.019*fd;
 vec3 col=lum*vec3(1.045,.99,1.025);
 if(m==1. && !outer){
  vec2 q=vec2(p.x,p.y-4.03);float r=oct(q);float emblem=max(step(1.49,r)*(1.-step(1.90,r)),max(step(1.07,r)*(1.-step(1.44,r)),step(.59,r)*(1.-step(1.00,r))));
  emblem*=1.-step(.53,q.x)*(1.-step(.20,abs(q.y)))*(1.-step(1.07,r));
  col=mix(col,vec3(.133,.153,.17)*(.84+.16*dif),emblem*.72);
 }
 return col;
}
void mainImage(out vec4 fragColor,in vec2 fc){
 tm=mod(iTime,37.); shot=tm<12.?0:(tm<25.?1:(tm<29.?2:3));
 float st=shot==0?0.:(shot==1?12.:(shot==2?25.:29.));float en=shot==0?12.:(shot==1?25.:(shot==2?29.:37.));
 float fade=clamp((tm-st)/.32,0.,1.)*clamp((en-tm)/.36,0.,1.);
 if(fade<.001){fragColor=vec4(0,0,0,1);return;}
 lift=shot==0?smoothstep(7.10,7.68,tm):1.-smoothstep(33.16,34.03,tm);
 up=shot==0?smoothstep(8.65,9.47,tm):1.-smoothstep(31.37,32.43,tm);
 ang=1.70*smoothstep(.68,3.42,tm);
 advance=0.;vec3 ro,ta;float focal=1.52;
 if(shot==0){ro=vec3(-.075,2.19,9.0);ta=vec3(-.075,2.19,0.);}
 else if(shot==1){
  float a=tm-12.;float az=-.15*cos(a*.80);float elev=mix(3.93,1.43,smoothstep(0.,12.8,a));
  advance=4.55*smoothstep(3.2,7.65,a);
  ro=vec3(4.85*sin(az),elev,advance+4.85*cos(az));ta=vec3(0,2.93,advance+.1);focal=1.61;
 }else if(shot==2){advance=4.55;ro=vec3(-3.55,4.43,advance+4.9);ta=vec3(-.09,2.99,advance+.18);focal=1.52;}
 else {advance=4.55;ro=vec3(3.28,2.55,advance+8.30);ta=vec3(0,2.23,advance);focal=1.59;}
 vec2 uv=(fc-.5*iResolution.xy)/iResolution.y;
 vec3 w=normalize(ta-ro),u=normalize(cross(w,vec3(0,1,0))),v=cross(u,w);
 vec3 rd=normalize(w*focal+uv.x*u+uv.y*v);
 float t=.025;vec2 h;for(int i=0;i<132;i++){h=scene(ro+t*rd);if(h.x<.00115+t*.00014||t>35.)break;t+=max(.001,h.x*.89);}
 vec3 p=ro+t*rd;vec3 col=t<35.?shade(p,normal(p),rd,h.y,uv):vec3(.075);
 float vig=1.-.40*pow(length(uv*vec2(.97,1.16)),1.9);col*=vig*fade;
 fragColor=vec4(col,1.);
}