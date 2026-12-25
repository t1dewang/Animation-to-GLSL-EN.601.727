#define PI 3.14159265
vec3 P[22]; float B[22];
void setup(){
 P[0]=vec3(6,0,6); P[1]=vec3(2,0,6); P[2]=vec3(-2,0,6); P[3]=vec3(-6,0,6);
 P[4]=vec3(6,0,2); P[5]=vec3(2,0,2); P[6]=vec3(-2,0,2); P[7]=vec3(-6,0,2);
 P[8]=vec3(6,0,-2); P[9]=vec3(2,0,-2); P[10]=vec3(-2,0,-2); P[11]=vec3(-6,0,-2);
 P[12]=vec3(6,0,-6); P[13]=vec3(2,0,-6); P[14]=vec3(-2,0,-6); P[15]=vec3(-6,0,-6);
 P[16]=vec3(6,0,-10); P[17]=vec3(2,0,-10); P[18]=vec3(-2,0,-10); P[19]=vec3(-6,0,-10);
 P[20]=vec3(10,0,-6); P[21]=vec3(10,0,-10);
 P[7].z-=.12; P[8].z-=.14; P[11]+=vec3(.46,0,-.37); P[14].z+=.26; P[15]+=vec3(.39,0,.22); P[16].z+=.18; P[17].z+=.19; P[18]+=vec3(.14,0,.31); P[19]+=vec3(.37,0,.40); P[20]+=vec3(-.23,0,-.15); P[21].x-=.18;
 for(int i=0;i<22;i++)B[i]=1.63;
 B[13]=1.78; B[16]=1.85; B[18]=1.78; B[19]=1.85;
}
float bx(vec3 p,vec3 b){vec3 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.);}
float box2(vec2 p,vec2 b){vec2 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,q.y),0.);}
float prism(float d,float z){vec2 q=vec2(d,z);return length(max(q,0.))+min(max(q.x,q.y),0.);}
float ngon(vec2 p,float n,float a){float w=2.*PI/n;float t=atan(p.x,p.y);return length(p)*cos(t-w*floor(t/w+.5))-a;}
float cone(vec3 p,float h,float r0,float r1){vec2 q=vec2(length(p.xz),p.y-.5*h), k1=vec2(r1,.5*h),k2=vec2(r1-r0,h);vec2 ca=vec2(q.x-min(q.x,(q.y<0.)?r0:r1),abs(q.y)-.5*h);vec2 cb=q-k1+k2*clamp(dot(k1-q,k2)/dot(k2,k2),0.,1.);float s=(cb.x<0.&&ca.y<0.)?-1.:1.;return s*sqrt(min(dot(ca,ca),dot(cb,cb)));}
float capsule(vec3 p, vec3 a, vec3 b,float r){vec3 d=b-a;return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.))-r;}
float drop(vec3 p,vec3 a,vec3 b,float ra,float rb){vec3 w=b-a;float l=length(w);w/=l;vec3 q=p-a;float y=dot(q,w),x=length(q-y*w);float beta=(ra-rb)/l,alpha=sqrt(1.-beta*beta);float k=-beta*x+alpha*y;if(k<0.)return length(vec2(x,y))-ra;if(k>alpha*l)return length(vec2(x,y-l))-rb;return alpha*x+beta*y-ra;}
float beam(vec3 p,vec3 b){return bx(p,b);}
float obj(vec3 p,int i){
 if(i==0){return max(-p.y,max(p.y-1.52,(max(abs(p.x),abs(p.z))+.573*p.y-.87)*.867));}
 if(i==1){float h=1.24+.11*max(0.,1.-dot(p.xz,p.xz));return max(cone(p,1.42,0.,1.13),.97*(p.y-h));}
 if(i==2)return prism(ngon(p.xy-vec2(0,.80),6.,.80),abs(p.z)-.175);
 if(i==3)return prism(ngon(p.xy-vec2(0,.80),8.,.80),abs(p.z)-.175);
 if(i==4){vec2 q=vec2(p.x+p.z,p.z-p.x)*.707107;float r=max(abs(q.x),abs(q.y));return max(-p.y,max((r+.63*(p.y-.38)-.98)*.846,(r-1.23*p.y-.513)*.631));}
 if(i==5)return cone(p,2.00,.84,.35);
 if(i==6)return cone(p,2.02,.51,.51);
 if(i==7){vec3 d=normalize(vec3(.52,1.,-.29));vec3 q=p-vec3(-.20,.134,-.16);float y=dot(q,d);return prism(length(q-y*d)-.255,abs(y-1.01)-1.01);}
 if(i==8){float s=max(-p.y,(abs(p.x)+.49*p.y-.93)*.898);return prism(s,abs(p.z)-.158);}
 if(i==9)return cone(p,1.81,1.03,.015);
 if(i==10)return capsule(p,vec3(.48,.27,.12),vec3(-.50,1.81,-.46),.275);
 if(i==11){vec3 d=normalize(vec3(.62,1.,-.26));vec3 q=p-vec3(-.37,.21,.17);float y=dot(q,d);return cone(vec3(length(q-y*d),y,0),1.82,.46,.115);}
 if(i==12){vec3 q=p-vec3(0,.94,0);q.z+=.095*q.y;vec3 r=vec3(.62,.94,.24);float a=length(q/r),b=length(q/(r*r));return a*(a-1.)/max(b,.0001);}
 if(i==13){p.xz=mat2(.971,.239,-.239,.971)*p.xz;p.y-=.965;vec3 q=abs(p);float r=.75,t=.081,h=.884;return min(beam(vec3(q.x-r,p.y,q.z-r),vec3(t,h+t,t)),min(beam(vec3(p.x,q.y-h,q.z-r),vec3(r+t,t,t)),beam(vec3(q.x-r,q.y-h,p.z),vec3(t,t,r+t))));}
 if(i==14)return bx(p-vec3(0,.937,0),vec3(.97,.937,.40));
 if(i==15)return drop(p,vec3(-.24,.36,.08),vec3(.39,1.80,-.30),.365,.123);
 if(i==16 || i==17){float scale=i==16?1.20:1.31;p/=scale;p.y-=i==16?.690:.606; vec2 q=vec2(abs(p.x),p.y);float r=i==16?.58:.49;vec2 a=vec2(r,0),b=vec2(i==16?.48:.46,i==16?1.16:.85);float d=i==17?length(q-vec2(r+.045*sin(4.*max(q.y,0.)),clamp(q.y,0.,b.y))):length(q-a-(b-a)*clamp(dot(q-a,b-a)/dot(b-a,b-a),0.,1.));if(q.y<0.)d=abs(length(q)-r);if(i==16)return scale*prism(d-.110,abs(p.z)-.20);return scale*(length(vec2(d,p.z))-.115)*.97;}
 if(i==18){p/=1.37;vec2 q=p.xy-vec2(0,.77);return 1.30*(length(vec2(length(q*vec2(1.05,.97))-.63,p.z))-.132);}
 if(i==19)return drop(p,vec3(.06,.55,.01),vec3(-.15,1.74,-.16),.55,.285);
 if(i==20)return length(p-vec3(0,1.02,0))-1.02;
 p.y-=1.03;vec2 q=vec2(.987*p.x+.16*p.y,-.16*p.x+.987*p.y);q.x*=1.38;return prism((ngon(q,4.,.66)-.15)*.724,abs(p.z)-.22);
}
vec3 col(int i){
 if(i==0||i==5||i==13||i==18||i==21)return vec3(1.,.56,.145);
 if(i==1||i==11||i==16)return vec3(.32,.215,.57);
 if(i==2||i==8)return vec3(.29,.67,.78);
 if(i==3||i==15)return vec3(.81,.32,.17);
 if(i==4||i==9)return vec3(.90,.41,.37);
 if(i==6||i==20)return vec3(.64,.13,.32);
 if(i==7||i==14||i==17)return vec3(.55,.83,.83);
 if(i==10)return vec3(1.,.92,.62);
 return vec3(.16,.49,.72);
}
float trace(vec3 ro,vec3 rd,float lim,out int id,int skip,int iters){float best=lim;id=-1;
 for(int i=0;i<22;i++){
  if(i==skip)continue;
  vec3 q=ro-P[i];vec3 qc=q-vec3(0,.90,0);float b=dot(qc,rd),c=dot(qc,qc)-B[i]*B[i],g=b*b-c;if(g<0.)continue;
  float v=sqrt(g);float t=max(.003,-b-v),end=min(best,-b+v);
  for(int j=0;j<38;j++){if(t>end||j>=iters)break;float d=obj(q+rd*t,i);if(d<.0015){best=t;id=i;break;}t+=max(.001,d*.94);}
 }
 return best;
}
vec3 norm(vec3 p,int i){vec2 e=vec2(.002,0);return normalize(vec3(obj(p+e.xyy,i)-obj(p-e.xyy,i),obj(p+e.yxy,i)-obj(p-e.yxy,i),obj(p+e.yyx,i)-obj(p-e.yyx,i)));}
float shadow(vec3 p,vec3 l,int id){int h;float s=trace(p,l,9.,h,id,22);return h<0?1.:0.;}
vec3 image(vec2 uv){setup();
 float a=1.543-.153*iTime;float pitch=atan(221./500.);float cs=cos(pitch),sn=sin(pitch);
 vec3 hor=vec3(sin(a),0,cos(a)),u=vec3(cos(a),0,-sin(a));vec3 fw=-cs*hor-vec3(0,sn,0),up=cs*vec3(0,1,0)-sn*hor;
 vec3 ro=vec3(1.,5.76,-3.)+19.*hor,rd=normalize(fw+(uv.x*u+uv.y*up)/500.);
 vec3 light=normalize(vec3(1.87,1.,1.66));
 float ft=rd.y<-.0001?-ro.y/rd.y:10000.;int id;float t=trace(ro,rd,ft,id,-1,38);vec3 p=ro+rd*t;
 vec3 rgb;
 if(id<0){
  vec2 g=p.xz;vec2 f=fract(g);float m=mod(floor(g.x)+floor(g.y),2.);float aa=clamp(t*t*.00011,.006,.5);vec2 z=smoothstep(vec2(0.),vec2(aa),min(f,1.-f));m=mix(.5,m,z.x*z.y);
  vec3 floorCol=mix(vec3(.515,.502,.516),vec3(.596,.583,.601),m);
  float sh=0.;float seed=fract(sin(dot(uv,vec2(17.25,37.83)))*13121.32)*6.283;
  for(int j=0;j<8;j++){float an=float(j)*2.39996+seed;vec3 o=vec3(cos(an),sin(an),-cos(an)*.9)*sqrt((float(j)+.4)/8.)*.056;sh+=shadow(p+vec3(0,.011,0),normalize(light+o),-1);}
  sh*=.125;
  float ao=0.;for(int i=0;i<22;i++){vec2 d=p.xz-P[i].xz;ao+=exp(-dot(d,d)*1.00)*.22;}
  rgb=mix(mix(floorCol,vec3(.535),.40)*vec3(.53,.61,.81),floorCol,sh)-min(.26,ao)*vec3(.39,.46,.59);
 }else{
  vec3 n=norm(p-P[id],id);float dif=max(0.,dot(n,light));float sh=dif>.01?shadow(p+n*.009,light,id):0.;
  vec3 c=col(id);float sky=clamp(n.y*.5+.5,0.,1.);
  if(id==0||id==5||id==18)c=vec3(1.,.68,.31);
  if(id==20)c=vec3(.57,.115,.32);
  if(id==4||id==9)c=vec3(.84,.40,.37);
  float amb=.16+.42*sky;
  rgb=c*(amb+sh*dif*.87);
  rgb+=vec3(.055,.061,.12)*sky*sky;
  rgb+=sh*dif*vec3(.112,.084,.060);
  rgb+=vec3(.14,.137,.25)*pow(max(0.,n.y),5.);
  if(id==6||id==7||id==5||id==2||id==3||id==14||id==13){float cap=smoothstep(.89,.999,n.y);vec3 top=c*.64+vec3(.27,.30,.37);if(id==6)top=vec3(.67,.58,.79);if(id==5)top=vec3(.96,.77,.74);rgb=mix(rgb,top,cap*.95);}
  bool gloss=id==1||id==6||id==7||id==10||id==12||id==15||id==17||id==18||id==19||id==20;
  float sp=pow(max(0.,dot(n,normalize(light-rd))),id==20?11.:gloss?22.:42.);
  rgb+=sh*sp*vec3(1.,.78,.64)*(id==20?.34:gloss?.23:.095);
  rgb+=pow(1.-max(0.,dot(-rd,n)),4.)*max(n.y,0.)*vec3(.20,.24,.41)*(gloss?.88:.32);
  if(id==1 && n.y>.45)rgb=mix(rgb,vec3(.345,.245,.575)+vec3(.23,.27,.43)*pow(1.-max(0.,dot(n,-rd)),4.),.78);
 }
 float fog=id<0?1.-exp(-pow(max(0.,t-7.)*.028,1.65)):min(.105,max(0.,t-15.)*.0045);
 return mix(rgb,vec3(.706,.733,.850),fog);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){vec2 uv=(fragCoord-.5*iResolution.xy)*360./iResolution.y;fragColor=vec4(image(uv),1);}
