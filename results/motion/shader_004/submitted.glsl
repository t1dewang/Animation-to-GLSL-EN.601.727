#define PI 3.14159265
#define TAU 6.2831853
float hash(float p){return fract(sin(p*127.1+17.7)*43758.5453);}
float h3(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float h2(vec2 p){return h3(vec3(p,3.72));}
float ns(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
mat2 rot(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
vec3 stars(vec2 p,float t){
 vec3 c=vec3(.007,.009,.018);float fog=ns(vec3(p*3.7+vec2(t*.13,0),1.3));
 c+=vec3(.013,.031,.049)*pow(fog,2.)*(.45+.55*sin(p.x*5.+p.y*3.+t));
 float phase=(t-8.60)*1.30;
 float band=p.y-.325+.37*(1.-cos(phase))+p.x*.164;
 c+=vec3(.025,.060,.145)*exp(-band*band/.0039)*(.54+.46*fog)*pow(.5+.5*cos(phase),2.);
 float a=(t-3.2)*.98;
 float bx=p.x+.43*cos(a)-.28*p.y;
 c+=vec3(.027,.137,.245)*exp(-bx*bx/.070)*(.12+.88*pow(.5+.5*cos(a),3.));
 vec2 v=p-vec2(.62,-.42);c+=vec3(.035,.020,.093)*exp(-dot(v,v)/.11)*pow(.5+.5*cos(a),5.);
 float ox=p.x-.56*cos((t-6.62)*1.08)-p.y*.26;
 c+=vec3(.25,.087,.028)*exp(-ox*ox/.0065)*pow(.5+.5*cos((t-6.62)*1.08),10.)*(.69-.41*p.y);
 vec2 lp=vec2(.74*sin(t*1.23-1.06),.39+.17*cos(t*1.7));vec2 ld=p-lp;
 float flash=pow(max(0.,sin(t*1.04-.54)),7.)+pow(max(0.,cos(t*.93+2.5)),20.)*.8;
 c+=flash*(vec3(.72,.66,.60)*exp(-dot(ld,ld)/.016)+vec3(.095,.052,.030)*exp(-dot(ld,ld)/.13));
 for(int k=0;k<3;k++){float j=float(k);vec2 q=p*(48.+j*48.)+vec2(t*(.9+j*.43),0.);vec2 i=floor(q);float h=h2(i+j*84.);vec2 f=fract(q)-.5-.72*(vec2(h2(i+11.6),h2(i+32.2))-.5);float d=dot(f,f);vec3 sc=mix(vec3(.23,.49,.75),vec3(.92,.46,.20),step(.51,h2(i+95.)));float star=smoothstep(.92,.998,h);c+=sc*star*(.38*exp(-d*310.)+.125*exp(-d*32.)+ .025*exp(-d*8.));}
 return c;
}
struct Hit {float d; float farD; vec3 n; vec3 exitN; vec3 p; vec3 q; float edge; float id; float f; float rad; float len; mat3 basis;};
void plane(vec3 n,float k,vec3 o,vec3 v,float f,inout float a,inout float b,inout vec3 an,inout vec3 bn,inout float face){float dv=dot(v,n),r=k-dot(o,n);float s=r/(abs(dv)<.000001?(dv<0.?-.000001:.000001):dv);if(dv<0.){if(s>a){a=s;an=n;face=f;}}else if(s<b){b=s;bn=n;}}
void shard(vec3 ro,vec3 rd,vec3 base,vec3 dir,float radius,float len,float tw,float id,inout Hit h){
 float cap=radius*(1.06+.59*hash(id+302.));float heel=radius*(.40+.45*hash(id+82.));
 vec3 center=base+dir*(.5*(len-heel));vec3 v=center-ro;float m=dot(v,rd);vec3 pp=v-m*rd;float bound=.5*(len+heel);if(dot(pp,pp)>bound*bound+radius*radius||m-bound-radius>h.d)return;
 vec3 X=normalize(cross(dir,abs(dir.y)>.96?vec3(0,0,1):vec3(0,1,0)));vec3 Z=cross(X,dir);mat2 R=rot(tw);vec3 x=X*R[0].x+Z*R[0].y,z=X*R[1].x+Z*R[1].y;
 mat3 basis=mat3(x,dir,z);vec3 o=(ro-base)*basis,d=rd*basis;
 float rad=radius*.8660254,k=rad/cap,kb=rad/heel,body=len-cap;float taper=.055*hash(id+93.);float a=-1e4,b=1e4,face=0.;vec3 an=vec3(0),bn=vec3(0);
 for(int j=0;j<6;j++){float ang=(float(j)+.5)*TAU/6.;vec3 n=vec3(cos(ang),-taper,sin(ang));plane(n,rad-taper*body,o,d,float(j),a,b,an,bn,face);if(a>b)return;plane(vec3(n.x,k,n.z),k*len,o,d,float(j+6),a,b,an,bn,face);if(a>b)return;plane(vec3(n.x,-kb,n.z),rad,o,d,float(j+12),a,b,an,bn,face);if(a>b)return;}
 if(a<0.||a>=h.d)return;
 vec3 p=o+d*a;float edge=1.;
 for(int j=0;j<6;j++){float ang=(float(j)+.5)*TAU/6.;float s=dot(p.xz,vec2(cos(ang),sin(ang)));float fj=float(j);if(face!=fj)edge=min(edge,(rad-taper*body-s+taper*p.y));if(face!=fj+6.)edge=min(edge,(k*(len-p.y)-s)/sqrt(1.+k*k));if(face!=fj+12.)edge=min(edge,(rad+kb*p.y-s)/sqrt(1.+kb*kb));}
 h=Hit(a,b,normalize(basis*an),normalize(basis*bn),p,o+b*d,edge,id,face,radius,len,basis);
}
Hit scene(vec3 o,vec3 d,float t){
 Hit h;h.d=100.;float open=smoothstep(.7,3.25,t);float breath=.5+.5*sin(t*1.9);
 for(int i=0;i<38;i++){
 float j=float(i),r1=hash(j+4.),r2=hash(j+14.),r3=hash(j+74.);float a=j*2.399963+.38*r1;vec3 outw=vec3(cos(a),0,sin(a));
 vec3 b,ax;float len,rad,tw=r3*TAU;
 if(i==0){b=vec3(.04,-.21,.02);ax=vec3(.13,1.,-.09);len=3.53;rad=.46;}
 else if(i<4){a=j*2.13+.6;outw=vec3(cos(a),0,sin(a));b=outw*(.26+.09*r3)+vec3(0,-.06,0);ax=vec3(0,1.,0)+outw*(.16+.13*r2+.10*open);len=2.58+.60*r1;rad=.35+.11*r2;}
 else if(i<12){a=(j-4.)*.785+.36*r3;outw=vec3(cos(a),0,sin(a));b=outw*(.28+.14*r1)+vec3(0,.02+.12*r2,0);ax=vec3(0,1.,0)+outw*(.31+.29*r2+open*(.16+.39*r3));len=1.87+.67*r1;rad=.26+.16*r2;}
 else if(i<23){a=(j-12.)*.571+.47*r3;outw=vec3(cos(a),0,sin(a));b=outw*(.34+.19*r1+open*(.14+.12*r2))+vec3(0,.02+r2*.10,0);float tilt=.30+.34*r3+open*(.30+.66*r2);ax=vec3(0,cos(tilt),0)+outw*sin(tilt);len=1.02+.89*r1;rad=.145+.14*r2;}
 else if(i<37){float spread=open*(.25+.78*r3)*(.90+.17*sin(t*1.35+j));b=outw*(.43+.42*r1+spread)+vec3(0,-.16+.26*r2+open*(.70*r2-.27),0);float tilt=mix(1.0+.47*r1,.13+1.69*r3,open);ax=vec3(0,cos(tilt),0)+outw*sin(tilt);len=.24+.61*r3;rad=.055+.101*r2;tw+=t*.37;}
 else{b=vec3(0,-.33,0);ax=vec3(.13,1,.08);len=.62;rad=.42;}
 if(i>5&&i<37){b.y+=open*.07*sin(t*1.75+j*1.1);ax.x+=open*.052*sin(t*1.3+j);ax.z+=open*.052*cos(t*1.3+j);}
 shard(o,d,b,normalize(ax),rad,len,tw,j,h);
 }
 return h;
}
vec3 env(vec3 d,float t){
 float a=atan(d.z,d.x)+.53*t;float v=d.y;
 vec3 c=vec3(.009,.015,.036);
 c+=vec3(.041,.20,.40)*pow(.5+.5*cos(a*2.+v*3.2),10.)*(.40+.6*exp(-8.*(v-.1)*(v-.1)));
 c+=vec3(.08,.092,.33)*pow(.5+.5*cos(a*3.-v*6.+1.7),12.);
 c+=vec3(.66,.24,.091)*pow(.5+.5*cos(a+v*3.-.73*t),32.)*(.45+.55*cos(v*3.));
 c+=vec3(.72,.83,.85)*pow(max(0.,dot(d,normalize(vec3(cos(.77*t+1.4),.83,sin(.77*t+1.4))))),24.);
 return c;
}
vec3 crystal(Hit h,vec3 rd,float t){
 vec3 p=h.p,n=h.n,q=h.q;float idx=h.id,face=h.f;float u=p.y/h.len;float rnd=hash(idx*13.+face*2.19);float fres=pow(1.-max(0.,dot(-rd,n)),3.5);
 vec3 rr=reflect(rd,n);vec3 c=vec3(.009,.022,.053);
 float z=ns(vec3(p.xz*12.,p.y*3.)+idx*2.);
 float stripes=ns(vec3(p.xz*155.,p.y*18.)+idx);
 float cloud=ns(vec3(p.xz*3.7,p.y*5.2)+idx);
 vec3 back=env(reflect(rd,-h.exitN),t+1.4);
 float internal=smoothstep(.22,.72,ns(q*vec3(4.,2.8,4.)+idx+9.));
 c+=mix(vec3(.002,.006,.02),vec3(.045,.102,.154),pow(cloud,2.5))*(.7+.62*z);
 c+=env(rr,t)*(.33+.62*fres)+back*(.12+.32*internal);
 float l=sin(t*.78+idx*.65+face*2.5);
 float win=exp(-pow((u-(.42+.3*l))*2.05,2.));
 vec3 palette=mix(vec3(.023,.24,.47),vec3(.17,.17,.47),smoothstep(.36,.68,rnd));
 palette=mix(palette,vec3(.49,.155,.092),smoothstep(.69,.97,rnd));
 float tint=pow(.5+.5*sin(t*1.14+idx*2.02+face*2.76),3.5);
 c+=palette*(.035+.79*tint)*win*(.62+.38*stripes);
 // Shifted cuts from the rear faces, seen through the tips and body.
 float band=smoothstep(.0,.016,abs(u-(.70+.06*sin(p.x*14.+idx)))-.044);
 c*=.69+.31*band;
 float gate=fract(dot(q,vec3(2.2,1.6,-1.4))+rnd*2.6);float window=smoothstep(.27,.28,gate)*(1.-smoothstep(.57,.59,gate));
 c+=palette*window*(.07+.22*tint)*(face>=6.?1.52:1.);
 if(face>=6.&&face<12.){c*=.73;float tri=step(.69,fract(dot(q,vec3(4.2,2.1,4.8))+rnd*4.1));c+=tri*mix(vec3(.045,.116,.21),vec3(.34,.12,.043),step(.70,rnd))*(.24+.79*tint);}
 float silk=exp(-pow((u-.52-.15*sin(idx*3.2+t*.6))*8.,2.));c+=vec3(.075,.125,.164)*silk*(.31+.66*cloud);
 float crack=abs(fract(p.y*3.9+ns(p*vec3(30.,6.,30.)+idx)*.17+idx*.417)-.5);float spark=pow(max(0.,ns(p*vec3(120.,77.,120.)+idx)*1.75-.67),5.);
 c+=vec3(.95,.48,.136)*(exp(-crack*99.)*smoothstep(.54,.77,ns(p*vec3(31.,11.,31.)+idx))*.80+spark*.26);
 float grain=h3(floor(p*410.)+idx);c*=.79+.43*grain;c+=vec3(.055,.080,.114)*pow(grain,17.);
 float e=max(0.,h.edge);float line=exp(-e/(.0033+.010*fres));c+=line*(.19+.32*hash(idx+face*3.8))*vec3(.64,.81,1.);
 c+=vec3(.13,.32,.50)*exp(-e/.010)*fres;
 return c;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 uv=(fragCoord-iResolution.xy*.5)/iResolution.y;float t=iTime;
 float zoom=smoothstep(.82,3.13,t);float relax=smoothstep(6.3,7.6,t);
 float scale=mix(3.98,2.64,zoom)+.34*relax+.12*sin(t*.91)*zoom;
 float elev=.04+.115*smoothstep(1.,3.28,t)-.105*smoothstep(6.75,8.12,t)+.027*sin(t*1.39);
 float yaw=.47+t*1.08;vec3 forward=normalize(vec3(sin(yaw)*cos(elev),sin(elev),cos(yaw)*cos(elev)));
 vec3 right=normalize(cross(vec3(0,1,0),forward));vec3 up=cross(forward,right);
 vec3 look=vec3(0,mix(1.37,.93,zoom)+.04*sin(t*4.1)-.11*relax,0);
 float roll=.018*sin(t*1.53)+.018;vec2 v=rot(roll)*uv;
 vec3 ro=look+forward*8.5;vec3 rd=normalize(-forward+(right*(v.x-.012)+up*v.y)*scale/8.5);
 Hit h=scene(ro,rd,t);
 vec3 c=stars(uv,t);
 if(h.d<99.)c=crystal(h,rd,t);
 c=pow(max(c,0.),vec3(.89));fragColor=vec4(c,1.);
}
