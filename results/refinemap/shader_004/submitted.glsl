// Astral quartz
const float PI=3.14159265359;
const float TAU=6.28318530718;
const int COUNT=42;
const float FOCAL=2.64;
const float SPIN=1.13;
const vec3 INK=vec3(.023,.037,.076);

float hash(float x){return fract(sin(x*127.13+19.77)*43758.5453);}
vec3 rand3(float x){return vec3(hash(x*3.+.13),hash(x*3.+1.31),hash(x*3.+2.57));}
float h2(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float h3(vec3 p){p=fract(p*.3183099+vec3(.1,.17,.23));p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float noise2(vec2 p){vec2 i=floor(p), f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+1.),f.x),f.y);}
float noise3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+1.),f.x),f.y),f.z);}
float bump(float x){return exp(-x*x);}
vec2 rot(vec2 x,float a){float s=sin(a),c=cos(a);return mat2(c,s,-s,c)*x;}

vec3 stars(vec2 p,float grid,float salt,float size){
    vec2 g=p*grid, id=floor(g);vec3 c=vec3(0);
    for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
        vec2 i=id+vec2(x,y);float k=h2(i+salt);
        vec2 center=i+vec2(h2(i+3.4+salt),h2(i-7.2+salt));
        float d=length(g-center);float r=size*mix(.45,1.2,k);
        vec3 tint=mix(vec3(.30,.55,.78),vec3(1.,.55,.30),h2(i+12.3));
        float a=pow(h2(i-8.8),5.);float b=d/r;
        c+=tint*a*(.57*exp(-b*b*2.8)+.20*exp(-b*b*.36));
    }
    return c;
}
vec3 sky(vec2 p,float t){
    vec2 q=rot(p,.075*sin(t*.54))+vec2(t*.045,-.019*t);
    float n=noise2(q*3.1)+.46*noise2(q*7.3+17.)+.19*noise2(q*15.3);
    vec3 c=vec3(.022,.025,.042)*( .43+.55*n );
    c+=vec3(.012,.034,.054)*pow(clamp(n-.37,0.,1.),1.8);
    float cycle=mod(t+1.1,5.35)-1.1;
    float bx=-.83+.68*cycle;
    float m=(p.x-bx-.32*p.y+.16*p.y*p.y);
    c+=vec3(.045,.179,.30)*bump(m/.31)*(.7+.20*n);
    float b2=.48*cos(t*.84+.32)-.09*p.x+.028*sin(p.x*3.+t);
    c+=vec3(.041,.099,.206)*bump((p.y-b2)/.063)*(.65+.27*n);
    float ox=-.95+mod(1.17+.45*t,2.04);
    float streak=p.x-ox-.18*p.y-.17*p.y*p.y;
    c+=vec3(.50,.216,.071)*bump(streak/.073)*(.27+.54*smoothstep(.64,-.48,p.y));
    c+=vec3(.068,.030,.015)*bump(streak/.16)*(.5+.29*n);
    c+=stars(q,57.,3.,.064)*.41;
    c+=stars(q,36.,20.,.092)*.29;
    c+=stars(q,19.,38.,.16)*.24;
    c+=stars(q,7.,63.,.113)*.27;
    float u=mod(t+1.,9.46)-2.25;
    vec2 sun=vec2(.04+.69*u,.51-.24*u+.045*u*u);
    float d=length((p-sun)*vec2(1.,1.14));
    c+=vec3(.84,.80,.77)*bump(d/.107)+vec3(.20,.115,.076)*bump(d/.29)+vec3(.081,.14,.22)*bump(d/.39);
    return c;
}

struct Gem {vec3 p; mat3 basis; float len; float r; float low; float high; float bottom; vec2 tip; float key;};
struct Hit {float a;float b;int face;int back;};
Gem createGem(int index,float t,float bloom){
    float i=float(index);vec3 v=rand3(i+2.);vec3 w=rand3(i+70.);
    float angle, lean, L,R, ring, yy;
    if(index<3){
        angle=1.1+i*2.36; lean=.07+.08*i+.075*bloom; L=3.48-i*.225; R=.435-.013*i;
        ring=.10+.096*i; yy=-.025+.09*i;
    }else if(index<9){
        float j=i-3.;angle=j*1.0472+.40+.26*v.x;
        lean=mix(.22,.59,bloom)+.15*(v.y-.45);
        L=2.36+.67*v.z; R=.33+.116*w.y;ring=.21+.18*w.z;yy=.01+.23*w.x;
    }else if(index<16){
        float j=i-9.;angle=j*.8976+.9+.25*v.x;
        lean=mix(.51,1.05,bloom)+.36*(v.y-.44);
        L=1.57+.93*v.z;R=.25+.115*w.y;ring=.18+.30*v.x+.24*bloom;yy=-.10+.50*w.x;
    }else if(index<25){
        float j=i-16.;angle=j*.6981+.35+.44*v.x;
        lean=mix(.30,.64,bloom)+.72*(v.y-.32);
        L=.55+1.04*v.z; R=.104+.125*w.y;ring=.21+.41*v.x+.17*bloom;yy=-.15+.50*w.x;
    }else if(index==25){
        angle=1.7;lean=2.95;L=.64;R=.43;ring=.012;yy=.14;
    }else{
        float j=i-26.;angle=j*2.39996+.26*sin(t*.75+i);
        float b=pow(bloom,.85);
        ring=mix(.43+1.19*v.x,1.03+1.83*v.x,b)+.13*sin(t*1.2+i);
        yy=mix(-.23+.66*w.x,-.35+1.96*w.x,b)+.13*sin(t*1.31+i*1.8);
        L=(.20+.85*pow(v.z,1.8))*mix(.69,1.16,b);
        R=min(.177,L*.25)*mix(.63,1.04,v.y);
        lean=1.48+1.40*(w.y-.45)*sin(t*(.61+.48*w.z)+i*.76);
    }
    float spin=SPIN*t+.085*sin(t*.83)-.20*smoothstep(2.25,4.45,t)-.084*max(0.,t-4.45);
    float spread=smoothstep(3.0,4.55,t);
    float late=smoothstep(7.25,9.45,t);
    float early=1.-smoothstep(1.70,2.65,t);
    if(index<9){
        L*=1.-.078*early-.046*late;
        if(index>=3){
            L*=1.-.10*early-.045*spread;
            lean+=.055*early+spread*(.015+.065*v.x);
            ring*=1.-.14*spread;
        }
    }else if(index<16){
        lean+=.085*early+spread*(.15+.20*w.x);
        yy-=.085*spread;
        ring+=.08*spread*v.y+.055*early;
    }else if(index<25){
        lean+=spread*(.14+.32*v.z);
        L*=1.+.16*spread;
        ring+=.14*spread;
    }else if(index==25){
        L+=.085*spread;
        lean=2.99;
    }else{
        yy-=spread*(.25+.52*w.x);
        L*=1.+spread*(.16+.28*v.x);
        R*=1.-.18*spread;
        lean=mix(lean, .19+2.75*w.y,spread*.66);
    }
    float phaseLag=.23*bump((t-6.55)/1.85)+.11*bump((t-9.85)/1.25);
    angle+=spin-phaseLag;
    vec3 radial=vec3(cos(angle),0.,sin(angle));
    float open=smoothstep(2.2,4.15,t);
    float front=smoothstep(-.10,.82,radial.z);
    if(index>=3&&index<9){
        // Leave room for the middle tier in front of the tall blades.
        L*=1.-open*(.075+.065*front);
        lean*=1.-.13*early;
    }else if(index>=9&&index<16){
        // The outward fan has an upright inner row and a low, spreading rim.
        float inner=smoothstep(.22,.72,v.z);
        lean=mix(lean,.43+.29*v.y,open*front*(.36+.52*inner));
        ring+=.095*open*front;
        lean*=1.-.11*early;
    }else if(index>=16&&index<25){
        lean-=.36*open*front*smoothstep(.37,.86,v.z);
    }
    vec3 dir=radial*sin(lean)+vec3(.112*cos(t*.81),cos(lean),.038*sin(t));
    if(index<3)dir.x+=early*(.035+.196*exp(-1.85*i));
    if(index>25){float a=angle+1.54*sin(i*32.4+t*.83);dir=vec3(cos(a)*sin(lean),cos(lean),sin(a)*sin(lean));}
    dir=normalize(dir);
    yy-=.055*spread+.105*late;
    vec3 p=radial*ring+vec3(.04*sin(t*.78),yy,0.);
    vec3 X=normalize(cross(dir,vec3(.0,.0,1.)));vec3 Y=cross(dir,X);
    float a=TAU*w.z+.25*sin(t*.42+i);
    vec3 u=X*cos(a)+Y*sin(a), vv=cross(dir,u);
    float cap=min(L*.40,R*(1.15+.61*v.x));
    if(index==25)cap=.22;
    return Gem(p,mat3(u,vv,dir),L,R,L-cap,cap,min(L*.26,R*(.48+.61*w.y)),(w.xy-.5)*R*.77,i);
}

vec2 side(int j){float a=float(j)*PI/3.;return vec2(cos(a),sin(a));}
vec4 plane(Gem g,int face){
    int j=face%6; vec2 m=side(j);float rr=g.r*.8660254;
    float waist=rr*mix(.62,.92,hash(g.key+182.3));
    if(g.key>25.)waist=rr*.96;
    if(face<6){float k=(rr-waist)/(g.low-g.bottom);return vec4(m,-k,waist-k*g.bottom);}
    if(face<12){float k=(rr-dot(m,g.tip))/g.high;return vec4(m,k,rr+k*g.low);}
    float k=waist/g.bottom;return vec4(m,-k,0.); 
}
Hit castGem(Gem g,vec3 ro,vec3 rd,float limit){
    Hit h=Hit(0.,limit,-1,-1);
    vec3 delta=g.p+.5*g.len*g.basis[2]-ro;
    float ds=dot(delta,rd);float r2=.251*g.len*g.len+g.r*g.r*1.6;
    if(dot(delta,delta)-ds*ds>r2 || ds-sqrt(r2)>limit)return h;
    vec3 o=(ro-g.p)*g.basis,d=rd*g.basis;
    float aa=dot(d.xy,d.xy),bb=dot(o.xy,d.xy),cc=dot(o.xy,o.xy)-g.r*g.r*1.06;
    if(bb*bb-aa*cc<0.)return h;
    float a=0.,b=1e4;int f=-1,k=-1;
    for(int j=0;j<18;j++){
        vec4 pl=plane(g,j);float dn=dot(pl.xyz,d), pn=pl.w-dot(pl.xyz,o);
        if(abs(dn)<1e-6){if(pn<0.)return h;continue;}
        float s=pn/dn;
        if(dn<0.){if(s>a){a=s;f=j;}}else if(s<b){b=s;k=j;}
        if(a>b||a>limit)return h;
    }
    return Hit(a,b,f,k);
}

vec3 palette(float f){
    if(f<.21)return vec3(.018,.047,.106);
    if(f<.40)return vec3(.054,.21,.46);
    if(f<.57)return vec3(.11,.48,.64);
    if(f<.70)return vec3(.22,.24,.51);
    if(f<.79)return vec3(.58,.57,.66);
    if(f<.88)return vec3(.55,.245,.155);
    if(f<.95)return vec3(.34,.17,.27);
    return vec3(.49,.44,.23);
}
vec3 gemstone(Gem g,Hit hit,vec3 ro,vec3 rd,float t,vec2 screen){
    vec3 p=(ro+rd*hit.a-g.p)*g.basis,d=rd*g.basis;
    vec4 pl=plane(g,hit.face);vec3 n=normalize(pl.xyz);vec3 N=g.basis*n;
    float c=clamp(dot(n,-d),0.,1.);
    vec3 ref=reflect(rd,N);
    vec3 inside=refract(d,n,.724);
    float zt=1e4;int exitFace=0;float edge=1e4;
    for(int j=0;j<18;j++){
        if(j!=hit.face){
            vec4 pn=plane(g,j);float dv=pn.w-dot(pn.xyz,p);
            edge=min(edge,dv*inversesqrt(dot(pn.xyz,pn.xyz)));
            float den=dot(inside,pn.xyz);
            if(den>.00001){float a=dv/den;if(a<zt){zt=a;exitFace=j;}}
        }
    }
    vec3 back=p+inside*zt;
    float id=g.key, f=float(hit.face), e=float(exitFace);
    float axis=p.z/g.len;
    float shaft=1.-step(5.5,f), crown=step(5.5,f)*(1.-step(11.5,f));
    vec2 m=side(hit.face%6);vec2 tangent=vec2(-m.y,m.x);
    float x=dot(tangent,p.xy)/g.r;
    float randFace=hash(id*19.13+f*5.1),randExit=hash(id*4.57+e*8.79+3.);
    float rf=fract(randFace+.33*sin(1.7*ref.x+2.*ref.z+.38*t+id*.23));
    vec3 faceColor=palette(rf),farColor=palette(randExit);
    float ph=dot(ref,vec3(2.6,3.5,-1.7))+t*.29;
    float band=bump((axis-.45+.28*sin(ph+id*.7))/.25);
    float longband=bump((axis-.58+.24*sin(ph*.6+id))/.43);
    float light=.48+.59*band+.22*longband;
    vec3 col=INK+faceColor*light*.72+farColor*.20;
    float trans=smoothstep(.024,.185,zt);
    col=mix(col,INK+faceColor*.85+farColor*.23,.48*trans);
    float deep=sin(17.*axis+id*1.86+f*.9);
    col+=vec3(.102,.185,.265)*bump((deep-.65)/.51)*(.17+.22*c);
    vec3 dark=vec3(.015,.025,.053)+faceColor*(.15+.28*abs(N.y))+.065*farColor;
    col=mix(col,dark,crown*.72);
    float tile=step(.66,axis)*step(5.5,e)*(1.-step(11.5,e));
    col=mix(col,INK+farColor*(.57+.32*band),tile*.49);
    float stripes=step(.963,fract(x*2.75+randFace));
    col+=shaft*stripes*vec3(.018,.041,.068);
    float lower=1.-smoothstep(.01,.045,abs(back.z-g.bottom*1.41));
    col=mix(col,vec3(.065,.23,.43)+farColor*.45,lower*.61);
    float capBand=step(.38,fract(randFace*17.31))*step(g.low+g.high*(.20+.24*randExit),back.z)*crown;
    col=mix(col,farColor*.71+INK,capBand*.63);
    float topShoulder=shaft*step(.64,randExit)*smoothstep(g.low-.16,g.low-.13,p.z);
    col=mix(col,farColor*.77+INK,topShoulder*.65);
    // Long prismatic reflections and oblique colored caustics.
    float sheet=bump((dot(ref,vec3(.62,.7,.42))-.42*sin(t*.82))/.23);
    float spec=pow(max(0.,dot(ref,normalize(vec3(cos(t*.77+.35),.76,sin(t*.77+.35))))),12.);
    col+=vec3(.13,.23,.32)*sheet*(.2+.40*band);
    col+=vec3(.86,.79,.71)*spec*(.25+.59*longband);
    float fire=bump((dot(ref,vec3(.86,-.23,.45))-.88*sin(t*1.02+.16))/.11);
    col+=fire*vec3(.43,.16,.059)*bump((axis-.54+.26*sin(id))/.25)*(.27+.73*randFace);
    col*=mix(.85,1.06,smoothstep(.6,2.1,t));
    // Mineral silk, minute inclusions and scattered gilt fracture lines.
    float silk=noise3(p*vec3(185.,185.,11.)+id*7.3);
    float grit=noise3(p*vec3(258.,258.,218.)+id*17.1);
    float fleck=h3(floor(p*336.+id*11.));
    col*=.80+.30*silk+.12*grit;
    col+=vec3(.19,.24,.32)*pow(grit,4.)*.38+vec3(.14,.21,.30)*pow(fleck,19.)*.31;
    vec2 crackp=vec2(dot(tangent,p.xy),p.z);
    for(int j=0;j<3;j++){
        float k=float(j); float ry=hash(id*7.7+k*2.77);
        float bandZ=g.len*(.20+.262*k+.13*(ry-.5));
        float xx=crackp.x*1.13+f*.68+id*1.44;
        float warp=(noise2(vec2(xx*39.,k*3.8+id))-.5)*.053+(noise2(vec2(xx*111.,id+k))-.5)*.019;
        float dist=abs(p.z-bandZ-warp-(xx-id*1.44-f*.68)*.13);
        float seg=smoothstep(.54,.74,noise2(vec2(xx*11.,k*17.1+id*.94)));
        float ww=max(.0028,hit.a/iResolution.y*.18);
        col+=vec3(1.,.58,.25)*bump(dist/ww)*seg*(.30+.68*grit);
        col+=vec3(.31,.15,.057)*bump(dist/.022)*seg*.42;
    }
    float pix=hit.a/(FOCAL*iResolution.y);
    float rim=bump(edge/(.002+pix*.67));
    float halo=bump(edge/(.011+pix*.24));
    // Dark transparent cores with diffuse, drifting light inside the prisms.
    float cloudPos=.49+.24*sin(id*2.17+1.17*ref.x+1.83*ref.y-.46*t);
    float cloud=bump((axis-cloudPos+.081*x+.043*x*x)/(.093+.065*randFace));
    float veil=bump((axis-(.26+.35*sin(ph*.58+id*.82))-.14*x)/.195);
    float window=bump((dot(ref,vec3(.86,.38,-.32))-.29*sin(t*.91+id*.69))/.32);
    vec3 cold=vec3(col.r*.48+col.b*.098,col.g*.67+col.b*.07,col.b*.96);
    col=mix(cold,col,.26+.43*fire+.25*window);
    col*=.47+.29*cloud+.19*veil+.27*window;
    vec3 mist=mix(vec3(.14,.39,.56),vec3(.39,.38,.70),smoothstep(-.62,.65,sin(ph+id*.45)));
    col+=cloud*(.075+.17*trans+.11*sheet)*mist*(1.-.71*crown);
    col+=vec3(.15,.33,.43)*veil*window*(.20+.26*trans)*(1.-.55*crown);
    float inclusion=h3(floor(p*vec3(224.,224.,197.)+id*27.));
    col+=vec3(.27,.37,.50)*pow(inclusion,17.)*(.13+.18*cloud);
    col+=vec3(.47,.23,.078)*pow(grit,11.)*(.08+.23*trans);
    // Bring out the angular back faces and thin reflected edge glints.
    float bandEdge=bump((back.z-g.low)/(.009+.012*g.high));
    col+=vec3(.29,.52,.70)*bandEdge*.21*trans;
    float rimFade=.39+.32*crown+.31*sheet;
    col+=vec3(.76,.84,.91)*(rim*.55+halo*.095)*rimFade;
    col+=vec3(.10,.20,.29)*pow(1.-c,4.5)*(.21+.35*band);
    return col;
}

void mainImage(out vec4 fragColor,in vec2 fragCoord){
    float t=iTime;
    vec2 uv=(fragCoord-.5*iResolution.xy)/iResolution.y;
    float bloom=smoothstep(.92,3.92,t);
    float zoom=1.+.39*smoothstep(1.37,3.37,t)+.13*smoothstep(4.0,6.08,t)-.21*smoothstep(6.18,8.16,t)+.023*sin(t*1.62)*smoothstep(1.,2.,t);
    float base=-.416-.053*smoothstep(.17,1.67,t)+.263*smoothstep(1.85,3.62,t)+.071*smoothstep(8.66,11.66,t)+.017*sin(t*.86+.8);
    vec2 aim=vec2(.015+.017*cos(t*.92)-.042*smoothstep(1.2,3.05,t),base);
    float cam=9.9/zoom;
    vec3 ro=vec3(0.,mix(1.07,1.28,bloom)+.22*sin(t*.64),cam);
    vec3 rd=normalize(vec3(uv.x-aim.x,uv.y-aim.y-FOCAL*ro.y/cam,-FOCAL));
    Hit nearest=Hit(1e4,1e4,-1,-1);Gem best;
    for(int i=0;i<COUNT;i++){
        Gem g=createGem(i,t,bloom);
        Hit h=castGem(g,ro,rd,nearest.a);
        if(h.face>=0&&h.a<nearest.a){nearest=h;best=g;}
    }
    vec3 col;
    if(nearest.face>=0){col=gemstone(best,nearest,ro,rd,t,uv);}
    else{col=sky(uv,t);}
    col+=.023*(h2(fragCoord+fract(t)*17.3)-.45)*mix(.44,1.,step(0.,float(nearest.face)));
    fragColor=vec4(clamp(col,0.,1.),1.);
}