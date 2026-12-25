const vec3 BLACK=vec3(0), WHITE=vec3(1), SKY=vec3(90,145,245)/255., ORANGE=vec3(229,91,13)/255., CREAM=vec3(255,201,165)/255., GREEN=vec3(0,177,0)/255., LIME=vec3(188,255,23)/255., CYAN=vec3(47,170,255)/255.;
const vec3 RED=vec3(181,49,33)/255., OLIVE=vec3(110,113,0)/255., GOLD=vec3(231,157,14)/255., BROWN=vec3(153,73,0)/255.;
bool inr(int a,int lo,int hi){return a>=lo&&a<hi;}
int md(int a,int b){return a-b*int(floor(float(a)/float(b)));}
int pix(uint a,uint b,int x){return int(( (x<8?a:b) >> uint((7-(x&7))*4))&15u);}
void mario(inout vec3 c,ivec2 p,int pose,bool big){
 int x=p.x,y=p.y; if(!inr(x,0,16)||!inr(y,0,big?32:16))return;
 uint a=0u,b=0u; int r=y;
 if(big){
 if(y<=11)r= y==0?0:y==1?0:y==2?1:y==3?2:y==4?2:y==5?3:y==6?4:y==7?4:y==8?5:y==9?5:y==10?6:7;
 else r=8+(y-12)*8/20;
 }
 if(r==0){a=0x00000111u;b=0x11000000u;} if(r==1){a=0x00001111u;b=0x11111100u;}
 if(r==2){a=0x00002223u;b=0x32300000u;} if(r==3){a=0x00023233u;b=0x32333300u;}
 if(r==4){a=0x00023223u;b=0x33233330u;} if(r==5){a=0x00002233u;b=0x32222000u;}
 if(r==6){a=0x00000333u;b=0x33330000u;}
 if(pose==3){
 if(r==0){a=0u;b=0x00000330u;} if(r==1){a=0x00000111u;b=0x11110333u;}
 if(r==2){a=0x00001111u;b=0x11111132u;}
 if(r==3){a=0x00002223u;b=0x32333320u;} if(r==4){a=0x00023233u;b=0x32333220u;}
 if(r==5){a=0x00023223u;b=0x33222200u;} if(r==6){a=0x00002233u;b=0x33332000u;}
 if(r==7){a=0x00222222u;b=0x22222000u;} if(r==8){a=0x03222212u;b=0x21120000u;}
 if(r==9){a=0x33322211u;b=0x11122220u;} if(r==10){a=0x03322113u;b=0x11312222u;}
 if(r==11){a=0x00221111u;b=0x11112222u;} if(r==12){a=0x02211111u;b=0x11111222u;}
 if(r==13){a=0x22111111u;b=0x11111000u;} if(r==14){a=0x22111110u;b=0x00000000u;} if(r==15){a=0x22000000u;b=0x00000000u;}
 }else{
 if(r==7){a=0x00002212u;b=0x22000000u;} if(r==8){a=0x00022212u;b=0x21222000u;}
 if(r==9){a=0x00222211u;b=0x11122200u;} if(r==10){a=0x00332213u;b=0x11322300u;}
 if(r==11){a=0x00333311u;b=0x11133300u;} if(r==12){a=0x00333111u;b=0x11133300u;}
 if(r==13){a=0x00001110u;b=0x01110000u;} if(r==14){a=0x00022200u;b=0x00222000u;} if(r==15){a=0x00222200u;b=0x00222200u;}
 if(pose==0){if(r>=7){a=0x00023222u;b=0x10000000u;} if(r==8||r==9){a=0x00022322u;b=0x11000000u;} if(r==10){a=0x00023331u;b=0x11100000u;} if(r==11||r==12){a=0x00001111u;b=0x11000000u;} if(r==13){a=0x00001111u;b=0x10000000u;} if(r==14||r==15){a=0x00002222u;b=0x22000000u;}}
 if(pose==2){if(r==7){a=0x00000212u;b=0x22000000u;} if(r==9){a=0x00003222u;b=0x21111000u;} if(r==10){a=0x00033321u;b=0x11110000u;} if(r==11||r==12){a=0x00001111u;b=0x11100000u;} if(r==13){a=0x00011110u;b=0x02200000u;} if(r==14){a=0x00222200u;b=0x02220000u;} if(r==15){a=0x02220000u;b=0x00000000u;}}
 if(pose==4){if(r==7){a=0x00002222u;b=0x21000000u;} if(r==8){a=0x00022222u;b=0x22133000u;} if(r==9){a=0x00022122u;b=0x21133330u;} if(r==10){a=0x00001111u;b=0x13133330u;} if(r==11){a=0x00011111u;b=0x11110000u;} if(r==12){a=0x00111111u;b=0x11111000u;} if(r==13){a=0x22211100u;b=0x11111000u;} if(r==14){a=0x22220000u;b=0x02220000u;} if(r==15){a=0x20000000u;b=0x02222200u;}}
 }
 int j=pix(a,b,x); if(j>0)c=j==1?RED:j==2?OLIVE:GOLD;
}
void goomba(inout vec3 c,ivec2 p,bool flip,bool squashed){
 int x=p.x,y=p.y;if(!inr(x,0,16)||!inr(y,0,16))return;if(flip)x=15-x;
 if(squashed){if(y>=8&&y<=12&&abs(x-7)<(y==8?4:y==9?7:8))c=y==11?CREAM:BROWN;if(y>=13&&((x>=1&&x<=6)||(x>=10&&x<=14))&&y<=14)c=BLACK;return;}
 uint a=0u,b=0u;
 if(y==0){a=0x00000011u;b=0x11000000u;} if(y==1){a=0x00000111u;b=0x11100000u;}
 if(y==2){a=0x00001111u;b=0x11110000u;} if(y==3){a=0x00011111u;b=0x11111000u;}
 if(y==4){a=0x00112111u;b=0x11121100u;} if(y==5){a=0x01113211u;b=0x11231110u;}
 if(y==6){a=0x01113221u;b=0x12231110u;} if(y==7){a=0x11113233u;b=0x33231111u;}
 if(y==8){a=0x11113233u;b=0x33231111u;} if(y==9){a=0x11113333u;b=0x33331111u;}
 if(y==10){a=0x01111133u;b=0x33111110u;} if(y==11){a=0x00003333u;b=0x33330000u;}
 if(y==12){a=0x00023333u;b=0x33332000u;} if(y==13){a=0x00222333u;b=0x33320000u;}
 if(y==14){a=0x02222220u;b=0x02220000u;} if(y==15){a=0x00222200u;b=0x00220000u;}
 int j=pix(a,b,x);if(j>0)c=j==1?BROWN:j==2?BLACK:CREAM;
}
void cloud(inout vec3 c,int x,int y,int count){
 if(!inr(x,0,16*(count+1))||!inr(y,0,24))return;
 // Outline and ridged underside, assembled from a repeated center segment.
 const int side[8]=int[8](12,11,11,10,10,9,9,8);
 const int peak[16]=int[16](7,6,3,2,1,0,0,0,1,2,3,5,6,4,7,8);
 const int tail[8]=int[8](8,10,9,12,11,13,14,16);
 const int low[32]=int[32](14,15,17,18,19,20,21,21,22,22,23,23,23,22,22,21,22,23,23,23,22,22,21,22,22,22,21,21,20,20,19,18);
 int xx=x>=8+count*16?x-(count-1)*16:x;
 int top=x<8?side[x]:x>=8+count*16?tail[x-8-count*16]:peak[(x-8)%16];
 int bottom=low[xx<24?xx%16+(xx>=16?0:0):xx];
 if(x<8)bottom=low[x];else if(x>=8+count*16)bottom=low[xx];else bottom=low[8+(x-8)%16];
 if(y<top||y>bottom)return;
 if(y==bottom||y==top||x==0||x==16*(count+1)-1){c=BLACK;return;}
 c=WHITE;
 int k=(x+2)%8;
 if((y==bottom-2&&k>=2&&k<=6)||(y==bottom-3&&k==2)||(y==bottom-4&&k==1)||(y==bottom-1&&k>=3&&k<=4)||(y==top+5&&(x%11==2||x%11==3))||(y==top+7&&(x%17==8)))c=CYAN;
}
void hill(inout vec3 c,int x,int y,bool large){
 int w=large?80:48,h=201-y; if(!inr(x,0,w)||!inr(h,1,36))return;
 int d=min(x,w-1-x); int high=d+1; if(d>=w/2-8){int u=d-(w/2-8);high=w/2-7+min(u/2,2)+(u>=5?1:0);}
 if(h>high)return;c=(h==high)?BLACK:GREEN;
 int px=x-w/2;
 if((px>=2&&px<=3&&inr(h,w/2-15,w/2-11))||(px>=5&&px<=6&&inr(h,w/2-12,w/2-7)))c=BLACK;
 if(large){int z=md(x-25,24);if(inr(x,25,56)&&((z<2&&inr(h,8,12))||(inr(z,4,6)&&inr(h,10,15))))c=BLACK;}
}
void bush(inout vec3 c,int x,int y,int count){
 if(!inr(x,0,16*(count+1))||!inr(y,185,201))return;
 const int a[8]=int[8](13,12,11,10,9,8,8,7);
 const int b[16]=int[16](7,6,3,2,1,0,0,0,1,2,3,4,6,7,7,6);
 const int d[8]=int[8](8,9,8,11,10,12,13,15);
 int h=x<8?a[x]:x>=8+count*16?d[x-8-count*16]:b[(x-8)%16];
 if(y-185<h)return;
 c=y-185==h?BLACK:LIME;
 if(y-185==h+5&&(x%8==4||x%9==0))c=GREEN;
}
vec3 floorTile(int x,int y){
 // Two interlocking columns of cracked orange stone.
 const int left[16]=int[16](0,0,0,0,0,0,0,0,0,0,0,1,2,4,7,8);
 int a=left[y];
 if(y==0)return CREAM;
 if(y>=12){if(x<2&&y>=14)return BLACK;if(y==15&&x>=2&&x<8)return CREAM;}
 if(x==0||x==9||(y>=9&&x==8&&y<13))return CREAM;
 if((x==10&&y<12)||(x==9&&y>=10&&y<=12)||(x==8&&y==13)||(y==14&&x>=3&&x<8)||(y==13&&x>=1&&x<4)||(y==12&&x==1))return BLACK;
 if(x>10){int z=x-11;
 if(y==8&&z>=1 || y==9&&z==0 || y==10&&z>=2 || y==11&&z==1 || y==12&&z==0 ||y==13&&z==0||y==15&&z>=0)return CREAM;
 if(y==9&&z>=1||y==10&&z==0||y==11&&z>=2||y==12&&z==1||y==14&&z>=0)return BLACK;
 }
 if((y==12&&x>=2&&x<=4)||(y==13&&x>=4&&x<=7)||(y==11&&x==1))return CREAM;
 return ORANGE;
}
vec3 brick(int x,int y){
 if(y==0)return CREAM;
 if(y%4==3)return BLACK;
 if(md(x+(y/4%2==0?0:4),8)==0)return BLACK;
 return ORANGE;
}
vec3 qblock(int x,int y,int phase,bool used){
 if(x==15||y==15)return BLACK;
 if((x==1||x==13)&&(y==1||y==13))return BLACK;
 if(used)return ORANGE;
 if(x==0||y==0)return ORANGE;
 const int sig[12]=int[12](0,28,34,33,1,2,4,8,8,0,8,0);
 int g=x-4,r=y-2;
 if(inr(g,0,6)&&inr(r,0,12)&&((sig[r]>>(5-g))&1)!=0)return BLACK;
 if(inr(g,0,6)&&inr(r,0,12)&&((sig[r]>>(min(6,6-g)))&1)!=0)return ORANGE;
 return mix(ORANGE,vec3(255,160,63)/255.,phase==0?1.:phase==1?.68:.05);
}
void pipe(inout vec3 c,int x,int y,int tall){
 if(!inr(y,0,tall)||!inr(x,0,32))return;
 if(y>=16){if(x<2||x>=30)return;x-=2;}
 int w=y<16?32:28;
 if(x==0||x==w-1||y==0||y==15){c=BLACK;return;}
 if(y==1){c=LIME;return;}
 if(y>=16)x+=1;
 if(x<5)c=LIME;else if(x<7)c=GREEN;else if(x<12)c=LIME;else if(x==12)c=GREEN;else if(x<15)c=LIME;else if(x<w-8)c=GREEN;else if(x<w-4)c=(x+y)%2==0?LIME:GREEN;else c=LIME;
}
void mushroom(inout vec3 c,int x,int y){
 if(!inr(x,0,16)||!inr(y,0,16))return;
 const int r[16]=int[16](2,3,5,6,7,7,8,8,8,8,7,6,4,4,3,2);
 if(min(x,15-x)<8-r[y])return;
 if(y>=11){if(x>=4&&x<=11)c=WHITE;return;}
 c=GOLD;if((x-4)*(x-4)+(y-7)*(y-7)<9||(x-9)*(x-9)+(y-2)*(y-2)<6||(x-14)*(x-14)+(y-8)*(y-8)<7)c=RED;
}
void koopa(inout vec3 c,int x,int y,int f){
 if(!inr(x,0,17)||!inr(y,0,24))return; int yy=y+((f/2)%2);
 if((x==3&&inr(yy,0,8))||(x==4&&inr(yy,2,9)))c=WHITE;
 if((inr(x,1,6)&&inr(y,6,15))||(inr(x,5,8)&&inr(y,9,19))||(inr(x,6,13)&&inr(y,17,21)))c=GOLD;
 if((x==3&&inr(y,5,9))||(x==6&&inr(y,19,22)))c=BROWN;
 int a=x-10,b=y-15;
 if(a*a+ b*b<=30){c=GREEN;if(md(x+y,4)==1&&md(x-y,5)<3)c=BLACK;if(b>=3||abs(a)>4)c=LIME;}
 if((inr(x,5,9)&&y==23)||(inr(x,11,16)&&y==22)||(inr(x,7,15)&&y==20))c=WHITE;
}
void title(inout vec3 c,vec2 q){
 ivec2 p=ivec2(floor((q-vec2(200.,112.))/3.2));
 int z=p.x/9,x=p.x%9,y=p.y;
 if(p.x>=0&&inr(z,0,9)&&inr(x,0,7)&&inr(y,0,7)){
 const int letters[63]=int[63](99,99,99,107,127,119,99, 62,99,99,99,99,99,62, 126,99,99,126,108,102,99, 96,96,96,96,96,96,127, 124,102,99,99,99,102,124, 0,0,0,0,0,0,0, 12,28,12,12,12,12,127, 0,0,0,127,127,0,0, 12,28,12,12,12,12,127);
 if(((letters[z*7+y]>>(6-x))&1)!=0)c=WHITE;
 }
 mario(c,ivec2(floor((q-vec2(315.,163.))/1.6)),4,true);
}
int rise(int f){
 if(inr(f,51,59)){const int a[8]=int[8](7,19,28,33,33,28,18,7);return a[f-51];}
 if(inr(f,61,69)){const int a[8]=int[8](12,24,32,37,37,32,24,13);return a[f-61];}
 if(inr(f,73,86)){const int a[13]=int[13](5,18,29,39,47,51,53,51,46,38,27,15,3);return a[f-73];}
 if(inr(f,94,108)){const int a[14]=int[14](5,18,30,41,48,56,59,60,58,53,46,37,25,13);return a[f-94];}
 if(inr(f,109,129)){const int a[20]=int[20](13,25,37,48,58,65,71,74,75,74,71,65,58,48,38,5,17,22,19,12);return a[f-109];}
 if(inr(f,133,151)){const int a[18]=int[18](5,18,30,42,52,61,68,73,75,75,73,68,63,54,44,33,21,8);return a[f-133];}
 if(inr(f,164,172)){const int a[8]=int[8](7,19,28,33,33,28,19,7);return a[f-164];}
 if(inr(f,182,191)){const int a[9]=int[9](10,22,31,36,37,34,26,15,3);return a[f-182];}
 if(inr(f,225,249)){const int a[24]=int[24](8,21,32,39,45,46,43,37,28,16,3,3,16,26,33,35,31,24,12,7,18,23,21,12);return a[f-225];}
 return 0;
}
void mainImage(out vec4 O,in vec2 F){
 vec2 q=vec2(F.x/iResolution.x,1.-F.y/iResolution.y)*vec2(640,360);
 int f=int(floor(mod(iTime,21.)*12.+.001));vec3 c=BLACK;
 if(f<24){title(c,q);O=vec4(c,1);return;}
 ivec2 p=ivec2(floor(q/1.6));
 int scroll=min(1206,-62+int(floor(float(f-24)*7.418)))+int(floor(float(max(0,f-219))*7.418+.15));
 int x=p.x+scroll,y=p.y,k=md(x,768);
 c=SKY;
 cloud(c,k-136,y-41,1); cloud(c,k-296,y-25,1);cloud(c,k-440,y-41,3);cloud(c,k-584,y-25,2);
 hill(c,k,y,true);hill(c,k-256,y,false);
 bush(c,k-184,y,3);bush(c,k-376,y,1);bush(c,k-664,y,2);
 if(y>=201&&(!inr(x,1104,1136))&&(!inr(x,1376,1424)))c=floorTile(md(x,16),md(y-201,16));
 pipe(c,x-448,y-169,32);pipe(c,x-608,y-153,48);pipe(c,x-736,y-137,64);pipe(c,x-912,y-137,64);
 int tx=int(floor(float(x)/16.)), u=md(x,16);
 if(inr(y,137,153)&&(inr(tx,19,24)||inr(tx,77,80)||tx==94||inr(tx,100,102))&&tx!=20&&tx!=22&&tx!=78)c=brick(u,y-137);
 if(inr(y,73,89)&&(inr(tx,80,88)||inr(tx,91,94)))c=brick(u,y-73);
 int phase=(f-1)%12;phase=phase<3?2:phase<5?1:0;
 int by=137;bool quest=false,used=false;
 if(tx==16||tx==20||tx==22||tx==78||tx==106||tx==109||tx==112)quest=true;
 if(tx==22&&f>=64){used=true;if(f<=66)by-=f==64?2:f==65?7:3;}
 if(tx==78&&f>=185){used=true;if(f<=187)by-=f==185?1:f==186?6:4;}
 if(quest&&inr(y,by,by+16))c=qblock(u,y-by,phase,used);
 if((tx==21||tx==94||tx==109)&&inr(y,73,89))c=qblock(u,y-73,phase,false);
 if(inr(f,66,75)){
 const int ys[9]=int[9](123,109,96,83,80,93,106,120,133);int cy=y-ys[f-66],cx=x-360;
 int w=(f%4==1?4:f%4==0?1:2);
 if(inr(cy,0,14)&&abs(cx)<=w-(cy==0||cy==13?1:0)&&y<by)c=(cx==0&&inr(cy,3,11))?CREAM:(cx<0?GOLD:ORANGE);
 }
 if(inr(f,189,205)){
 int mx=1248,my=137-max(0,(f-187)*2);
 if(f>=195){mx=1248+int(float(f-194)*7.35)-3;my=121;}
 if(f>=200){const int ys[5]=int[5](134,151,163,174,182);my=ys[f-200];}
 if(f>=195||y<137)mushroom(c,x-mx,y-my);
 }
 bool flip=(f/2)%2==0;
 if(f>=28&&f<70)goomba(c,ivec2(x-(int(floor(339.-2.55*float(f-36)))),y-185),flip,false);
 if(f>=69&&f<127){float z=f<79?726.-2.75*float(f-69):f<110?698.5+2.45*float(f-79):774.45-2.75*float(f-110);goomba(c,ivec2(x-int(floor(z)),y-185),flip,false);}
 if(f>=93&&f<145){float z=f<128?848.-2.7*float(f-96):761.6+2.45*float(f-128);goomba(c,ivec2(x-int(floor(z)),y-185),flip,false);
 if(f<124)goomba(c,ivec2(x-int(floor(z))+(-24),y-185),!flip,false);else if(f<138)goomba(c,ivec2(x-770,y-185),false,true);}
 if(f>=205){int gx=int(floor(1580.-2.75*float(f-216)));if(f<244)goomba(c,ivec2(x-gx,y-185),flip,false);else goomba(c,ivec2(x-1507,y-185),false,true);goomba(c,ivec2(x-gx-24,y-185),!flip,false);}
 if(f>=237)koopa(c,x-int(floor(1730.-2.75*float(f-240))),y-177,f);
 bool big=f>=210&&!(f<216&&f%3==1);
 int h=rise(f), pose=h>0?3:(f>=195&&f<220?0:((f*7+5)/8)%3);
 if(f==24||f==25)pose=1;
 mario(c,p-ivec2(112,201-(big?32:16)-h),pose,big);
 O=vec4(c,1.);
}