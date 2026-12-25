// Neon foothills. Coordinates in design pixels, measured from the top.
const float PI=3.14159265359;
const float H=216.7;
const vec3 SKY=vec3(9.,33.,39.)/255.;
const vec3 GOLD=vec3(1.,.855,.54);
const vec3 IVORY=vec3(1.,.948,.823);

float sq(float x){return x*x;}
float cov(float d,float aa){return 1.-smoothstep(-aa,aa,d);}
float capsule(vec2 p,float l,float r,float y,float rad){return length(vec2(p.x-clamp(p.x,l+rad,r-rad),p.y-y))-rad;}
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.);return min(a,b)-h*h*.25/k;}
float curve(float v,float s0,float p0,float p1,float p2,float p3,float p4,float p5,float p6){
    // Smooth Hermite motion through equally spaced control positions.
    float x=v/s0;
    float i=floor(x), f=fract(x);
    float p[9]=float[9](2.*p0-p1,p0,p1,p2,p3,p4,p5,p6,2.*p6-p5);
    if(x<0.)return p0+x*(p1-p0);
    if(x>=6.)return p6+(x-6.)*(p6-p5);
    int a=int(i)+1;
    return mix(p[a],p[a+1],f*f*(3.-2.*f))+f*(1.-f)*((1.-f)*.5*(p[a+1]-p[a-1])-f*.5*(p[a+2]-p[a]));
}
vec3 cloud(vec3 col,vec2 p,float l1,float r1,float l2,float r2,float neck,float y,float aa){
    const float rad=13.5;
    float a=capsule(p,l1,r1,y,rad);
    float b=capsule(p,l2,r2,y+45.,rad);
    vec2 q=abs(p-vec2(neck,y+22.5))-vec2(7.05,13.5);
    float rect=length(max(q,0.))+min(max(q.x,q.y),0.);
    float d=smin(smin(a,b,1.),rect,7.0);
    vec3 top=vec3(.206,.351,.355), bot=vec3(.061,.187,.203);
    vec3 body=mix(top,bot,smoothstep(y-10.,y+68.,p.y));
    body+=vec3(.050,.080,.073)*exp(-max(0.,-d)*.22);
    col+=GOLD*(.085*exp(-max(d,0.)*.17)+.115*exp(-max(d,0.)*.59));
    col=mix(col,body,cov(d,aa));
    return mix(col,GOLD,cov(abs(d)-.85,aa));
}
vec3 floorGrid(vec2 p,float t,float aa){
    float y=max(p.y-H,.10), x=p.x-320.;
    float xp=x/(.3574*y)+.5;
    // The depth bands compress a little less rapidly than the perspective spokes.
    const float depthOffset=24.5;
    const float depthScale=710.;
    float z=depthScale/(y+depthOffset);
    float phase=mod(4.2072*t-.037,1.)-depthScale/(360.-H+depthOffset);
    float sx=(.3574*y)/sqrt(1.+sq(x/y));
    float sy=sq(y+depthOffset)/depthScale;
    float dx=abs(fract(xp+.5)-.5)*sx;
    float zline=floor(z+phase+.5)-phase;
    float dy=abs(y+depthOffset-depthScale/max(.1,zline));
    float spoke=1.-.32*abs(x)/320.;
    vec2 spacing=vec2(sx,sy);
    vec2 dist=vec2(dx,dy);
    vec2 width=min(vec2(.92*spoke,.80),spacing*vec2(.39,.38));
    vec2 ds=dist/max(width,vec2(.001));
    vec2 core=exp(-pow(ds/vec2(.85),vec2(1.65)));
    vec2 halo=exp(-dist/vec2(1.75*spoke,1.35));
    vec2 bloom=exp(-dist/vec2(4.0*spoke,3.1));
    vec3 base=vec3(.008,.051,.067);
    base+=vec3(.30,.67,.55)*max(core.x,core.y);
    base+=vec3(.091,.255,.222)*(halo.x+halo.y);
    base+=vec3(.029,.105,.092)*(bloom.x+bloom.y);
    base+=vec3(.24,.66,.52)*exp(-y*.093);
    return base;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
    vec2 p=vec2(fragCoord.x/iResolution.x,1.-fragCoord.y/iResolution.y)*vec2(640.,360.);
    float aa=.68*360./iResolution.y;
    float t=iTime;
    float h=p.y-H;
    vec3 col=SKY;
    col+=vec3(.037,.327,.236)*pow(clamp((p.y-176.)/41.,0.,1.),1.55);
    vec2 sun=p-vec2(185.,110.);
    float r=length(sun);
    col+=vec3(.41,.189,.054)*exp(-sq(r/65.));
    col+=vec3(.055,.029,.010)*exp(-sq(r/91.));
    const float band=11.42;
    float sy=abs(fract((p.y-79.08-37.0*t)/band+.5)-.5)*band;
    float gap=clamp((p.y-71.8)*.128,0.,band);
    float stripe=smoothstep(-aa,aa,sy-.5*gap);
    stripe=mix(1.,stripe,smoothstep(0.,aa,gap));
    vec3 sunColor=mix(vec3(1.,.811,.406),vec3(1.,.437,.185),clamp((p.y-56.8)/106.4,0.,1.));
    col=mix(col,sunColor,stripe*cov(r-53.3,aa));

    float d=max(0.,abs(p.x-455.)-36.45);
    float mountainY=73.05+.653*d-.000001805*pow(min(d,300.),3.);
    mountainY+=max(d-300.,0.)*.18;
    float m=(mountainY-p.y)/1.12;
    float sn=108.8+9.05*cos((p.x-390.4+18.0*t)*(2.*PI/56.5));
    float g=1.-smoothstep(102.,202.,p.y);
    vec3 hill=mix(vec3(.002,.067,.091),vec3(.005,.737,.474),g);
    hill+=vec3(.0,.023,.007)*exp(-sq((p.y-120.)/20.));
    hill=mix(hill,IVORY,cov(p.y-sn,aa));
    hill=mix(hill,IVORY,cov(abs(m)-.58,aa)*smoothstep(-2.,0.,-m));
    col=mix(col,hill,cov(m-.42,aa));

    float s=mod(t,40.);
    float aT=mod(t,12.);
    float nT=floor(t/12.);
    float c1=curve(aT,2.,10.,58.95,108.5,147.4,173.0,193.5,222.4)+nT*212.4;
    float e2=curve(aT,2.,170.,190.4,217.0,256.7,307.1,356.8,396.)+nT*226.;
    float w1=79.4+1.4*sin(t*.52)-1.0*sin(t*1.13)+2.35*smoothstep(10.,12.,aT);
    float w2=190.6+8.8*smoothstep(.2,5.6,aT)-1.6*smoothstep(8.0,11.0,aT);
    float n1=c1+3.8-4.8*sin(.40*aT);
    float shift=mod(c1+130.,770.)-(c1+130.);
    col=cloud(col,p,c1+shift-w1*.5,c1+shift+w1*.5,e2+shift-w2,e2+shift,n1+shift,118.8,aa);
    col=cloud(col,p,c1+shift-w1*.5-770.,c1+shift+w1*.5-770.,e2+shift-w2-770.,e2+shift-770.,n1+shift-770.,118.8,aa);

    float l3=curve(aT,2.,412.,449.6,475.1,496.,523.0,562.,611.8)+199.8*nT;
    float r3=curve(aT,2.,573.,624.,671.,710.,736.,762.,796.)+223.*nT;
    float l4=curve(aT,2.,507.6,527.,559.5,607.8,678.,719.5,737.8)+230.2*nT;
    float r4=curve(aT,2.,591.4,622.,670.9,717.,778.,805.,833.5)+242.1*nT;
    float n2=l4+(r4-l4)*(.388+.09*sin(.55*aT));
    float sh=mod(l3+200.,730.)-(l3+200.);
    col=cloud(col,p,l3+sh,r3+sh,l4+sh,r4+sh,n2+sh,136.8,aa);
    col=cloud(col,p,l3+sh-730.,r3+sh-730.,l4+sh-730.,r4+sh-730.,n2+sh-730.,136.8,aa);
    col=cloud(col,p,l3+sh+730.,r3+sh+730.,l4+sh+730.,r4+sh+730.,n2+sh+730.,136.8,aa);

    col=mix(col,floorGrid(p,t,aa),smoothstep(-.5,.5,h));
    col+=vec3(.32,.89,.75)*exp(-abs(h)*.25)+vec3(.75,.91,.88)*exp(-sq(h/2.25));
    fragColor=vec4(clamp(col,0.,1.),1.);
}