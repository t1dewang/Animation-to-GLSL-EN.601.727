// Neon pass. All layout coordinates are in units of a 360-line camera.
const float H=218., CX=320.;
const vec2 PC=vec2(326.5,100.);
const vec2 AX=vec2(.953,-.303), AY=vec2(.303,.953);
const float PR=56.5, RA=111., RB=26.;
const vec3 ICE=vec3(.09,.81,1.), MAG=vec3(1.,.035,.57);
float sat(float a){return clamp(a,0.,1.);}
float sq(float a){return a*a;}
float ga(float a){return exp(-a*a);}
float hash(float x){return fract(sin(x*127.1+17.1)*43758.5453);}
float h2(vec2 x){return fract(sin(dot(x,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 x){vec2 i=floor(x), f=fract(x);f=f*f*(3.-2.*f);return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+1.),f.x),f.y);}
float bar(float a,float w,float aa){return 1.-smoothstep(w-aa,w+aa,abs(a));}
float mask(float x,float a,float b,float aa){return smoothstep(a-aa,a+aa,x)*(1.-smoothstep(b-aa,b+aa,x));}
float taper(float q){return exp(-abs(q));}
float ellipse(vec2 p,vec2 r){return ga(length(p/r));}
vec3 stars(vec2 p,float t){
    vec2 id=floor(p/9.), c=(id+.14+.72*vec2(h2(id+10.1),h2(id-1.5)))*9.;
    float h=h2(id), s=h2(id+49.);vec2 q=p-c;
    vec3 col=mix(vec3(.40,.48,.74),vec3(.69,.85,1.),s);
    vec3 res=col*(.13+.57*pow(s,3.))*ga(length(q)/(.38+.38*s))*step(.24,h);
    if(h>.985&&p.y<125.) res+=.53*ga(length(q)/1.05)+.23*(exp(-abs(q.x)/3.0)*ga(q.y/.38)+exp(-abs(q.y)/2.5)*ga(q.x/.38))*vec3(.68,.81,1.);
    const vec2 pin[8]=vec2[8](vec2(47.5,2.6),vec2(79.5,23.5),vec2(126,23.9),vec2(186.8,40.1),vec2(206.7,66.2),vec2(219,113.5),vec2(359.3,3.4),vec2(532,6.2));
    for(int j=0;j<8;j++){
        vec2 a=p-pin[j];float tw=.83+.17*sin(float(j)*2.+t*1.1);
        res+=tw*vec3(.71,.84,1.)*(.85*ga(length(a)/.95)+.47*(taper(a.x/3.4)*ga(a.y/.4)+taper(a.y/3.1)*ga(a.x/.4))+.09*ga(length(a)/3.2));
    }
    return res*mix(1.,.22,smoothstep(91.,182.,p.y));
}
vec3 planet(vec3 col,vec2 p,float t,float aa){
    vec2 d=p-PC;float r=length(d);
    col+=vec3(.30,.070,.039)*ga((r-42.)/43.)*.72+vec3(.14,.024,.015)*ga((r-54.)/17.);
    col+=vec3(.057,.016,.079)*ellipse(d-vec2(0.,40.),vec2(214.,83.));
    vec2 e=vec2(dot(d,AX),dot(d,AY));
    float rr=length(e/vec2(RA,RB));
    float metric=max(.009,length(e/(vec2(RA,RB)*vec2(RA,RB)))/max(.05,rr));
    float a=(rr-1.)/metric, b=(rr-.884)/metric;
    float front=smoothstep(-1.,1.,e.y);
    float occ=1.-smoothstep(PR-.75*aa,PR+.75*aa,r);
    vec3 ring=vec3(1.,.29,.14)*(.33*ga(a/3.55)+.11*ga(a/7.1)+.12*ga(b/2.3));
    ring+=vec3(1.,.65,.34)*(.53*ga(a/(1.49+.4*aa))+.23*ga(b/(.88+.32*aa)));
    ring+=vec3(1.,.96,.71)*(.98*ga(a/(.75+.36*aa))+.31*ga(b/(.48+.27*aa)));
    ring+=vec3(.26,.13,.066)*mask(rr,.9,.983,.018)*(.43+.57*front);
    col+=ring*(1.-front);
    if(r<PR+2.*aa){
        vec2 v=d/PR;vec3 n=vec3(v,sqrt(max(0.,1.-dot(v,v))));
        float lat=dot(n,vec3(.303,.953,-.23));
        vec2 uv=vec2(atan(n.x,max(n.z,.001))*2.0,lat*25.);
        float turb=noise(vec2(uv.x*1.25+t*.082,uv.y*.39));
        float band=sin(uv.y+1.27*(turb-.5))*.36+sin(uv.y*1.91+1.4)*.12+sin(uv.y*.55-1.8)*.32;
        band+=.15*(noise(uv*vec2(2.7,1.2)+vec2(-t*.13,0.))-.5);
        float lit=dot(n,normalize(vec3(-.55,-.77,.36)));
        float f=sat(.525+.47*lit-.116*lat+.044*band);
        vec3 gas=mix(vec3(.35,.039,.147),vec3(.95,.166,.108),smoothstep(.00,.58,f));
        gas=mix(gas,vec3(1.,.33,.132),smoothstep(.32,.72,f));
        gas=mix(gas,vec3(1.,.906,.481),smoothstep(.57,.98,f));
        gas+=vec3(.105,.081,.043)*band*(.59+.41*lit);
        gas+=vec3(.32,.093,.047)*ga((r-PR)/2.35)*(.57+.43*max(0.,-n.y));
        gas+=.16*vec3(1.,.81,.43)*ga((r-PR)/1.9)*max(0.,-.5*n.x-.8*n.y);
        col=mix(col,gas,occ);
    }
    col+=ring*front;
    float ang=-.364-.8975979*t;
    vec2 moon=PC+AX*(RA*cos(ang))+AY*(RB*sin(ang));
    vec2 m=p-moon;float mr=length(m);
    vec3 orb=vec3(1.,.21,.055)*(.77*ga(mr/13.)+.75*ga(mr/7.5));
    orb+=vec3(1.,.75,.34)*(.68*ga(mr/6.)+1.25*(1.-smoothstep(4.05-aa*.4,4.65+aa*.4,mr)));
    orb+=.75*ga(mr/3.9);
    orb+=vec3(.72,.28,.08)*.42*(ga(m.x/1.)*taper(m.y/7.)+ga(m.y/.85)*taper(m.x/7.));
    col+=orb*(1.-occ*step(sin(ang),0.));
    return col;
}
// Piecewise ridge control points from left to right; each span has its own facet.
const vec2 ridge[90]=vec2[90](
vec2(0,130),vec2(4,125),vec2(8,126),vec2(13,119),vec2(19,125),vec2(26,106),vec2(32,99),vec2(37,88),vec2(44,93),vec2(51,85),vec2(57,79),vec2(64,60),vec2(70,64),vec2(74,55),vec2(80,70),vec2(87,66),vec2(93,73),vec2(99,77),vec2(106,96),vec2(112,96),vec2(119,104),vec2(125,100),vec2(130,113),vec2(136,106),vec2(141,119),vec2(150,116),vec2(160,130),vec2(169,154),vec2(176,152),vec2(181,160),vec2(186,160),vec2(192,178),vec2(199,172),vec2(205,170),vec2(208,164),vec2(213,163),vec2(220,174),vec2(225,176),vec2(230,186),vec2(237,187),vec2(241,192),vec2(247,195),vec2(255,204),vec2(263,210),vec2(269,215),vec2(283,216),vec2(320,218),vec2(353,217),vec2(363,215),vec2(373,209),vec2(380,206),vec2(385,202),vec2(392,198),vec2(397,193),vec2(405,191),vec2(411,187),vec2(423,181),vec2(429,189),vec2(435,190),vec2(442,199),vec2(447,194),vec2(455,181),vec2(460,172),vec2(467,172),vec2(474,157),vec2(480,150),vec2(485,131),vec2(489,134),vec2(494,132),vec2(500,145),vec2(505,151),vec2(511,138),vec2(516,134),vec2(520,135),vec2(523,128),vec2(529,133),vec2(535,121),vec2(541,116),vec2(547,103),vec2(553,108),vec2(559,102),vec2(565,98),vec2(573,81),vec2(578,83),vec2(584,77),vec2(590,89),vec2(596,84),vec2(602,90),vec2(607,87),vec2(614,104));
const vec2 tail[5]=vec2[5](vec2(614,104),vec2(619,109),vec2(623,109),vec2(628,115),vec2(634,109));
vec2 topR(int i){if(i<90)return ridge[i];if(i<94)return tail[i-89];return vec2(640.,124.);}
const vec2 back[32]=vec2[32](vec2(0,73),vec2(10,78),vec2(17,72),vec2(25,76),vec2(34,66),vec2(42,74),vec2(52,88),vec2(145,122),vec2(195,153),vec2(220,142),vec2(234,173),vec2(255,178),vec2(268,166),vec2(287,173),vec2(302,198),vec2(319,202),vec2(332,181),vec2(342,177),vec2(350,181),vec2(360,175),vec2(371,185),vec2(383,178),vec2(397,152),vec2(411,161),vec2(428,153),vec2(442,154),vec2(455,124),vec2(467,140),vec2(490,126),vec2(520,99),vec2(561,108),vec2(640,81));
const vec2 middle[29]=vec2[29](vec2(0,85),vec2(23,90),vec2(37,83),vec2(53,94),vec2(153,129),vec2(174,149),vec2(184,144),vec2(204,154),vec2(222,174),vec2(240,163),vec2(249,177),vec2(258,179),vec2(269,197),vec2(278,189),vec2(288,193),vec2(296,186),vec2(307,201),vec2(319,208),vec2(334,190),vec2(342,190),vec2(354,183),vec2(367,194),vec2(384,187),vec2(397,170),vec2(412,167),vec2(422,174),vec2(450,149),vec2(466,154),vec2(640,118));
float distSeg(vec2 p,vec2 a,vec2 b){vec2 d=b-a;return length(p-a-d*sat(dot(p-a,d)/dot(d,d)));}
vec3 mountains(vec3 col,vec2 p,float t,float aa){
    float x=p.x,y=p.y,bx=abs(x-CX),ht=220.;
    for(int j=0;j<31;j++)if(x>=back[j].x&&x<back[j+1].x){ht=mix(back[j].y,back[j+1].y,(x-back[j].x)/(back[j+1].x-back[j].x));break;}
    vec3 distant=mix(vec3(.101,.088,.247),vec3(.77,.326,.253),ga(bx/147.));
    col=mix(col,distant,smoothstep(-aa*.64,aa*.64,y-ht));
    ht=220.;
    for(int j=0;j<28;j++)if(x>=middle[j].x&&x<middle[j+1].x){ht=mix(middle[j].y,middle[j+1].y,(x-middle[j].x)/(middle[j+1].x-middle[j].x));break;}
    vec3 mid=mix(vec3(.037,.088,.181),vec3(.332,.163,.228),ga(bx/119.));
    col=mix(col,mid,smoothstep(-aa*.64,aa*.64,y-ht));
    int lo=0,hi=94;
    for(int j=0;j<7;j++){int k=(lo+hi)/2;if(x>=topR(k).x)lo=k;else hi=k;}
    vec2 a=topR(lo),b=topR(lo+1);
    float u=sat((x-a.x)/(b.x-a.x));
    float dy=y-mix(a.y,b.y,u)-.28*sin(x*2.1);
    float dl=abs(dy)*inversesqrt(1.+sq((a.y-b.y)/(a.x-b.x)));
    vec2 gp=p-vec2(0.,.28*sin(x*2.1));
    dl=min(distSeg(gp,a,b),min(distSeg(gp,topR(max(lo-1,0)),topR(max(lo,1))),distSeg(gp,topR(min(lo+1,93)),topR(min(lo+2,94)))));
    // Broad waves of light propagate to the right along the two ridgelines.
    float sweep=48.0*(t-8.41666667);
    float sl=.03632*(x-73.-sweep)+.115*sin(x*.032);
    float sr=.03632*(x-623.-sweep)+.16*sin(x*.028);
    float l=pow(.5+.5*cos(sl),9.);
    float r=pow(.5+.5*cos(sr),10.);
    float tip=.24*max(ga((x-74.)/16.),ga((x-581.)/21.));
    float pulse=max(tip,mix(l,r,smoothstep(292.,355.,x)));
    float down=max(0.,dy);
    float blue=exp(-down/57.);
    float face=.85+.18*noise(vec2((x-.23*dy)*.127,x*.046));
    float fold=1.;
    for(int j=-3;j<=3;j++){
        int k=clamp(lo+j,0,93);vec2 s=topR(k);
        float h=max(0.,y-s.y);
        float seed=hash(float(k)+87.);
        float drift=mix(.045,.39,seed);
        if(s.x>475.)drift=-drift*.72;
        float q=x-s.x-drift*h;
        float vane=ga((q-.013*h)/(.43+.021*h))*smoothstep(1.,8.,h)*ga(h/39.);
        fold=min(fold,1.-vane*(.15+.50*pow(hash(float(k)+65.),2.4)));
    }
    vec3 rock=vec3(.032,.057,.123)+vec3(.026,.245,.370)*blue*face*fold;
    rock+=vec3(.016,.117,.195)*exp(-down/29.)*pulse;
    float cliff=76.+.29*max(0.,y-69.)-.00155*sq(max(0.,y-119.));
    if(x<cliff)rock=mix(rock,vec3(.028,.038,.092)+vec3(.023,.133,.233)*exp(-down/26.),.95*smoothstep(3.,19.,down));
    if(x>570.+.028*(y-100.)-.00058*sq(y-100.))rock=mix(rock,vec3(.035,.044,.110)+vec3(.022,.14,.244)*exp(-down/29.),.92*smoothstep(4.,24.,down));
    if(y>153.&&x>482.-.12*(y-136.)&&x<494.-.13*(y-136.)) rock*=mix(1.,.49,smoothstep(0.,21.,down));
    if(x>205.+.25*(y-173.)&&x<214.+.055*(y-173.))rock*=mix(1.,.62,smoothstep(0.,17.,down));
    col=mix(col,rock,smoothstep(-aa*.73,aa*.69,sign(dy)*dl));
    float str=.92+.13*sin(x*.67)*sin(x*.098);
    col+=vec3(.017,.242,.477)*ga(dl/(3.1+3.7*pulse))*(.34+.94*pulse)*str;
    col+=vec3(.029,.128,.220)*ga(dl/(6.+7.*pulse))*(.18+.47*pulse);
    col+=vec3(.080,.514,.737)*ga(dl/(.68+.34*aa))*(.62+.56*pulse)*str;
    col+=vec3(.37,.81,.86)*ga(dl/1.7)*pow(pulse,1.35)*.58;
    return col;
}
vec3 clouds(vec2 p,float t){
    vec3 c=vec3(0.);float x=p.x,y=p.y;
    for(int j=0;j<2;j++){
        float k=float(j);
        float s=mod(x-mix(62.,430.,k)-mix(35.,26.,k)*t+270.,540.)-270.;
        for(int l=0;l<3;l++){
            float f=float(l),u=s+f*14.;
            float h=193.+3.9*f+2.6*sin(x*.012+.6*k+.19*t)-5.1*ga(u/33.);
            float amount=ga(u/(55.+8.*f))*ga((y-h)/(1.05+2.45*ga(u/39.)));
            c+=vec3(.070,.384,.49)*amount*(.64-.14*f);
        }
    }
    for(int j=0;j<4;j++){
        float k=float(j);
        float s=mod(x-40.*t-205.+k*104.+216.,432.)-216.;
        float h=164.+k*4.5+2.4*sin(x*.014+k+t*.28);
        float a=ga(s/(54.+k*7.))*ga((y-h)/(1.15+2.5*ga(s/38.)));
        c+=vec3(.84,.49,.59)*a*(.38-.054*k)*ga((x-320.)/166.);
    }
    return c;
}
vec3 floorScene(vec2 p,float t,float aa){
    float x=p.x-CX, ab=abs(x), y=p.y-H, d=max(.6,y);
    float w=ab/d;
    vec3 c=vec3(.035,.045,.105);
    c+=vec3(.045,.127,.263)*exp(-d/10.5);
    c+=vec3(.028,.023,.063)*exp(-d/39.)*ga(x/245.);
    float ripple=2370./(d+20.)+1.30*sin(x*.025)+.44*cos(x*.061);
    float waves=.5+.5*cos(ripple);
    float fade=1.-smoothstep(1.4,4.1,aa*2370./sq(d+20.));
    c+=vec3(.015,.055,.100)*waves*fade*ga((d-34.)/34.)*(.42+.58*ga((ab-291.)/54.));
    c+=vec3(.13,.28,.46)*ga(y/.85)*.50;
    float outer=1.683*d, inner=1.485*d;
    float road=1.-smoothstep(outer-.7*aa,outer+.7*aa,ab);
    vec3 asphalt=vec3(.062,.031,.131)+vec3(.073,.035,.165)*ga(x/(8.+.46*d))*(.69+.31*smoothstep(4.,110.,d));
    asphalt+=vec3(.36,.043,.23)*exp(-d/20.)+vec3(.053,.005,.054)*ga((ab-inner)/13.);
    // A shared travel coordinate in inverse projected depth.
    float pitch=.00764;
    float travel=pitch*(1.2*t-.5+.273*(sin(1.25663706*t)-.5));
    float z=1./d, cell=pitch*.5;
    float laneCycle=(z+travel-.008439)/cell;
    float phase=abs(fract(laneCycle+.5)-.5);
    float fw=min(.46,.55*aa/(cell*d*d));
    float seg=(1.-smoothstep(.169-fw,.169+fw,phase))*(1.-smoothstep(.11,.5,fw));
    asphalt+=seg*(vec3(1.,.91,1.)*bar(x,.0194*d+.23,.53*aa)+vec3(.57,.22,.60)*ga(x/(2.7+.067*d))*.41);
    asphalt+=vec3(.67,.24,1.)*.88*bar((ab-.785*d)*.787,.35,.52*aa);
    float ticks=(z+travel-.009302)/cell+.105*(w-.98);
    float tick=(1.-smoothstep(.034-fw,.034+fw,abs(fract(ticks+.5)-.5)))*(1.-smoothstep(.06,.40,fw));
    asphalt+=vec3(.18,.88,1.)*tick*mask(w,.866,1.148,.75*aa/d);
    float shoulder=mask(ab,inner+.7,outer-.6,.63*aa);
    asphalt=mix(asphalt,vec3(.12,.020,.184)+MAG*.20*ga((ab-inner)/7.5),shoulder);
    float sl=(z+travel-.009302)/cell+.38+.62*(w-1.52);
    float blocks=mask(fract(sl),.09,.69,min(.15,fw));
    asphalt+=shoulder*blocks*mask(w,1.512,1.624,.58*aa/d)*vec3(1.,.030,.68)*(.55+.25*smoothstep(15.,115.,d));
    c=mix(c,asphalt,road);
    float m=(ab-inner)*.557, e=(ab-outer)*.511;
    c+=MAG*(.76*bar(m,.61,.50*aa)+.37*ga(m/1.85)+.16*ga(m/4.8));
    c+=vec3(.91,.24,.82)*.27*ga(m/.65);
    c+=vec3(.08,.64,1.)*(.90*bar(e,.46,.54*aa)+.40*ga(e/1.29)+.15*ga(e/4.4));
    c+=vec3(.57,.95,1.)*.53*ga(e/.48);
    float postPhase=.01042-travel;
    float index=floor((1.94/max(4.,ab)-postPhase)/pitch+.5);
    for(int j=-1;j<=1;j++){
        float iz=postPhase+(index+float(j))*pitch;
        if(iz<.0054||iz>.141)continue;
        float pd=1./iz, px=1.94*pd;
        float ex=ab-px, ey=y-pd;
        float A=max(.44,.0325*pd), B=.35*pd;
        c+=vec3(.037,.40,.61)*ellipse(vec2(ex,ey),vec2(2.+.21*pd,1.+.041*pd))*.49;
        c+=vec3(.015,.34,.52)*ellipse(vec2(ex,ey+B*.67),vec2(1.+.065*pd,2.+.115*pd))*.61;
        float body=bar(ex,A,.53*aa)*mask(ey,-B,0.,.48*aa);
        c=mix(c,vec3(.021,.060,.102),body);
        float tube=bar(ex,A*.96,.48*aa)*mask(ey,-B,-B*.39,.47*aa);
        c=mix(c,vec3(.16,.97,1.),tube);
        c+=.27*vec3(.08,.9,1.)*tube*ga((ex+.12*A)/(.72*A));
    }
    return c;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
    float aa=360./iResolution.y,t=iTime;
    vec2 p=vec2((fragCoord.x-.5*iResolution.x)*aa+320.,360.-fragCoord.y*aa);
    float x=p.x-CX,y=p.y-H;
    vec3 c=vec3(.027,.037,.107);
    if(y<0.){
        c+=vec3(.155,.043,.212)*exp(y/58.);
        c+=vec3(.90,.097,.32)*ellipse(vec2(x,y+43.),vec2(126.,66.))*.91;
        c+=vec3(.39,.108,.26)*ellipse(vec2(x,y+12.),vec2(178.,60.))*.49;
        c+=vec3(.44,.23,.058)*ellipse(vec2(x,y+11.),vec2(102.,28.));
        c+=stars(p,t);
        c=planet(c,p,t,aa);
        c=mountains(c,p,t,aa);
        c+=clouds(p,t);
    }else c=floorScene(p,t,aa);
    // Horizon bloom, anamorphic streak and a softer road reflection.
    c+=vec3(.51,.13,.39)*ellipse(vec2(x,y),vec2(89.,23.))*.74;
    c+=vec3(.91,.28,.44)*ellipse(vec2(x,y+1.),vec2(47.,13.));
    c+=vec3(1.,.37,.73)*ellipse(vec2(x,y+.6),vec2(70.,5.6))*.92;
    c+=vec3(1.,.83,.64)*ellipse(vec2(x,y+1.),vec2(29.,7.4))*.98;
    c+=vec3(1.,.66,.77)*ellipse(vec2(x,y+.5),vec2(62.,2.05))*.77;
    c+=vec3(1.,.62,.84)*ellipse(vec2(x,y),vec2(12.,14.))*.53;
    if(y>0.)c+=vec3(.26,.10,.25)*ellipse(vec2(x,y),vec2(52.,40.));
    c+=.0026*(h2(floor(p))-.5);
    fragColor=vec4(clamp(c,0.,1.),1.);
}