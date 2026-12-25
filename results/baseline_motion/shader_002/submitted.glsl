float sat(float v){return clamp(v,0.,1.);} float sq(float x){return x*x;} float g(float x){return exp(-x*x);} float mask(float x,float a){return 1.-smoothstep(-a,a,x);} float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);} float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);} 
const vec2 fg[68]=vec2[](vec2(0,129),vec2(6,124),vec2(9,126),vec2(14,118),vec2(20,124),vec2(26,105),vec2(32,100),vec2(38,89),vec2(44,93),vec2(51,84),vec2(57,78),vec2(64,60),vec2(69,63),vec2(74,54),vec2(81,70),vec2(88,66),vec2(93,72),vec2(100,76),vec2(106,95),vec2(113,97),vec2(118,104),vec2(124,100),vec2(130,113),vec2(136,105),vec2(142,120),vec2(150,115),vec2(156,126),vec2(162,133),vec2(169,153),vec2(176,151),vec2(182,160),vec2(187,158),vec2(193,176),vec2(200,172),vec2(206,168),vec2(211,161),vec2(218,169),vec2(224,174),vec2(230,186),vec2(238,187),vec2(246,194),vec2(257,206),vec2(268,215),vec2(289,218),vec2(351,218),vec2(364,215),vec2(373,209),vec2(382,206),vec2(387,200),vec2(396,194),vec2(406,192),vec2(415,186),vec2(424,182),vec2(430,189),vec2(435,189),vec2(442,199),vec2(451,188),vec2(461,172),vec2(468,171),vec2(476,152),vec2(485,131),vec2(492,133),vec2(497,130),vec2(503,150),vec2(510,136),vec2(515,134),vec2(521,129),vec2(527,133));
const vec2 fr[18]=vec2[](vec2(527,133),vec2(535,118),vec2(541,114),vec2(547,103),vec2(553,109),vec2(560,101),vec2(565,99),vec2(573,81),vec2(578,84),vec2(585,77),vec2(592,87),vec2(597,83),vec2(603,89),vec2(609,86),vec2(616,108),vec2(622,109),vec2(627,116),vec2(640,111));
const vec2 bg[49]=vec2[](vec2(0,73),vec2(8,78),vec2(15,73),vec2(24,78),vec2(34,66),vec2(40,70),vec2(46,84),vec2(61,83),vec2(72,94),vec2(91,90),vec2(112,118),vec2(135,120),vec2(153,119),vec2(170,153),vec2(183,145),vec2(202,155),vec2(219,168),vec2(231,173),vec2(240,164),vec2(244,165),vec2(250,176),vec2(260,182),vec2(269,198),vec2(279,189),vec2(288,192),vec2(295,185),vec2(304,198),vec2(321,209),vec2(334,196),vec2(351,185),vec2(364,196),vec2(373,190),vec2(382,187),vec2(393,169),vec2(398,167),vec2(403,170),vec2(411,168),vec2(422,177),vec2(430,164),vec2(440,159),vec2(449,142),vec2(458,151),vec2(468,148),vec2(474,156),vec2(487,141),vec2(495,121),vec2(513,112),vec2(539,110),vec2(640,56));
const vec2 br[40]=vec2[](vec2(0,85),vec2(23,92),vec2(45,80),vec2(70,99),vec2(99,92),vec2(120,120),vec2(153,119),vec2(169,151),vec2(186,142),vec2(202,149),vec2(213,157),vec2(224,146),vec2(232,161),vec2(244,161),vec2(258,177),vec2(267,167),vec2(287,174),vec2(300,197),vec2(318,201),vec2(331,182),vec2(338,178),vec2(342,182),vec2(353,178),vec2(366,192),vec2(373,177),vec2(385,175),vec2(395,152),vec2(400,151),vec2(406,159),vec2(413,154),vec2(423,166),vec2(436,149),vec2(446,145),vec2(457,123),vec2(468,135),vec2(483,130),vec2(495,117),vec2(512,114),vec2(541,110),vec2(640,74));
vec3 ridge(vec2 a,vec2 b,float x){float s=(b.y-a.y)/(b.x-a.x);return vec3(a.y+(x-a.x)*s,s,a.x);}
vec3 front(float x){vec3 outp=vec3(218,0,0); if(x<527.){for(int i=1;i<68;i++){if(x<=fg[i].x){outp=ridge(fg[i-1],fg[i],x);break;}}}else {for(int i=1;i<18;i++){if(x<=fr[i].x){outp=ridge(fr[i-1],fr[i],x);break;}}}return outp;}
float back(float x,bool which){if(which){for(int i=1;i<49;i++){if(x<=bg[i].x)return ridge(bg[i-1],bg[i],x).x;}}else{for(int i=1;i<40;i++){if(x<=br[i].x)return ridge(br[i-1],br[i],x).x;}}return 218.;}
float box(vec2 p,vec2 halfs){vec2 d=abs(p)-halfs;return length(max(d,0.))+min(max(d.x,d.y),0.);} 
float segDist(vec2 p,vec2 a,vec2 b){vec2 v=b-a,q=p-a;return length(q-v*sat(dot(q,v)/dot(v,v)));}
float frontDist(vec2 p){float d=25.;for(int i=1;i<68;i++){if(p.x<fg[i-1].x-23.)break;if(p.x<=fg[i].x+23.)d=min(d,segDist(p,fg[i-1],fg[i]));}for(int i=1;i<18;i++){if(p.x<fr[i-1].x-23.)break;if(p.x<=fr[i].x+23.)d=min(d,segDist(p,fr[i-1],fr[i]));}return d;}
vec3 ringColor(vec2 r){float e=length(r/vec2(111.,27.1));float dp=(e-1.)*e/max(length(r/vec2(12321.,734.41)),.0001);float ei=length(r/vec2(98.,23.5));float inner=(ei-1.)*ei/max(length(r/vec2(9604.,552.25)),.0001);float w=1.+1.3*pow(sat(abs(r.x)/111.),10.);return vec3(1.,.20,.065)*(.30*g(dp/4.8)+.15*g(dp/8.))+vec3(1.,.64,.34)*(.85*g(dp/(1.76*w))+.57*g(inner/(1.0*w)))+vec3(1.,.94,.68)*(.96*g(dp/(.85*w)));}
void mainImage(out vec4 fragColor,in vec2 fc){
vec2 p=vec2(fc.x/iResolution.x,1.-fc.y/iResolution.y)*vec2(640,360);float T=iTime;float x=p.x,y=p.y;vec2 h=p-vec2(320,218);float ax=abs(h.x);vec3 c;
if(y<218.5){
 c=vec3(.029,.034,.106)+vec3(.067,.016,.084)*g((y-163.)/67.);
 c+=vec3(.94,.19,.30)*g(h.x/135.)*g((y-195.)/78.);
 c+=vec3(.15,.035,.07)*g(h.x/184.)*g((y-165.)/46.);
 c+=vec3(.48,.13,.25)*g(h.x/80.)*g((y-186.)/25.);
 // star fields
 vec2 id=floor(p/12.); for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){vec2 k=id+vec2(i,j);float hh=hash(k+7.);vec2 st=(k+vec2(hash(k+1.),hash(k+4.)))*12.;vec2 s=p-st;float a=hash(k+9.);float rr=length(s);c+=vec3(.73,.83,1.)*(.14+.64*pow(a,3.))*g(rr/(.34+.4*a))*(.86+.14*sin(T*(1.+hh*2.)+a*20.));}
 const vec2 stars[16]=vec2[](vec2(47,3),vec2(13,66),vec2(80,23),vec2(126,24),vec2(187,40),vec2(207,67),vec2(219,114),vec2(359,3),vec2(457,110),vec2(441,64),vec2(516,68),vec2(532,6),vec2(549,6),vec2(555,41),vec2(539,90),vec2(608,83));
 for(int i=0;i<16;i++){vec2 s=p-stars[i];float b=.73+.23*sin(float(i)*3.+T*.8);c+=vec3(.73,.83,1.)*b*(.8*g(length(s)/1.0)+.24*g(length(s)/2.35)+.58*g(s.x/.44)*exp(-abs(s.y)/2.75)+.53*g(s.y/.44)*exp(-abs(s.x)/3.1));}
 vec2 q=p-vec2(326.5,100.);vec2 r=mat2(.954,.300,-.300,.954)*q;float rad=length(q);c+=vec3(.32,.065,.039)*exp(-max(rad-50.,0.)/22.)+vec3(.14,.033,.008)*g(length((q+vec2(12,21))/73.));
 vec3 ring=ringColor(r); if(r.y<0.)c+=ring;
 float orb=-.318-T*6.2831853/7.;vec2 dotp=vec2(109.5*cos(orb),27.1*sin(orb));vec2 ds=r-dotp;float dd=length(ds);vec3 dotcol=vec3(1.,.33,.053)*(.60*g(dd/10.5)+.36*g(dd/20.))+vec3(1.,.9,.62)*(1.4*mask(dd-4.3,.6)+.75*g(dd/5.5));
 dotcol+=vec3(1.,.65,.2)*(.30*g(ds.x/.75)*g(ds.y/10.)+.30*g(ds.y/.6)*g(ds.x/11.));if(dotp.y<0.)c+=dotcol;
 if(rad<57.7){vec2 n=q/56.7;float nz=sqrt(max(0.,1.-dot(n,n)));vec2 m=r/56.7;float lat=m.y-.34*nz;float light=max(0.,dot(vec3(n,nz),normalize(vec3(-.60,-.74,.40))));
 float v=sat(.43+.62*light-.38*m.y+.054*sin(28.*lat+1.1*noise(vec2(m.x*5.+T*.20,lat*13.)))+.025*sin(55.*lat+.8*sin(m.x*7.+nz*4.+T*.38))+.011*sin(101.*lat));
 vec3 planet=mix(vec3(.34,.027,.18),vec3(1.,.19,.024),smoothstep(.06,.59,v));planet=mix(planet,vec3(1.,.91,.39),smoothstep(.48,1.06,v));planet+=vec3(.20,.037,.017)*pow(1.-nz,4.);planet+=vec3(.29,.18,.062)*g((rad-56.0)/1.85)*(.30+.7*sat(-n.y-n.x)); c=mix(c,planet,mask(rad-56.7,.75));}
 if(r.y>=0.)c+=ring;if(dotp.y>=0.)c+=dotcol;
 // distant clouds at the foot of the planet
 float mf=g(h.x/150.);for(int j=0;j<4;j++){float k=float(j);float cy=165.+k*7.9+2.6*sin(x*.029+T*.9+k*1.4);float f=g((x-320.-85.*sin(T*.81+k*2.2))/(68.+k*2.));c+=vec3(1.,.51,.71)*(.25*f*g((y-cy)/(2.8- .25*k))+.047*mf*g((y-cy-1.)/4.));}
 float bh=back(x,false);vec3 cb=mix(vec3(.048,.062,.157),vec3(.58,.24,.19),g(h.x/115.));cb+=vec3(.27,.077,.023)*g(h.x/62.)*g((y-202.)/24.);c=mix(c,cb,mask(bh-y,.8));
 bh=back(x,true);cb=mix(vec3(.064,.074,.237),vec3(.25,.155,.255),g(h.x/155.));cb+=vec3(.48,.15,.066)*g(h.x/70.)*g((y-199.)/24.);c=mix(c,cb,mask(bh-y,.65));
 vec3 f=front(x);float rip=(noise(vec2(x*.52,4.))-.5)*1.55;float d=y-f.x-rip;float ddg=d*inversesqrt(1.+sq(f.y));
 if(d>-.8){float signx=sign(h.x);float leany=(y-130.);vec3 fa=front(clamp(x+signx*leany*.17,0.,639.99));vec3 fb=front(clamp(x+signx*leany*.047,0.,639.99));float lit=.68+.30*tanh(fa.y*.016-1.1)+.23*tanh(signx*fa.y*.015);lit+=.24*tanh(-signx*fa.y*.2+signx*fb.y*.2);lit+=(hash(vec2(fa.z,6.))-.5)*.24;
 float depth=max(d,0.);vec3 cu=vec3(.027,.050,.129)+vec3(.017,.27,.42)*exp(-depth/31.)*(.56+lit*.66);cu+=vec3(.0,.14,.29)*exp(-depth/8.)*(.8+.5*lit);
 float cliff=step(x,77.+.17*(y-55.))+step(589.-.16*(y-80.),x);cu=mix(cu,cu*vec3(.41,.55,.64),sat(cliff)*smoothstep(6.,36.,depth));
 if(x>469.&&x<511.)cu*=.52+.48*smoothstep(2.,23.,abs(x-(490.-.12*(y-140.))));
 cu+=vec3(.16,.026,.06)*g(h.x/85.)*g(h.y/34.);
 c=mix(c,cu,mask(-d,.7));}
 float pulse=pow(.5+.5*sin(x*.102+T*2.1),5.)*.7+pow(.5+.5*sin(x*.21-T*3.5),7.)*.30;float glow=(.65+.85*pulse);c+=vec3(.025,.40,.97)*(.50*g(ddg/2.7)+.26*glow*g(ddg/8.)+.13*glow*g(ddg/14.))*(.75+.33*glow);c+=vec3(.10,.63,1.)*(.73+.46*pulse)*g(ddg/.64);c+=vec3(.39,.72,1.)*.65*pulse*g(ddg/2.1);
 // low wisps moving across the mountain faces
 for(int i=0;i<6;i++){float k=float(i);float loc=mod(k*117.+T*(21.+3.*mod(k,2.))+49.,720.)-40.;float w=(x-loc)/(40.+mod(k,3.)*17.);float yy=190.+mod(k,3.)*4.+2.4*sin(x*.045+k*1.8+T*.54);float f0=g(w)*g((y-yy)/(2.+1.3*mod(k,2.)));float f1=g(w*.84)*g((y-yy-5.)/2.0);vec3 cc=mix(vec3(.08,.48,.61),vec3(.98,.59,.85),g(h.x/132.));c+=cc*(.37*f0+.19*f1);}
}else{
 float z=h.y; float road=ax/max(z,.05);
 c=vec3(.031,.038,.105)+vec3(.028,.069,.145)*exp(-z/22.);
 float depth=460./(z+1.5);float wa=sin(6.2831*depth+sin(x*.052+depth*.22)*1.0+T*4.6);float wx=.5+.5*sin(x*.024+depth*.40);c+=vec3(.009,.038,.069)*(.5+.5*wa)*(.29+.71*wx)*g((z-35.)/35.)*(1.-smoothstep(1.,4.,fwidth(depth)));
 c+=vec3(.03,.08,.16)*exp(-z/4.3);
 vec3 rc=vec3(.045,.027,.100)+vec3(.093,.042,.196)*g(road/.53)+vec3(.125,.022,.14)*exp(-z/35.);
 c=mix(c,rc,mask((road-1.68)*z,.6));float phase=1.60*T;
 float outer=(ax-z*1.68)*.512;float edge=(ax-z*1.49)*.557;float lane=(ax-z*.783)*.787;
 c+=vec3(.02,.49,1.)*(.39*g(outer/1.8)+.16*g(outer/4.0))+vec3(.26,.84,1.)*.98*g(outer/.56);
 c+=vec3(.99,.016,.71)*(.27*g(edge/3.2)+.15*g(edge/7.))+vec3(1.,.12,.93)*g(edge/.85);
 c+=vec3(.60,.26,1.)*.91*g(lane/.43);
 float wv=130./z+phase;float aaw=max(.012,fwidth(wv)*.57);float seg=mask(abs(fract(wv+.075)-.5)-.24,aaw);float strip=mask((abs(road-1.588)-.064)*z,.64);c+=vec3(.94,.017,.69)*seg*strip;
 // bright center dashes
 float vz=130.*.81/z+phase;float az=max(.01,fwidth(vz)*.56);float dash=mask(abs(fract(vz+.5)-.5)-.097,az);float wid=.028*z; c+=vec3(1.,.44,.78)*dash*(.37*g(h.x/(wid+1.8))+.18*g(h.x/(wid*2.+4.)))+vec3(1.,.94,.99)*dash*mask(ax-wid,.48);
 // slanted lateral markings
 float zz=max(.4,z+ .069*(ax-1.23*z));float vv=130.*.74/zz+phase;float av=max(.012,fwidth(vv)*.55);float bar=mask(abs(fract(vv+.5)-.5)-.014,av);float side=mask((abs(road-1.235)-.147)*z,.45);c+=bar*side*vec3(.04,.95,1.);
 // Roadside posts advance in depth on their own repeating travel cycle.
 float rt=mod(T,5.);
 float travel=1.54*rt-.60*max(rt-.69,0.)+.135*max(rt-2.6,0.)+.24*max(rt-3.67,0.);
 for(int j=-1;j<15;j++){
  float dep=float(j)+.994-fract(travel);if(dep<.50)continue;float b=130./dep;float xp=ax-1.94*b;float yp=z-b;float s=b/131.;float dark=mask(box(vec2(xp,yp+.066*b),vec2(4.15*s,.066*b)),.50);
  c+=vec3(.03,.39,.60)*(.32*g(xp/(18.*s+1.))*g(yp/(4.3*s+.2))+.18*g(xp/(30.*s+1.))*g(yp/(8.*s+.2)))*min(1.,s*3.);
  c=mix(c,vec3(.011,.044,.096),dark);
  float top=box(vec2(xp,yp+.244*b),vec2(4.2*s,.107*b));c+=vec3(.008,.61,.87)*(.37*g(max(top,0.)/(5.4*s+.2))+.19*g(max(top,0.)/(12.*s+.2)))*min(1.,s*2.7);
  c=mix(c,vec3(.096, .93,1.)+vec3(.18,.075,0.)*g((xp+.9*s)/(1.8*s+.05)),mask(top,.49));
 }
}
 // brilliant horizon and atmospheric bloom
 c+=vec3(.78,.075,.37)*g(h.x/124.)*g(h.y/39.)*.58;
 c+=vec3(1.,.18,.63)*g(h.x/69.)*g(h.y/16.)*.63;
 c+=vec3(1.,.43,.76)*g(h.x/33.)*g(h.y/8.)*.75;
 c+=vec3(1.,.78,.87)*g(h.x/14.)*g((h.y+.9)/4.4)*1.5;
 c+=vec3(.72,.27,.32)*g(h.x/39.)*g(h.y/1.28);
 fragColor=vec4(clamp(c,0.,1.),1.);
}