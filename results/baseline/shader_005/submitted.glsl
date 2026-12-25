#define C(a,b,c) (vec3(a,b,c)/255.)
const vec3 sky=C(91,146,246), black=C(0,0,0), white=C(255,255,255), cyan=C(59,189,255), green=C(0,171,0), lime=C(181,255,24), rust=C(226,91,16), cream=C(255,202,147);
bool span(int x,int a,int b){return x>=a&&x<b;}
bool rect(ivec2 p,int x,int y,int w,int h){return span(p.x,x,x+w)&&span(p.y,y,y+h);}
int px(uvec2 r,int x){const uint d[8]=uint[8](10000000u,1000000u,100000u,10000u,1000u,100u,10u,1u);uint v=x<8?r.x:r.y;if(010==8&&v<10000000u)return int((v>>uint(3*(7-x%8)))&7u);return int(v/d[x%8]%10u);}
#define R(a,b) uvec2(a,b)
vec3 stone(ivec2 p){const uvec2 s[16]=uvec2[16](
R(33333333,32333332),R(31111111,12311112),R(31111111,12311112),R(31111111,12311112),R(31111111,12311112),R(31111111,12311122),R(31111111,12311233),R(31111111,12322311),R(31111111,12333112),R(31111111,23111112),R(32111112,23111112),R(33222223,23111112),R(11333331,23111123),R(31111111,23112233),R(31111112,23223311),R(22222223,23331122));int k=px(s[p.y],p.x);return k==2?black:k==3?cream:rust;}
vec3 brick(ivec2 p){if(p.y==0)return cream;int row=p.y/4;if(p.y%4==3||((p.x+((row%2==0)?4:0))%8==7))return black;return rust;}
vec3 question(ivec2 p,bool used,int f){if(p.x==15||p.y==15)return black; if((p.x==2||p.x==13)&&(p.y==2||p.y==13))return black;
 if(used)return rust;
 const int q[11]=int[11](60,102,102,6,6,12,24,24,0,24,24);int x=p.x-4,y=p.y-3;
 if(span(x,0,8)&&span(y,0,11)&&((q[y]>>(7-x))&1)==1)return black;
 int pulse=f%15;vec3 a=pulse<5?C(255,162,62):pulse<9?C(255,135,44):rust;
 if(p.x==0||p.y==0)return mix(a,cream,.34);if(p.x==14||p.y==14)return rust;
 if(span(x,1,8)&&span(y,0,11)&&((q[y]>>(8-x))&1)==1)return mix(a,cream,.55);
 return a;}
float bump(int f,int start){int n=f-start;return n==0?2.:n==1?7.:n==2?4.:0.;}
int cloudShape(int x,int y,int n,bool bush){int w=16*(n+1);if(!span(x,0,w)||!span(y,0,bush?16:24))return 0;
 const int middle[16]=int[16](8,6,4,2,1,0,0,0,1,1,2,3,4,6,7,8);
 const int left[8]=int[8](13,12,11,10,9,9,8,8);
 const int right[8]=int[8](8,10,9,11,11,13,13,15);
 int z=(x-8)%16;int t=x<8?left[x]:x>=w-8?right[x-w+8]:middle[z];
 if(bush){t=max(0,t-1);if(y<t)return 0;if(y==t)return 1;if((y==5&&(z==4||z==9))||(y==7&&(z==2||z==7||z==11))||(y==9&&(z==0||z==13))||(x>=w-7&&y<t+3))return 3;return 2;}
 int b=21+int((x+4)%16>6 && (x+4)%16<12)+int((x+4)%16==9);
 if(x<7)b=14+x;if(x>=w-5)b=22-(x-w+6);
 if(y<t||y>b)return 0;if(y==t||y==b)return 1;
 int u=(x+4)%16;
 if((y==b-2&&u>=4&&u<=12)||(y==b-3&&(u==5||u==12||u==15))||(y==b-1&&u>=7&&u<=10)||(y==5&&(z==3||z==10))||(y==6&&(z==1||z==6||z==7||z==11)))return 3;
 return 2;}
vec3 scenery(ivec2 p){int x=(p.x%768+768)%768;int k=cloudShape((x-648+768)%768,p.y-42,1,false);if(k==0)k=cloudShape(x-40,p.y-26,1,false);if(k==0)k=cloudShape(x-184,p.y-42,3,false);if(k==0)k=cloudShape(x-328,p.y-26,2,false);
 if(k>0)return k==1?black:k==3?cyan:white;
 if(p.y<166||p.y>=201)return sky;
 int hx=x>=512?x-512:x;bool big=x>=512;int w=big?80:48;int h=w/2-5;int d=min(hx,w-1-hx);int v=200-p.y;
 if(hx<w&&v<=min(h-1,d)){int hh=min(h-1,d);if(d>h-5&&d<h-1)hh=h-2+(d-(h-4))/2; if(v<=hh){
 if(v==hh&&(v<=h-4||d< h-1||mod(float(hx),3.)==0.))return black;
 ivec2 a=ivec2(hx,v);
 if(rect(a,w/2+2,h-10,2,4)||rect(a,w/2+5,h-8,2,5)||(big&&(rect(a,25,8,2,4)||rect(a,28,10,2,5)||rect(a,49,8,2,4)||rect(a,52,10,2,5))))return black;
 return green;}}
 k=cloudShape((x-696+768)%768,p.y-185,3,true);if(k==0)k=cloudShape(x-120,p.y-185,1,true);if(k==0)k=cloudShape(x-408,p.y-185,2,true);
 return k==1?black:k==2?lime:k==3?green:sky;
}
vec3 pipe(ivec2 p){int x=p.x,y=p.y; if(y==0||y==14||x==0||x==31||(y>14&&(x==2||x==29)))return black;
 if(y==1||x<4||x>=29||span(x,6,12)||x==13||x>=27)return lime;
 if(x>=24&&(x+y)%2==0)return lime;return green;
}
int hero(ivec2 p,int pose,bool big){if(!rect(p,0,0,16,big?32:16))return 0;int x=p.x,y=p.y;
 const uvec2 head[7]=uvec2[7](R(00000111,11000000),R(00001111,11111100),R(00002223,32300000),R(00023233,32333000),R(00023223,33233300),R(00022333,32222000),R(00003333,33330000));
 const uvec2 jump[9]=uvec2[9](R(02222222,22200333),R(22222221,22223333),R(03322221,21221112),R(33332211,11111122),R(03331131,31111122),R(01111111,11111122),R(22111111,11111000),R(22111100,00000000),R(20000000,00000000));
 const uvec2 stand[9]=uvec2[9](R(00002212,22000000),R(00022212,21222000),R(00222211,11222200),R(00332131,31223300),R(00333111,11133300),R(00331111,11113300),R(00011100,11100000),R(00222000,02220000),R(02222000,02222000));
 const uvec2 run[9]=uvec2[9](R(00002212,20000000),R(00222222,21100000),R(02222221,21333000),R(03222211,11333300),R(00331131,31133000),R(01111111,11110000),R(11111111,11112200),R(22111000,01112200),R(22220000,00222200));
 const uvec2 stepP[9]=uvec2[9](R(00000221,22000000),R(00002221,22000000),R(00002221,21220000),R(00003311,11223300),R(00003331,11133300),R(00000311,11133000),R(00000111,11100000),R(00000221,12200000),R(00002220,02220000));
 if(big){int yy=y;if(y<12){int i=y*7/12;int v=px(head[i],x);if(pose==3&&x>=12&&y<5)v=(x==12&&y==0)?0:3;return v;}
 const uvec2 torso[10]=uvec2[10](R(00022222,22220000),R(00222222,22222000),R(00222222,12222000),R(00222221,12221000),R(02222211,11221000),R(02222111,11211000),R(03332111,31211000),R(03333111,11211300),R(00333111,11113300),R(00033111,11113000));
 if(y<22){int xx=x;if(pose==0)xx=x+1;if(pose==3)xx=x+1;if(!span(xx,0,16))return 0;return px(torso[y-12],xx);}
 int j=(yy-22)*9/10;return px(pose==3?jump[j]:pose==2?run[j]:pose==1?stand[j]:stepP[j],x);}
 if(y<7){int v=px(head[y],x);if(pose==3&&x>=13&&y<=2)v=(y==0&&x==13)?0:3;return v;}
 return px(pose==3?jump[y-7]:pose==2?run[y-7]:pose==1?stand[y-7]:stepP[y-7],x);}
vec3 hcolor(int k){return k==1?C(177,49,32):k==2?C(105,110,0):C(227,160,22);}
int goomba(ivec2 p,int f,bool squashed){if(!rect(p,0,0,16,16))return 0;
 if(squashed){if(p.y<8||p.y>13)return 0;int d=abs(2*p.x-15);return d>15-4*abs(p.y-11)?0:(p.y==12?3:(p.y==10&&d<7)?2:1);}
 const uvec2 s[16]=uvec2[16](R(00000011,11000000),R(00000111,11100000),R(00001111,11110000),R(00011111,11111000),R(00113111,11131100),R(01113211,11231110),R(01113221,12231110),R(11113233,33231111),R(11113333,33331111),R(11111333,33311111),R(01111333,33311110),R(00003333,33330000),R(00033333,33322000),R(00223333,33222200),R(02222333,33222200),R(02222200,00022000));
 return px(s[p.y],f%5<2?p.x:15-p.x);}
vec3 enemy(vec3 c,vec2 p,float left,int f,bool squashed){int g=goomba(ivec2(floor((p-vec2(left,296.))/1.6)),f,squashed);return g==0?c:g==1?C(144,69,0):g==2?black:C(255,207,157);}
vec3 shroom(vec3 c,ivec2 p){if(!rect(p,0,0,16,16))return c;int x=p.x,y=p.y;float dx=float(x)-7.5,dy=float(y)-7.;if(y<11&&dx*dx/60.+dy*dy/56.<1.){if((x<6&&y>=4&&y<10)||(x>8&&x<14&&y<6)||(x>=12&&y>=8))return C(192,53,22);return C(235,158,31);}if(rect(p,4,10,8,5)||rect(p,5,15,6,1))return C(255,232,192);return c;}
vec3 turtle(vec3 c,ivec2 p,int f){if(!rect(p,0,0,16,24))return c;int x=p.x,y=p.y;float dx=float(x)-9.5,dy=float(y)-15.;vec3 g=C(232,157,25);if(dx*dx/34.+dy*dy/35.<1.)return (dx*dx/25.+dy*dy/26.>1.)?white:((x+2*y)%6<2?C(153,211,27):C(55,127,0));if(rect(p,4,12,2,9)||rect(p,3,8,3,5)||rect(p,0,7,6,4)||rect(p,1,4,4,5)||rect(p,2,20,10,2)||rect(p,f%4<2?8:4,22,5,2))return g;if(rect(p,2,2,3,6)||rect(p,3,0,2,3))return x==3&&y==5?black:white;return c;}
float playerTop(int f){
 const int a[9]=int[9](285,266,251,243,243,251,267,286,296);
 const int b[9]=int[9](277,258,245,237,237,245,258,275,296);
 const int c[14]=int[14](289,268,250,234,221,214,211,214,222,235,253,273,293,296);
 const int d[15]=int[15](289,267,248,229,218,205,202,200,203,211,223,237,256,275,296);
 const int e[21]=int[21](275,256,237,218,203,193,182,178,176,178,182,193,203,219,236,257,288,269,261,264,277);
 const int g[18]=int[18](289,267,248,229,213,197,187,179,176,176,179,187,196,210,226,244,263,283);
 const int h[8]=int[8](285,266,251,243,243,251,267,285);
 const int j[8]=int[8](290,266,247,237,237,242,254,272);
 const int l[25]=int[25](259,237,221,209,200,198,203,212,228,246,268,267,246,231,219,216,222,234,253,261,243,235,238,253,274);
 if(span(f,51,60))return float(a[f-51]);if(span(f,61,70))return float(b[f-61]);if(span(f,73,87))return float(c[f-73]);if(span(f,94,109))return float(d[f-94]);if(span(f,109,130))return float(e[f-109]);if(span(f,133,151))return float(g[f-133]);if(span(f,164,172))return float(h[f-164]);if(span(f,182,190))return float(j[f-182]);if(f==190)return 293.;if(span(f,225,250))return float(l[f-225]);
 return 296.;}
int letter(int ch,int row){const int glyph[42]=int[42](51,51,63,63,51,33,30,51,51,51,51,30,62,51,62,54,51,51,48,48,48,48,48,63,60,54,51,51,54,60,12,28,12,12,12,63,0,0,0,63,0,0);return glyph[ch*6+row];}
void mainImage(out vec4 fragColor,in vec2 fragCoord){vec2 p=vec2(fragCoord.x,iResolution.y-fragCoord.y)*vec2(640.,360.)/iResolution.xy;float frame=mod(iTime,21.)*12.;int f=int(floor(frame+.005));vec3 col=vec3(0.);
 if(f<24){ivec2 t=ivec2(floor((p-vec2(200.,112.))/3.6));if(rect(t,0,0,71,6)){int n=t.x/8;int ch=n<5?n:n==6||n==8?5:n==7?6:-1;int x=t.x%8;if(ch>=0&&x<6&&((letter(ch,t.y)>>(5-x))&1)>0)col=white;}
 int k=hero(ivec2(floor((p-vec2(315.2,163.2))/vec2(1.6,3.))),2,false);if(k>0)col=hcolor(k);fragColor=vec4(col,1);return;}
 float travel=min(frame-24.,171.)+max(frame-219.,0.);
 float origin=1.6*(318.-floor(travel*7.4166667+.12));
 ivec2 w=ivec2(floor(vec2(p.x-origin,p.y)/1.6));int tx=int(floor(float(w.x)/16.));int ix=w.x-16*tx;int y=w.y;
 col=scenery(w);
 if(y>=201&&!(span(tx,53,55)||span(tx,70,73)))col=stone(ivec2(ix,(y-201)%16));
 int q=0;int ry=-100;int isB=0;
 if(tx==0||span(tx,3,8)||span(tx,61,64)||tx==78||span(tx,84,86)||tx==90||tx==93||tx==96){ry=137;isB=1;if(tx==0||tx==4||tx==6||tx==62||tx==90||tx==93||tx==96)q=1;}
 if(tx==5||span(tx,64,72)||span(tx,75,79)||tx==93){if(span(y,73,89)){ry=73;isB=1;q=(tx==5||tx==78||tx==93)?1:0;}}
 if(ry==137&&tx==6&&f>=64){q=2;ry-=int(bump(f,64));}if(ry==137&&tx==62&&f>=185){q=2;ry-=int(bump(f,185));}
 if(tx==6&&span(f,65,75)){const int ct[10]=int[10](212,197,174,154,133,128,149,170,192,213);float wid=(f%4==1)?4.:(f%4==2)?2.:1.;float cx=abs(float(ix)-7.5);float cy=(p.y-float(ct[f-65]))/1.6;if(cx<=wid&&cy>=0.&&cy<14.&&cx/wid*.30+abs(cy-7.)/7.<1.1)col=cx>1.5?C(228,146,0):C(255,231,163);}
 if(span(f,189,205)){float mx=origin+62.*25.6+max(0.,float(f-196))*11.8;float my=f<=196?194.+max(0.,float(196-f))*3.2:194.+max(0.,float(f-198))*max(0.,float(f-198))*2.65;col=shroom(col,ivec2(floor((p-vec2(mx,my))/1.6)));}
 if(isB==1&&span(y,ry,ry+16))col=q==0?brick(ivec2(ix,y-ry)):question(ivec2(ix,y-ry),q==2,f);
 if(y>=137&&y<201){int py=0;int start=0;if(span(tx,12,14)){py=169;start=12;}if(span(tx,22,24)){py=153;start=22;}if(span(tx,30,32)){py=137;start=30;}if(span(tx,41,43)){py=137;start=41;}
 if(py>0&&y>=py){int xx=w.x-start*16;int yy=y-py;if(yy<15||span(xx,2,30))col=pipe(ivec2(xx,yy));}}
 if(span(f,29,70))col=enemy(col,p,origin+82.-4.35*float(f-48),f,false);
 if(span(f,68,126)){float x=f<=78?576.-16.*float(f-72):f<=110?481.-7.75*float(f-78):234.-16.4*float(f-110);col=enemy(col,p,x,f,false);}
 if(span(f,94,145)){float x=f<=126?origin+947.-4.13*float(f-96):120.-7.5*float(f-126);col=enemy(col,p,x,f,false);
 if(f<124)col=enemy(col,p,x+38.4,f,false);else if(f<139)col=enemy(col,p,origin+868.,f,true);}
 if(f>=207){float x=f<=219?615.-4.3*float(f-210):origin+2096.-4.32*float(f-219);if(f<244)col=enemy(col,p,x,f,false);else col=enemy(col,p,origin+1993.,f,true);col=enemy(col,p,x+38.4,f,false);}
 if(f>=237){float x=origin+2366.-4.3*float(f-238);col=turtle(col,ivec2(floor((p-vec2(x,283.2+float(f%3==1)*1.6))/1.6)),f);}
 bool big=f>=214||(f>=205&&f%4<2);float top=playerTop(f);bool jumping=top<296.&&(!big||f>=225);int pose=jumping?3:(span(f,192,220)?0:f%3);
 if(big&&!jumping)top=pose==1?273.6:270.4;if(!big&&top==296.&&pose==1)top=297.6;
 int k=hero(ivec2(floor((p-vec2(179.2,top))/1.6)),pose,big);if(k>0)col=hcolor(k);
 fragColor=vec4(col,1.);
}