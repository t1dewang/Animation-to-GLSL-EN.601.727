float sat(float a){return clamp(a,0.,1.);}
float g(float x,float s){return exp(-x*x/(s*s));}
float fill(float d){return 1.-smoothstep(-.55,.55,d);}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float ns(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
float box(vec2 p,vec2 h){return max(abs(p.x)-h.x,abs(p.y)-h.y);}
const vec2 ridge[94]=vec2[94](vec2(0,129),vec2(7,121),vec2(11,125),vec2(15,117),vec2(20,122),vec2(26,105),vec2(32,99),vec2(37,88),vec2(44,93),vec2(49,85),vec2(57,78),vec2(64,59),vec2(69,63),vec2(74,55),vec2(80,71),vec2(87,66),vec2(94,74),vec2(99,77),vec2(106,96),vec2(112,97),vec2(118,104),vec2(125,99),vec2(130,113),vec2(136,105),vec2(142,119),vec2(149,115),vec2(156,124),vec2(162,133),vec2(168,149),vec2(173,152),vec2(177,148),vec2(182,161),vec2(187,159),vec2(194,176),vec2(201,171),vec2(210,163),vec2(216,168),vec2(221,175),vec2(225,175),vec2(231,186),vec2(237,187),vec2(244,193),vec2(249,197),vec2(257,206),vec2(264,210),vec2(269,215),vec2(278,215),vec2(294,218),vec2(320,218),vec2(346,218),vec2(360,215),vec2(365,215),vec2(373,210),vec2(382,206),vec2(386,201),vec2(391,199),vec2(396,194),vec2(404,192),vec2(413,187),vec2(423,181),vec2(428,186),vec2(434,188),vec2(441,199),vec2(445,196),vec2(453,185),vec2(460,171),vec2(466,172),vec2(473,156),vec2(479,150),vec2(485,131),vec2(490,134),vec2(494,131),vec2(501,145),vec2(505,151),vec2(510,137),vec2(518,132),vec2(523,127),vec2(528,133),vec2(535,118),vec2(541,113),vec2(547,103),vec2(552,108),vec2(560,101),vec2(566,96),vec2(573,81),vec2(579,82),vec2(585,77),vec2(591,87),vec2(597,84),vec2(603,89),vec2(609,87),vec2(616,107),vec2(628,115),vec2(640,116));
const vec2 back[42]=vec2[42](vec2(0,67),vec2(8,76),vec2(13,73),vec2(23,78),vec2(34,66),vec2(41,70),vec2(53,85),vec2(73,68),vec2(97,98),vec2(126,104),vec2(153,123),vec2(176,145),vec2(192,147),vec2(208,155),vec2(220,142),vec2(244,161),vec2(256,177),vec2(267,167),vec2(290,174),vec2(308,199),vec2(320,199),vec2(331,181),vec2(338,178),vec2(343,182),vec2(353,179),vec2(365,191),vec2(373,178),vec2(384,175),vec2(394,153),vec2(398,151),vec2(407,158),vec2(415,154),vec2(426,166),vec2(447,143),vec2(458,124),vec2(468,135),vec2(478,131),vec2(505,111),vec2(520,97),vec2(550,128),vec2(592,96),vec2(640,56));
const vec2 mid[33]=vec2[33](vec2(0,84),vec2(11,89),vec2(23,89),vec2(36,79),vec2(75,119),vec2(120,126),vec2(159,138),vec2(171,156),vec2(183,145),vec2(194,149),vec2(204,157),vec2(231,173),vec2(241,163),vec2(249,177),vec2(259,181),vec2(268,198),vec2(277,188),vec2(286,191),vec2(295,186),vec2(309,206),vec2(320,213),vec2(336,194),vec2(350,188),vec2(362,195),vec2(373,189),vec2(382,183),vec2(391,169),vec2(398,166),vec2(408,170),vec2(420,177),vec2(448,143),vec2(470,149),vec2(640,115));
vec3 stars(vec2 p,float t){vec3 c=vec3(0); for(int k=0;k<3;k++){float sz=12.+float(k)*12.;vec2 id=floor((p+float(k)*5.)/sz);float h=hash(id+19.*float(k));vec2 center=(id+vec2(hash(id+8.2),hash(id-3.8))*.78+.11)*sz-float(k)*5.;vec2 q=p-center;float r=length(q);float big=step(.973,h);float a=(.55+.45*sin(t*(1.+h)+h*80.));float s=g(r,.35+.36*h)*(.17+.73*h)*step(.38,h);s+=big*(g(r,1.4)*.56+.55*g(q.x,.35)*exp(-abs(q.y)*.43)+.62*g(q.y,.42)*exp(-abs(q.x)*.32));c+=s*(.72+.28*a)*vec3(.77,.87,1.);}return c;}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 p=(fragCoord-.5*iResolution.xy)*(360./iResolution.y)+vec2(320,180);p.y=360.-p.y;float t=iTime; float x=p.x-320., y=p.y, h=y-218.;
 vec3 c=vec3(.020,.023,.082);c+=vec3(.072,.030,.105)*g(y-158.,78.);c+=vec3(.37,.035,.22)*g(x,152.)*g(y-188.,89.);c+=vec3(.65,.11,.24)*g(x,91.)*g(y-189.,53.);c+=vec3(.20,.10,.03)*g(x,62.)*g(y-209.,21.);
 c+=stars(p,t)*smoothstep(215.,102.,y);
 vec2 P=p-vec2(326.5,100.); vec2 e=vec2(.949,-.315), f=vec2(.315,.949);vec2 u=vec2(dot(P,e),dot(P,f));float pr=length(P); c+=vec3(.29,.060,.021)*g(pr,73.)+vec3(.18,.044,.012)*g(pr-56.,14.);
 vec2 ar=vec2(111.,26.0);float rr=length(u/ar);float rd=(rr-1.)/max(.008,length((u/ar)/ar)/max(rr,.01));float dr=(rr-.90)/max(.009,length((u/ar)/ar)/max(rr,.01));
 vec3 rings=vec3(1.,.27,.073)*(.40*g(rd,4.1)+.31*g(rd,1.4)+.16*g(dr,2.6))+vec3(1.,.84,.39)*(.97*g(rd,1.15)+.70*g(rd+1.9,.9)+.40*g(dr,.72));
 c+=rings*step(u.y,0.);
 vec3 n=vec3(P/56.6,sqrt(max(0.,1.-dot(P,P)/(56.6*56.6))));float light=dot(n,normalize(vec3(-.57,-.69,.44)));float lat=dot(n.xy,f)-.16*n.z;
 float wind=ns(n.xy*4.+vec2(-t*.078,0.));float stripe=.69*sin(27.*lat+.87*wind)+.21*sin(51.*lat+1.16*wind)+.10*sin(77.*lat+.6*ns(n.xy*8.));
 float v=light+stripe*.054;
 vec3 planet=mix(vec3(.31,.031,.128),vec3(.83,.090,.138),smoothstep(-.80,-.10,v));planet=mix(planet,vec3(1.,.37,.15),smoothstep(-.30,.43,v));planet=mix(planet,vec3(1.,.86,.383),smoothstep(.24,.86,v));planet+=vec3(.058,.049,.026)*stripe*(.68+.32*light);
 planet+=vec3(.40,.146,.067)*exp(-n.z*8.)*(.57+.43*sat(light+.5));planet+=vec3(.23,.21,.084)*g(pr-55.8,1.05)*sat(-n.y+.25);c=mix(c,planet,fill(pr-56.6));
 c+=rings*step(0.,u.y);float ang=-.33-.90*t;vec2 orb=ar*vec2(cos(ang),sin(ang));vec2 q=u-orb;float oc=1.-step(orb.y,0.)*fill(pr-56.6); c+=oc*(vec3(1.,.31,.12)*(.60*g(length(q),12.)+.33*g(length(q),21.))+vec3(1.,.83,.48)*(.7*g(length(q),5.7)+fill(length(q)-4.4)*1.7+.46*g(q.x,.65)*g(q.y,15.)+.32*g(q.y,.66)*g(q.x,15.)));
 if(y<219.){
 float hb=245.,hm=246.; for(int j=0;j<41;j++){vec2 a=back[j],b=back[j+1];if(p.x>=a.x&&p.x<=b.x)hb=mix(a.y,b.y,(p.x-a.x)/(b.x-a.x));}
 for(int j=0;j<32;j++){vec2 a=mid[j],b=mid[j+1];if(p.x>=a.x&&p.x<=b.x)hm=mix(a.y,b.y,(p.x-a.x)/(b.x-a.x));}
 float at=g(x,140.);c=mix(c,mix(vec3(.09,.096,.31),vec3(.66,.245,.25),at*at),fill(hb-y));c=mix(c,mix(vec3(.044,.067,.21),vec3(.36,.15,.27),at),fill(hm-y));
 float rid=220.,sd=250.,fac=0.,jt=0.; vec2 edge=vec2(p.x,220.);
 for(int j=0;j<93;j++){vec2 a=ridge[j],b=ridge[j+1];vec2 ab=b-a;vec2 pp=a+ab*sat(dot(p-a,ab)/dot(ab,ab));float d=length(p-pp);if(d<sd){sd=d;edge=pp;}if(p.x>=a.x&&p.x<=b.x)rid=mix(a.y,b.y,(p.x-a.x)/ab.x);
 // Skewed triangular facets from individual ridge segments.
 float s=sign(320.-.5*(a.x+b.x));float slope=s*(.08+.19*hash(vec2(float(j)*3.7,6.)));float xa=a.x+slope*max(0.,y-a.y),xb=b.x+slope*max(0.,y-b.y);float xx=(p.x-xa)/max(1.,xb-xa);float dh=y-mix(a.y,b.y,sat(xx));if(xx>=0.&&xx<1.&&dh>=0.){fac=(.24+.76*hash(vec2(float(j),13.)))*(.72+.28*cos(xx*3.14159));jt=dh;}}
 float lcrest=74.+.09*(y-55.)+14.*smoothstep(106.,178.,y);float rcrest=585.-.085*(y-77.)-9.*smoothstep(94.,148.,y);
 float specialL=fill(lcrest-p.x)*fill(p.x-(211.-.28*(218.-y)));float specialR=fill(p.x-rcrest)*fill(481.+.10*(218.-y)-p.x);
 float depth=max(y-rid,0.);float slopeMask=max(specialL,specialR);float face=slopeMask*(.55+.45*fac);
 vec3 m=vec3(.032,.051,.132)+face*vec3(.028,.154,.242)*exp(-depth*.009);m+=vec3(.025,.22,.33)*(.66*exp(-sd*.048)+.40*exp(-jt*.063)*fac);m+=vec3(.033,.042,.086)*g(x,141.)*g(y-216.,25.);
 c=mix(c,m,fill(rid-y));
 float pulse=pow(.5+.5*cos(edge.x*.069-t*4.1),10.);float glow=.55+1.00*pulse; c+=vec3(.025,.24,.72)*g(sd,5.1)*glow+vec3(.09,.51,1.)*(.70*g(sd,.67)+.29*g(sd,2.3)*pulse);c+=vec3(.12,.35,.54)*g(sd,13.)*pulse*.43;
 // Thin atmospheric streaks move independently of the terrain.
 for(int k=0;k<4;k++){float j=float(k);float sx=mod(t*(24.+j*2.)+j*171.+72.,740.)-50.;float fog=g(p.x-sx,54.+j*8.)+.55*g(p.x-sx-34.,85.);float yy=188.+j*3.+2.5*sin(p.x*.031-t*.8+j*1.7);float ff=g(y-yy,2.0+j*.68)*fog; c+=ff*mix(vec3(.038,.22,.29),vec3(.52,.23,.35),g(x,114.))*.56;}
 for(int k=0;k<3;k++){float j=float(k);float sx=mod(j*128.+233.+t*31.,450.)+90.;float a=g(p.x-sx,59.);float yy=165.+j*3.8+2.8*sin(p.x*.027+t*.8+j);c+=vec3(.47,.20,.33)*a*g(y-yy,1.8+j*.74)*.64;}
 }
 if(h>=0.){
 float H=max(.2,h);float A=abs(x);vec3 ground=vec3(.029,.039,.112)+vec3(.023,.065,.125)*exp(-H/30.);float wave=sin(620./(H+10.)+1.15*sin(x*.055)+.6*sin(x*.024+t*.52));ground+=vec3(.015,.039,.076)*(.5+.5*wave)*g(H-38.,36.)*(.36+.64*ns(vec2(x*.016,5.)));ground+=vec3(.022,.027,.061)*g(h,23.);c=ground;
 float rd0=A-1.69*H;vec3 road=mix(vec3(.119,.052,.236),vec3(.050,.024,.108),smoothstep(0.,1.55,A/H));road+=vec3(.21,.055,.15)*g(H,25.);c=mix(c,road,fill(rd0));
 float douter=(A-1.69*H)/1.96, dpink=(A-1.49*H)/1.795;float dlan=(A-.783*H)/1.27;
 c+=vec3(.29,.065,.94)*g(dlan,.44);c+=vec3(.02,.63,.99)*(.90*g(douter,.54)+.37*g(douter,2.0)+.10*g(douter,7.));
 c+=vec3(.99,.02,.60)*(.95*g(dpink,.72)+.41*g(dpink,2.2)+.095*g(dpink,8.));
 float z=1./H;float cycle=1.245*t+.14;float pace=.009086*t+.00235*(sin(cycle)-sin(.14))+.00068;float spacing=.00379;float phase=fract((z+pace-.00945)/spacing+.5)-.5;float dash=fill(abs(phase)*spacing*H*H-.000745*H*H);float dw=.026*H;
 c+=vec3(.60,.12,.39)*g(x,11.)*g(phase,.27)*smoothstep(0.,42.,H)*.34;c+=vec3(1.,.85,.92)*dash*fill(A-dw);
 float mark=fract((z+pace-.01044)/spacing+.5)-.5;float dz=mark*spacing*H*H;float dmark=abs(dz+.065*(A-1.24*H));float m=fill(dmark-.00013*H*H)*fill(abs(A-1.24*H)-.155*H);c=mix(c,vec3(.13,.90,1.),m);
 float seg=fract((z+pace-.0099)/spacing);float bnd=fill(max(1.52*H-A,A-1.647*H));c+=bnd*vec3(.97,.031,.56)*(.16+.87*step(.48,seg));c+=vec3(.12,.35,.51)*g(h,.83)*.43;
 // Project regularly spaced roadside bollards in reciprocal depth.
 for(int j=0;j<20;j++){float it=floor((pace-.00763)/(2.*spacing))+float(j);float zc=.00763+it*(2.*spacing)-pace;if(zc>.0044){float hh=1./zc;float xc=1.936*hh;vec2 b=vec2(A-xc,h-hh);float w=.0315*hh;float bh=.35*hh;float top=-bh, bot=-.132*hh;
 c+=vec3(.01,.40,.60)*(.30*g(b.x,.27*hh)*g(b.y,.046*hh)+.17*g(b.x,.43*hh)*g(b.y,.075*hh));
 float pole=fill(box(b-vec2(0,-bh*.5),vec2(w,bh*.5)));c=mix(c,vec3(.018,.029,.106),pole);
 float lit=fill(box(b-vec2(0,(top+bot)*.5),vec2(w,(bot-top)*.5))); c+=vec3(.02,.57,.85)*.27*g(b.x,.115*hh)*g(b.y-(top+bot)*.5,.165*hh);c=mix(c,vec3(.13,.98,1.),lit);c+=lit*.17*g(b.x,w*.56)*vec3(.4,.55,.45);
 }}
 }
 // Horizon flare overlays both the road and the last ridge.
 c+=vec3(.35,.059,.27)*g(x,110.)*g(h,17.);c+=vec3(.86,.13,.39)*g(x,51.)*g(h,7.5);c+=vec3(1.,.34,.59)*g(x,25.)*g(h,3.6);c+=vec3(1.,.65,.42)*g(x,9.5)*g(h,8.);c+=vec3(.78,.36,.69)*g(x,64.)*g(h,.94); c+=vec3(1.,.82,.83)*g(x,12.)*g(h,3.4);
 fragColor=vec4(clamp(c,0.,1.),1.);
}