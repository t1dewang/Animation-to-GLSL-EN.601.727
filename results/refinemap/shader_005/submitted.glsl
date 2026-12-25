// World 1-1. Coordinates for the scenery are in console pixels.
const vec3 SKY=vec3(90,145,245)/255.;
const vec3 K=vec3(0.015), WHITE=vec3(1.);
const vec3 ORG=vec3(231,88,11)/255., CREAM=vec3(255,194,164)/255.;
const vec3 GREEN=vec3(0,174,0)/255., LIME=vec3(186,255,24)/255.;
const vec3 RED=vec3(171,51,17)/255., OLIVE=vec3(105,110,0)/255., GOLD=vec3(225,155,24)/255.;
const vec3 BROWN=vec3(137,68,4)/255.;
const float S=1.6, FLOOR_Y=322.;

const vec2 J[85]=vec2[85](
 vec2(24,0),vec2(50.8,0),vec2(52,22),vec2(53.5,45),vec2(55,54),vec2(56.1,50),vec2(57.4,38),vec2(58.5,22),vec2(59.6,0),
 vec2(60,0),vec2(61,19),vec2(62.5,43),vec2(64.5,55),vec2(66,51),vec2(67.6,31),vec2(69.5,0),vec2(71,0),
 vec2(71.8,0),vec2(73,34),vec2(74.5,61),vec2(76,76),vec2(77.4,77),vec2(79,65),vec2(80,52),vec2(82.3,52),vec2(84,46),vec2(85.5,32),vec2(87,0),
 vec2(92,0),vec2(93.5,25),vec2(95,52),vec2(96.5,68),vec2(98,77),vec2(99.6,83),vec2(101,76.8),vec2(103.6,76.8),vec2(105,69),vec2(106.6,52),vec2(108,33),vec2(109,21),vec2(110,0),
 vec2(110.4,0),vec2(112,50),vec2(113.5,88),vec2(115,114),vec2(116.7,120),vec2(118.4,117),vec2(120,105),vec2(121,93),vec2(122.5,70),vec2(124.3,32),vec2(125.6,0),vec2(127.5,22),vec2(129,23),vec2(132,0),
 vec2(133,0),vec2(134,22),vec2(135,45),vec2(136,68),vec2(137,84),vec2(139,110),vec2(141.3,121),vec2(142.7,120),vec2(145,106),vec2(145.6,102.4),vec2(146.2,102.4),vec2(148,89),vec2(150,61),vec2(152.4,0),
 vec2(163.3,0),vec2(164,12),vec2(165.5,39),vec2(167,55),vec2(168,54),vec2(169,45),vec2(170.4,28),vec2(172,0),
 vec2(181.7,0),vec2(183,29),vec2(184.7,57),vec2(185,59),vec2(186.1,48),vec2(188.4,24),vec2(190.15,0),vec2(224.3,0));
const vec2 JB[18]=vec2[18](vec2(224.3,0),vec2(225,13),vec2(226.5,40),vec2(228,59),vec2(229.5,72),vec2(230.5,74),vec2(231.6,67),vec2(233,48),vec2(234,26),vec2(235,5),vec2(236.1,0),vec2(237,15),vec2(238.5,41),vec2(240,56),vec2(242,57),vec2(244.4,36),vec2(247,0),vec2(252,0));
float heightMario(float f){
 // Match the short hops off the pipe rims and the quick landing after the stomp.
 if(f>=100. && f<=109.){
   // The second pipe hop crests just after takeoff, then lands before the next jump.
   const float hop[10]=float[10](81.23,96.,93.,85.,73.,59.,41.,21.,0.,21.);
   float u=f-100.;int i=min(8,int(u));
   return mix(hop[i],hop[i+1],u-float(i));
 }
 if(f>=118.4&&f<122.5){
   if(f<119.)return mix(117.,115.,(f-118.4)/.6);
   if(f<120.)return mix(115.,103.,f-119.);
   if(f<121.)return mix(103.,93.,f-120.);
   return mix(93.,70.,(f-121.)/1.5);
 }
 if(f>=110. && f<115.){
   if(f<111.)return mix(37.,60.,f-110.);
   if(f<112.)return mix(60.,77.,f-111.);
   if(f<113.5)return mix(77.,99.,(f-112.)/1.5);
   return mix(99.,114.,(f-113.5)/1.5);
 }
 if(f>=129. && f<132.)return max(0.,23.-23.*(f-129.));
 if(f>=146.2 && f<152.4){
   if(f<147.)return mix(102.4,71.,(f-146.2)/.8);
   if(f<148.)return mix(71.,54.,f-147.);
   return max(0.,54.-18.*(f-148.));
 }
 if(f<224.3){for(int i=1;i<84;i++)if(f<=J[i].x)return mix(J[i-1].y,J[i].y,clamp((f-J[i-1].x)/(J[i].x-J[i-1].x),0.,1.));}
 else {for(int i=1;i<18;i++)if(f<=JB[i].x)return mix(JB[i-1].y,JB[i].y,clamp((f-JB[i-1].x)/(JB[i].x-JB[i-1].x),0.,1.));}
 return 0.;
}
float cameraQ(float f){return 474.-11.875*(min(f,194.9)-27.+max(0.,f-219.));}
bool box(vec2 p,vec2 wh){return all(greaterThanEqual(p,vec2(0)))&&all(lessThan(p,wh));}
int pix(uvec2 r,int x){return int(((x<8?r.x:r.y)>>uint(28-4*(x%8)))&15u);}

// Sprite rows are palette indices, with index zero transparent.
const uvec2 MP[16]=uvec2[16](
 uvec2(0x00000111u,0x11000000u),uvec2(0x00001111u,0x11111000u),uvec2(0x00002223u,0x23200000u),uvec2(0x00023233u,0x23330000u),
 uvec2(0x00023223u,0x32333300u),uvec2(0x00022333u,0x22222000u),uvec2(0x00000333u,0x33330000u),uvec2(0x00002212u,0x22000000u),
 uvec2(0x00022212u,0x21222000u),uvec2(0x00222211u,0x11222200u),uvec2(0x00332131u,0x13123300u),uvec2(0x00333111u,0x11133300u),
 uvec2(0x00331111u,0x11113300u),uvec2(0x00001110u,0x01110000u),uvec2(0x00022200u,0x00222000u),uvec2(0x00222200u,0x00222200u));
const uvec2 MJ[16]=uvec2[16](
 uvec2(0x00000000u,0x00003330u),uvec2(0x00001111u,0x10003330u),uvec2(0x00011111u,0x11113220u),uvec2(0x00002223u,0x23222220u),
 uvec2(0x00023233u,0x23332200u),uvec2(0x00023223u,0x32333300u),uvec2(0x00022333u,0x22222000u),uvec2(0x00000333u,0x33330000u),
 uvec2(0x00022221u,0x22210000u),uvec2(0x00222222u,0x12221000u),uvec2(0x33222211u,0x11111202u),uvec2(0x33302213u,0x11113122u),
 uvec2(0x33021111u,0x11111122u),uvec2(0x00221111u,0x11111222u),uvec2(0x02221111u,0x10000000u),uvec2(0x02220000u,0x00000000u));
const uvec2 MR[16]=uvec2[16](
 uvec2(0x00000111u,0x11000000u),uvec2(0x00001111u,0x11111000u),uvec2(0x00002223u,0x23200000u),uvec2(0x00023233u,0x23330000u),
 uvec2(0x00023223u,0x32333300u),uvec2(0x00022333u,0x22222000u),uvec2(0x00000333u,0x33330000u),uvec2(0x00022221u,0x22200000u),
 uvec2(0x33322222u,0x12220000u),uvec2(0x33332222u,0x11123330u),uvec2(0x00322111u,0x13133330u),uvec2(0x00001111u,0x11113300u),
 uvec2(0x00011111u,0x11111000u),uvec2(0x22111110u,0x01111000u),uvec2(0x22211100u,0x00022200u),uvec2(0x22220000u,0x00022220u));
int mario(vec2 p,bool big,int pose){
 if(!box(p,vec2(16,big?32.:16.)))return 0;
 int x=int(p.x),y=int(p.y);
 if(!big){if(pose==1)return pix(MJ[y],x);if(pose==2)return pix(MR[y],x);if(pose==3&&y>=8){x+=1;if(x>15)return 0;}return pix(MP[y],x);}
 bool jump=pose==1;
 if(y<12){int yy=clamp((y-(jump?1:0))*2/3,0,7);if(jump&&y<5&&x>=12&&x<=14)return 3;return pix(MP[yy],x);}
 int d=y-12;
 if(jump){if(d<4){if(x>=4&&x<=12)return x==9?1:2;}else if(d<11){if(x>=2&&x<=12)return x<=4?(d<8?2:3):(x<8?2:1);}else if(d<17){if(x>=3&&x<=14)return x>=12?2:1;}else if(x>=1&&x<=6)return x<=3?2:1;}
 else {int sway=(pose==2&&d>=15)?2:0; x-=sway;
 if(d<3&&x>=5&&x<=11)return x==8?1:2;
 if(d>=3&&d<11&&x>=4&&x<=12)return x>=10?(d>=7?3:2):(x<7?2:1);
 if(d>=11&&d<16&&x>=5&&x<=12)return 1;
 if(d>=16&&x>=5&&x<=10)return d<19?1:2;
 if(d>=17&&pose==2&&x>=0&&x<=4)return 2;
 }return 0;
}
vec3 marioColor(int a){return a==1?RED:(a==2?OLIVE:GOLD);}

const uvec2 GO[16]=uvec2[16](
 uvec2(0x00000011u,0x11000000u),uvec2(0x00000111u,0x11100000u),uvec2(0x00001111u,0x11110000u),uvec2(0x00011111u,0x11111000u),
 uvec2(0x00121111u,0x11121100u),uvec2(0x01132111u,0x11231110u),uvec2(0x01133211u,0x12331110u),uvec2(0x11132322u,0x22323111u),
 uvec2(0x11132311u,0x11323111u),uvec2(0x11133311u,0x11333111u),uvec2(0x01111111u,0x11111110u),uvec2(0x00003333u,0x33330000u),
 uvec2(0x00033333u,0x33333000u),uvec2(0x00223333u,0x33322200u),uvec2(0x02222233u,0x33222220u),uvec2(0x02222220u,0x00222220u));
void goomba(inout vec3 c,vec2 q,float sx,float f,bool squashed){
 vec2 p=floor(vec2((q.x-sx)/S+8.,(q.y-FLOOR_Y)/S+16.));
 if(!box(p,vec2(16)))return;
 if(squashed){float d=abs(p.x-7.5);if(p.y>=9.+floor(d*.28)&&p.y<14.)c=BROWN;if(p.y==13.&&d<5.)c=CREAM;if(p.y==14.&&d<4.)c=K;return;}
 int x=int(p.x),y=int(p.y);if(y>=13&&mod(f,4.)<2.)x=15-x;
 int a=pix(GO[y],x);if(y==15&&x>10&&mod(f,4.)<2.)a=0;if(a!=0)c=a==1?BROWN:a==2?K:CREAM;
}
const int CT[32]=int[32](13,12,11,10,10,9,8,9,7,6,3,2,1,0,0,0,0,1,2,4,5,7,9,10,7,10,12,9,12,13,13,14);
const int CB[32]=int[32](14,15,17,18,19,19,20,21,21,22,22,22,22,21,21,22,22,22,22,22,22,21,21,21,20,21,20,20,19,19,18,17);
int cloudShape(ivec2 p,int n){for(int i=0;i<3;i++){if(i>=n)break;int x=p.x-i*16;if(x>=0&&x<32&&p.y>=CT[x]&&p.y<=CB[x])return 1;}return 0;}
void cloud(inout vec3 c,vec2 q,vec2 at,int n){
 ivec2 p=ivec2(q-at);if(q.x<at.x||q.y<at.y||p.x>=16*(n+1)||p.y>=23)return;
 if(cloudShape(p,n)==0)return;
 bool edge=cloudShape(p+ivec2(0,1),n)==0||cloudShape(p-ivec2(0,1),n)==0||cloudShape(p+ivec2(1,0),n)==0||cloudShape(p-ivec2(1,0),n)==0;
 int x=p.x%16,y=p.y;
 c=edge?K:WHITE;
 if(!edge&&((y>=18&&y<=21&&((x+y*3)%10<5))||(y==16&&x==4)||(y==7&&(x==9||x==13))||(y==5&&x==14)))c=vec3(.09,.73,1.);
}
void hill(inout vec3 c,vec2 q,float a,bool big){
 float w=big?80.:48.;float x=q.x-a;
 if(x<0.||x>=w||q.y>=0.)return;
 float dx=abs(x-(w-1.)*.5),r=big?10.:9.;
 float h=floor(dx>r?(w*.5-dx):w*.5-r*.5-dx*dx/(2.*r))-1.;
 if(q.y< -h)return;
 c=q.y== -h?K:GREEN;
 if((x>=w*.5+1.&&x<w*.5+3.&&q.y>=-h+6.&&q.y<-h+10.)||(x>=w*.5+4.&&x<w*.5+6.&&q.y>=-h+3.&&q.y<-h+8.))c=K;
 if(big){float xx=mod(x-24.,24.);if(x>=24.&&x<55.&&((xx<2.&&q.y>=-12.&&q.y<=-9.)||(xx>=3.&&xx<5.&&q.y>=-15.&&q.y<=-11.)))c=K;}
}
const int BH[32]=int[32](1,4,4,6,7,8,8,9,10,11,13,14,15,16,16,16,16,15,14,13,12,10,9,9,8,7,8,6,4,5,4,2);
void bush(inout vec3 c,vec2 q,float a,int n){
 int x=int(q.x-a), h=0;if(q.x<a||x>=16*(n+1)||q.y>=0.||q.y< -16.)return;
 for(int i=0;i<3;i++){if(i>=n)break;int k=x-16*i;if(k>=0&&k<32)h=max(h,BH[k]);}
 if(q.y<float(-h))return;
 c=LIME;if(q.y==float(-h))c=K;
 else if((int(-q.y)+x*3)%17==0&&q.y<float(-h+7))c=GREEN;
}
void pipe(inout vec3 c,vec2 q,float a,float h){
 float y=q.y+h,x=q.x-a;if(y<0.||y>=h||x<0.||x>=32.)return;
 bool lip=y<16.;if(!lip&&(x<2.||x>=30.))return;
 float l=x-(lip?0.:2.), right=lip?31.:27.;
 if(l==0.||l==right||y==0.||y==15.){c=K;return;}
 if(l<5.||(l>=7.&&l<=11.)||l>=right-3.)c=LIME;else c=GREEN;
 if(l>=right-7.&&l<right-3.)c=mod(l+y,2.)==0.?GREEN:LIME;
 if(y==1.)c=GREEN;
}
// The camera scrolls on the same pixel grid as the level tiles.
float consoleCamera(float f){
 float x=496.7-7.414*min(f,195.);
 if(f>219.)x=-949.45-7.414*(f-219.);
 return S*floor(x+.001);
}
#define cameraQ consoleCamera
vec3 rock(vec2 p){
 int x=int(mod(p.x,16.)),y=int(mod(p.y,16.));
 // Highlights and dark seams trace the irregular stones, not a brick grid.
 const int crack[16]=int[16](8,8,8,8,8,8,8,8,7,7,6,6,5,5,5,5);
 const int arc[16]=int[16](16,16,16,16,16,16,10,11,12,12,12,11,11,10,9,8);
 if(y==0)return x==15?K:CREAM;
 if(x==0)return CREAM;
 if(x==15||x==crack[y])return K;
 if(y==arc[x])return K;
 if(x==crack[y]+1||y==arc[x]+1)return CREAM;
 if(y==15&&x<5)return K;
 return ORG;
}
vec3 bricks(vec2 p){
 float y=mod(p.y,16.), x=mod(p.x,16.);
 if(y==0.)return CREAM;
 int row=int(y)/4;
 if(mod(y,4.)==3.||mod(x+float(row%2)*4.,8.)==7.)return K;
 return ORG;
}
const int QM[10]=int[10](60,102,102,6,12,24,24,0,24,24);
vec3 question(vec2 p,float f,bool used){
 int x=int(p.x),y=int(p.y);
 bool bright=mod(f+1.,8.)<4.;
 vec3 fill=used?ORG:(bright?vec3(1.,.62,.24):vec3(.95,.42,.08));
 if(y==15||x==15)return K;
 if(!used&&(x==0||y==0))return ORG;
 if((x==2||x==13)&&(y==2||y==13))return K;
 if(!used){int i=y-3,j=x-4;if(i>=0&&i<10&&j>=0&&j<7&&((QM[i]>>(6-j))&1)==1)return K;
 if(i>=1&&i<=10&&j>=1&&j<8&&((QM[i-1]>>(7-j))&1)==1)return vec3(1.,.8,.53);}
 return fill;
}
void row(inout vec3 c,vec2 p,float x,float y,float n){vec2 d=p-vec2(x,y);if(box(d,vec2(n*16.,16.)))c=bricks(d);}
void qb(inout vec3 c,vec2 p,float x,float y,float f,bool used,float bump){
 vec2 d=p-vec2(x,y-bump);if(box(d,vec2(16)))c=question(d,f,used);
}
void mushroom(inout vec3 c,vec2 p,float x,float y){
 vec2 d=p-vec2(x,y);if(!box(d,vec2(16)))return;
 float a=abs(d.x-7.5);
 if(d.y<11.&&a<min(8.,d.y+2.5))c=(d.x>=7.&&d.x<=11.&&d.y<5.)||(d.x<=5.&&d.y>=6.)||(d.x>=12.&&d.y>=7.)?RED:GOLD;
 if(d.y>=11.&&a<4.5)c=CREAM;
}
void koopa(inout vec3 c,vec2 q,float sx,float f){
 vec2 p=floor(vec2((q.x-sx)/S+8.,(q.y-FLOOR_Y)/S+24.));if(!box(p,vec2(16,24)))return;
 float y=p.y,x=p.x;
 if(y<13.&&x>=2.+max(0.,5.-y)&&x<=6.)c=(x==5.&&y<8.)?WHITE:GOLD;
 if(y>=9.&&y<20.&&x>=x*0.+max(5.,9.-(y-9.))&&x<=15.-max(0.,12.-y)){
 c=(x==6.||x==15.||y==19.||y==9.)?WHITE:((mod(x+floor(y*.5),4.)==0.)?LIME:GREEN);}
 if(y>=12.&&y<=15.&&x>=3.&&x<=7.)c=GOLD;
 if(y>=20.&&y<23.&&((x>=4.&&x<=7.)||(x>=10.&&x<=14.)))c=GOLD;
}
const uint FONT[56]=uint[56](
 195u,195u,195u,219u,219u,255u,231u,195u,
 126u,231u,195u,195u,195u,195u,231u,126u,
 252u,198u,198u,252u,216u,204u,198u,195u,
 192u,192u,192u,192u,192u,192u,192u,255u,
 248u,204u,198u,198u,198u,198u,204u,248u,
 24u,56u,24u,24u,24u,24u,24u,126u,
 0u,0u,0u,255u,255u,0u,0u,0u);
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 q=floor(vec2(fragCoord.x/iResolution.x,1.-fragCoord.y/iResolution.y)*vec2(640,360))+.5;
 float f=mod(iTime,21.)*12.;
 vec3 c=SKY;
 if(f<24.){
 c=K;vec2 pp=(q-vec2(200,112))/vec2(2.75,2.75);
 if(pp.y>=0.&&pp.y<8.&&pp.x>=0.){int col=int(floor(pp.x/10.45));int xx=int(mod(pp.x,10.45));int g=col<5?col:col==6||col==8?5:col==7?6:-1;if(g>=0&&g<=6&&xx<8&&((FONT[g*8+int(pp.y)]>>uint(7-xx))&1u)!=0u)c=WHITE;}
 if(q.y>=122.&&q.y<128.&&q.x>=402.&&q.x<424.)c=WHITE;
 int m=mario(floor((q-vec2(315,163))/vec2(1.6,1.5)),true,2);if(m!=0)c=marioColor(m);
 fragColor=vec4(c,1);return;
 }
 float cx=cameraQ(f);
 vec2 p=floor(vec2(q.x-cx,q.y-FLOOR_Y)/S+.0001);
 vec2 b=vec2(mod(p.x+256.,768.)-256.,p.y);
 cloud(c,b,vec2(-120,-160),1);cloud(c,b,vec2(40,-176),1);cloud(c,b,vec2(184,-160),3);cloud(c,b,vec2(328,-176),2);
 hill(c,b,-256.,true);hill(c,b,0.,false);
 bush(c,b,-72.,3);bush(c,b,120.,1);bush(c,b,408.,2);
 if(p.y>=0.&&!(p.x>=848.&&p.x<880.)&&!(p.x>=1120.&&p.x<1168.))c=rock(p);
 pipe(c,p,192.,32.);pipe(c,p,352.,48.);pipe(c,p,480.,64.);pipe(c,p,656.,64.);
 row(c,p,48.,-64.,1.);row(c,p,80.,-64.,1.);row(c,p,112.,-64.,1.);
 qb(c,p,0.,-64.,f,false,0.);qb(c,p,64.,-64.,f,false,0.);
 float bump=max(0.,3.5-abs(f-66.)*2.2);
 qb(c,p,96.,-64.,f,f>=65.,bump);
 qb(c,p,80.,-128.,f,false,0.);
 if(f>=65.3&&f<69.1){vec2 d=p-vec2(102.,-74.-floor(10.*sin((f-65.3)*.72)));if(box(d,vec2(5,11))&&!(d.x==0.&&(d.y<2.||d.y>8.)))c=d.x==1.?WHITE:GOLD;}
 if(f>=185.&&f<203.){
 float emerge=min(16.,(f-185.)*1.45), drift=max(f-196.,0.);
 float my=-64.-emerge+max(0.,drift-1.8)*8.;
 if(p.y< -64.||drift>2.)mushroom(c,p,992.+drift*3.1,my);
 }
 row(c,p,976.,-64.,1.);row(c,p,1008.,-64.,1.);
 qb(c,p,992.,-64.,f,f>=184.8,max(0.,1.4-abs(f-185.)*1.2));
 row(c,p,1024.,-128.,8.);row(c,p,1200.,-128.,3.);
 qb(c,p,1248.,-128.,f,false,0.);row(c,p,1248.,-64.,1.);row(c,p,1344.,-64.,2.);
 qb(c,p,1440.,-64.,f,false,0.);qb(c,p,1488.,-64.,f,false,0.);qb(c,p,1536.,-64.,f,false,0.);qb(c,p,1488.,-128.,f,false,0.);
 goomba(c,q,546.-16.12*(f-34.),f,false);
 if(f>67.&&f<126.){float sx= f<77.?509.-16.0*(f-77.): f<109.?509.-7.96*(f-77.):254.-15.5*(f-109.);goomba(c,q,sx,f,false);}
 if(f>87.&&f<145.){
 float a=584.-16.22*(f-98.);if(f>125.4)a=139.6-8.02*(f-125.4);
 goomba(c,q,a,f,false);
 float e=622.-16.22*(f-98.);if(f>=129.0)e=107.-11.87*(f-132.);
 if(f<138.)goomba(c,q,e,f,f>=128.8);
 }
 if(f>198.){float a=589.-4.27*(min(f,219.)-219.)-16.05*max(f-219.,0.);goomba(c,q,a,f,f>=249.);goomba(c,q,a+38.4,f+1.,false);}
 if(f>235.)koopa(c,q,600.-15.92*(f-240.),f);
 float h=heightMario(f);bool big=(f>=202.&&f<211.)?mod(f,3.)<1.65:f>=211.;
 int pose=h>3.?1: (f>=196.&&f<220.?0:(int(floor(f*1.46))%3==0?0:int(floor(f*1.46))%3+1));
 if(abs(h-52.)<.15&&(f>80.&&f<82.4))pose=2;
 if(abs(h-76.8)<.15&&(f>101.&&f<103.7))pose=2;
 float mx=192.;if(f<27.)mx=mix(155.,192.,clamp((f-24.)/3.,0.,1.));
 vec2 mp=floor(vec2((q.x-mx)/S+8.,(q.y-FLOOR_Y+h)/S+(big?32.:16.)));
 int m=mario(mp,big,pose);if(m!=0)c=marioColor(m);
 fragColor=vec4(c,1.);
}