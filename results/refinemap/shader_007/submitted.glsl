// Christmas night. All coordinates are in a virtual 640 x 360 viewport.
const float PERIOD=21.;
const vec2 MOON=vec2(194.,101.);
const float HORIZON=179.;
const float FOCAL=300.;
const vec3 INK=vec3(.003,.003,.008);
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float hash(float v){return h2(vec2(v,v*.7123+9.));}
float n2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+1.),f.x),f.y);}
float ga(float a){return exp(-a*a);}
float spot(vec2 d,vec2 s){d/=s;return exp(-dot(d,d));}
float sat(float a){return clamp(a,0.,1.);}
vec3 hue(float h){return clamp(abs(fract(h+vec3(0.,2./3.,1./3.))*6.-3.)-1.,0.,1.);}
vec3 sky(vec2 p){
    vec3 c=mix(vec3(.040,.058,.133),vec3(.082,.122,.278),sat(p.y/314.));
    c+=vec3(.010,.007,.004)*ga((p.x-285.)/215.);
    vec2 g=p/9.5, id=floor(g);
    for(int j=-1;j<=1;j++) for(int i=-1;i<=1;i++){
        vec2 k=id+vec2(i,j), r=vec2(h2(k+13.),h2(k+71.));
        vec2 v=p-(k+.1+.8*r)*9.5;
        float a=h2(k-31.); float b=h2(k+113.);
        float size=mix(.64,1.16,pow(b,5.));
        c+=(.026+.75*pow(a,6.))*exp(-dot(v,v)/(size*size))*mix(vec3(.69,.80,1.),vec3(1.,.94,.85),b)*step(.12,b);
    }
    for(int i=0;i<5;i++){
        vec2 s= i==0?vec2(438.5,10.6):i==1?vec2(474.9,82.7):i==2?vec2(358.1,181.9):i==3?vec2(384.8,181.8):vec2(502.4,155.1);
        c+=vec3(.89,.92,.99)*spot(p-s,vec2(1.22));
    }
    vec2 m=p-MOON;float r=length(m);
    c+=vec3(.70,.443,.224)*(.38*ga(r/61.)+.11*ga(r/112.)+.34*ga(max(0.,r-42.)/19.));
    vec2 q=m*.071+vec2(45.2,18.6);
    float f=(n2(q)*.65+n2(q*2.24)*.23+n2(q*4.4)*.09+n2(q*8.1)*.03)-.5;
    float mare=.052*spot(m-vec2(13.,-4.),vec2(19.,10.))+.027*spot(m+vec2(18.,-13.),vec2(12.,16.));
    vec3 disk=vec3(.826,.660,.408)+(f*.20-mare)*vec3(1.,.90,.79);
    return mix(c,disk,1.-smoothstep(43.9,45.0,r));
}
float cloudTop(vec2 q,float t){
    float X=320.+FOCAL*q.x/q.y;
    vec2 p=q+vec2(.022*t,-.030*t);
    vec2 u=p*vec2(.74,.77)+vec2(10.2,7.7);
    float f=n2(u)*.55+n2(u*2.06+19.1)*.25+n2(u*4.21-9.5)*.12+n2(u*8.65+38.)*.056+n2(u*17.1)*.025;
    float farshape=ga((q.y-(21.+3.8*ga((X-264.)/151.)-1.7*ga((X-514.)/68.)))/5.);
    float mid1=ga((q.y-(9.1+1.55*ga((X-131.)/108.)-1.45*ga((X-227.)/58.)))/(1.32+ga((X-470.)/102.)));
    float mid2=ga((q.y-(14.8+1.5*sin(X*.014+.6)))/2.35);
    float frontZ=5.22+1.65*ga((X-109.)/113.)-1.42*ga((X-207.)/64.)+.40*sin((X-205.)*.012);
    float front=ga((q.y-frontZ)/1.18);
    float low=ga((q.y-(2.8+.55*sin(X*.02)))/1.17);
    return -1.22 + (f-.47)*2.95 + 1.12*farshape +1.51*mid1+1.0*mid2+1.45*front+.59*low - .014*max(0.,q.y-24.);
}
vec3 reflection(vec2 p,float t){
    float first=1.-smoothstep(5.12,6.88,t), last=smoothstep(18.45,20.7,t);
    vec3 r=vec3(0);
    float drift=4.*sin(t*1.9);
    r+=first*(hue(.68-.102*t)*spot(p-vec2(113.+drift,243.+3.*sin(t)),vec2(57.,25.))*.45
      +hue(1.095-.159*t)*spot(p-vec2(195.+drift,295.+6.*sin(t*.84)),vec2(46.,31.))*.76
      +hue(.37-.112*t)*spot(p-vec2(349.+14.*sin(t*.64),271.),vec2(60.,24.))*.54
      +hue(.84+.124*cos((t-.68)*1.43))*spot(p-vec2(528.-12.*sin(t*.59),265.+4.*sin(t*.88)),vec2(69.,31.))*.86);
    float u=t-18.;
    r+=last*(hue(.20-.055*u)*spot(p-vec2(196.+7.*u,284.+6.*sin(u)),vec2(58.,38.))*.77
      +hue(.49-.122*u)*spot(p-vec2(297.+8.*sin(1.9*u),247.+7.*u),vec2(44.,33.))*.65
      +hue(.15-.108*u)*spot(p-vec2(375.+8.*u,275.+5.*u),vec2(63.,36.))*.64
      +hue(.92-.099*u)*spot(p-vec2(526.+8.*u,279.+8.*u),vec2(62.,34.))*.61);
    return r;
}
float deck(vec2 q,float t){
    float z=q.y, x=320.+300.*q.x/z;
    vec2 u=q+vec2(.018*t,.023*t);
    u+=.51*vec2(n2(u*.48+8.1)-.5,n2(u*.55-14.)-.5);
    float f=.52*n2(u*vec2(.64,1.04)+vec2(8.2,4.9))+.27*n2(u*vec2(1.31,2.12)-13.)+.14*n2(u*vec2(2.79,4.47)+27.)+.07*n2(u*vec2(5.65,8.89));
    float a=x+.57*t;
    float nearZ=5.40-1.18*ga((a-181.)/65.)+.19*ga((a-412.)/123.)-.017*t;
    nearZ+=.18*sin(a*.020)+.115*sin(a*.057)+.09*sin(a*.094);
    float front=(1.59+.16*ga((a-390.)/167.))*ga((z-nearZ)/1.49);
    float lobe=1.92*ga((z-6.81-.46*ga((a-7.)/72.)-.30*sin(a*.025))/1.96)*(1.-smoothstep(92.,224.,a));
    float midZ=10.00+2.14*ga((a-162.)/108.)-1.03*ga((a-366.)/64.)+.47*sin(a*.026);
    float middle=(1.44+.58*ga((a-103.)/131.)-.18*ga((a-275.)/88.))*ga((z-midZ)/2.54);
    float upper=(1.46+.36*ga((a-153.)/124.))*ga((z-14.5-1.33*sin(a*.016)-.40*sin(a*.052))/2.92);
    float rearZ=18.7+6.44*ga((a-247.)/142.)-2.81*ga((a-552.)/89.)+1.32*ga((a-457.)/62.)+.72*sin(a*.047);
    float far=(1.19+.85*ga((a-222.)/131.)+.25*ga((a-463.)/65.))*ga((z-rearZ)/3.02);
    float d=max(max(front,lobe),max(middle,max(upper,far)));
    return -1.32+d+(f-.49)*mix(2.37,1.63,smoothstep(7.,27.,z));
}
vec4 clouds(vec2 p,float t){
    if(p.y<184.)return vec4(0);
    float dx=(p.x-320.)/FOCAL, dy=(p.y-HORIZON)/FOCAL;
    float trans=1.;vec3 color=vec3(0), glow=reflection(p,t);
    float x=p.x+.61*t;
    vec2 v=vec2(x,p.y);
    float crest=249.-31.*ga((x-242.)/152.)-9.*ga((x-98.)/58.)+2.3*sin(x*.063);
    float rim=.34*ga((p.y-crest)/11.5)*ga((x-135.)/237.);
    rim+=.19*spot(v-vec2(212.,213.),vec2(110.,13.));
    float ridge=329.-38.*ga((x-365.)/127.)+9.*ga((x-195.)/68.)+4.*sin(x*.032);
    rim+=.49*ga((p.y-ridge)/23.)*smoothstep(159.,275.,x)*(1.-.37*smoothstep(533.,640.,x));
    rim+=.49*spot(v-vec2(32.,288.),vec2(122.,31.));
    rim+=.20*spot(v-vec2(369.,357.),vec2(157.,31.));
    float shade=.16*spot(v-vec2(261.,268.),vec2(84.,22.));
    float z=2.12;
    for(int i=0;i<146;i++){
        if(z>36.5 || trans<.008)break;
        vec2 q=vec2(dx*z,z);
        float y=2.37-dy*z;
        float top=deck(q,t);
        float depth=top-y;
        float ds=.099+.016*z;
        if(depth>-.25){
            float turb=n2(q*4.1+vec2(y*1.3,-y*1.8)+18.)-.5;
            float den=smoothstep(-.25,.25,depth+turb*.23);
            if(den>.004){
                float s1=deck(q+vec2(-.39,.35),t)-top;
                float s2=deck(q+vec2(-.79,.73),t)-top;
                float sun=sat(.465+rim-shade-(.86+smoothstep(6.,18.,z)*.31)*s1-.46*max(s2,0.)-.49*max(depth,0.)+.23*turb);
                sun=pow(sun,1.27);
                float moonlight=.60+.40*ga((p.x-144.)/223.);
                vec3 dark=mix(vec3(.086,.119,.249),vec3(.085,.119,.239),smoothstep(8.,29.,z));
                vec3 light=mix(vec3(.87,.800,.733),vec3(1.,.942,.813),smoothstep(6.,19.,z))*moonlight;
                vec3 c=mix(dark,light,sun);
                c+=glow*(.48+.68*sun)*(.73+.27*n2(q*2.9));
                float a=1.-exp(-den*ds*2.43);
                color+=trans*a*c;
                trans*=1.-a;
            }
        }
        z+=ds;
    }
    return vec4(color,1.-trans);
}
float lineD(vec2 p,vec2 a,vec2 b){vec2 d=b-a;return length(p-a-d*sat(dot(p-a,d)/dot(d,d)));}
float ell(vec2 p,vec2 a,vec2 r){return (length((p-a)/r)-1.)*min(r.x,r.y);}
float bones(vec2 p,vec2 a,vec2 b,vec2 c,float w){return min(lineD(p,a,b)-w,lineD(p,b,c)-w*.73);}
vec2 deerOffset(float j,float t){return vec2(j*16.35,-.95*j+2.30*sin(t*2.35-j*.8)+.155*t*j);}
vec3 sleigh(vec3 col,vec2 p,float t){
    vec2 o=vec2(18.*t-119.4,96.+1.8*sin(2.52*t)-2.8*sin(.175*t));
    vec2 q=p-o;if(q.x< -3.||q.x>96.||abs(q.y)>23.)return col;
    float d=ell(q,vec2(5.5,-3.4),vec2(4.25,5.4));
    d=min(d,ell(q,vec2(10.7,-3.),vec2(9.2,4.0)));
    d=min(d,ell(q,vec2(13.,-7.6),vec2(3.8,4.7)));
    d=min(d,ell(q,vec2(11.65,-12.0),vec2(2.05,1.85)));
    d=min(d,bones(q,vec2(13.7,-8.),vec2(16.8,-6.5),vec2(19.6,-7.1),.87));
    d=min(d,bones(q,vec2(12.,-13.1),vec2(9.,-13.6),vec2(8.0,-11.6),.77));
    d=min(d,bones(q,vec2(1.6,2.5),vec2(19.7,2.),vec2(22.8,-1.4),.58));
    d=min(d,min(lineD(q,vec2(5.,0.),vec2(5.,2.4)),lineD(q,vec2(16.,-.5),vec2(16.,2.2)))-.45);
    vec2 last=vec2(17.,-6.1), nose=vec2(0.);
    for(int j=0;j<4;j++){
        float k=float(j);vec2 w=vec2(31.1,-4.)+deerOffset(k,t);vec2 r=q-w;
        d=min(d,lineD(q,last,w+vec2(4.2,-1.9))-.27);last=w+vec2(4.2,-1.9);
        d=min(d,ell(r,vec2(0.,0.),vec2(5.2,1.93)));
        d=min(d,lineD(r,vec2(2.8,.0),vec2(4.25,-3.23))-1.16);
        d=min(d,ell(r,vec2(5.0,-3.1),vec2(2.15,1.04)));
        d=min(d,lineD(r,vec2(-4.1,-.37),vec2(-6.,-1.45))-.63);
        d=min(d,bones(r,vec2(4.19,-3.6),vec2(3.4,-6.25),vec2(2.55,-8.5),.48));
        d=min(d,lineD(r,vec2(3.5,-6.),vec2(1.3,-7.3))-.37);
        d=min(d,bones(r,vec2(4.85,-3.6),vec2(4.85,-6.5),vec2(5.95,-8.15),.42));
        float a=t*9.+k*1.48;
        d=min(d,bones(r,vec2(-3.05,.7),vec2(-3.8+1.7*sin(a),3.5),vec2(-4.+3.0*sin(a+.44),6.6),.72));
        d=min(d,bones(r,vec2(2.51,.81),vec2(3.75+1.7*sin(a+2.47),3.9),vec2(3.9+3.4*sin(a+2.68),6.5),.69));
        nose=w+vec2(6.9,-3.05);
    }
    col=mix(INK,col,smoothstep(-.33,.39,d));
    float l=dot(q-nose,q-nose);
    col+=vec3(1.,.095,.025)*(.71*exp(-l/2.3)+.22*exp(-l/13.)+.07*exp(-l/37.));
    col+=vec3(.93,.68,.48)*exp(-l/.59);
    return col;
}
// Three-column dot matrix glyphs, top row first.
int glyph(int k,int row){
    if(k==0)return row==1?7:5;
    if(k==1)return (row==0||row==4)?7:row==2?6:4;
    if(k==2||k==3)return row==0?6:row==2?6:5;
    if(k==4)return row==0?5:row==1?5:2;
    if(k==5)return row==0||row==4?5:row==1||row==3?5:2;
    if(k==6)return row==0?2:row==2?7:5;
    if(k==7)return row==1?7:5;
    return row==0?3:row==1?4:row==2?2:row==3?1:6;
}
vec3 tint(int k){
    if(k==0)return vec3(1.,.080,.037);
    if(k==1)return vec3(1.,.005,.54);
    if(k==2)return vec3(.22,.019,1.);
    if(k==3)return vec3(.005,.57,1.);
    if(k==4)return vec3(.015,1.,.30);
    if(k==5)return vec3(.62,1.,.025);
    if(k==6)return vec3(1.,.35,.026);
    if(k==7)return vec3(1.,.013,.40);
    return vec3(.37,.019,1.);
}
vec3 lights(vec2 p,float t,float cloud){
    if(p.x<60.||p.x>612.||p.y<45.||p.y>344.)return vec3(0);
    vec3 outc=vec3(0);
    float stable=smoothstep(6.7,7.9,t)*(1.-smoothstep(17.3,18.65,t));
    for(int k=0;k<9;k++){
        vec3 tc=tint(k);
        float x0=319.+float(k)*29.5+(k>=5?7.:0.);
        if(stable>.998 && (abs(p.x-x0-7.5)>40. || abs(p.y-99.)>51.))continue;
        outc+=tc*.098*stable*spot(p-vec2(x0+7.5,100.),vec2(23.,26.));
        for(int row=0;row<5;row++)for(int j=0;j<3;j++){
            if((glyph(k,row)&(4>>j))==0)continue;
            float id=float(k*15+row*3+j);
            float a=hash(id+2.),b=hash(id+161.),c=hash(id+366.),d=hash(id+498.);
            vec2 goal=vec2(x0+7.6*float(j),85.+7.35*float(row));
            goal+=vec2(sin(t*4.6+id*3.8),cos(t*3.8+id*1.3))*.86;
            float start=5.72+.45*c, end=6.79+.99*c;
            float m=smoothstep(start,end,t), back=smoothstep(17.02+1.36*c,19.25+1.53*c,t);
            float xs=112.+419.*a+12.*sin(t*2.6+b*6.28)+5.*sin(t*5.1+c*6.28);
            float ridge=cos((xs-315.)*.027+.21*sin(t*1.35));
            float yy=218.+44.*ridge+47.*(b-.49)+10.*sin(t*3.2+a*17.)+6.*sin(t*5.2+d*6.28);
            vec2 origin=vec2(xs,clamp(yy,164.+7.*d,316.));
            float rise=smoothstep(4.68+.68*b,6.35+.5*d,t);
            vec2 spiral=vec2(383.+72.*(a-.5)+25.*sin(a*20.+t*2.8),158.+115.*(b-.48)+13.*cos(a*18.+t*3.1));
            origin=mix(origin,spiral,rise);
            vec2 dest=vec2(111.+416.*a+16.*sin(t*2.+b*6.),210.+62.*cos((a-.5)*8.8)+43.*(b-.45)+12.*sin(t*2.5+id));
            vec2 q=mix(origin,goal,m)+vec2(15.*sin(a*11.)-21.,29.*(d-.3))*sin(3.14159*m);
            q=mix(q,dest,back)+vec2(25.*sin(a*22.),23.*(d-.2))*sin(3.14159*back);
            float show=mix(smoothstep(.15,.46,d),1.,max(smoothstep(.10,.63,rise),smoothstep(.12,.53,m)));
            show*=1.-.5*smoothstep(.7,1.,back)*smoothstep(.34,.82,d);
            float fireHue=.13-.00190*(xs-245.)-.100*(t-2.7)+.105*(b-.5)+.085*ridge;
            vec3 fire=hue(fireHue+.18*rise*sin(id*2.19));
            vec3 ink=mix(fire,tc,smoothstep(.16,.78,m));
            float r2=dot(p-q,p-q);
            if(r2>550.)continue;
            float f=(.74+.26*sin(t*6.7+id*13.))*show;
            f*=1.-cloud*.50*smoothstep(210.,327.,q.y);
            outc+=f*(ink*(.78*exp(-r2/5.6)+.262*exp(-r2/24.)+.078*exp(-r2/104.)) + mix(ink,vec3(1.),.48)*.55*exp(-r2/1.52));
        }
    }
    return outc;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
    vec2 p=vec2(fragCoord.x,iResolution.y-fragCoord.y)*vec2(640.,360.)/iResolution.xy;
    float t=mod(iTime,PERIOD);
    vec3 c=sky(p);
    vec4 cl=clouds(p,t);
    c=c*(1.-cl.a)+cl.rgb;
    c+=lights(p,t,cl.a);
    c=sleigh(c,p,t);
    fragColor=vec4(clamp(c,0.,1.),1.);
}