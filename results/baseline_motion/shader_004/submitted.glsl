#define PI 3.14159265359
#define TAU 6.28318530718
float safePow(float x,float y){return pow(abs(x),y);}
#define pow safePow
float H(float x){return fract(sin(x*127.134+18.7)*43758.5453);}
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+1.),f.x),f.y);}
vec3 sky(vec2 u,float t){
 vec3 c=vec3(.026,.033,.051);
 float f=n2(u*2.15+vec2(.12*t,0.))*.65+.35*n2(u*5.3-vec2(.1*t,.04*t));
 c+=vec3(.019,.043,.06)*pow(f,2.)+vec3(.014,.007,.034)*n2(u*3.2+8.);
 vec2 w=u+vec2(.025*t,.003*t);
 for(int i=0;i<4;i++){
   float s=float(i);vec2 q=w*(23.+s*33.)+s*132.4, g=floor(q),j=fract(q);
   float r=h2(g+s*12.), r2=h2(g+6.414);
   vec2 p=j-vec2(.2+.60*r,.2+.60*r2);
   float d=dot(p,p); float str=h2(g+38.12);
   vec3 tint=mix(vec3(.20,.62,1.),vec3(1.,.48,.22),smoothstep(.22,.68,r2));
   if(i==0){c+=tint*exp(-d*86.)*pow(str,16.)*.27;c+=vec3(.67,.77,.94)*exp(-d*24.)*pow(str,31.)*.13;}
   else {c+=tint*exp(-d*(i==1?650.:320.))*pow(str,9.)*(i==1?.30:.15);c+=tint*exp(-d*45.)*pow(str,18.)*.045;}
 }
 float y=.49*cos(t*.87+.20)+.015-(.10*sin(t*.78+.6))*u.x;
 c+=vec3(.048,.102,.22)*exp(-pow((u.y-y)*12.,2.)*.34);
 float bx=1.19*sin(t*1.67-1.57);
 float beam=u.x-bx-.20*u.y;
 c+=vec3(.041,.169,.287)*exp(-beam*beam*11.)*(.66+.34*sin(t*.66+1.));
 float ox=1.27*sin(t*1.23+.17)+.020;float orange=u.x-ox-.17*u.y;
 c+=vec3(.37,.152,.053)*exp(-orange*orange*240.)*(.55+.42*cos(t*.98+.35));
 float phase=mod(t+.0,9.0);vec2 lp=vec2(-1.05+1.45*(phase-1.1),.59-.29*(phase-1.3));
 if(t>9.)lp.x-=.38;
 float d=length((u-lp)*vec2(1.,1.10));
 c+=vec3(.57,.53,.50)*exp(-d*d*130.)+vec3(.26,.18,.127)*exp(-d*d*21.)+vec3(.10,.044,.019)*exp(-d*d*4.);
 return c;
}
vec3 cp[18];float cd[18];
void planes(float L,float R,float seed){
 float a=TAU*H(seed+1.6), sh=L*(.76+.074*H(seed+13.)), bot=L*(.08+.063*H(seed+5.));
 vec2 lean=vec2(H(seed+54.)-.5,H(seed+93.)-.5)*R*.50;
 for(int j=0;j<6;j++){
  float th=a+float(j)*PI/3.;vec2 v=vec2(cos(th),sin(th));
  float slope=R*(.18+.28*H(seed+3.))/(sh-bot);
  float top=(R-dot(v,lean))/(L-sh);
  float below=R*(.46+.28*H(seed+9.))/bot;
  cp[j]=vec3(v.x,-slope,v.y);cd[j]=R-sh*slope;
  cp[j+6]=vec3(v.x,top,v.y);cd[j+6]=R+sh*top;
  cp[j+12]=vec3(v.x,-below,v.y);cd[j+12]=R-sh*slope-bot*below;
 }
}
bool hit(vec3 ro,vec3 rd,float best,out float lo,out float hi,out int side,out int back){
 lo=0.;hi=best;side=-1;back=-1;
 for(int j=0;j<18;j++){
  float a=dot(cp[j],rd),b=cd[j]-dot(cp[j],ro);
  float v=b/(a+1e-18);
  if(a<0.){if(v>lo){lo=v;side=j;}}else if(v<hi){hi=v;back=j;}
  if(lo>hi)return false;
 }
 return side>=0;
}
vec3 palette(float h){
 if(h<.18)return mix(vec3(.035,.095,.22),vec3(.11,.27,.50),h/.18);
 if(h<.41)return mix(vec3(.085,.25,.48),vec3(.11,.65,.82),(h-.18)/.23);
 if(h<.57)return mix(vec3(.07,.13,.30),vec3(.24,.39,.79),(h-.41)/.16);
 if(h<.73)return mix(vec3(.14,.17,.42),vec3(.55,.42,.68),(h-.57)/.16);
 if(h<.85)return mix(vec3(.22,.13,.24),vec3(.77,.33,.23),(h-.73)/.12);
 if(h<.94)return mix(vec3(.33,.19,.12),vec3(.92,.72,.43),(h-.85)/.09);
 return vec3(.81,.87,.92);
}
vec3 crystal(vec3 p,vec3 d,mat3 b,float L,float R,int side,float seed,float t,float px){
 vec3 n=normalize(cp[side]);float nv=max(0.,-dot(n,d));
 vec3 rr=b*reflect(d,n); vec3 nor=b*n;
 float minD=1.;
 for(int k=0;k<18;k++)if(k!=side)minD=min(minD,(cd[k]-dot(cp[k],p))/max(.01,length(cross(n,cp[k]))));
 minD=max(0.,minD);
 float h=p.y/L,x=dot(p.xz,vec2(n.z,-n.x))/R;
 float r0=H(seed+float(side)*31.3),r1=H(seed*1.3+float(side)*15.43);
 float ft=atan(rr.z,rr.x)/TAU;
 float env=fract(ft*2.+.09*sin(rr.y*4.)+.040*t+r0*.28+seed*.021);
 vec3 pc=palette(env), dark=vec3(.015,.030,.065)*(.7+.7*r1);
 float mid=.54+.17*sin(t*1.7+seed+float(side)*1.97);
 float band=exp(-pow((h-mid)*5.0,2.));
 float band2=exp(-pow((h-(.30+.19*cos(seed+float(side)*3.1)))*10.,2.));
 float sideLight=pow(.5+.5*sin(ft*29.+rr.y*9.0+t*.51+seed*.46),1.6);
 vec3 c=dark+pc*(.20+.43*band+.27*band2)*( .32+.93*sideLight );
 vec3 tr=refract(d,n,.68);
 float te=20.;int si=-1;
 for(int k=0;k<18;k++)if(k!=side){float a=dot(cp[k],tr);if(a>0.00001){float q=(cd[k]-dot(cp[k],p))/a;if(q<te){te=q;si=k;}}}
 vec3 ep=p+te*tr;
 if(si>=0){
  vec3 en=normalize(cp[si]); vec3 wr=b*reflect(tr,en);
  float mixv=H(float(si)*2.85+seed*3.1);
  vec3 co=palette(fract(atan(wr.z,wr.x)*.3183+.054*t+mixv*.29+.4));
  float light=(.24+.76*pow(.5+.5*sin(atan(wr.z,wr.x)*4.+t*.65+wr.y*8.),2.));
  float gl=exp(-pow((ep.y/L-.63-.23*sin(seed*1.4+t*.78))*4.7,2.));
  float topEdge=si>=6&&si<12?1.6:1.;
  c+=co*light*(.095+.44*gl)*topEdge;
  float zedge=1.;for(int k=0;k<18;k++)if(k!=si&&k!=side)zedge=min(zedge,(cd[k]-dot(cp[k],ep))/length(cp[k]));
  c+=vec3(.16,.32,.55)*exp(-max(zedge,0.)*630.)*.28;
 }
 if(side>=6 && side<12){c*=.42+.49*r0;c+=pc*.17*pow(1.-nv,1.5);}
 if(side>=12)c=c*.69+pc*.12;
 vec2 tex=vec2(x*1.0,h*L/R);float fog=n2(tex*vec2(14.,7.)+seed)*.62+.38*n2(tex*vec2(45.,23.)+seed*4.);
 c*=.73+.50*fog;
 float hair=n2(tex*vec2(135.,24.)+seed);c+=vec3(.066,.118,.17)*pow(hair,4.)*.49;
 float nS=h2(floor(tex*vec2(208.,186.)+seed*111.));
 c*=.86+.28*nS;
 float grains=pow(h2(floor(tex*vec2(284.,303.)+seed*51.)),28.);
 c+=grains*vec3(.27,.34,.49)*(.23+.77*fog);
 float veinLine=h*L/R*2.9+n2(vec2(x*16.+seed,h*6.))*.26+n2(vec2(x*39.+seed,h*9.))*.14;
 float ve=exp(-abs(fract(veinLine+.5)-.5)*87.);
 float patches=pow(n2(vec2(x*10.+seed,h*55.)),5.0)*3.9;
 c+=vec3(.88,.49,.21)*ve*patches*(.43+.57*nS);
 c+=vec3(.83,.35,.13)*pow(nS,49.)*pow(fog,1.2)*.48;
 float edge=exp(-minD/(px*.49+.0008));
 float shine=.37+.63*pow(.5+.5*sin(ft*14.+t*.22+seed*.3),2.);
 c+=vec3(.44,.59,.71)*edge*shine*(.58+.58*nS);
 c+=vec3(.11,.21,.26)*exp(-minD/(px*1.7+.0006))*(.30+.70*pow(1.-nv,2.));
 return c;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 float t=iTime;vec2 uv=(fragCoord-.5*iResolution.xy)/iResolution.y;
 vec3 bg=sky(uv,t);
 float open=smoothstep(.54,3.18,t);float pulse=exp(-pow((t-6.15)/1.28,2.));
 float zoom=1.+.34*open+.25*pulse+.03*sin(t*1.65)*open;
 vec3 ro=vec3(0.,0.,7.6),rd=normalize(vec3(uv*3.43/zoom,-7.6));
 float pit=.058-.18*smoothstep(1.65,4.2,t)+.09*sin(t*.85)*open;
 mat3 cam=mat3(1,0,0,0,cos(pit),-sin(pit),0,sin(pit),cos(pit));
 vec3 pivot=vec3(.008+.038*sin(t*1.34),-1.43+.44*open-.14*exp(-pow((t-1.40)/.64,2.)),0.);
 ro=cam*ro-pivot;rd=cam*rd;
 float best=30.; int face=-1; float ls=0.,rs=0.,ss=0.;vec3 ps=vec3(0.),ds=vec3(0.);mat3 bs=mat3(1.);
 for(int i=0;i<39;i++){
  float f=float(i),seed=12.83+f*3.74;
  float a=2.399963*f+.91*t+.20;float e=H(seed+31.);
  vec3 rad=vec3(cos(a),0,sin(a));
  float L,R,ang;vec3 base;
  if(i<3){
   L=i==0?2.99:i==1?2.66:2.57;R=i==0?.355:i==1?.34:.365;
   ang=(i==0?.12:i==1?.19:.23)+open*(i==0?.018:.09);
   base=rad*(.13+.07*f)+vec3(0,-.025+f*.023,0);
  }else if(i<12){
   L=2.49-(f-3.)*.083+.20*(e-.5);R=.285+.092*H(seed+17.);
   ang=.30+(f-3.)*.035+.08*e+open*(.14+.16*H(seed+7.));
   base=rad*(.19+.11*e+open*.08)+vec3(0,.018+.055*H(seed+6.),0.);
  }else if(i<20){
   L=1.67-(f-12.)*.066+.23*e;R=.168+.072*H(seed+17.);
   ang=.51+.30*H(seed+2.)+open*(.28+.30*e);
   base=rad*(.20+.12*e+open*.16)+vec3(0,.03+.07*H(seed+6.),0.);
  }else if(i<24){
   L=.53+.21*H(seed+7.);R=.21+.10*e;ang=1.49+1.34*H(seed+38.);
   base=rad*(.01+.12*e)+vec3(0,.16,0);
  }else{
   float v=H(seed+17.);L=(.12+.39*e)*(1.+open*(.64+.87*e));R=(.046+.045*H(seed+31.))*(1.+.6*open);
   a+=.2*sin(t*.74+f);rad=vec3(cos(a),0,sin(a));
   float orb=.40+.54*v+open*(.22+1.27*v);
   base=orb*rad+vec3(0,-.16+.62*H(seed+35.)+open*(.29*sin(f*33.3+t*.97)),0.);
   ang=.9+1.43*H(seed+51.)+open*.70*sin(t*1.12+f*15.);
   a+=.95*sin(seed+t*.47);rad=vec3(cos(a),0,sin(a));
  }
  vec3 axis=rad*sin(ang)+vec3(0,cos(ang),0);
  vec3 ctr=base+axis*L*.5;vec3 rel=ctr-ro;
  float ts=dot(rel,rd);vec3 o=ro+ts*rd-ctr;
  float radius=sqrt(L*L*.25+R*R*1.6);
  if(dot(o,o)>radius*radius || ts-radius>best)continue;
  // Oriented coordinates of the six-sided tapered prism.
  vec3 X=vec3(-rad.z,0,rad.x),Z=cross(X,axis); mat3 b=mat3(X,axis,Z);
  vec3 q=transpose(b)*(ro-base),d=transpose(b)*rd;
  planes(L,R,seed);
  float tl,th;int s0,s1;
  if(hit(q,d,best,tl,th,s0,s1)&&tl<best){best=tl;face=s0;ls=L;rs=R;ss=seed;ps=q+tl*d;ds=d;bs=b;}
 }
 vec3 c=bg;
 if(face>=0){planes(ls,rs,ss);c=crystal(ps,ds,bs,ls,rs,face,ss,t,(3.43/zoom)/iResolution.y*(best/7.6));}
 float noise=h2(fragCoord+fract(t)*29.);
 c+=(noise-.50)*.012;
 fragColor=vec4(clamp(c,0.,1.),1.);
}