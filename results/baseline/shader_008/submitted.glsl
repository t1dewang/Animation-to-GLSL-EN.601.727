float T, lift, arm, doorZ, ang, late, walk, ds, dx, tilt; vec3 eye;
const float PI=3.14159265;
vec2 rot(vec2 x,float a){return mat2(cos(a),sin(a),-sin(a),cos(a))*x;}
float bx(vec3 p,vec3 b){vec3 d=abs(p)-b;return length(max(d,0.))+min(max(d.x,max(d.y,d.z)),0.);}
float b2(vec2 p,vec2 b){vec2 d=abs(p)-b;return length(max(d,0.))+min(max(d.x,d.y),0.);}
float rb(vec3 p,vec3 r,float s){return bx(p,r-s)-s;}
float cy(vec2 p,float l,float r,float h){vec2 d=vec2(length(p)-r,abs(l)-h);return length(max(d,0.))+min(max(d.x,d.y),0.);}
void add(inout vec2 v,float d,float m){if(d<v.x)v=vec2(d,m);}
float cham(vec2 p,vec2 b,float c){vec2 a=abs(p)-b;return max(max(a.x,a.y),(a.x+a.y+c)*.7071);}
vec3 seg(vec3 p,vec3 a,vec3 b){vec3 n=normalize(b-a);vec3 u=normalize(cross(n,vec3(0,0,1)));vec3 v=cross(u,n);p-=(a+b)*.5;return vec3(dot(p,u),dot(p,n),dot(p,v));}
float blade(vec3 p,float width,float len,float h){float k=clamp((p.z+len)/(2.*len),0.,1.);return max(max(abs(p.z)-len,abs(p.x)-width*(1.-.36*k)),max(-p.y,(p.y-h*(1.-.8*pow(k,1.25)))*.87));}
vec2 robot(vec3 p){vec2 v=vec2(10.,0.);vec3 q=p; q.y-=lift; float x=abs(q.x); float y=q.y; float z=q.z;
 if(y>2.10 && y<3.91){
 float u=clamp((y-2.31)/.75,0.,1.); float w=.73+.25*pow(u,.45); float d=.87+.15*u;
 float shell=cham(vec2(q.x,z+.105),vec2(w,d),.41+.02*u);
 float hull=max(shell,max(y-3.085,2.30-y));
 hull=max(hull,(2.33-y)+.085*pow(abs(z+.1),2.)+.037*x*x);
 float nose= z-(.81+.15*u-.54*max(x-.59,0.));
 float bottom=(2.345-y)+.086*pow(abs(z+.10),2.)+.057*x*x;
 hull=max(hull,nose*.89); hull=max(hull,bottom); hull+=.042*pow(clamp(1.-abs(nose*.89-bottom)/.125,0.,1.),2.);
 add(v,hull*.79,1.);
 float ca=clamp((y-3.02)/.58,0.,1.);
 float cap=cham(vec2(q.x,z+.11),vec2(.965-.159*pow(ca,2.35),1.025-.23*pow(ca,1.75)),.44-.035*ca);
 cap=max(cap,(y-3.654)+.217*pow(abs(z+.22),2.)+.134*x*x);
 add(v,max(cap,3.01-y)*.80,2.);
 // recessed front grille and its silver slats
 float gv=z-(.803+.183*u-.65*max(x-.565,0.));
 if(z>.44){
 float gy=y-2.908; float gw=.802+.17*gy;
 float back=max(max(abs(gv+.011)-.019,abs(gy)-.176),x-gw);
 add(v,back*.78,3.);
 float bar=abs(mod(gy+.204,.104)-.052)-.020;
 bar=min(bar,abs(gy-.157)-.025);bar=min(bar,abs(gy+.154)-.025);
 bar=min(bar,abs(x-(.50-.22*gy))-.047);
 add(v,max(max(abs(gv-.018)-.025,max(abs(gy)-.183,x-gw-.014)),bar)*.78,4.);
 }
 }
 if(y>2.08 && y<3.6){
 vec3 a=vec3(x-(1.54-.055*arm),y-2.48-arm*.022,z-.11);
 a.yz=rot(a.yz,tilt);
 // cylindrical motor nacelles with a polished bevel and inset face
 float rr=length(a.xy);float pr=.408-.108*clamp((a.z-.39)/.254,0.,1.)-.09*smoothstep(-.36,-.63,a.z);
 float pod=max(rr-pr,max(a.z-.643,-a.z-.63));add(v,pod*.85,5.);
 add(v,cy(a.xy,a.z-.646,.295,.018),6.);
 vec3 g=a;g.x=abs(g.x)-.119;
 float lower=step(a.y,-.083); g.y-=mix(-.018,-.179,lower);
 float e=mix(.254,.11,lower);float sz=mix(.079,.083,lower);
 float gd=cy(g.xy,g.z-(.642+e*.5),sz,e*.5);
 gd=max(gd,-cy(g.xy,g.z-(.642+e),sz*.61,.039)); add(v,gd,7.);
 add(v,cy(g.xy,g.z-(.603+e),sz*.59,.002),8.);
 float theta=atan(a.y,a.x);float fin=max(abs(mod(theta+.073,.146)-.073)-.047,max(a.y+.235,max(abs(a.z+.05)-.46,abs(rr-.401)-.032)));add(v,fin*.39,7.);
 add(v,max(bx(a-vec3(0,.333,.416),vec3(.086,.078,.19)),(abs(a.x)-.078+(a.z-.43)*.25)*.93),4.);
 add(v,cy(vec2(y-2.68-arm*.21,z+.14),x-1.03,.235,.44),5.);
 add(v,rb(vec3(x-1.20,y-(3.01-.24*(x-.84)),z+.18),vec3(.49,.056,.235),.018)*.92,4.);
 }
 if(y>1.56 && y<2.59){
 float by=y-2.32;
 float folds=abs(mod(by+.017,.059)-.0295);
 add(v,rb(vec3(q.x,by+.05,z+.10),vec3(.487-.65*folds,.235,.44-.55*folds),.027),7.);
 add(v,cy(vec2(y-1.86,z+.075),q.x,.286,.481),11.);
 float rr=length(vec2(y-1.86,z+.075));
 add(v,cy(vec2(y-1.86,z+.075),x-.856,.318,.207),12.);
 for(int i=0;i<3;i++){float a=.500+float(i)*.045;add(v,max(abs(rr-.273)-.027,abs(x-a)-.019),7.);}
 }
 if(p.y<2.26+lift){
 float s=sign(p.x); vec3 j=p;j.x=abs(j.x); float gait=walk*sin(T*6.2+s*1.57); float zz=gait*.27;
 vec3 ankle=vec3(1.024,.40,.42+zz);vec3 knee=vec3(.833,1.44+lift,-.01+zz*.18);
 float h=length(knee-ankle)*.5;
 vec3 k=seg(j,ankle,knee);
 vec3 r=k;r.x=abs(k.x)-.093;
 add(v,rb(r,vec3(.067,h+.01,.100),.010),9.);
 float edge=mix(.221,.265,clamp(-k.y+.35,0.,1.));
 add(v,rb(vec3(k.x,k.y+h-.42,k.z-.021),vec3(edge,.369,.170),.030),10.);
 add(v,rb(vec3(k.x,k.y+h-.077,k.z-.020),vec3(.249,.110,.183),.023),4.);
 add(v,rb(j-knee,vec3(.247,.083,.176),.023),7.);
 vec3 jp=j-knee; jp.x=abs(jp.x)-.103;
 add(v,cy(jp.xz,jp.y-.166,.090,.163),5.);
 add(v,rb(j-knee-vec3(0,.08,-.16),vec3(.259,.25,.051),.016),10.);
 float fy=max(0.,abs(gait)-.52)*.23;
 vec3 f=j-vec3(1.025,fy,.42+zz);
 vec3 ff=f; ff.z-=.31; add(v,blade(ff,.291,.507,.46),10.);
 for(int i=0;i<2;i++){float s2=float(i)*2.-1.;vec3 a=f; a.x-=s2*.434;a.z+=.12; a.xz=rot(a.xz,s2*.99);add(v,blade(a,.254,.503,.389),10.);}
 add(v,rb(f-vec3(0,.184,-.077),vec3(.253,.18,.28),.058),6.);
 }
 return v;
}
vec3 doorLocal(vec3 p){p.x-=dx; p.xy/=ds;vec2 a=rot(vec2(abs(p.x)-3.,(p.z-doorZ)/ds),ang);return vec3(a.x+1.499,p.y-2.26,a.y);}
float panel(vec3 q){return b2(vec2(abs(q.x)-.747,abs(q.y-.28)-1.145),vec2(.49,.936));}
vec2 room(vec3 p){vec2 v=vec2(p.y,20.);add(v,p.z+5.35,21.);
 float wall=abs(p.z-doorZ)-.14;float hole=min(3.*ds-abs(p.x-dx),4.52*ds-p.y);
 add(v,max(wall,hole),22.);
 add(v,bx(vec3(abs(p.x-dx)-3.03*ds,p.y-2.26*ds,p.z-doorZ),vec3(.19*ds,2.26*ds,.225)),23.);
 add(v,bx(p-vec3(dx,4.53*ds,doorZ),vec3(3.23*ds,.161*ds,.225)),23.);
 vec3 q=doorLocal(p);
 float d=bx(q,vec3(1.493,2.255,.094));
 float outline=panel(q);
 if(abs(q.z)>.037 && d<.18){float gro=max(abs(outline+.036)-.050,.051-abs(q.z));d=max(d,-gro);}
 add(v,d*ds,24.);
 return v;
}
vec2 scene(vec3 p){vec2 v=room(p);if(abs(p.x)<2.30 && p.y<4.45 && p.y>-.1 && abs(p.z)<1.7){vec2 r=robot(p); if(r.x<v.x)v=r;}else{float d=bx(p-vec3(0,2.175,0),vec3(2.28,2.275,1.68));add(v,max(d,.058),0.);}return v;}
vec3 norm(vec3 p,float m){vec2 e=vec2(.0016,0.);if(m<15.)return normalize(vec3(robot(p+e.xyy).x-robot(p-e.xyy).x,robot(p+e.yxy).x-robot(p-e.yxy).x,robot(p+e.yyx).x-robot(p-e.yyx).x));return normalize(vec3(room(p+e.xyy).x-room(p-e.xyy).x,room(p+e.yxy).x-room(p-e.yxy).x,room(p+e.yyx).x-room(p-e.yyx).x));}
float soft(vec3 p,vec3 l,float ma){float s=1.,h=.055;for(int j=0;j<30;j++){vec2 v=scene(p+l*h);float d=v.x;s=min(s,11.*d/h);h+=clamp(d,.036,.48);if(s<.018||h>ma)break;}return clamp(s,0.,1.);}
float oct(vec2 p){p=abs(p);return max(max(p.x,p.y),(p.x+p.y)*.707107);}
vec3 paint(vec3 p,vec3 n,vec3 rd,float m){
 vec3 l=normalize(vec3(3.7,6.2,4.0)-p*.45); float li=max(dot(l,n),0.);vec3 refl=reflect(rd,n);
 float sh=1.;vec3 col=vec3(0.);
 if(m>=20.){
  if(m<20.5){
   float sd=soft(p+n*.025,normalize(vec3(2.7,5.,2.7)),7.);
   float feet=exp(-4.*pow(length(vec2((abs(p.x)-1.)*1.42,p.z-.46)),2.));
   float occ=1.-.28*exp(-pow(length((p.xz-vec2(-.50,-.5))*vec2(.49,.73)),2.))-.26*feet;
   float back=1.-.39*exp(-max(p.z+5.34,0.)*7.);
   float glow=exp(-.023*dot(p.xz-vec2(2.,1.4),p.xz-vec2(2.,1.4)));
   col=mix(vec3(.09,.081,.084),vec3(.173,.151,.157),glow)*(.65+.35*smoothstep(.02,1.,sd))*occ*back*(.88+.45*late);
  }else if(m<22.5){
   float gra=exp(-.055*dot(p.xy-vec2(3.,4.4),p.xy-vec2(3.,4.4)));
   if(m<21.5){
    col=mix(vec3(.085,.076,.076),vec3(.171,.154,.153),gra);
    vec2 ep=(p.xy-vec2(.01,3.07));float o=oct(ep);
    float logo=max(step(1.32,o)*step(o,1.63),step(.93,o)*step(o,1.27));
    logo=max(logo,step(.53,o)*step(o,.895)*(1.-step(.32,ep.x)*step(abs(ep.y),.17)));
    col=mix(col,vec3(.133,.145,.153),logo*.87);
    col*=.55+.45*smoothstep(0.,.24,p.y);
   }else{
    float sd=late>.1?soft(p+n*.025,normalize(vec3(3.,5.,4.)),6.):1.;
    col=mix(vec3(.133,.116,.121),vec3(.532,.478,.482),gra)*(.64+.36*sd)*(.65+.35*late);
   }
  }else{
   float spec=pow(max(dot(normalize(l-rd),n),0.),18.);
   float sheen=exp(-.32*dot(p.xy-vec2(1.3,3.4),p.xy-vec2(1.3,3.4)));
   float side=smoothstep(.92,1.8,ang)*step(p.x,dx);
   col=vec3(.077,.067,.075)*(.76+.65*li+.53*spec+.54*sheen+.36*side);
   if(m>23.5){float d=panel(doorLocal(p));col*=.92+.08*smoothstep(-.04,.04,d);col*=1.-.57*exp(-abs(d+.035)*67.);col+=vec3(.040,.035,.040)*exp(-abs(d+.089)*105.);}
   col*=.55+.45*smoothstep(0.,.45,p.y);
  }
  return col;
 }
 float ao=1.; for(int i=1;i<=3;i++){float h=float(i)*.065;ao-=max(h-robot(p+n*h).x,0.)*(.85-.18*float(i));}
 float env=.44+.32*n.y+.08*n.z;
 float edge=pow(1.-max(dot(n,-rd),0.),3.);
 float sp=pow(max(dot(refl,normalize(vec3(.62,.83,.37))),0.),28.);
 float sp2=pow(max(dot(refl,normalize(vec3(-.83,.41,.37))),0.),38.);
 float bands=smoothstep(-.08,.20,refl.y)*.26+.68*exp(-pow((refl.y-.51-.13*refl.x)*9.,2.));
 if(m<1.5){float sheen=exp(-pow((p.y-lift-2.58+.24*n.x)*2.8,2.));col=vec3(.276,.273,.294)*(.58+.43*li+.21*n.y+.32*sheen)+.082*sp+.16*sp2-.080*pow(abs(n.x),1.6);}
 else if(m<2.5){
   vec2 uv=abs(n.y)>.40?p.xz:(abs(n.x)>.44?p.zy:p.xy);
   float u=(uv.x+uv.y)*109.,v=(uv.x-uv.y)*109.;
   float pat=sin(u)*sin(v);float w=clamp(1.-.21*max(fwidth(u),fwidth(v)),.42,1.);
   col=vec3(.122,.109,.110)*(.70+.37*li)+vec3(.139,.124,.113)*pat*w*(.56+.65*sp+.25*li)+.073*sp+.031*edge;
 }
 else if(m<3.5){col=vec3(.042,.039,.042)+.061*sp+.025*li;}
 else if(m<4.5){col=vec3(.38,.379,.414)*(.66+.47*li)+.36*sp+.30*sp2+.11*bands;}
 else if(m<5.5){float strip=.62*exp(-pow((refl.x-.49+.31*refl.y)*5.4,2.))*(.38+.62*smoothstep(-.72,.39,refl.y));float ve=exp(-pow((refl.x+.58-.25*refl.y)*6.,2.))*.35*smoothstep(-.85,.65,refl.y);col=vec3(.196,.194,.215)*(.50+.72*li)+vec3(.66,.67,.74)*(bands*.67+strip+ve+sp*.25+sp2*.38)+.041*edge;}
 else if(m<6.5){col=vec3(.233,.231,.249)*(.54+.51*li)+.11*bands+.13*sp;}
 else if(m<7.5){col=vec3(.059,.052,.055)*(.59+.60*li)+.073*bands+.076*sp2;}
 else if(m<8.5){col=vec3(.013,.011,.012);}
 else if(m<9.5){col=vec3(.54,.486,.485)*(.56+.55*li)+.26*bands+.26*sp;}
 else {col=vec3(.323,.326,.357)*(.65+.53*li)+.15*sp+.16*sp2+.025*edge;}
 return col*clamp(ao,.48,1.)*(.87+.13*late);
}
void mainImage(out vec4 C,in vec2 F){
 T=mod(iTime,37.);float fade=smoothstep(0.,.40,T)*(1.-smoothstep(36.56,37.10,T));
 if(abs(T-12.)<.034 || abs(T-25.)<.034 || abs(T-29.)<.034 || fade<.001){C=vec4(0,0,0,1);return;}
 vec2 uv=(F-iResolution.xy*.5)/iResolution.y;
 float stand=smoothstep(7.32,8.17,T)*(1.-smoothstep(33.15,34.25,T));lift=.307*stand-.053;
 arm=stand*(.60+.40*smoothstep(8.95,9.68,T));
 tilt=.13*arm-.073;
 ang=1.91*smoothstep(.88,3.22,T); ang+=.19*smoothstep(1.40,2.77,T)*(1.-smoothstep(2.8,3.8,T));
 late=smoothstep(16.15,19.2,T);doorZ=mix(1.35,-4.05,late);walk=smoothstep(15.5,17.,T)*(1.-smoothstep(21.4,23.2,T));
 ds=mix(1.083,.75,late);dx=0.;ang-=.13*late;
 vec3 target=vec3(-.068,1.98,0.);eye=vec3(-.068,2.43,8.55);float focal=1.646;
 if(T>12.){
   float az=-.133*cos((T-12.3)*.83); float pitch=mix(.240,-.204,smoothstep(12.5,24.5,T));
   target=vec3(.006,mix(2.65,2.83,smoothstep(12.5,24.5,T)),.11);eye=target+vec3(sin(az)*4.98,pitch*4.98,cos(az)*4.98);focal=1.60;
   tilt=mix(-.175,-.035,smoothstep(14.,22.,T));
 }
 if(T>25.){target=vec3(-.12,2.57,0.12);eye=target+vec3(-3.55,1.54,4.83);focal=1.55;doorZ=-4.18-.25*smoothstep(26.,28.9,T);tilt=-.143;}
 if(T>29.){target=vec3(.039,2.01,-.10);eye=target+vec3(2.16,.53,7.37);focal=1.61;doorZ=-3.84;dx=.53;tilt=mix(-.10,.07,stand);ang=1.76;ds=.737;}
 vec3 ww=normalize(target-eye), uu=normalize(cross(ww,vec3(0,1,0))), vv=cross(uu,ww);
 vec3 rd=normalize(focal*ww+uv.x*uu+uv.y*vv);float t=.002; vec2 v;
 for(int i=0;i<160;i++){v=scene(eye+rd*t);if(v.x<.00145 || t>35.)break;t+=max(.001,v.x*.86);}
 vec3 p=eye+rd*t; vec3 co=vec3(.04,.038,.044); if(t<35. && v.y>.0){vec3 n=norm(p,v.y);co=paint(p,n,rd,v.y);}
 float vig=1.-.38*pow(length(uv*vec2(.92,1.02)),1.7); vig*=1.-.075*pow(max(abs(uv.x)/.889,abs(uv.y)*2.),13.);
 C=vec4(clamp(co*vig*fade,0.,1.),1.);
}