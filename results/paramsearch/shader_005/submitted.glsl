const float PX=1.6, TILE=25.6;
const vec3 SKY=vec3(90,145,245)/255.;
const vec3 INK=vec3(1,1,1)/255.;
const vec3 WHITE=vec3(255)/255.;
const vec3 ORANGE=vec3(230,87,13)/255.;
const vec3 PEACH=vec3(255,203,166)/255.;
const vec3 GREEN=vec3(0,174,0)/255.;
const vec3 LIME=vec3(174,255,0)/255.;
const vec3 RED=vec3(173,49,19)/255.;
const vec3 OLIVE=vec3(113,113,0)/255.;
const vec3 GOLD=vec3(222,155,29)/255.;
const vec3 BROWN=vec3(142,66,0)/255.;
const vec3 CYAN=vec3(35,190,255)/255.;
bool box(vec2 p,float x,float y,float w,float h){return p.x>=x&&p.x<x+w&&p.y>=y&&p.y<y+h;}
bool bit(uint a,int x){return x>=0&&x<32&&((a>>uint(clamp(x,0,31)))&1u)!=0u;}
// Camera position in screen pixels, and jump elevations in the same units.
const vec2 CAM[29]=vec2[29](vec2(23,-102.4),vec2(24,-100),vec2(27,-64.4),vec2(28,-52.4),vec2(32,-4.4),vec2(33,6.6),vec2(34,19.6),vec2(40,89.6),vec2(45,148.6),vec2(55,267.6),vec2(61,339.6),vec2(66,398.6),vec2(77,529.8),vec2(87,647.8),vec2(98,777.6),vec2(109,908.6),vec2(115,979.4),vec2(116,991.6),vec2(121,1051.6),vec2(132,1182.2),vec2(142,1301.2),vec2(153,1430.2),vec2(164,1561.4),vec2(174,1680.4),vec2(185,1811.2),vec2(195,1929.8),vec2(219,1929.2),vec2(225,1999.2),vec2(251,2307.4));
const vec2 AIR[65]=vec2[65](vec2(0,0),vec2(50,0),vec2(51,17),vec2(53.5,53),vec2(55,53),vec2(57,43),vec2(59.6,0),vec2(60,0),vec2(61,20),vec2(63,49),vec2(64,59),vec2(66,52),vec2(68,23),vec2(70,0),vec2(71,0),vec2(72,16),vec2(74,57),vec2(77,76),vec2(78,74),vec2(80.7,51.2),vec2(82,51.2),vec2(84,35),vec2(86.7,0),vec2(92,0),vec2(93,18),vec2(96,69),vec2(98,79),vec2(99.3,81),vec2(101,76.8),vec2(102,76.8),vec2(104,59),vec2(106,9),vec2(106.6,0),vec2(108,5),vec2(109,22),vec2(112,80),vec2(115,114),vec2(116,119),vec2(117.5,122),vec2(119,116),vec2(121,93),vec2(123,54),vec2(125.7,0),vec2(127,12),vec2(129,18),vec2(132,0),vec2(133,0),vec2(136,68),vec2(137,84),vec2(140.5,123),vec2(142,120),vec2(144,103),vec2(146,97),vec2(148,63),vec2(151,0),vec2(163.3,0),vec2(164,12),vec2(166.6,62),vec2(168,54),vec2(169,45),vec2(172.8,0),vec2(182,0),vec2(185,59),vec2(188,34),vec2(190.3,0));
const vec2 LATE[13]=vec2[13](vec2(190.3,0),vec2(224.25,0),vec2(225,13),vec2(228,62),vec2(230,74),vec2(231,71),vec2(234,26),vec2(235,5),vec2(236,0),vec2(238,37),vec2(240,56),vec2(243,38),vec2(246,0));
float camera(float f){for(int i=1;i<29;i++){if(f<=CAM[i].x){vec2 a=CAM[i-1],b=CAM[i];return mix(a.y,b.y,clamp((f-a.x)/(b.x-a.x),0.,1.));}}return CAM[28].y+(f-251.)*11.85;}
float lift(float f){if(f>=190.3){for(int i=1;i<13;i++){vec2 a=LATE[i-1],b=LATE[i];if(f<=b.x)return mix(a.y,b.y,(f-a.x)/(b.x-a.x));}return 0.;}for(int i=1;i<65;i++){vec2 a=AIR[i-1],b=AIR[i];if(f<=b.x)return mix(a.y,b.y,(f-a.x)/(b.x-a.x));}return 0.;}
float oval(vec2 p,vec2 c,vec2 r){return (length((p-c)/r)-1.)*min(r.x,r.y);}
float cloudD(vec2 v,int n){float d=100.;for(int j=0;j<3;j++){if(j>=n)break;vec2 p=v-vec2(float(j)*16.,0);d=min(d,oval(p,vec2(15.,16.8),vec2(15.4,6.0)));d=min(d,oval(p,vec2(15.5,8.8),vec2(7.0,8.9)));d=min(d,oval(p,vec2(8.0,12.2),vec2(4.7,4.8)));d=min(d,oval(p,vec2(25.0,13.7),vec2(4.2,4.3)));}return d;}
void cloud(inout vec3 c,vec2 p,int n){if(!box(p,-1.,0.,34.+16.*float(n-1),24.))return;p=floor(p);float d=cloudD(p,n);if(d>0.)return;c=WHITE;float a=mod(p.x,16.);if(cloudD(p+vec2(0,1),n)>0.||cloudD(p-vec2(0,1),n)>0.||cloudD(p+vec2(1,0),n)>0.||cloudD(p-vec2(1,0),n)>0.)c=INK;else if((p.y>=16.&&cloudD(p+vec2(0,2.8),n)>0.&&(a<13.||p.y>20.))||((a==11.||a==17.)&&p.y==8.)||(a==9.&&p.y==10.))c=CYAN;}
void hill(inout vec3 c,vec2 p,float w){if(p.x<0.||p.x>=w||p.y>=0.||p.y< -36.)return;float x=floor(p.x),y=floor(-p.y-0.001);float u=min(x,w-1.-x);float h=min(u+1.,w*.5-5.);if(u>w*.5-11.)h=min(h,w*.5-5.-floor(pow(max(0.,w*.5-7.-u),2.)*.12));if(y>=h)return;c=(y>=h-1.)?INK:GREEN;vec2 q=vec2(x,y);if(box(q,w*.5+1.,w*.5-15.,2.,4.)||box(q,w*.5+4.,w*.5-12.,2.,4.))c=INK;if(w>60.&&(box(q,25.,8.,2.,4.)||box(q,28.,10.,2.,5.)||box(q,49.,8.,2.,4.)||box(q,52.,10.,2.,5.)))c=INK;}
float bushD(vec2 v,int n){float d=100.;for(int j=0;j<3;j++){if(j>=n)break;vec2 p=v-vec2(float(j)*16.,0.);d=min(d,oval(p,vec2(15.5,16.),vec2(16.2,8.)));d=min(d,oval(p,vec2(15.6,7.7),vec2(7.,7.5)));d=min(d,oval(p,vec2(7.4,12.),vec2(4.0,5.)));d=min(d,oval(p,vec2(25.,12.7),vec2(4.1,4.8)));if(j==n-1)d=min(d,oval(p,vec2(29.,15.5),vec2(1.8,4.8)));}return d;}
void bush(inout vec3 c,vec2 p,int n){if(!box(p,0.,0.,32.+16.*float(n-1),16.))return;p=floor(p);if(bushD(p,n)>0.)return;c=LIME;if(bushD(p-vec2(0,1),n)>0.||bushD(p+vec2(1,0),n)>0.||bushD(p-vec2(1,0),n)>0.)c=INK;else if(p.y<11.&&(bushD(p-vec2(0,2.4),n)>0.||mod(p.x+3.*p.y,17.)==1.))c=GREEN;}
vec3 ground(vec2 p){int x=int(p.x),y=int(p.y);vec3 c=ORANGE;int seam=y<10?9:(y<12?8:(y<13?7:9));if(x==seam&&y<13)c=PEACH;if(x==seam+1&&y<13)c=INK;if(y==0||x==0)c=PEACH;if(x==15)c=INK;if((y==6&&x>=11)||(y==11&&x>=11)||(y==13&&x>=1&&x<=7)||(y==14&&x>=1&&x<=3))c=INK;if((y==7&&x>=11)||(y==12&&x>=11)||(y==14&&x>=4&&x<=8)||(y==15&&x<=5))c=PEACH;if((x==6||x==7)&&y==12)c=INK;if(x==8&&y>=14)c=INK;if(x==9&&y>=14)c=PEACH;return c;}
vec3 brick(vec2 p){int x=int(p.x),y=int(p.y);if(y==0)return PEACH;if(y==3||y==7||y==11||y==15)return INK;int r=y/4;int s=(x+((r&1)==0?0:4))%8;if(s==7)return INK;if((r==0&&s==0)||(y==4&&s<3))return vec3(255,151,81)/255.;return ORANGE;}
vec3 question(vec2 p,float f,bool used){int x=int(p.x),y=int(p.y);vec3 fill=used?ORANGE:mix(ORANGE,vec3(255,161,66)/255.,step(.35,fract(f*.23)));if(x==15||y==15)return INK;if(!used&&(x==0||y==0))return vec3(255,149,72)/255.;if((x==2||x==13)&&(y==2||y==13))return INK;if(used)return fill;int k=y-4;uint mask=0u;if(k==0)mask=0x1f0u;if(k==1)mask=0x328u;if(k==2)mask=0x308u;if(k==3)mask=0x180u;if(k==4)mask=0xc0u;if(k==5)mask=0x40u;if(k==7)mask=0xc0u;if(bit(mask,x))return INK;if(bit(mask,x+1)||((y==2||y==14)&&x>2&&x<13))return vec3(255,182,105)/255.;return fill;}
void rowTiles(inout vec3 c,vec2 p,float start,float count,float y){vec2 q=p-vec2(start*16.,y);if(box(q,0.,0.,count*16.,16.))c=brick(vec2(mod(floor(q.x),16.),floor(q.y)));}
void qTile(inout vec3 c,vec2 p,float x,float y,float f,bool used){vec2 q=p-vec2(x*16.,y);if(box(q,0.,0.,16.,16.))c=question(floor(q),f,used);}
void pipe(inout vec3 c,vec2 p,float x,float height){p-=vec2(x*16.,200.875-height);if(!box(p,0.,0.,32.,height))return;bool top=p.y<16.;int u=int(p.x),v=int(p.y);int b=top?0:2;if(u<b||u>=32-b)return;if(u==b||u==31-b||v==0||v==14||v==15){c=INK;return;}c=GREEN;if(v==1||u==b+1||(u>=b+3&&u<=b+5)||(u>=b+7&&u<=b+11)||u==b+13||u==30-b)c=LIME;int z=top?23:22;if(u>=z&&u<z+4&&((u+v+(u-z)/2)%2==0))c=LIME;}
void goomba(inout vec3 c,vec2 p,float f,bool squashed){p=floor(p);if(!box(p,0.,0.,16.,16.))return;float x=p.x,y=p.y;if(squashed){if(y>=8.&&y<=12.&&abs(x-7.5)<(y==8.?4.:7.))c=y>10.?PEACH:BROWN;if(y>=13.&&y<15.&&abs(x-7.5)<7.)c=INK;return;}float w=min(8.,3.+floor(y*.77));if(y<11.&&abs(x-7.5)<w)c=BROWN;if(y>=10.&&y<14.&&x>=4.&&x<=11.)c=PEACH;if(y==10.&&x>=3.&&x<=12.)c=PEACH;if(y>=5.&&y<=9.&&((x>=4.&&x<=6.)||(x>=9.&&x<=11.)))c=PEACH;if((y==6.&&((x>=4.&&x<=6.)||(x>=9.&&x<=11.)))||(y==5.&&(x==4.||x==11.))||(y>=7.&&y<=9.&&(x==6.||x==9.)))c=INK;bool k=fract(f*.24)<.5;if(box(p,k?1.:2.,13.,6.,3.)||box(p,k?9.:8.,k?12.:14.,5.,k?3.:2.))c=INK;}
void enemy(inout vec3 c,vec2 s,float wx,float cam,float f,bool squashed){goomba(c,(s-vec2(wx-cam-12.8,296.4))/PX,f,squashed);}
void mushroom(inout vec3 c,vec2 p){p=floor(p);if(!box(p,0.,0.,16.,16.))return;float x=p.x,y=p.y;float w=min(8.,2.+y);if(y<11.&&abs(x-7.5)<w){c=GOLD;if(oval(p,vec2(9,3),vec2(3,3))<0.||oval(p,vec2(4,7),vec2(2.5,3))<0.||oval(p,vec2(15,9),vec2(3,2))<0.)c=RED;}if(box(p,4.,11.,8.,5.))c=PEACH;}
void koopa(inout vec3 c,vec2 p,float f){p=floor(p);if(!box(p,0.,0.,16.,24.))return;float x=p.x,y=p.y;if(oval(p,vec2(9.5,14.5),vec2(5.4,6.6))<0.){c=WHITE;if(oval(p,vec2(10,14),vec2(4.5,5.6))<0.)c=mod(x+2.*y,6.)<1.?GOLD:GREEN;}if(box(p,1.,4.,5.,7.)||box(p,3.,9.,4.,10.))c=GOLD;if(box(p,3.,0.,2.,7.)||box(p,4.,2.,2.,5.))c=WHITE;if(box(p,4.,5.,1.,3.))c=OLIVE;if(box(p,3.+mod(floor(f*.4),2.),20.,5.,3.)||box(p,10.,21.,4.,2.))c=GOLD;}
// Pixel masks for the plumber's hat and face.
const uint HEAD_R[7]=uint[7](0x01f0u,0x07f8u,0u,0u,0u,0u,0u);
const uint HEAD_H[7]=uint[7](0u,0u,0x0138u,0x010cu,0x041cu,0x03c0u,0u);
const uint HEAD_S[7]=uint[7](0u,0u,0x02c0u,0x06f0u,0x0be0u,0x0038u,0x01f0u);
void mario(inout vec3 c,vec2 p,int pose,bool big){p=floor(p);if(!box(p,0.,0.,16.,big?32.:16.))return;int x=int(p.x), y=int(p.y);int hx=x-(pose==3?1:0);int hy=y-(big&&pose==3?2:0);if(hy>=0&&hy<7){if(bit(HEAD_R[hy],hx))c=RED;if(bit(HEAD_S[hy],hx))c=GOLD;if(bit(HEAD_H[hy],hx))c=OLIVE;}
if(pose==3){if(box(p,13.,0.,2.,2.)||box(p,12.,1.,4.,3.))c=GOLD;}
if(big){if(y<8)return;int z=y-8;if(pose==3)z=y-10;int shift=pose==1&&z>17?-2:0;int j=x-shift;if(z>=0&&z<12&&j>=3&&j<=11)c=OLIVE;if(z>=2&&z<15&&j>=5&&j<=10)c=RED;if(z>=4&&z<11&&j>=2&&j<=5)c=OLIVE;if(z>=9&&z<14&&j>=2&&j<=5)c=GOLD;if(z>=10&&z<14&&pose!=3&&box(vec2(j,z),10.,10.,3.,4.))c=GOLD;if(z>=13&&z<=17&&j>=3&&j<=12)c=RED;if(z>=17&&z<=20&&((j>=3&&j<=6)||(j>=8&&j<=11)))c=RED;if(z>=20&&z<23&&j>=3&&j<=7)c=OLIVE;if(z>=20&&z<24&&j>=8&&j<=11)c=OLIVE;if(pose==3&&(box(p,0.,25.,3.,7.)||box(p,13.,23.,3.,6.)))c=OLIVE;if(pose==1&&box(p,10.,27.,4.,4.))c=OLIVE;return;}
if(y<7)return;int r=y-7;uint rh=0u,rr=0u,rs=0u;
if(pose==3){if(r==0)rh=0x3ffcu;if(r==1){rh=0x3e3eu;rr=0x01c0u;}if(r==2){rh=0xc01fu;rr=0x1be0u;}if(r==3){rs=0x001eu;rr=0x7de0u;}if(r==4){rr=0x7ff0u;rh=0x8000u;}if(r==5){rr=0x7ffeu;rh=0x8001u;}if(r==6){rr=0x1ffcu;rh=3u;}if(r==7){rr=0x03b8u;rh=3u;}if(r==8)rh=2u;}
else if(pose==1){if(r==0){rh=0x07f8u;rr=0x0010u;}if(r==1){rh=0x1f0cu;rr=0x00f0u;}if(r==2){rh=0x180eu;rr=0x07f0u;}if(r==3){rs=0x301cu;rr=0x0fe0u;}if(r==4){rs=0x1818u;rr=0x07e0u;}if(r==5)rr=0x0f78u;if(r==6){rr=0x1c38u;rh=7u;}if(r==7)rh=0x1c07u;if(r==8)rh=3u;}
else if(pose==2){if(r==0){rh=0x07f0u;rr=0x0040u;}if(r==1){rh=0x03f0u;rr=0x0040u;}if(r==2){rh=0x00e0u;rr=0x03c0u;}if(r==3){rr=0x07f0u;rs=0x0380u;}if(r==4){rr=0x03f0u;rs=0x0180u;}if(r==5)rr=0x01f0u;if(r==6){rr=0x00f0u;rh=0x0300u;}if(r==7)rh=0x0238u;if(r==8)rh=0x0078u;}
else {if(r==0){rh=0x03f0u;rr=0x0040u;}if(r==1){rh=0x07f0u;rr=0x0040u;}if(r==2){rh=0x01b0u;rr=0x03c0u;}if(r==3){rr=0x07f0u;rs=0x0300u;}if(r==4){rr=0x07f0u;rs=0x0180u;}if(r==5)rr=0x03e0u;if(r==6){rr=0x03e0u;rh=0x0010u;}if(r==7)rh=0x03e0u;if(r==8)rh=0x03c0u;}
if(bit(rh,x))c=OLIVE;if(bit(rr,x))c=RED;if(bit(rs,x))c=GOLD;}
const uint FONT[56]=uint[56](65u,65u,73u,73u,127u,119u,99u, 62u,99u,99u,99u,99u,99u,62u, 63u,99u,99u,63u,27u,51u,99u, 3u,3u,3u,3u,3u,3u,127u, 31u,51u,99u,99u,99u,51u,31u, 8u,12u,12u,12u,12u,12u,127u, 0u,0u,0u,127u,127u,0u,0u, 8u,12u,12u,12u,12u,12u,127u);
void mainImage(out vec4 fragColor,in vec2 fragCoord){vec2 s=vec2(fragCoord.x/iResolution.x,1.-fragCoord.y/iResolution.y)*vec2(640,360);s=floor(s)+.5;float f=mod(iTime,21.)*12.;vec3 c=INK;
if(f<23.5){vec2 q=floor((s-vec2(200,112))/3.2);int idx=int(floor(q.x/9.));int y=int(q.y);int x=int(mod(q.x,9.));if(idx>=0&&idx<=8&&idx!=5&&y>=0&&y<7&&x<7){int g=idx-(idx>5?1:0);if(bit(FONT[g*7+y],x))c=WHITE;}mario(c,(s-vec2(307.,163.))/3.0,1,false);fragColor=vec4(c,1.);return;}
float cam=camera(f);vec2 p=vec2((s.x+cam)/PX,s.y/PX);float wx=mod(p.x,768.);c=SKY;
cloud(c,vec2(mod(p.x-136.,768.),p.y-41.25),1);cloud(c,vec2(mod(p.x-296.,768.),p.y-25.25),1);cloud(c,vec2(mod(p.x-440.,768.),p.y-41.25),3);cloud(c,vec2(mod(p.x-584.,768.),p.y-25.25),2);
hill(c,vec2(wx,p.y-201.25),80.);hill(c,vec2(wx-256.,p.y-201.25),48.);
bush(c,vec2(mod(p.x-184.,768.),p.y-185.25),3);bush(c,vec2(mod(p.x-376.,768.),p.y-185.25),1);bush(c,vec2(mod(p.x-664.,768.),p.y-185.25),2);
float tx=p.x/16.;if(p.y>=201.25&&!(tx>=69.&&tx<71.)&&!(tx>=86.&&tx<89.))c=ground(floor(vec2(mod(p.x,16.),mod(p.y-201.25,16.))));
pipe(c,p,28.,32.);pipe(c,p,38.,48.);pipe(c,p,46.,64.);pipe(c,p,57.,64.);
rowTiles(c,p,19.,5.,137.25);qTile(c,p,16.,137.25,f,false);qTile(c,p,21.,73.25,f,false);qTile(c,p,20.,137.25,f,false);qTile(c,p,22.,137.25-max(0.,3.65-abs(f-66.)*2.2),f,f>=65.35);
if(f>=65.6&&f<70.2){float h=(f-65.6);vec2 t=p-vec2(22.*16.+8.,130.-h*10.+h*h*1.55);if(abs(t.x)<1.2+2.5*abs(sin(f*2.4))&&abs(t.y)<5.3)c=abs(t.x)<1.?WHITE:ORANGE;}
rowTiles(c,p,77.,3.,137.25);qTile(c,p,78.,137.25-max(0.,2.5-abs(f-185.)*1.8),f,f>=184.8);rowTiles(c,p,80.,8.,73.25);rowTiles(c,p,91.,4.,73.25);qTile(c,p,94.,73.25,f,false);rowTiles(c,p,94.,1.,137.25);rowTiles(c,p,100.,2.,137.25);qTile(c,p,106.,137.25,f,false);qTile(c,p,109.,137.25,f,false);qTile(c,p,112.,137.25,f,false);qTile(c,p,109.,73.25,f,false);
if(f>=186.&&f<202.){float d=f-186.;vec2 m=vec2(78.*16.+max(0.,d-8.)*2.6,137.25-min(16.,d*1.12));if(d>12.)m.y+=(d-12.)*(d-12.)*2.7;if(p.y<137.25||d>12.)mushroom(c,p-m);}
if(f<69.)enemy(c,s,564.4-(f-34.)*4.25,cam,f,false);
if(f>=73.&&f<127.)enemy(c,s,(1165.5-abs(f-110.2)*4.24)+max(0.,76.7-f)*1.9,cam,f,false);
if(f>=90.&&f<145.){enemy(c,s,1241.+abs(f-126.5)*4.27,cam,f,false);if(f<130.)enemy(c,s,1279.4+abs(f-126.5)*4.27,cam,f+1.,false);else if(f<138.5)enemy(c,s,1289.,cam,f,true);}
if(f>199.){float e=2518.-(f-219.)*4.24;enemy(c,s,e+38.5,cam,f,false);if(f<247.)enemy(c,s,e,cam,f,false);else if(f<250.5)enemy(c,s,e+11.,cam,f,true);}
if(f>235.)koopa(c,(s-vec2(2778.-(f-240.)*4.2-cam-13.,283.6))/PX,f);
float a=lift(f);bool big=f>=202.&&((f>=213.)||mod(floor((f-202.)*.74),2.)==1.);bool rest=f<27.6||(f>=195.&&f<219.);int pose=a>1.?3:(rest?0:int(mod(floor(f*.79)+1.,3.)));mario(c,(s-vec2(179.3,322.-a-(big?51.2:25.6)))/PX,pose,big);fragColor=vec4(c,1.);
}