// Neon pass. Scene coordinates are measured on a 640 x 360 design plane.
const float H=218.0;
const float TAU=6.28318530718;
const vec2 PC=vec2(326.5,100.0);
const float PR=56.5;
const float C=.9545,S=.2982;
const float SPEED=1.385;
const vec3 CYAN=vec3(.08,.84,1.);
const vec3 PINK=vec3(1.,.035,.76);
float sat(float x){return clamp(x,0.,1.);}
float sq(float x){return x*x;}
float e(float x){return exp(-x*x);}
float hash(vec2 p){vec3 a=fract(vec3(p.xyx)*.1031);a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
vec2 rot(vec2 p){return vec2(C*p.x-S*p.y,S*p.x+C*p.y);}
vec2 unrot(vec2 p){return vec2(C*p.x+S*p.y,-S*p.x+C*p.y);}
float mask(float dist,float aa){return 1.-smoothstep(-aa,aa,dist);}
float box(vec2 p,vec2 b){vec2 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,q.y),0.);}
float line(float d,float w,float aa){return mask(abs(d)-w,aa);}

const vec2 ridge[94]=vec2[94](
 vec2(0,130),vec2(6,123),vec2(9,126),vec2(14,118),vec2(20,125),vec2(26,106),vec2(32,100),vec2(39,88),vec2(44,93),vec2(51,84),vec2(57,77),vec2(64,59),vec2(70,64),vec2(74,54),vec2(81,72),vec2(87,66),vec2(94,74),vec2(100,78),vec2(106,96),vec2(112,96),vec2(118,105),vec2(125,100),vec2(131,113),vec2(137,105),vec2(143,121),vec2(150,116),vec2(157,125),vec2(162,134),vec2(169,153),vec2(175,151),vec2(182,162),vec2(187,159),vec2(194,177),vec2(200,172),vec2(206,169),vec2(210,163),vec2(214,165),vec2(220,174),vec2(225,176),vec2(231,186),vec2(237,186),vec2(244,193),vec2(249,197),vec2(257,207),vec2(267,214),vec2(280,217),vec2(316,218),vec2(356,217),vec2(367,214),vec2(374,209),vec2(381,207),vec2(390,199),vec2(398,192),vec2(405,191),vec2(411,188),vec2(418,185),vec2(424,182),vec2(429,188),vec2(435,189),vec2(442,199),vec2(448,194),vec2(454,184),vec2(460,172),vec2(467,173),vec2(473,157),vec2(480,148),vec2(485,131),vec2(490,134),vec2(495,130),vec2(502,147),vec2(506,152),vec2(512,135),vec2(518,134),vec2(523,128),vec2(529,134),vec2(535,120),vec2(541,115),vec2(547,103),vec2(553,109),vec2(560,101),vec2(566,100),vec2(573,81),vec2(579,85),vec2(585,77),vec2(591,88),vec2(596,83),vec2(603,90),vec2(608,87),vec2(616,108),vec2(622,110),vec2(628,115),vec2(634,110),vec2(638,120),vec2(640,121));
const vec2 backR[43]=vec2[43](vec2(0,70),vec2(8,78),vec2(17,73),vec2(24,78),vec2(34,65),vec2(41,69),vec2(54,95),vec2(83,69),vec2(110,113),vec2(134,103),vec2(147,121),vec2(162,122),vec2(173,139),vec2(185,146),vec2(194,151),vec2(202,154),vec2(210,171),vec2(231,173),vec2(241,163),vec2(250,177),vec2(259,180),vec2(269,198),vec2(279,189),vec2(289,191),vec2(296,185),vec2(307,202),vec2(320,213),vec2(336,196),vec2(347,188),vec2(354,186),vec2(364,195),vec2(373,193),vec2(383,186),vec2(396,166),vec2(402,170),vec2(411,167),vec2(422,176),vec2(436,158),vec2(450,143),vec2(459,151),vec2(469,148),vec2(519,98),vec2(640,78));
const vec2 farR[31]=vec2[31](vec2(0,84),vec2(22,92),vec2(44,78),vec2(65,85),vec2(86,90),vec2(111,113),vec2(134,131),vec2(150,129),vec2(174,134),vec2(190,140),vec2(210,149),vec2(224,142),vec2(235,160),vec2(252,164),vec2(259,176),vec2(269,166),vec2(287,173),vec2(303,199),vec2(311,198),vec2(320,202),vec2(331,181),vec2(338,178),vec2(342,182),vec2(352,178),vec2(367,190),vec2(374,177),vec2(386,173),vec2(398,150),vec2(408,160),vec2(455,133),vec2(640,87));
float backHeight(float x,int layer){float h=218.;if(layer==0){for(int j=0;j<42;j++){vec2 a=backR[j],b=backR[j+1];if(x<=b.x){h=mix(a.y,b.y,sat((x-a.x)/(b.x-a.x)));break;}}if(x>528.)h=min(h,mix(108.,56.,sat((x-590.)/50.))+5.*sin(x*.22));}else{for(int j=0;j<30;j++){vec2 a=farR[j],b=farR[j+1];if(x<=b.x){h=mix(a.y,b.y,sat((x-a.x)/(b.x-a.x)));break;}}if(x>407.&&x<485.)h+=5.*sin(x*.21)+4.*cos(x*.35);}return h;}
vec3 ridgeInfo(float x){for(int i=0;i<93;i++){vec2 a=ridge[i],b=ridge[i+1];if(x<=b.x){float m=(b.y-a.y)/(b.x-a.x);return vec3(a.y+max(0.,x-a.x)*m,m,float(i));}}return vec3(121,0,93);}
float crestGlow(float x,float t){float r=fract((x-37.*t+69.)/195.)-.5;float r2=fract((x+28.*t+53.)/274.)-.5;return .32+.92*e(r*8.)+.55*e(r2*12.);}

vec3 stars(vec2 p,float t){vec3 s=vec3(0);for(int j=0;j<2;j++){float cell=j==0?16.8:23.4;vec2 uv=(p+vec2(18.7,42.6)*float(j))/cell;vec2 id=floor(uv);float h=hash(id+83.);vec2 d=(fract(uv)-(.13+.74*vec2(hash(id+9.),hash(id+43.))))*cell;float big=step(.945,h)*float(j);float a=(.32+.68*hash(id-18.))*(.87+.13*sin(t*(1.1+1.8*h)+h*76.));float r=length(d);s+=mix(vec3(.55,.69,1.),vec3(1.,.88,.8),hash(id+66.)*.68)*a*(.7*e(r/(.45+.19*h))+.19*e(r/1.1)+big*(.32*e(r/2.0)+.36*(e(d.x/4.4)*e(d.y/.42)+e(d.y/4.2)*e(d.x/.43))));}return s;}
vec3 planet(vec2 p,vec3 col,float t,float aa){vec2 v=p-PC,q=rot(v);vec2 rq=q/vec2(110.5,25.8);float rr=length(rq);vec2 normal=rq/vec2(110.5,25.8);float re=(rr-1.)/max(length(normal),.008);float ri=(rr-.888)/max(length(normal),.008);float d=length(v)-PR;
 vec3 rings=vec3(1.,.21,.026)*(.54*e(re/4.8)+.32*e(re/2.55)) +vec3(1.,.83,.46)*(.90*e(re/1.48)+.47*e(re/.65));
 rings+=vec3(1.,.24,.06)*.32*e(ri/2.5)+vec3(1.,.69,.48)*.38*e(ri/.92);rings+=vec3(.48,.087,.036)*.31*e((rr-.946)*22.);
 float angle=-.325-.90*t;vec2 satp=vec2(110.5*cos(angle),25.8*sin(angle));vec2 u=q-satp;float r=length(u);vec3 orb=vec3(1.,.29,.045)*(.63*e(r/14.)+.61*e(r/7.8))+vec3(1.,.88,.49)*1.25*mask(r-4.35,aa)+vec3(1.,.70,.24)*.58*(e(u.x/.78)*e(u.y/11.)+e(u.y/.76)*e(u.x/11.));
 col+=vec3(.37,.063,.014)*e(max(d,0.)/21.)+vec3(.15,.025,.012)*e(max(d,0.)/43.);
 if(q.y<0.)col+=rings;
 if(satp.y<0.)col+=orb;
 if(d<aa){vec2 uv=v/PR,uvr=rot(uv);float z=sqrt(max(0.,1.-dot(uv,uv)));vec3 n=vec3(uv,z);float la=uvr.y+.22*z;float lon=atan(uvr.x,z+.001);float b=la+.031*sin(lon*3.+la*6.)+.035*(noise(vec2(lon*3.8+t*.19,la*10.))-.5);float stripe=.055*sin(29.*b+1.1*sin(la*5.))+.036*sin(51.*b+1.2*cos(lon*2.7))+.014*sin(90.*b+.9*lon);float lt=sat(.56+dot(n,vec3(-.235,-.45,.14))-.085*la+.31*stripe);vec3 c=mix(vec3(.39,.041,.19),vec3(1.,.245,.064),smoothstep(.14,.64,lt));c=mix(c,vec3(1.,.62,.20),smoothstep(.58,.86,lt));c=mix(c,vec3(1.,.93,.49),smoothstep(.76,1.02,lt));c+=vec3(.07,.019,.003)*sin(b*38.);c+=vec3(.57,.23,.044)*exp(min(0.,d)/1.7)*(.69+.31*sat(-uv.y));col=mix(col,c,mask(d,aa));}
 if(q.y>=0.)col+=rings;
 if(satp.y>=0.)col+=orb;
 return col;}

float mist(vec2 p,float x0,float y0,float w,float t){float x=p.x-x0;float a=exp(-pow(abs(x)/w,2.65));float k=x*.023;float wav=2.8*sin(k+t*.48)+1.4*sin(2.1*k-t*.34);return a*(.64*e((p.y-y0-wav)/(2.65+1.7*e(k*.65)))+.31*e((p.y-y0-5.3-.56*wav)/1.18)+.26*e((p.y-y0-8.5+.82*wav)/1.55));}
vec3 landscape(vec2 p,vec3 bg,float t,float aa){float x=p.x,y=p.y;float far=backHeight(x,1),back=backHeight(x,0);float hor=e((x-320.)/142.);vec3 farCol=mix(vec3(.092,.102,.30),vec3(.72,.263,.204),hor*e((y-202.)/54.));vec3 backCol=mix(vec3(.048,.087,.19),vec3(.273,.127,.228),hor*e((y-199.)/51.));backCol+=vec3(.18,.052,.021)*hor*e((y-216.)/18.);vec3 col=mix(bg,farCol,mask(far-y,aa));col=mix(col,backCol,mask(back-y,aa));
 vec3 r=ridgeInfo(x);float rough=(noise(vec2(x*1.58,3.3))-.5)*.95+(noise(vec2(x*.56,9.4))-.5)*1.14;float depth=y-r.x+rough;float d=depth*inversesqrt(1.+.74*r.y*r.y);float g=crestGlow(x,t);float shade=exp(-max(d,0.)/33.);float left=x<320.?1.:-1.;float k=x-left*max(depth,0.)*.215;vec3 rs=ridgeInfo(k);float rid=(.56+.29*tanh(rs.y*1.1)+.22*noise(vec2(k*.36,5.7)));float ch=pow(sat(1.-abs(fract(k*.076+.12*sin(k*.16))-.12)*2.9),2.5);float lit=shade*(.24+.76*rid)*(.8+.2*ch);vec3 foot=vec3(.029,.032,.098);vec3 rock=foot+vec3(.036,.235,.375)*lit+g*vec3(.013,.16,.26)*exp(-max(d,0.)/11.5);rock+=vec3(.027,.096,.151)*shade*ch;
 float facetX=x-left*.208*(y-61.);float shadow= x<320.?mask(facetX-75.,1.1)*smoothstep(64.,125.,x+max(depth,0.)*.46)*smoothstep(0.,23.,depth):mask(584.-facetX,1.)*smoothstep(0.,26.,depth);float sh2=(x<320.?line(x-(193.+.37*(y-176.)),6.,1.):line(x-(497.-.25*(y-152.)),7.,1.))*smoothstep(2.,24.,depth);rock=mix(rock,vec3(.025,.033,.09),sat(.81*shadow+.74*sh2));rock+=vec3(.062,.022,.053)*e((y-216.)/23.)*e((x-320.)/145.);
 col=mix(col,rock,mask(-d,aa));float dim=1.-.33*e((x-321.)/46.);col+=dim*g*(vec3(.013,.118,.59)*e(d/6.7)+vec3(.011,.34,.54)*e(d/2.18)+vec3(.15,.68,.92)*.64*e(d/.76));
 float bx=mod(55.+25.*t,273.);float by=mod(464.+21.*t-321.,275.)+321.;float m=0.;for(int j=-1;j<2;j++){m+=mist(p,bx+float(j)*273.,190.,58.,t)+mist(p,by+float(j)*275.,190.5,68.,-t*.72);}col+=vec3(.055,.37,.51)*.66*m*(.62+.38*smoothstep(9.,45.,depth));
 return col;}

vec3 road(vec2 p,float t,float aa){float y=max(p.y-H,.01),x=abs(p.x-320.);float z=256./max(y,.9);float s=x/max(y,.8);float q=z+SPEED*t;float fade=smoothstep(3.,16.,y);vec3 outc=vec3(.031,.037,.092);outc+=vec3(.013,.029,.069)*e(y/29.);float surf=(.5+.5*sin(z*5.6+sin(x*.053+z*.46)*1.6+x*.035-t*3.));float fringes=(.44+.56*sq(sin(x*.025+z*.13)));outc+=vec3(.007,.037,.073)*surf*fringes*e((y-29.)/34.)*(1.-exp(-y*.38))*smoothstep(.045,.31,y*y/256.);
 vec3 asphalt=mix(vec3(.053,.033,.128),vec3(.119,.056,.275),e(s/.60));asphalt+=vec3(.16,.039,.148)*e(y/35.);float ed=x-1.685*y;outc=mix(outc,asphalt,mask(ed,aa));
 float curbA=1.49*y,curbB=1.65*y;float curb=mask(max(curbA-x,x-curbB),aa);float slices=fract(q+.22);float panel=smoothstep(.06,.10,slices)*(1.-smoothstep(.8,.84,slices));outc=mix(outc,vec3(.22,.004,.25)+PINK*.91*panel,curb*.94);outc+=vec3(.73,.25,1.)*.83*line((x-.782*y)/1.24,.42,aa);outc+=PINK*(.82*line((x-curbA)/1.8,.78,aa)+.20*e((x-curbA)/6.5));outc+=CYAN*(.96*line(ed/1.96,.55,aa)+.17*e(ed/6.));
 float zp=q-.42;float dz=(fract(zp+.5)-.5)*y*y/256.;float dashH=.175*y*y/256.;float centerWidth=.024*y;float md=mask(box(vec2(x,dz),vec2(centerWidth,dashH)),aa);outc+=vec3(1.,.84,.94)*md*fade*1.25+vec3(.7,.26,.79)*.22*e(x/(2.+.061*y))*e(dz/(1.4+dashH*1.12))*fade;
 float zz=q-.68;float dz2=(fract(zz+.5)-.5)*y*y/256.;float td=box(vec2(x-1.235*y,dz2-.078*(x-1.235*y)),vec2(.147*y,.0102*y*y/256.+.22));outc+=CYAN*mask(td,aa)*fade;
 float lampT=t*SPEED;float n0=floor(132./max(y,5.)+lampT);for(int j=-2;j<=2;j++){float n=n0+float(j)+.005;float lz=n-lampT;if(lz>.65){float dep=132./lz;float xx=1.925*dep;float py=y-dep;vec2 a=vec2(x-xx,py);float f=smoothstep(7.,29.,dep);outc+=vec3(.027,.38,.55)*e(a.x/(3.+.21*dep))*e(py/(1.+.031*dep))*.53*f;float post=box(a+vec2(0,.172*dep),vec2(.032*dep,.172*dep));outc=mix(outc,vec3(.009,.017,.051),mask(post,aa));vec2 l=a+vec2(0,.238*dep);float lamp=box(l,vec2(.031*dep,.106*dep));outc+=vec3(.009,.47,.62)*e(l.x/(1.+dep*.075))*e(l.y/(1.+dep*.14))*.65*f;outc=mix(outc,vec3(.12,1.,1.13),mask(lamp,aa));}}
 outc+=vec3(.092,.18,.34)*e(y/2.3)*(.64+.36*e(x/235.));return outc;}

void mainImage(out vec4 fragColor,in vec2 fragCoord){float aa=.60*360./iResolution.y;vec2 p=vec2((fragCoord.x-.5*iResolution.x)*360./iResolution.y+320.,360.-fragCoord.y*360./iResolution.y);float t=iTime;float X=p.x-320.,Y=p.y-H;vec3 col;
 if(p.y<H){col=vec3(.026,.03,.116)+vec3(.041,.01,.058)*e((p.y-147.)/81.)+vec3(.111,.046,.14)*e(X/285.)*e((Y+18.)/81.);col+=vec3(.77,.083,.279)*e(X/107.)*e((p.y-170.)/62.);col+=vec3(.36,.061,.073)*e((p.x-327.)/93.)*e((p.y-98.)/79.);col+=vec3(.55,.242,.17)*e(X/115.)*e((Y+11.)/33.);col+=vec3(.13,.025,.178)*e(X/243.)*e((Y+38.)/35.);col+=stars(p,t)*(1.-.72*smoothstep(87.,205.,p.y));col=planet(p,col,t,aa);col=landscape(p,col,t,aa);
 float cloud=mist(p,264.+55.*sin(t*.82),164.5,88.,t*.76)+.77*mist(p,394.+82.*sin(t*.68-1.),166.7,74.,-t);cloud+=.72*mist(p,319.+43.*sin(t*.7+1.8),191.,124.,-t*.7);col+=vec3(.54,.32,.43)*cloud*.68;
 }else col=road(p,t,aa);
 vec2 d=vec2(X,Y);float below=Y>0.?1.:0.;col+=vec3(.87,.112,.39)*(.73*e(d.x/105.)*e(d.y/(12.+below*16.))+.52*e(d.x/61.)*e(d.y/(24.+below*14.)));col+=vec3(1.,.43,.71)*(.69*e(d.x/47.)*e(d.y/5.6)+.65*e(d.x/22.)*e(d.y/13.));col+=vec3(1.,.92,.84)*(1.50*e(d.x/13.)*e(d.y/6.3)+.63*e(d.x/73.)*e(d.y/1.45));
 col+=vec3(hash(fragCoord+vec2(2.,1.))-.5)*.009;fragColor=vec4(clamp(col,0.,1.),1.);}
