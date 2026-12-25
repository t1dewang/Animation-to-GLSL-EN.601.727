// Mechanical sentinel. Procedural geometry, materials and camera track.
float T,upH,aimH,walk,phase,angleD,szD,late,walkBlend;
vec2 U(vec2 a,vec2 b){return a.x<b.x?a:b;}
float sat(float x){return clamp(x,0.,1.);}
mat2 R(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
float B(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float B2(vec2 p,vec2 b){vec2 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,q.y),0.);}
float RB(vec3 p,vec3 b,float r){return B(p,b-vec3(r))-r;}
float C(vec3 p,float r,float h){vec2 q=vec2(length(p.xy)-r,abs(p.z)-h);return length(max(q,0.))+min(max(q.x,q.y),0.);}
float RC(vec3 p,float r,float h,float a){return C(p,r-a,h-a)-a;}
float oct(vec2 p,vec2 b,float ch){p=abs(p);return max(max(p.x-b.x,p.y-b.y),(p.x+p.y-b.x-b.y+ch)*.707107);}
float link(vec3 p,vec3 a,vec3 b,vec2 w,float rad){vec3 n=normalize(b-a);vec3 x=normalize(cross(n,vec3(0,0,1)));vec3 z=cross(x,n);p-=.5*(a+b);return RB(vec3(dot(p,x),dot(p,n),dot(p,z)),vec3(w.x,.5*length(b-a),w.y),rad);}
vec3 doorLocal(vec3 p){p.x=2.68-abs(p.x);p.z-=2.05;p.xz=R(-angleD)*p.xz;return p;}
vec2 room(vec3 p){
 vec2 d=vec2(p.y,1.);
 d=U(d,vec2(p.z+5.80,2.));
 float ap=max(max(abs(p.x)-2.69,p.y-4.23),-p.y-.15);
 d=U(d,vec2(max(abs(p.z-2.08)-.18,-ap),3.));
 float trim=B(vec3(abs(p.x)-2.88,p.y-2.17,p.z-2.22),vec3(.205,2.19,.095));
 trim=min(trim,B(p-vec3(0,4.32,2.22),vec3(3.085,.115,.095)));
 d=U(d,vec2(trim,4.));
 vec3 v=doorLocal(p);
 float slab=RB(v-vec3(1.337,2.112,0),vec3(1.34,2.11,.064),.013);
 if(slab<.16){
   vec2 panel=vec2(v.x-(v.x<1.34?.69:1.965), v.y-(v.y<2.34?1.375:3.255));
   float rec=B2(panel,vec2(.407,.83));
   float cut=max(rec, .016-abs(v.z));
   slab=max(slab,-cut);
   float edge=max(B2(panel,vec2(.343,.749)),abs(v.z)-.053);
   edge=max(edge, (B2(panel,vec2(.343,.749))+(.040-abs(v.z))*.74)*.76);
   d=U(d,vec2(edge,5.1));
 }
 return U(d,vec2(slab,5.));
}
vec3 bodyPos(vec3 p){p.z-=walk;p.y-=upH;return p;}
float canopy(vec3 q){
 float yy=sat((q.y-2.76)/.63);
 vec2 bs=vec2(.832-.13*yy,.81-.075*yy);
 float s=oct(q.xz-vec2(0,-.10),bs,.245);
 float top=q.y-3.345+.30*q.x*q.x+.33*pow(abs(q.z+.15),2.0);
 return (max(max(s,top),2.757-q.y)-.008)*.86;
}
vec2 torso(vec3 q){
 vec2 d=vec2(canopy(q),10.);
 float yy=sat((q.y-2.16)/.60);
 float bx=.69+.16*yy+.055*sin(yy*3.14159);
 float bz=.61+.226*yy;
 float z=q.z+.043;
 float bottom=2.135-q.y+.10*q.x*q.x+.115*q.z*q.z;
 float s=max(max(oct(vec2(q.x,z),vec2(bx,bz),.223),bottom),q.y-2.776)-.023;
 s=max(s,(length((q-vec3(0,2.48,-.08))/vec3(.95,.49,1.04))-1.)*.4-.06);
 float ax=abs(q.x);
 float gY=q.y+.12*max(0.,ax-.49);
 float gz=q.z;
 float vent=1.;
 for(int i=0;i<3;i++){
   float hy=2.505+.079*float(i);
   float w=.350-.021*float(i);
   float center=B2(vec2(q.x,gY-hy),vec2(w,.022));
   float outer=B2(vec2(ax-(.487-.012*float(i)),gY-hy+.014),vec2(.121,.022));
   if(i==0)outer+=.011;
   vent=min(vent,min(center,outer));
 }
 s=max(s,-max(vent,.485-gz));
 d=U(d,vec2(s*.81,11.));
 d=U(d,vec2(RB(q-vec3(0,2.58,.503),vec3(.645,.158,.035),.024),12.));
 // Horizontal suspension bellows and transverse gearbox.
 vec3 v=q-vec3(0,2.030,-.11);
 float rib=abs(fract((v.y+.009)/.052)-.5)*.052;
 d=U(d,vec2(RB(v,vec3(.422-.54*rib,.168,.424-.54*rib),.025),13.));
 v=q-vec3(0,1.675,-.114);
 d=U(d,vec2(RC(v.zyx,.277,.450,.032),14.));
 v.x=abs(v.x);
 float ring=cos((v.x-.47)*142.);
 d=U(d,vec2(C(vec3(v.zy,v.x-.51),.247+.012*ring,.108),13.));
 d=U(d,vec2(RC(vec3(v.zy,v.x-.825),.279,.209,.023),14.));
 d=U(d,vec2(RC(vec3(v.zy,v.x-1.030),.212,.015,.010),15.));
 d=U(d,vec2(RC(vec3(v.zy,v.x-1.044),.100,.016,.006),13.));
 return d;
}
vec2 weapon(vec3 q){
 q.x=abs(q.x);
 vec2 d=vec2(100.,0.);
 float x=q.x;
 vec3 arm=q-vec3(1.06,2.325,-.14);
 arm.y+=.235*(arm.x+.1);
 d=U(d,vec2(RB(arm,vec3(.53,.059,.42),.023)*.93,15.));
 d=U(d,vec2(RB(q-vec3(1.04,2.213,-.16),vec3(.48,.192,.353),.031),14.));
 vec3 a=q-vec3(1.418,2.153,-.07);
 a.yz=R(-aimH)*a.yz;
 float rad=length(a.xy);
 float hull=RC(a-vec3(0,0,.172),.342,.471,.065);
 // turned conical nose ring
 float lip=max(max(rad-(.339-.40*(a.z-.581)),a.z-.770),.558-a.z)*.93;
 lip=max(lip,-max(.285-rad,abs(a.x)-max(.003,.096-.55*(a.y-.25))));
 d=U(d,vec2(hull,14.));
 d=U(d,vec2(lip,15.));
 d=U(d,vec2(RC(a-vec3(0,0,.758),.260,.035,.017),16.));
 vec3 feed=a-vec3(-.147,-.263,.074);
 feed.xy=R(.56)*feed.xy;
 float r=abs(fract((feed.z+.01)/.073)-.5)*.073;
 d=U(d,vec2(RB(feed,vec3(.156,.070-.31*r,.406),.014),13.));
 vec3 m=vec3(abs(a.x+.02)-.102, a.y-(a.y<-.091?-.157:-.017),a.z);
 float end=a.y<-.09?.876:.995;
 float tube=RC(m-vec3(0,0,(end+.73)*.5),a.y<-.09?.078:.069,(end-.73)*.5,.012);
 tube=max(tube,-max(length(m.xy)-.040,end-.071-m.z));
 d=U(d,vec2(tube,17.));
 return d;
}
vec2 legs(vec3 p){
 float sg=sign(p.x);p.x=abs(p.x);p.z-=walk;
 float legW=walkBlend*sin(phase+sg*1.5708);
 float footZ=.53+.43*legW;
 float lift=walkBlend*.23*max(0.,cos(phase+sg*1.5708));
 vec3 hip=vec3(.818,1.48+upH,-.138);
 vec3 knee=vec3(.855,1.105+.45*lift, .137+.18*legW);
 vec3 ankle=vec3(.935,.37+lift,footZ);
 vec2 d=vec2(90.,0.);
 d=U(d,vec2(link(p,hip,knee,vec2(.213,.127),.024),13.));
 vec3 e=p;e.x=abs(p.x-.835)+.835;
 d=U(d,vec2(link(e,hip+vec3(.082,.02,.104),knee+vec3(.072,-.015,.098),vec2(.057,.042),.009),18.));
 d=U(d,vec2(link(e,hip+vec3(.106,.045,.045),mix(hip,knee,.37)+vec3(.095,-.033,.061),vec2(.081,.075),.026),14.));
 vec3 bracket=mix(hip,knee,.46);
 d=U(d,vec2(RB(p-bracket,vec3(.220,.029,.166),.009),15.));
 d=U(d,vec2(link(p,knee+vec3(0,.018,-.014),ankle-vec3(0,.023,0),vec2(.235,.213),.035),19.));
 vec3 w=p-mix(ankle,knee,.23);
 w.yz=R(-.36)*w.yz;
 d=U(d,vec2(RB(w-vec3(.001,0,.137),vec3(.236,.004,.108),.002),13.));
 vec3 f=p-vec3(.938,lift,footZ);
 // Three splayed toes taper from the raised heel to the flattened tips.
 float toe=max(max(abs(f.x+.01)-(.227-.18*max(f.z,0.)),abs(f.z-.245)-.377),max(.013-f.y,f.y-(.475-.67*max(f.z+.036,0.))));
 toe=max(toe,(abs(f.x+.01)+.25*f.y)-.252);
 d=U(d,vec2(toe*.83-.011,19.));
 vec3 ff=f;ff.x=abs(f.x);
 ff.xz=R(.23)*ff.xz;
 float toe2=max(max(abs(ff.z+.221)-(.276-.22*ff.x),abs(ff.x-.447)-.414),max(.011-ff.y,ff.y-(.40-.50*ff.x*ff.x-.27*ff.x)));
 toe2=max(toe2,ff.x+.66*abs(ff.z+.24)-.909);
 d=U(d,vec2(toe2*.82-.011,19.));
 return d;
}
vec2 bot(vec3 p){
 float bb=B(p-vec3(0,1.77,walk),vec3(1.9,1.82,1.19));
 if(bb>.18)return vec2(bb+.05,10.);
 vec3 q=bodyPos(p);
 vec2 d=vec2(100.,0.);
 if(q.y>1.28){d=torso(q);if(q.y>1.56 && abs(p.x)>.56)d=U(d,weapon(q));}
 if(p.y<1.78+upH)d=U(d,legs(p));
 return d;
}
vec2 scene(vec3 p){return U(room(p),bot(p));}
vec3 norm(vec3 p){vec2 e=vec2(.0012,-.0012);return normalize(e.xyy*scene(p+e.xyy).x+e.yyx*scene(p+e.yyx).x+e.yxy*scene(p+e.yxy).x+e.xxx*scene(p+e.xxx).x);}
float shadow(vec3 p,vec3 l,float maxD){float t=.025,s=1.;for(int i=0;i<34;i++){float d=scene(p+l*t).x;s=min(s,12.*d/t);t+=clamp(d,.023,.42);if(s<.055||t>maxD)break;}return sat(s);}
float amb(vec3 p,vec3 n){float o=0.;for(int i=1;i<=3;i++){float h=.031*float(i);o+=max(0.,h-scene(p+n*h).x)/(1.+float(i));}return sat(1.-6.*o);}
float ga(float x,float c,float w){return exp(-pow((x-c)/w,2.));}
vec3 metal(vec3 p,vec3 n,vec3 rd,float id){
 vec3 refl=reflect(rd,n);
 vec3 key=normalize(vec3(.63,.97,1.52)-vec3(p.x*.16,(p.y-2.)*.25,0));
 float nd=max(0.,dot(n,key));
 float strip=ga(refl.y,.37,.14)*ga(refl.x,.41,.55)*smoothstep(-.45,.22,refl.z);
 float stripe=ga(refl.y+.24*refl.x,.55,.103)*smoothstep(-.4,.5,refl.z);
 float fill=ga(refl.y,-.30,.43)*smoothstep(-.7,.4,refl.z);
 float rim=pow(1.-sat(dot(-rd,n)),4.);
 float env=.27+.42*nd+.40*strip+.23*fill+.13*rim;
 vec3 c=vec3(.280,.282,.301)*env;
 if(id==10.){
   vec3 q=bodyPos(p);vec2 k=vec2(q.x+q.z*.47, q.y*.82-q.z*.55)*139.;
   float v=sin(k.x+k.y)*sin(k.x-k.y);
   float g=sin((k.x+k.y)*.5)*sin((k.x-k.y)*.5);
   c=vec3(.050,.046,.047)+vec3(.036,.031,.032)*nd;
   c+=(.034*v+.021*g+.040*max(0.,v)*pow(nd,5.))*(.45+.55*nd);
   c+=.021*stripe;
 }else if(id==11.){
   c=vec3(.287,.286,.302)*(.54+.31*nd+.19*fill+.37*strip+.18*stripe);
   vec3 q=bodyPos(p);float gY=q.y+.12*max(0.,abs(q.x)-.49);
   if(q.z>.56&&gY>2.458&&gY<2.795){c*=1.22;c+=.085*stripe+.035*rim;}
   float seam=abs(abs(q.x)-(.646-.23*(q.y-2.28)));
   if(q.y<2.48 && q.y>2.18 && q.z>.47)c*=1.-.42*ga(seam,0.,.004);
 }else if(id==12.||id==13.||id==17.){
   c=vec3(.029,.027,.030)+vec3(.037,.035,.039)*nd+(.071*strip+.072*stripe)*vec3(1.,.98,1.06);
 }else if(id==14.){
   c=vec3(.219,.219,.239)*(.32+.49*nd+.85*fill)+vec3(.58,.58,.65)*strip*.72+vec3(.31,.30,.34)*stripe;
   c*=1.-.75*ga(refl.y,.93,.29);
 }else if(id==15.){
   c=vec3(.270,.272,.296)*(.52+.50*nd+.62*fill)+vec3(.67,.66,.75)*strip*.82+.24*stripe;
 }else if(id==16.){
   c=vec3(.210,.209,.225)*(.53+.42*nd+.20*strip+.16*fill);
 }else if(id==18.){
   c=vec3(.440,.418,.429)*(.48+.41*nd+.60*strip+.35*stripe);
 }else if(id==19.){
   c=vec3(.315,.315,.340)*(.52+.54*nd+.45*strip+.15*fill);
 }
 float l=mix(.69,1.06,smoothstep(3.4,4.04,T));
 if(T>12.)l=1.04+.12*smoothstep(16.9,19.5,T);
 if(T>29.4)l=1.18;
 return c*l*amb(p,n);
}
vec3 background(vec3 p,vec3 n,vec3 rd,float id){
 float sp=exp(-.07*dot(p.xy-vec2(1.6,3.6),p.xy-vec2(1.6,3.6)));
 if(id==2.){
   vec3 c=mix(vec3(.095,.083,.085),vec3(.151,.134,.136),sp);
   vec2 k=p.xy-vec2(.105,3.29);
   float a=oct(k,vec2(1.80,1.61),1.01);
   float b=oct(k,vec2(1.42,1.24),.81);
   float h=oct(k,vec2(.845,.76),.44);
   float symbol=(step(a,0.)*step(0.,b)+step(b+.042,0.)*step(0.,h));
   symbol*=1.-step(-.65,k.y)*step(k.y,.15)*step(.12,k.x)*step(k.x,.86);
   c=mix(c,vec3(.124,.141,.155)*(0.72+.23*sp),sat(symbol)*.91);
   c*=.65+.35*smoothstep(0.,.19,p.y);
   return c;
 }
 if(id==3.){
   vec3 c=mix(vec3(.145,.124,.129),vec3(.534,.480,.487),sp);
   if(T<17.)c*=.60;
   c*=.66+.34*smoothstep(0.,.25,p.y);
   c*=.80+.20*smoothstep(0.,.30,abs(abs(p.x)-2.86));
   return c;
 }
 if(id==1.){
   float r=length((p.xz-vec2(.38,walk-.6))*vec2(.48,.265));
   float v=exp(-r*r*1.35);
   float sh=shadow(p+vec3(0,.014,0),normalize(vec3(.65,1.1,.68)),4.0);
   float foot=1.;
   for(int i=0;i<2;i++){
    float sg=float(i)*2.-1.;
    vec2 a=p.xz-vec2(sg*.938,walk+.56+.43*walkBlend*sin(phase+sg*1.5708));
    foot*=1.-.64*exp(-dot(a*vec2(3.2,2.7),a*vec2(3.2,2.7)));
   }
   vec3 col=mix(vec3(.097,.086,.090),vec3(.169,.151,.154),v);
   if(T>17.)col+=vec3(.079,.069,.072)*smoothstep(-.4,5.,p.z);
   if(T<3.4)col*=.86;
   return col*mix(.53,1.,sh)*foot;
 }
 vec3 v=doorLocal(p);float front=smoothstep(-.4,.8,n.z);
 float light=exp(-.32*pow(v.x-(p.x>0.?1.85:.6),2.)-.33*pow(p.y-3.05,2.));
 vec3 col=vec3(.052,.046,.051)+vec3(.089,.079,.089)*light;
 col*=.63+.37*front;
 col*=.56+.44*smoothstep(0.,.32,p.y);
 if(id==4.)col*=.82;
 if(id>5.)col*=.95;
 if(id==5. && abs(v.z)<.059)col*=.37;
 if(T>17.){
   col*=p.x<0.?1.22:.55;
 }
 return col;
}
void mainImage(out vec4 fragColor,in vec2 fc){
 T=mod(iTime,37.);
 vec2 uv=(fc-.5*iResolution.xy)/iResolution.y;
 angleD=1.063*smoothstep(.54,2.97,T)+.16*smoothstep(3.18,3.88,T);
 upH=.279*smoothstep(7.00,8.07,T)-.326*smoothstep(33.25,34.32,T);
 aimH=-.07-.23*smoothstep(8.45,9.55,T)+.14*smoothstep(25.9,27.64,T)+.20*smoothstep(31.13,32.52,T);
 walk=3.42*smoothstep(16.30,21.42,T);
 phase=(T-16.3)*4.15;
 walkBlend=smoothstep(16.30,16.85,T)*(1.-smoothstep(20.1,21.42,T));
 upH+=walkBlend*.043*cos(phase*2.);
 vec3 ro=vec3(-.060,1.72,7.19), ta=vec3(-.060,1.75,0.);
 float focal=1.45;
 if(T>=12.){
   float az=mix(-.18,.235,smoothstep(12.,16.4,T));
   az=mix(az,0.,smoothstep(17.8,19.35,T));
   az-=.18*smoothstep(19.35,20.43,T);
   az+=.38*smoothstep(22.1,24.9,T);
   float h=mix(2.57,1.67,smoothstep(18.05,24.7,T));
   ro=vec3(sin(az)*4.05,h,walk+cos(az)*4.05);
   ta=vec3(-.033,2.26,walk);
 }
 if(T>=25.0){
   ro=vec3(-3.24,2.98,walk+4.07);ta=vec3(.0,2.05,walk);focal=1.44;
 }
 if(T>=29.42){
   ro=vec3(2.73,1.98,walk+6.03);ta=vec3(.137,1.83,walk);focal=1.45;
 }
 vec3 f=normalize(ta-ro),r=normalize(cross(f,vec3(0,1,0))),u=cross(r,f);
 vec3 rd=normalize(f*focal+r*uv.x+u*uv.y);
 float t=.015;vec2 h=vec2(0.);
 for(int i=0;i<148;i++){
   h=scene(ro+rd*t);
   if(h.x<.00115||t>31.)break;
   t+=max(.0008,h.x*.88);
 }
 vec3 p=ro+rd*t,n=norm(p);
 vec3 c=h.y<9.?background(p,n,rd,h.y):metal(p,n,rd,h.y);
 c*=1.-.23*pow(sat(length(uv*vec2(.93,1.03))),1.8);
 c*=smoothstep(0.,.57,T)*(1.-.84*smoothstep(36.12,37.0,T));
 c+=(fract(sin(dot(fc,vec2(12.9898,78.233)))*43758.5453)-.5)*.0022*smoothstep(0.,.2,T);
 fragColor=vec4(max(c,0.),1.);
}