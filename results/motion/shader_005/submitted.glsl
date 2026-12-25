// Procedural 8-bit overworld. Coordinates use the original pixel grid.
const vec3 sky=vec3(90,145,246)/255.;
const vec3 blk=vec3(0), white=vec3(1), green=vec3(0,174,0)/255., lime=vec3(172,255,0)/255.;
const vec3 orange=vec3(229,88,0)/255., cream=vec3(255,198,156)/255., gold=vec3(255,158,42)/255.;
const vec3 red=vec3(171,47,0)/255., olive=vec3(113,112,0)/255., skin=vec3(226,153,22)/255.;
bool box(vec2 p,vec2 sz){return all(greaterThanEqual(p,vec2(0)))&&all(lessThan(p,sz));}
bool bit(int bits,int x){return ((bits>>x)&1)!=0;}
bool oval(vec2 p,vec2 r){return dot(p/r,p/r)<=1.;}
float seg(float p,float a,float b,float x,float y){return mix(x,y,clamp((p-a)/(b-a),0.,1.));}
float arc(float p,float a,float b,float x,float y,float h){float u=clamp((p-a)/(b-a),0.,1.);return mix(x,y,u)+4.*h*u*(1.-u);}
vec3 stone(vec2 p){
 float x=p.x,y=p.y; vec3 c=orange;
 // Irregular cobbles with a dark lower edge and a pale bevel.
 float m=y<6.?9.:y<10.?8.:y<13.?7.:y==13.?6.:y==14.?3.:1.;
 float q=x;
 if(y>=12.){if(y==12.&&x<3.)c=blk; if(y==13.&&x<4.)c=cream;}
 if(x==0.||y==0.)c=cream;
 if(x==m)c=blk;
 if(x==m+1.&&y<14.)c=cream;
 if(x==15.&&y>0.)c=blk;
 if(y==15.)c=(x<8.||x==10.)?cream:blk;
 if(y==9.&&x>=10.&&x<=14.)c=blk;
 if(y==10.&&x>=10.&&x<=14.)c=cream;
 if(y>=12.&&x==10.)c=cream;
 if(y==13.&&x>=12.&&x<=14.)c=blk;
 if(y==11.&&x==8.)c=blk;
 return c;
}
vec3 brick(vec2 p){float y=p.y,x=p.x; if(y==0.)return cream; if(y==3.||y==7.||y==11.||y==15.)return blk; return mod(x+(mod(floor(y/4.),2.)==0.?0.:4.),8.)==7.?blk:orange;}
vec3 question(vec2 p,float f,bool used){
 int x=int(p.x),y=int(p.y); if(x==15||y==15)return blk;
 if((x==1||x==13)&&(y==1||y==13))return blk;
 if(used)return orange;
 int r=y-3;
 int marks[11]=int[11](112,248,392,384,192,96,96,0,96,96,0);
 if(r>=0&&r<11&&bit(marks[r],x))return blk;
 if(r>=-1&&r<10&&bit(marks[r+1],x+1))return vec3(174,59,0)/255.;
 float phase=mod(floor(f*.5),12.);
 if(y==0||x==0)return orange;
 return mix(gold,vec3(248,119,12)/255.,phase<2.?0.55:0.);
}
void block(inout vec3 c,vec2 p,float x,float y,float f,bool q,bool used){vec2 a=p-vec2(x,y);if(box(a,vec2(16)))c=q?question(a,f,used):brick(a);}
void pipe(inout vec3 c,vec2 p,float x,float h){
 vec2 a=p-vec2(x,200.-h);if(!box(a,vec2(32,h)))return;
 bool rim=a.y<16.;float X=a.x;
 if(!rim&&(X<2.||X>=30.))return;
 if((rim&&(a.y==0.||a.y==15.||X==0.||X==31.))||(!rim&&(X==2.||X==29.))){c=blk;return;}
 if(!rim)X+=1.;
 c=(X<5.||(X>=7.&&X<13.)||(X>=14.&&X<16.)||X>=27.)?lime:green;
 if(X>=23.&&X<=27.)c=mod(X+a.y,2.)==0.?lime:green;
 if(a.y==1.)c=lime;
}
void hill(inout vec3 c,vec2 p,float x,bool big){
 vec2 a=p-vec2(x,200.);float w=big?80.:48.;if(a.x<0.||a.x>=w||a.y>=0.)return;
 float k=abs(a.x-(w-1.)*.5);
 float top=floor(max(0.,k-4.)+(big?-35.:-19.));
 if(a.y<top)return;
 c=a.y==top?blk:green;
 float ax=big?41.:25.;
 if((a.x==ax&&a.y>=top+7.&&a.y<top+11.)||(a.x>=ax+3.&&a.x<=ax+4.&&a.y>=top+4.&&a.y<top+8.))c=blk;
 if(big&&((a.x==25.&&a.y>=-12.&&a.y<=-9.)||(a.x==29.&&a.y>=-16.&&a.y<=-12.)||(a.x==53.&&a.y>=-12.&&a.y<=-9.)||(a.x==57.&&a.y>=-16.&&a.y<=-12.)))c=blk;
}
float bushShape(vec2 p,int n){
 float d=100.;
 for(int k=0;k<3;k++){if(k>=n)break;vec2 a=p-vec2(float(k)*16.,0);d=min(d,(length((a-vec2(15,-7))/vec2(7,9))-1.)*7.);d=min(d,(length((a-vec2(8,-2))/vec2(8,8))-1.)*8.);d=min(d,(length((a-vec2(24,-1))/vec2(7,8))-1.)*7.);}
 return d;
}
void bush(inout vec3 c,vec2 p,float x,int n){vec2 a=p-vec2(x,200);if(!box(a+vec2(0,17),vec2(16.*float(n)+16.,17)))return;float d=bushShape(a,n);if(d>0.35)return;c=d>-.6?blk:lime;float X=mod(a.x,16.);if((X==14.&&a.y==-10.)||(X==0.&&a.y==-12.)||(X==3.&&a.y==-8.)||(X==7.&&a.y==-9.))c=green;}
float cloudShape(vec2 p,int n){
 float d=100.;for(int k=0;k<3;k++){if(k>=n)break;vec2 a=p-vec2(float(k)*16.,0);
 d=min(d,length((a-vec2(15,8))/vec2(7,8))-1.);
 d=min(d,length((a-vec2(8,14))/vec2(8,6))-1.);
 d=min(d,length((a-vec2(14,16))/vec2(8,6.6))-1.);
 d=min(d,length((a-vec2(22,16))/vec2(9,6.6))-1.);
 d=min(d,length((a-vec2(23,12))/vec2(6,7))-1.);
 }return d;
}
void cloud(inout vec3 c,vec2 p,float x,float y,int n){
 vec2 a=p-vec2(x,y);if(!box(a,vec2(16.*float(n)+16.,24)))return;
 float d=cloudShape(a,n);if(d>0.)return;c=white;
 if(cloudShape(a+vec2(0,-1),n)>0.||cloudShape(a+vec2(0,1),n)>0.||cloudShape(a+vec2(1,0),n)>0.||cloudShape(a-vec2(1,0),n)>0.)c=blk;
 else{float X=mod(a.x,16.);if((a.y>=17.&&a.y<=20.&&mod(a.y+floor(X*.54),5.)<=1.&&X<15.)||(a.y<8.&&a.y==floor(6.-X*.23)&&X>=8.))c=vec3(.17,.75,1.);}
}
// Packed masks for the small player's hat, hair, face and clothing.
void mario(inout vec3 c,vec2 p,int pose,bool big){
 if(!box(p,vec2(16,big?32.:16.)))return;
 int x=int(p.x),y=int(p.y);
 if(big){
   if(y<12){y=int(floor(float(y)*.58));}
   else if(y<25){y=7+int(floor(float(y-12)*.46));}
   else y=13+int(floor(float(y-25)*.44));
 }
 int hats[16]=int[16](992,8184,0,0,0,0,0,64,192,448,960,2016,2032,1904,0,0);
 int brow[16]=int[16](0,0,1136,1104,2224,7176,0,432,824,4156,60,0,0,0,112,120);
 int face[16]=int[16](0,0,1920,3984,7760,1008,4080,0,0,3072,3080,1032,0,0,0,0);
 int r=hats[y],o=brow[y],s=face[y];
 if(pose==0){if(x<3||x>13)return;if(y>=7){r=(y<10?192:y<14?480:0);o=(y<10?496:y<12?48:y>=14?496:0);s=y>=9&&y<=12?896:0;}}
 if(pose==2&&y>=12){r=y==12?1008:y==13?816:0;o=y==14?1556:y==15?2060:0;}
 if(pose==3){if(y==0||y==1){s|=24576;}if(y>=7){r=y==7?1920:y==8?960:y==9?960:y==10?1920:y==11?4080:y==12?2032:y==13?2016:0;o=y==7?112:y==8?120:y==9?2044:y==10?32:y==11?0:y==12?3072:y==13?12:y==14?4:0;s=y==8?6144:y==9?4096:y==10?3080:y==11?8:0;}}
 if(bit(o,x))c=olive;if(bit(r,x))c=red;if(bit(s,x))c=skin;
}
void goomba(inout vec3 c,vec2 p,float f,bool squashed){
 if(!box(p,vec2(16,16)))return;int x=int(p.x),y=int(p.y);
 if(squashed){if(y>=9&&y<=13&&x>=abs(11-y)*2&&x<16-abs(11-y)*2)c=y==12?cream:y==13?blk:vec3(.59,.30,.06);return;}
 int left[16]=int[16](6,5,4,3,2,2,1,1,0,0,0,1,3,4,3,2);
 if(y<12&&x>=left[y]&&x<16-left[y])c=vec3(149,73,8)/255.;
 if(y>=5&&y<=9&&((x>=4&&x<7)||(x>=9&&x<12)))c=cream;
 if((y==5&&(x==3||x==12))||(y==6&&(x==4||x==11))||(y==7&&x>=5&&x<=10)||(y>=8&&y<=9&&(x==5||x==10)))c=blk;
 if(y>=10&&y<=14&&x>=4&&x<=11)c=cream;
 if(y>=13){int X=mod(floor(f*1.5),2.)==0.?x:15-x;if((X>=2&&X<=6&&y>=14)||(X>=10&&X<=13&&y==13)||(X>=11&&X<=14&&y>=14))c=blk;}
}
void mushroom(inout vec3 c,vec2 p){if(!box(p,vec2(16)))return; if(p.y>=9.&&p.y<=15.&&abs(p.x-7.5)<(p.y==15.?2.5:4.5))c=white; if(p.y<11.&&oval(p-vec2(7.5,7.5),vec2(7.8,7.8)))c=(oval(p-vec2(4,6),vec2(2.7,3))||oval(p-vec2(10,2),vec2(2,2.5))||oval(p-vec2(14,8),vec2(2)))?red:skin;}
float playerHeight(float f){
 if(f<50.5)return 0.;if(f<59.)return arc(f,50.5,59.,0.,0.,63.);if(f<61.)return 0.;
 if(f<64.)return seg(f,61.,64.,23.,60.);if(f<71.)return max(0.,60.-2.05*(f-64.)*(f-64.));if(f<72.7)return 0.;
 if(f<81.)return arc(f,72.7,81.,0.,52.,64.);if(f<83.)return 52.;if(f<87.)return seg(f,83.,87.,52.,0.);if(f<93.5)return 0.;
 if(f<106.5)return arc(f,93.5,106.5,0.,76.8,84.);if(f<112.)return 76.8;
 if(f<117.)return arc(f,112.,117.,76.8,102.4,21.);if(f<119.)return 102.4;if(f<124.)return 102.4*max(0.,1.-pow((f-119.)/5.,1.65));
 if(f<132.)return arc(f,124.,132.,10.,0.,52.);if(f<133.)return 0.;if(f<143.)return arc(f,133.,143.,0.,102.4,73.);if(f<145.)return 102.4;
 if(f<151.)return 102.4*max(0.,1.-pow((f-145.)/6.,1.65));if(f<164.)return 0.;if(f<174.)return arc(f,164.,174.,0.,0.,70.);
 if(f<181.7)return 0.;if(f<186.)return seg(f,181.7,186.,0.,60.);if(f<192.)return max(0.,60.-2.4*(f-186.)*(f-186.));if(f<224.4)return 0.;
 if(f<236.)return arc(f,224.4,236.,0.,5.,74.);if(f<245.)return arc(f,235.7,245.,0.,8.,74.);if(f<249.)return arc(f,245.,249.,8.,0.,19.);return 0.;
}
int glyph(int i,int y){
 int W[8]=int[8](195,195,195,219,219,255,231,195);int O[8]=int[8](126,231,195,195,195,195,231,126);int R[8]=int[8](63,99,99,63,27,51,99,195);int L[8]=int[8](3,3,3,3,3,3,195,255);int D[8]=int[8](63,99,195,195,195,195,99,63);int I[8]=int[8](24,30,24,24,24,24,24,255);
 if(i==0)return W[y];if(i==1)return O[y];if(i==2)return R[y];if(i==3)return L[y];if(i==4)return D[y];if(i==6||i==8)return I[y];if(i==7&& (y==4||y==5))return 255;return 0;
}
void mainImage(out vec4 fragColor,in vec2 fc){
 vec2 q=vec2(fc.x/iResolution.x,1.-fc.y/iResolution.y)*vec2(640,360);
 float f=mod(iTime,21.)*12.;vec3 c=sky;
 if(f<20.){
 c=blk;vec2 a=floor((q-vec2(200,112))/2.88);int i=int(floor(a.x/10.)); if(a.x>=0.&&a.y>=0.&&a.y<8.&&i<9&&mod(a.x,10.)<8.&&bit(glyph(i,int(a.y)),int(mod(a.x,10.))))c=white;
 mario(c,floor((q-vec2(311,162))/vec2(1.6,1.54)),1,true);
 fragColor=vec4(c,1);return;
 }
 float S=1.6*floor(2.+(f-24.)*7.417+.12);
 if(f>=195.&&f<219.)S=2032.;else if(f>=219.)S=2032.+1.6*floor((f-219.)*7.417+.2);
 S=min(S,f<219.?2032.:10000.);
 vec2 p=floor(vec2(q.x+S,q.y-2.)/1.6);
 vec2 bg=vec2(mod(p.x,768.),p.y);
 cloud(c,bg,200.,40.,1);cloud(c,bg,360.,24.,1);cloud(c,bg,504.,40.,3);cloud(c,bg,648.,24.,2);
 hill(c,bg,64.,true);hill(c,bg,320.,false);
 bush(c,bg,-40.,2);bush(c,bg,248.,3);bush(c,bg,440.,1);bush(c,bg,728.,2);
 if(p.y>=200.&&!(p.x>=1168.&&p.x<1200.)&&!(p.x>=1440.&&p.x<1488.))c=stone(mod(p,16.)-vec2(0,8.));
 if(p.y>=200.&&!(p.x>=1168.&&p.x<1200.)&&!(p.x>=1440.&&p.x<1488.))c=stone(vec2(mod(p.x,16.),mod(p.y-200.,16.)));
 pipe(c,p,512.,32.);pipe(c,p,672.,48.);pipe(c,p,800.,64.);pipe(c,p,976.,64.);
 if(f>=64.&&f<76.)mushroom(c,p-vec2(400.+max(0.,f-74.)*5.,136.-clamp((f-66.)*1.65,0.,16.)));
 if(f>=188.&&f<205.){float mx=1312.+max(0.,f-192.)*7.4;float my=136.-clamp((f-188.)*4.,0.,16.)+min(64.,max(0.,f-198.)*(9.+max(0.,f-198.)*2.));mushroom(c,p-vec2(mx,my));}
 if(p.y>=72.&&p.y<88.&&p.x>=1344.&&p.x<1472.)c=brick(vec2(mod(p.x,16.),p.y-72.));
 if(p.y>=72.&&p.y<88.&&p.x>=1520.&&p.x<1568.)c=brick(vec2(mod(p.x,16.),p.y-72.));
 block(c,p,1568.,72.,f,true,false);block(c,p,1808.,72.,f,true,false);
 block(c,p,320.,136.,f,true,false);block(c,p,400.,72.,f,true,false);
 for(int i=0;i<5;i++){float b=i==3&&f>=63.5&&f<66.?max(0.,5.-abs(f-64.5)*4.):0.;block(c,p,368.+float(i)*16.,136.-floor(b),f,i==1||i==3,i==3&&f>=64.);}
 block(c,p,1296.,136.,f,false,false);block(c,p,1312.,136.-floor(max(0.,6.-abs(f-186.)*3.)),f,true,f>=186.);block(c,p,1328.,136.,f,false,false);
 block(c,p,1568.,136.,f,false,false);block(c,p,1664.,136.,f,false,false);block(c,p,1680.,136.,f,false,false);
 for(int i=0;i<3;i++)block(c,p,1760.+float(i)*48.,136.,f,true,false);
 if(f>=27.&&f<70.){
   float gx=1.6*floor((1097.6-16.17*f-12.8)/1.6+.5);
   goomba(c,vec2(floor((q.x-gx)/1.6),p.y-184.),f,false);
 }
 if(f>=69.&&f<128.){float ex=f<87.?558.-16.2*(f-74.):f<90.?422.-8.*(f-87.):f<104.?402.-7.7*(f-90.):294.-16.2*(f-104.);goomba(c,vec2(floor((q.x-ex+12.)/1.6),p.y-184.),f,false);}
 if(f>=93.&&f<143.){float ex=566.-16.17*(f-99.);goomba(c,vec2(floor((q.x-ex+12.)/1.6),p.y-184.),f,false);float e2=f<124.?ex+38.4:197.-11.87*(f-124.);if(f<140.)goomba(c,vec2(floor((q.x-e2+12.)/1.6),p.y-184.),f,f>=124.);}
 if(f>=208.){float ex=624.-5.4*(f-211.)-(S-2032.);if(f>=246.)ex=162.-11.87*(f-246.);goomba(c,vec2(floor((q.x-ex+12.)/1.6),p.y-184.),f,f>=246.);goomba(c,vec2(floor((q.x-(624.+38.4-5.4*(f-211.)-(S-2032.))+12.)/1.6),p.y-184.),f,false);}
 if(f>=237.){vec2 k=vec2(floor((q.x-(628.-16.3*(f-238.)))/1.6),p.y-176.);if(box(k+vec2(5,0),vec2(19,24))){if(oval(k-vec2(6,16),vec2(5,6)))c=mod(k.x+k.y,4.)<1.?olive:green;if(box(k-vec2(-3,5),vec2(4,10)))c=skin;if(box(k-vec2(-2,2),vec2(2,8)))c=white;if(k.y==23.&&k.x>=0.&&k.x<=10.)c=cream;}}
 float h=playerHeight(f); bool big=f>=218.||(f>=205.&&mod(floor(f),4.)<2.);
 int pose=h>0.8?3:((f>=195.&&f<219.)?0:int(mod(floor(f*1.6),3.)));
 float mx=f>=23.?179.6:seg(f,20.,23.,145.,179.6);
 mario(c,vec2(floor((q.x-mx)/1.6),floor((q.y-(322.-(big?51.2:25.6)-h))/1.6)),pose,big);
 fragColor=vec4(c,1);
}