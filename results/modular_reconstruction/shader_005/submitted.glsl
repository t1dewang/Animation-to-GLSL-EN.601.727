const vec3 SKY=vec3(92,148,252)/255.;
const vec3 INK=vec3(0.);
const vec3 ORANGE=vec3(230,91,16)/255.;
const vec3 LIGHT=vec3(255,204,197)/255.;
const vec3 GREEN=vec3(0,174,0)/255.;
const vec3 LIME=vec3(188,255,24)/255.;
const vec3 RED=vec3(179,51,16)/255.;
const vec3 OLIVE=vec3(108,114,0)/255.;
const vec3 GOLD=vec3(229,157,26)/255.;
bool box(vec2 p,float x,float y,float w,float h){return p.x>=x&&p.y>=y&&p.x<x+w&&p.y<y+h;}
float hash(vec2 p){return fract(sin(dot(p,vec2(97.47,52.13)))*4185.467);}
float camera(float f){return (clamp(f-24.,0.,171.)+max(f-219.,0.))*11.8666667;}
vec3 ground(vec2 q){
 float x=q.x,y=q.y;
 float a=8.+step(10.,y)+step(12.,y)-step(14.,y)*2.;
 float h=8.+step(2.,x)+step(4.,x)-step(7.,x);
 float k=12.-step(11.,x)-step(13.,x);
 if(y==0.||x==0.||x==a||y==h+1.&&x<a||y==k+1.&&x>a||y==14.&&x>12.)return LIGHT;
 if(x==a-1.||x==15.||y==15.||y==h&&x<a||y==k&&x>a||y==13.&&x>12.)return INK;
 return ORANGE;
}
vec3 tile(vec2 q,int type,float f){
 float x=q.x,y=q.y;
 if(type==0){if(y==0.)return LIGHT; if(y==15.||mod(y+1.,4.)==0.||mod(x+4.*mod(floor(y/4.),2.),8.)==7.)return INK;return ORANGE;}
 if(x==15.||y==15.||(x==0.&&(y==0.||y==14.)))return INK;
 if((x==2.||x==13.)&&(y==2.||y==13.))return INK;
 if(type==2)return ORANGE;
 bool sym=(y==3.&&x>=6.&&x<=9.)||(y==4.&&(x==5.||x==10.))||(y==5.&&(x==5.||x==10.||x==11.))||(y==6.&&x>=9.&&x<=11.)||(y==7.&&(x==8.||x==9.))||(y==8.&&x==8.)||(y==10.&&x>=7.&&x<=8.)||(y==11.&&x==8.);
 if(sym)return INK;
 if(x==0.||y==0.)return ORANGE;
 return mix(vec3(255,168,67)/255.,ORANGE,step(3.,mod(f+1.,6.))*.92);
}
vec3 pipe(vec2 q){
 float rim=step(15.,q.y),x=q.x-2.*rim,y=q.y,w=32.-4.*rim;
 if(x<0.||x>=w)return SKY;
 if(x==0.||x==w-1.||y==0.||y==14.)return INK;
 if(y==1.)return LIGHT;
 if(x<5.||x>=7.&&x<12.||x==14.||x>=w-4.)return LIME;
 if(x>=w-8.&&mod(x+y,2.)<1.)return LIME;
 return GREEN;
}
void hill(inout vec3 col,vec2 p,float x,float size){
 vec2 q=floor(vec2(p.x-x,p.y-322.)/1.6);float m=size*.5, u=q.x-m, y=q.y;
 if(abs(u)>=m||y>=0.||y< -m)return;
 float top=max(abs(u)-m,-m+4.);if(abs(u)<7.)top=-m+4.+floor(abs(u)*.26);
 if(y<top)return;
 col=y==top?INK:GREEN;
 if((u>=2.&&u<4.&&y>=-m+7.&&y<-m+11.)||(u>=5.&&u<7.&&y>=-m+4.&&y<-m+8.)||(size>60.&&((u>=-15.&&u<-13.&&y>=-13.&&y<-8.)||(u>=-12.&&u<-10.&&y>=-16.&&y<-11.))))col=INK;
}
float cloudTop(float x,float n){
 float d=abs(x-(15.+16.*clamp(floor((x-7.)/16.),0.,n-1.)));
 return d<2.?0.:d<4.?1.:d<6.?3.:d<8.?6.:8.+floor(d*.54);
}
void cloud(inout vec3 col,vec2 p,float x,float y,float n){
 vec2 q=floor((p-vec2(x,y))/1.6);float w=16.*(n+1.), a=q.x,b=q.y;
 if(a<0.||a>=w||b<0.||b>23.)return;
 float top=cloudTop(a,n);float bot=22.-floor(max(0.,abs(a-(w-1.)*.5)-(w*.5-8.))*.56)-step(5.,mod(a+1.,8.));
 if(b<top||b>bot||a<3.&&b<12.-a||a>w-4.&&b<14.-(w-a))return;
 if(b==top||b==bot||a==0.||a==w-1.||b<max(cloudTop(max(a-1.,0.),n),cloudTop(a+1.,n))-1.){col=INK;return;}
 col=vec3(1);
 if(b>=bot-3.&&mod(a+1.,8.)<5.||b==top+3.&&mod(a,7.)<2.)col=vec3(.30,.74,1.);
}
void bush(inout vec3 col,vec2 p,float x,float n){
 vec2 q=floor((p-vec2(x,296.4))/1.6);float a=q.x,b=q.y,w=16.*(n+1.);
 if(a<0.||a>=w||b<0.||b>=16.)return;
 float top=cloudTop(a,n);if(a<3.)top=max(top,13.-a);if(a>w-5.)top=max(top,7.+(a-w+5.)*2.);
 if(b<top)return;col=b==top?INK:LIME;
 if(b>top&&b<top+9.&&hash(q)>.84)col=GREEN;
}
void scenery(inout vec3 col,vec2 p){
 cloud(col,p,316.8,66.0,1.);cloud(col,p,572.8,40.4,1.);cloud(col,p,803.2,66.0,3.);cloud(col,p,1033.6,40.4,2.);
 cloud(col,p,1545.6,66.0,1.);cloud(col,p,1673.6,40.4,1.);cloud(col,p,2032.,66.0,3.);cloud(col,p,2262.4,40.4,2.);cloud(col,p,2774.4,66.0,1.);cloud(col,p,3030.4,40.4,1.);
 hill(col,p,98.4,80.);hill(col,p,507.2,48.);hill(col,p,1327.2,80.);hill(col,p,1736.,48.);hill(col,p,2556.,80.);hill(col,p,2965.6,48.);
 bush(col,p,-40.8,1.);bush(col,p,394.4,3.);bush(col,p,701.6,1.);bush(col,p,1162.4,2.);bush(col,p,1682.4,3.);bush(col,p,1928.8,1.);bush(col,p,2390.4,2.);bush(col,p,2851.2,3.);
}
bool span(int k,int a,int b){return k>=a&&k<=b;}
void level(inout vec3 col,vec2 p,float f){
 float tx=(p.x+3.2)/25.6;int t=int(floor(tx));
 if(p.y>=322.&&!span(t,73,74)&&!span(t,90,92)){col=ground(floor(vec2(fract(tx)*16.,mod((p.y-322.)/1.6,16.))));return;}
 if(span(t,32,33)||span(t,42,43)||span(t,50,51)||span(t,61,62)){
 int n=t<34?32:t<44?42:t<52?50:61;
 float y=n==32?270.8:n==42?245.2:219.6;
 if(p.y>=y&&p.y<322.){vec3 c=pipe(floor((p-vec2(float(n)*25.6-3.2,y))/1.6));if(c!=SKY)col=c;}
 }
 int tp=-1;
 float yy=p.y<160.?117.2:219.6;
 if(yy<150.){
 if(t==25||t==98||t==112)tp=1;
 if(span(t,84,91)||span(t,95,97))tp=0;
 }else{
 if(span(t,23,27)||span(t,81,83)||t==98||span(t,104,105))tp=0;
 if(t==20||t==24||t==26||t==82||t==108||t==111||t==114)tp=1;
 if(t==26&&f>=67.||t==82&&f>=187.)tp=2;
 }
 if(tp>=0&&p.y>=yy&&p.y<yy+25.6)col=tile(floor(vec2(fract(tx)*16.,(p.y-yy)/1.6)),tp,f);
}
const uint mh[8]=uint[8](0x00015400u,0x01555500u,0x006E8000u,0x02EEEA00u,0x02BBAA80u,0x02BFEA00u,0x00AAFC00u,0x002AA000u);
int getpix(uint n,int x){return int((n>>uint(2*x))&3u);}
void mario(inout vec3 col,vec2 p,float cx,float foot,bool big,int pose){
 vec2 q=floor((p-vec2(cx-12.8,foot-(big?51.2:25.6)))/1.6);int x=int(q.x),y=int(q.y);
 if(x<0||x>=16||y<0||y>=(big?32:16))return;
 int k=0;int yy=big?y-13:y-8;
 if((big?y<12:y<8)){
 int hh=big?int(floor(float(y)*.667)):y;
 int xx=15-x;
 if(hh==0&&span(x,5,9)||hh==1&&span(x,4,12))k=1;
 if(hh>=2&&hh<=6){
 int l=hh==2?4:hh<=5?3:5, r=hh==2?10:hh==3?12:hh==4?13:hh==5?12:11;
 if(span(x,l,r))k=2;
 if(hh==2&&span(x,4,6)||hh==3&&(x==3||x==5||x==8)||hh==4&&(x==3||x==5||x==6||x==9)||hh==5&&(x==3||span(x,8,11)))k=3;
 }
 if(hh==7&&span(x,6,10))k=2;
 }else{
 if(big)yy=int(floor(float(y-12)*.4));
 if(pose==3){
 if(yy<=2&&span(x,4,11))k=3;
 if(yy<=1&&span(x,11,14)||yy==3&&span(x,1,4))k=2;
 if(yy>=2&&yy<=5&&span(x,3,11))k=1;
 if(yy>=4&&yy<=6&&(span(x,1,4)||span(x,11,14)))k=3;
 if(yy==3&&span(x,2,4))k=2;
 if(yy>=5&&span(x,5,9))k=1;
 }else if(pose==0){
 if(yy<=2&&span(x,5,10))k=3;
 if(span(yy,2,5)&&span(x,5,10))k=1;
 if(span(yy,2,4)&&span(x,8,11))k=2;
 if(yy>=6&&span(x,5,9))k=3;
 }else{
 if(yy<=3&&span(x,4,10))k=3;
 if(span(yy,2,5)&&span(x,5,10))k=1;
 if(span(yy,2,3)&&span(x,pose==1?8:2,pose==1?12:5))k=2;
 if(yy>=5){if(pose==1&&(span(x,2,5)||span(x,10,13))||pose==2&&span(x,4+int(yy>6),10))k=3;}
 }
 }
 if(k>0)col=k==1?RED:k==2?GOLD:OLIVE;
}
void goomba(inout vec3 c,vec2 p,float cx,bool squashed,float f){
 vec2 q=floor((p-vec2(cx-12.8,296.4))/1.6);float x=q.x,y=q.y;
 if(squashed){if(y>=9.&&y<15.&&abs(x-7.5)<8.-abs(y-12.)*2.)c=y==13.?LIGHT:vec3(.57,.24,.01);return;}
 if(x<0.||x>=16.||y<0.||y>=16.)return;
 float d=abs(x-7.5);
 if(y<=10.&&d<min(8.,3.+y*.75))c=vec3(.58,.26,.02);
 if(y>=7.&&y<=10.&&(x==4.||x==6.||x==9.||x==11.))c=LIGHT;
 if(y>=5.&&y<=9.&&(x==5.||x==10.)||y==6.&&(x==6.||x==9.))c=INK;
 if(y>=11.&&y<=14.&&d<5.)c=LIGHT;
 if(y>=13.&&((x>=1.&&x<=5.&&y>=13.+mod(floor(f/2.),2.))||(x>=10.&&x<=14.&&y>=14.-mod(floor(f/2.),2.))))c=INK;
}
void mushroom(inout vec3 c,vec2 p,float cx,float y0){
 vec2 q=floor((p-vec2(cx-12.8,y0))/1.6);float d=abs(q.x-7.5),y=q.y;
 if(y>=0.&&y<=10.&&d<min(8.,3.+y*.83))c=(length(q-vec2(4,6))<2.7||length(q-vec2(11,3))<2.6||q.x>12.&&y>7.)?ORANGE:GOLD;
 if(y>=10.&&y<16.&&d<5.-step(14.,y))c=vec3(1.,.95,.84);
}
float jump(float f,float start,float end,float h){float t=clamp((f-start)/(end-start),0.,1.);return 4.*h*t*(1.-t);}
float playerHeight(float f){
 const vec2 pts[62]=vec2[62](vec2(24,0),vec2(50,0),vec2(53,45),vec2(54.5,52),vec2(56,45),vec2(59,0),vec2(60.5,0),vec2(62,39),vec2(64,62),vec2(65,60),vec2(68,22),vec2(69,0),vec2(72.6,0),vec2(73,8),vec2(76,63),vec2(79,86),vec2(80,83),vec2(84,24),vec2(85.1,0),vec2(93.65,0),vec2(94,8),vec2(98,79),vec2(101,97),vec2(102,93),vec2(106,41),vec2(108,0),vec2(110,41),vec2(114,104),vec2(117,121),vec2(118,119),vec2(122,63),vec2(124,8),vec2(125.9,34),vec2(127,33),vec2(130,0),vec2(132.6,0),vec2(134,29),vec2(138,99),vec2(141,122),vec2(142,120),vec2(146,87),vec2(150,13),vec2(150.7,0),vec2(162.8,0),vec2(166,45),vec2(167.5,50),vec2(170,31),vec2(172,0),vec2(181.35,0),vec2(182,17),vec2(185.5,61),vec2(186,60),vec2(190,4),vec2(190.2,0),vec2(224.7,0),vec2(228,49),vec2(230,71),vec2(232,61),vec2(236,6),vec2(240,56),vec2(244,12),vec2(248,20));
 for(int k=1;k<62;k++){if(f<pts[k].x){vec2 a=pts[k-1], b=pts[k];return mix(a.y,b.y,clamp((f-a.x)/(b.x-a.x),0.,1.));}}
 return max(0.,20.-(f-248.)*8.);
}
int glyph(int n,int y){
 const int g[63]=int[63](99,99,99,107,127,119,99, 62,99,99,99,99,99,62, 126,99,99,126,108,102,99, 96,96,96,96,96,96,127, 124,102,99,99,99,102,124, 0,0,0,0,0,0,0, 8,24,56,24,24,24,126, 0,0,0,126,0,0,0, 8,24,56,24,24,24,126);
 return g[n*7+y];
}
void title(inout vec3 c,vec2 p){
 vec2 q=floor((p-vec2(200.,112.))/vec2(3.2,3.2)); int r=int(q.y), a=int(q.x);
 if(q.x>=0.&&a<81&&q.y>=0.&&r<7){int x=a%9;if(x<7&&((glyph(a/9,r)>>(6-x))&1)==1)c=vec3(1.);}
 mario(c,p,328.,211.4,true,1);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 p=vec2(fragCoord.x,iResolution.y-fragCoord.y)*vec2(640.,360.)/iResolution.xy;
 float f=mod(iTime+0.00001,21.)*12.;vec3 c;
 if(f<24.){c=INK;title(c,p);}else{
 float cam=camera(f);vec2 w=p+vec2(cam,0.);c=SKY;scenery(c,w);level(c,w,f);
 if(f>=65.&&f<74.3){float a=(f-65.)/9.;float y=219.6-68.*4.*a*(1.-a);vec2 q=(w-vec2(675.2,y-12.))/vec2(4.+2.*cos(f*2.2),11.);if(dot(q,q)<1.&&w.y<219.6)c=abs(q.x)<.49?GOLD:ORANGE;}
 if(f>=187.&&f<204.95){float x=2108.8+max(0.,f-194.)*11.4;float y=219.6-25.6*clamp((f-187.)/8.,0.,1.)+max(0.,f-198.)*max(0.,f-198.)*4.2;if(w.y<219.6||f>=198.)mushroom(c,w,x,min(y,296.4));}
 if(f<66.)goomba(c,w,671.-4.33*(f-24.),false,f);
 if(f>=65.&&f<131.)goomba(c,w,1159.-4.37*(f-72.),false,f);
 if(f>=87.&&f<136.)goomba(c,w,1467.-4.35*(f-96.),false,f);
 if(f>=91.&&f<135.)goomba(c,w,1506.-4.35*(f-96.),f>=130.,f);
 if(f>=201.){goomba(c,w,2631.-4.38*(f-216.),false,f);goomba(c,w,2670.-4.38*(f-216.),f>=249.,f);}
 if(f>=232.){float x=2874.-4.35*(f-240.);vec2 z=floor((w-vec2(x,282.))/1.6);if(z.y>=0.&&z.y<24.&&z.x>=0.&&z.x<16.){if(z.y<14.&&abs(z.x-4.)<min(3.,.6+z.y*.24))c=z.y<7.?LIGHT:GOLD;if(length((z-vec2(9.,16.))*vec2(1.,.85))<5.)c=mod(z.x+z.y,3.)<1.?LIGHT:GREEN;if(z.y>=21.&&z.y<=23.&&z.x>=6.&&z.x<=13.)c=GOLD;}}
 float j=playerHeight(f);int pose=j>2.?3:1+int(mod(floor(f*1.5),3.));if(pose==3&&j<=2.)pose=0;if(f>=195.&&f<219.)pose=0;
 bool big=f>=216.||int(f)==206||int(f)==209||int(f)==211||int(f)==214;
 mario(c,p,192.,322.-j,big,pose);
 }
 fragColor=vec4(c,1.);
}