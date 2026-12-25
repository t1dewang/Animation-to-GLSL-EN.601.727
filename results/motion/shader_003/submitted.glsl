// Orbiting a small collection of solids.
#define N 22
#define PI 3.14159265
vec3 pos[N]; vec4 shape[N]; vec3 rgb[N]; vec2 rot[N]; float boundR[N];
mat2 R(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
vec3 anchor(vec2 pix){float v=pix.y-180.;float h=4.55,f=490.,a=.50;float d=h*(f-v*sin(a))/(v*cos(a)+f*sin(a));return vec3((pix.x-320.)*(d*cos(a)+h*sin(a))/f,0.,10.7-d);}
void obj(int i,vec2 uv,vec4 s,vec3 c,float yaw,float roll,float br){pos[i]=anchor(uv);pos[i].y=s.w;shape[i]=s;rgb[i]=c;rot[i]=vec2(yaw,roll);boundR[i]=br;}
void setup(){
 vec3 gold=vec3(1.,.68,.28),cyan=vec3(.34,.70,.81),red=vec3(.87,.39,.37),vio=vec3(.40,.31,.68),pink=vec3(.65,.12,.33),mint=vec3(.57,.83,.81),blue=vec3(.12,.49,.72);
 obj(0,vec2(27,171),vec4(.69,1.35,0.,.675),gold,.0,0.,1.20);
 obj(1,vec2(164,173),vec4(.81,1.47,.43,.735),red,.13,0.,1.32);
 obj(2,vec2(298,175),vec4(.77,1.42,.135,.71),cyan,1.64,0.,1.12);
 obj(3,vec2(470,232),vec4(.694,0,0,.694),pink,0.,0.,.70);
 obj(4,vec2(651,227),vec4(.79,0,.16,.79),vec3(.88,.49,.08),.05,.15,.98);
 obj(5,vec2(85,127),vec4(.75,.91,.12,.49),vio,0.,0.,.95);
 obj(6,vec2(194,131),vec4(.65,1.48,.265,.74),gold,0.,0.,1.02);
 obj(7,vec2(297,133),vec4(.85,1.34,.018,.67),red,0.,0.,1.13);
 obj(8,vec2(425,162),vec4(.74,.74,.145,.74),blue,1.57,0.,.77);
 obj(9,vec2(550,153),vec4(.48,.66,.16,.80),vio,-.28,-.10,1.1);
 obj(10,vec2(121,101),vec4(.65,0.,.16,.58),cyan,1.36,-.09,.78);
 obj(11,vec2(208,99),vec4(.39,1.40,.39,.70),pink,0.,.12,.86);
 obj(12,vec2(294,95),vec4(.207,1.25,0.,.72),vec3(1.,.95,.67),.0,-.57,.90);
 obj(13,vec2(400,124),vec4(.61,.70,.072,.70),vec3(1.,.56,.13),-.22,0.,1.16);
 obj(14,vec2(498,116),vec4(.38,.32,.123,.61),mint,-.42,-.10,.80);
 obj(15,vec2(145,77),vec4(.55,0,.135,.51),vec3(.67,.29,.17),1.40,.04,.65);
 obj(16,vec2(223,76),vec4(.185,1.16,.185,.59),mint,1.4,-.50,.76);
 obj(17,vec2(294,74),vec4(.31,1.19,.09,.59),vio,.10,-.45,.78);
 obj(18,vec2(380,96),vec4(.66,.66,.46,.66),mint,0.,0.,1.05);
 obj(19,vec2(465,89),vec4(.63,.109,.80,.72),vec3(1.,.74,.34),1.43,0.,.78);
 obj(20,vec2(366,73),vec4(.37,.12,1.15,.63),vec3(.95,.45,.23),.1,-.46,.83);
 obj(21,vec2(438,74),vec4(.40,.17,1.14,.62),blue,0.,-.14,.83);
}
float box(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float capcone(vec3 p,float h,float r1,float r2){vec2 q=vec2(length(p.xz),p.y),k1=vec2(r2,h),k2=vec2(r2-r1,2.*h);vec2 ca=vec2(q.x-min(q.x,q.y<0.?r1:r2),abs(q.y)-h);vec2 cb=q-k1+k2*clamp(dot(k1-q,k2)/dot(k2,k2),0.,1.);return (cb.x<0.&&ca.y<0.?-1.:1.)*sqrt(min(dot(ca,ca),dot(cb,cb)));}
float ell(vec3 p,vec3 r){float k0=length(p/r),k1=length(p/(r*r));return k0*(k0-1.)/max(k1,1.e-5);}
float poly(vec2 p,float n,float rad,float a){float m=2.*PI/n;return length(p)*cos(floor(.5+(atan(p.y,p.x)-a)/m)*m+a-atan(p.y,p.x))-rad*cos(PI/n);}
float ext(float a,float b){vec2 q=vec2(a,b);return length(max(q,0.))+min(max(a,b),0.);}
float distObj(vec3 p,int i){vec4 s=shape[i];p-=pos[i];p.xz=R(rot[i].x)*p.xz;p.xy=R(rot[i].y)*p.xy;
 if(i==0||i==1){float x=max(abs(p.x),abs(p.z));float a=(x+(p.y-s.y*.5)*s.x/(s.y*(i==0?1.:.70)))*.77;
 return max(a,i==0?-p.y-s.y*.5:max(-p.y-s.y*.5,(x-s.x-(p.y+s.y*.20)*(s.x-s.z)/(s.y*.30))*.75));}
 if(i==2){return ext(max(max(abs(p.x)*.88+.48*(p.y-s.y*.5),-p.y-s.y*.5),p.y-s.y*.5),abs(p.z)-s.z);}
 if(i==3)return length(p)-s.x;
 if(i==4||i==10||i==15)return ext(poly(p.xy,i==4?5.:(i==10?6.:8.),s.x,i==4?.31:PI*.5),abs(p.z)-s.z);
 if(i==5)return min(capcone(-p,.46,s.x,.015),ell(p-vec3(0,.41,0),vec3(s.x,.205,s.x)));
 if(i==6||i==7||i==11||i==16||i==17)return capcone(p,s.y*.5,s.x,s.z);
 if(i==8)return ell(p,vec3(s.x,s.y,s.z));
 if(i==9||i==14){vec2 q=vec2(abs(p.x),p.y+.18);vec2 a=vec2(s.x,0.),b=vec2(s.x+(i==9?.10:-.06),s.y);vec2 ab=b-a;
 float c=q.y>0.?length(q-a-ab*clamp(dot(q-a,ab)/dot(ab,ab),0.,1.)):abs(length(q)-s.x);
 if(i==9)return ext(max(c-s.z*.58,q.y-s.y),abs(p.z)-s.z);return length(vec2(c,p.z))-s.z;}
 if(i==12){p.y-=clamp(p.y,-s.y*.5,s.y*.5);return length(p)-s.x;}
 if(i==13){vec3 b=vec3(s.x,s.y,s.x);p=abs(p)-b;vec3 q=abs(p+s.z)-s.z;return min(min(box(vec3(p.x,q.y,q.z),vec3(0)),box(vec3(q.x,p.y,q.z),vec3(0))),box(vec3(q.x,q.y,p.z),vec3(0)))-s.z;}
 if(i==18)return box(p,s.xyz);
 if(i==19)return length(vec2((length(p.xy*vec2(1.,.89))-s.x)*.94,p.z))-s.y;
 // Rounded tapered drops.
 float hy=s.z*.5; float b=(s.x-s.y)/(2.*hy),a=sqrt(1.-b*b);vec2 q=vec2(length(p.xz),p.y+hy*.62);float k=dot(q,vec2(-b,a));if(k<0.)return length(q)-s.x;if(k>a*2.*hy)return length(q-vec2(0,2.*hy))-s.y;return dot(q,vec2(a,b))-s.x;
}
float intersectObj(vec3 ro,vec3 rd,int i,float ma,int steps){vec3 oc=ro-pos[i];float b=dot(oc,rd),r=boundR[i];float e=b*b-dot(oc,oc)+r*r;if(e<0.)return ma; e=sqrt(e);float t=max(.001,-b-e),end=min(ma,-b+e);for(int j=0;j<64;j++){if(j>=steps||t>=end)break;float h=distObj(ro+rd*t,i);if(h<.00085)return t;t+=max(h*.79,.00065);}return ma;}
float soft(vec3 p,vec3 rd,int skip){float sh=1.;for(int i=0;i<N;i++){if(i==skip)continue;vec3 oc=p-pos[i];float b=dot(oc,rd),r=boundR[i]+.18;float e=b*b-dot(oc,oc)+r*r;if(e<=0.)continue;e=sqrt(e);float t=max(.025,-b-e),end=-b+e;for(int j=0;j<27;j++){if(t>end)break;float h=distObj(p+t*rd,i);sh=min(sh,13.*h/max(t,.18));if(sh<.015)return 0.;t+=clamp(h*.82,.009,.32);}}return clamp(sh,0.,1.);}
float axisAvg(float x,float w){float a=x-w,b=x+w;return (abs(mod(b,2.)-1.)-abs(mod(a,2.)-1.))/(2.*w);}
void mainImage(out vec4 fragColor,in vec2 fragCoord){setup();vec2 pix=(fragCoord-.5*iResolution.xy)*360./iResolution.y;float ang=-.13*iTime;vec3 ro=vec3(10.7*sin(ang),4.55,10.7*cos(ang));vec3 fw=vec3(-sin(ang)*cos(.50),-sin(.50),-cos(ang)*cos(.50));vec3 rt=vec3(cos(ang),0,-sin(ang)),up=cross(rt,fw);vec3 rd=normalize(490.*fw+pix.x*rt+pix.y*up);
 float g=rd.y<0.?-ro.y/rd.y:1.e4;float t=min(g,160.);int id=-1;for(int i=0;i<N;i++){float z=intersectObj(ro,rd,i,t,55);if(z<t){t=z;id=i;}}
 vec3 p=ro+rd*t,n=vec3(0,1,0),L=normalize(vec3(-.79,.52,.37)),col;
 if(id<0){vec2 pp=ro.xz+rd.xz*min(g,250.);pp=R(.082)*pp+vec2(.27,.36);vec2 w=max(fwidth(pp)*.52,vec2(.001));float v=.5+.5*axisAvg(pp.x,w.x)*axisAvg(pp.y,w.y);vec3 base=mix(vec3(.541,.525,.54),vec3(.611,.593,.615),v);
 float sh=1.,ao=0.;if(g<49.){sh=soft(p+.013*n,L,-1);for(int i=0;i<N;i++){vec2 d=p.xz-pos[i].xz;float r=boundR[i]*.63;ao+=.18*exp(-dot(d,d)/(r*r));}}col=base*mix(vec3(.58,.66,.83),vec3(1.),sh)-ao*vec3(.19,.215,.28);
 }else{vec2 e=vec2(.0018,0.);n=normalize(vec3(distObj(p+e.xyy,id)-distObj(p-e.xyy,id),distObj(p+e.yxy,id)-distObj(p-e.yxy,id),distObj(p+e.yyx,id)-distObj(p-e.yyx,id)));float nl=max(dot(n,L),0.);float sh=nl>0.?soft(p+n*.009,L,id):1.;float h=max(dot(n,normalize(L-rd)),0.);float z=max(n.y,0.);vec3 b=rgb[id];
 float gloss=(id==3||id==5||id==6||id==7||id==12||id==14||id==19||id>=20)?1.:.32;
 col=b*(vec3(.39,.36,.46)+z*vec3(.20,.24,.40)+nl*sh*vec3(.69,.69,.60));col+=gloss*sh*(.17*pow(h,18.)+.10*pow(h,5.))*vec3(1.,.86,.76);col+=pow(1.-max(dot(n,-rd),0.),3.)*z*vec3(.10,.10,.20);
 if(n.y<-.05)col*=.70+.30*clamp(p.y*1.9,0.,1.);
 }
 float fog=1.-exp(-pow(max(t-9.,0.)/40.,1.43));col=mix(col,vec3(.686,.710,.826),fog);fragColor=vec4(clamp(col,0.,1.),1.);
}