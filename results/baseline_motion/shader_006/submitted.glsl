const float PI=3.14159265358979;
float S(float a,float b,float x){return smoothstep(a,b,x);}
vec2 dir(float a){return vec2(cos(a),sin(a));}
vec2 turn(vec2 p,float a){vec2 d=dir(a);return vec2(d.x*p.x-d.y*p.y,d.y*p.x+d.x*p.y);}
float rt(float x){const float v[12]=float[12](0.,1.55,3.85,9.,16.1,29.,64.8,75.4,81.9,86.2,88.8,90.);x=clamp(x,0.,10.99999);int j=int(x);return mix(v[j],v[j+1],fract(x));}
float grow(float x){return min(169.707,169.707*exp(.752*x));}
vec3 palette(float n){
 if(n<.5)return vec3(.005);
 const vec3 cols[19]=vec3[19](vec3(1,.272,0),vec3(1,.629,0),vec3(1,.818,0),vec3(1,.985,0),vec3(.86,1,0),vec3(.69,1,0),vec3(.47,1,0),vec3(.23,1,0),vec3(0,1,.19),vec3(0,1,.46),vec3(0,1,.75),vec3(0,1,.96),vec3(0,.86,1),vec3(0,.65,1),vec3(.035,.37,1),vec3(.30,.13,1),vec3(.61,.02,1),vec3(.85,0,1),vec3(1,0,.92));
 if(n<=19.)return cols[int(n)-1];
 float h=fract(.53+.0068*(n-24.));
 vec3 v=clamp(abs(fract(h+vec3(0.,.6666667,.3333333))*6.-3.)-1.,0.,1.);
 return mix(v,vec3(.56,.83,.89),.19);
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 float f=mod(iTime,20.)*12.;
 vec2 p=(fragCoord-iResolution.xy*.5)*(360./iResolution.y)+vec2(.5,.5);
 float a=0.,h=53.65,r=h*.5,offset;
 if(f>=21. && f<32.){
   const float rv[12]=float[12](169.707,155.5,134.6,111.,87.,62.7,35.3,30.8,29.15,27.8,27.2,26.83);
   const float av[12]=float[12](0.,10.6,20.1,40.5,72.5,130.,207.2,251.2,279.5,297.6,309.4,315.);
   float x=clamp(f-21.,0.,10.9999);int j=int(x);a=radians(mix(av[j],av[j+1],fract(x)));r=mix(rv[j],rv[j+1],fract(x));
 }else if(f>=32.)a=PI*.25;
 else r=169.707;
 float ar=0.;
 if(f>=66.&&f<77.){
   const float ang[12]=float[12](0.,2.7,6.8,13.2,21.7,57.,72.2,80.,85.,88.,90.,90.);
   float x=f-66.;int j=int(x);ar=mix(ang[j],ang[j+1],fract(x));
 }
 if(f>=82.&&f<92.){
   const float size[11]=float[11](53.65,54.3,56.9,62.,70.3,90.,114.65,127.,135.8,141.5,145.15);
   float x=f-82.;int j=int(x);h=mix(size[j],size[j+1],fract(x));
   ar=rt(f-81.);
 }else if(f>=92.)h=145.15;
 if(f>=95.&&f<106.)ar=rt(f-94.);
 if(f>=110.&&f<121.)ar=rt(f-109.);
 if(f>=126.&&f<137.){
   ar=rt(f-125.);
   const float size[12]=float[12](145.15,146.7,150.4,166.,185.4,217.,184.8,151.,169.6,201.,246.,255.);
   float x=f-126.;int j=int(x);h=mix(size[j],size[j+1],fract(x));
 }else if(f>=137.)h=255.;
 if(f>=142.&&f<153.)ar=rt(f-141.);
 if(f>=157.&&f<167.)ar=rt(f-156.);
 if(f>=172.&&f<182.)ar=rt(f-171.);
 if(f>=187.&&f<198.){
   ar=rt(f-186.);h=mix(255.,100.25,S(186.1,197.,f));
 }else if(f>=198.)h=100.25;
 if(f>=203.&&f<214.)ar=-rt(f-202.);
 if(f>=82.)r=h*.5;
 vec4 radii=vec4(r);
 if(f<18.)radii=vec4(grow(f-12.),grow(f-14.)*1.,grow(f-16.),grow(f-18.));
 if(f<14.)radii.y=min(169.707,grow(f-14.)*1.9);
 if(f<16.)radii.z=min(169.707,grow(f-16.)*1.35);
 if(f<18.)radii.w=min(169.707,grow(f-18.)*1.28);
 offset=r*1.41421356237;
 if(f<21.)offset=240.;
 if(f>=217.){
   const float rv[13]=float[13](50.125,49.4,48.2,47.4,44.7,40.,26.8,12.75,7.,4.1,1.5,.55,0.);
   const float hh[8]=float[8](100.25,105.5,124.,167.,225.,301.,500.,900.);
   float x=clamp(f-217.,0.,11.99999);int j=int(x);r=mix(rv[j],rv[j+1],fract(x));radii=vec4(r);offset=70.88998;
   a+=radians(rt(f-217.));
   x=min(x,6.9999);j=int(x);h=mix(hh[j],hh[j+1],fract(x));
 }
 vec2 centers[4];for(int i=0;i<4;i++)centers[i]=offset*dir(a+float(i)*PI*.5);
 vec2 nx=dir(-radians(ar)),ny=vec2(-nx.y,nx.x);
 vec4 lim=vec4(h);
 if(f<51.)lim=vec4(1000000.);
 if(f>=30.&&f<39.){
    const float v[5]=float[5](339.,284.5,144.,53.65,53.65);
    float x=clamp(f-30.,0.,3.999);int j=int(x);
    nx=dir(-radians(5.6*(1.-S(31.,32.3,f))));ny=vec2(-nx.y,nx.x);
    lim.x=mix(v[j],v[j+1],fract(x));
    if(f>=35.7){x=clamp(f-36.,0.,2.9999);j=int(x);const float lv[4]=float[4](297.,229.,116.8,53.65);lim.z=mix(lv[j],lv[j+1],fract(x));}
 }
 if(f>=39.&&f<51.){
    nx=dir(-radians(rt(f-39.)));ny=vec2(-nx.y,nx.x);
    lim.xz=vec2(h);
    if(f>=49.){float x=f-49.;lim.w=x<1.?mix(286.5,144.3,x):mix(144.3,h,x-1.);}
 }
 if(f>=51.&&f<64.){
    float b=-radians(rt(f-52.4));
    nx=dir(b-PI*.5);ny=vec2(-nx.y,nx.x);
    lim.y=1000000.;
    if(f>=63.)lim.y=mix(285.,h,S(63.,64.,f));
 }
 float plusR=0.;vec2 plusC=vec2(0.);
 if(f>=92.7&&f<110.){plusR=145.15*S(92.65,94.25,f);plusC=vec2(145.15);}
 if(f>=110.&&f<125.){plusR=145.15;plusC=mix(vec2(145.15),vec2(-145.15),S(109.5,112.,f));}
 if(f>=125.&&f<128.){plusR=145.15*(1.-S(125.,128.,f));plusC=vec2(-145.15);}
 if(f>=127.&&f<213.){
    plusR=h*S(127.,137.,f);
    if(f>=142.&&f<187.)plusR=h;
    if(f>=187.&&f<198.)plusR=mix(255.,37.,S(186.3,197.,f));
    if(f>=198.)plusR=37.*(1.-S(203.,213.,f));
 }
 if(f>=142.&&f<187.){
    float z=exp(mix(0.,.95,S(142.,152.,f))+mix(0.,1.35,S(157.,166.,f))+mix(0.,1.4,S(172.,181.,f)));
    p/=z;
 }
 float n=0.;bool extraFirst=f>=92.7&&f<127.;
 bool grid=f>=63.999;
 for(int k=0;k<90;k++){
     vec2 e=p-plusC;float ed=dot(e,e),er=plusR*plusR;
     if(extraFirst&&ed<er){p=plusC+e*(er/max(ed,1e-10));n++;continue;}
     float x=dot(p,nx),y=dot(p,ny);
     if(grid){
         vec2 q=vec2(x,y);vec2 tile=floor((q+h)/(2.*h));
         if(any(notEqual(tile,vec2(0)))){
            vec2 d=(1.-2.*mod(tile,2.))*(q-tile*2.*h);
            p=d.x*nx+d.y*ny;n+=abs(tile.x)+abs(tile.y);continue;
         }
     }else{
       if(x>lim.x){p-=2.*(x-lim.x)*nx;n++;continue;}
       if(y>lim.y){p-=2.*(y-lim.y)*ny;n++;continue;}
       if(x< -lim.z){p-=2.*(x+lim.z)*nx;n++;continue;}
       if(y< -lim.w){p-=2.*(y+lim.w)*ny;n++;continue;}
     }
     bool hit=false;
     for(int i=0;i<4;i++){
       vec2 d=p-centers[i];float d2=dot(d,d),rr=radii[i]*radii[i];
       if(d2<rr){p=centers[i]+d*(rr/max(d2,1e-12));hit=true;break;}
     }
     if(!hit){if(ed<er){p=plusC+e*(er/max(ed,1e-12));}else break;}
     n++;
 }
 fragColor=vec4(palette(n),1.);
}