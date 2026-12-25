#define PI 3.14159265
#define TAU 6.2831853
float H(float x){return fract(sin(x*127.1+31.7)*43758.5453);}
float hash(vec2 p){vec3 a=fract(vec3(p.xyx)*.1031); a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);}
float h3(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float noise(vec2 p){vec2 f=fract(p),i=floor(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
float n3(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+1.),f.x),f.y),f.z);}
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,s,-s,c);}
vec3 starLayer(vec2 p,float s,float ts){p*=s;vec2 i=floor(p),f=fract(p);float v=hash(i+ts);vec2 a=vec2(hash(i+40.3+ts),hash(i-18.1+ts));float d=length((f-.15)-a*.7);float b=hash(i+3.3+ts);vec3 col=mix(vec3(.37,.62,1.),vec3(1.,.54,.25),smoothstep(.35,.7,b));float rad=mix(.029,.093,pow(v,5.));float k=exp(-2.2*d*d/(rad*rad));float halo=exp(-d*d/(9.*rad*rad));return col*(k*(.13+.43*pow(v,8.))+.10*halo*pow(v,6.));}
vec3 bg(vec2 p,float t){vec3 c=vec3(.023,.027,.041);vec2 q=p;float zz=noise(q*3.+vec2(.15*t,1.));float mm=noise(q*5.-vec2(.12*t,2.));c+=vec3(.015,.037,.056)*pow(zz,2.)+vec3(.022,.012,.047)*pow(mm,4.);
 float band=p.y-(.19+.31*cos((t+.12)*.88))+.122*p.x; c+=vec3(.029,.075,.175)*exp(-band*band/(.0035+.007*zz))*(.50+.76*zz);
 float cyc=fract((t+.11)*.91);float x=-.79+1.53*smoothstep(0.,1.,cyc);if(t<2.61)x=-.88+ .81*t-.32*exp(-t*8.);float dd=p.x-x-.32*p.y; float env=.95-.80*smoothstep(5.2,6.0,t)+.76*smoothstep(10.15,11.55,t);float v=.85+.35*noise(p*1.4+4.);c+=vec3(.075,.222,.350)*exp(-dd*dd/.072)*v*env*(.44+.56*smoothstep(.05,1.,min(cyc,1.-cyc)*5.));
 float warm=.21+.64*sin(1.45*t)+.15*sin(.93*t);float dw=p.x-warm-.16*p.y;float wa=(.74-.37*sin(t*.59))*(.25+.75*(1.-smoothstep(-.5,.49,p.y)));c+=vec3(.64,.282,.103)*exp(-dw*dw/.0039)*wa;
 vec2 l=vec2(-.20+.68*(t-.95),.66-.26*(t-1.0));if(t>6.)l=vec2(-1.43+.61*(t-10.),.48-.23*(t-10.));vec2 d=p-l;float r=dot(d,d);c+=vec3(.64,.34,.174)*exp(-r/.095)*.28+vec3(.9,.83,.76)*exp(-r/.012)*.66;
 q=rot(.06*t)*p+vec2(.13*t,-.05*t);c+=starLayer(q,53.,12.)*.53+starLayer(q+vec2(.6,2.2),26.,-16.)*.80+starLayer(q,96.,52.)*.11;
 vec2 z=q*16.;vec2 i=floor(z),f=fract(z)-.5; float j=hash(i+95.); vec2 off=(vec2(hash(i+722.),hash(i+921.))-.5)*.56;float rr=length(f-off);c+=vec3(.58,.60,.66)*exp(-rr*rr/.050)*.18*pow(j,28.);
 return c;}
struct Cry {vec3 b;vec3 e;float r;float ang;float bend;};
Cry model(int j,float t){float i=float(j);vec3 b=vec3(0),e=vec3(0);float r=0.;float a=H(i+85.)*TAU;float open=smoothstep(.95,3.65,t);float osc=sin(t*.92+.3);float turn=t*1.05-.40*sin(t*1.44);float wander=.12*sin(t*1.34);
 if(j==0){ b=vec3(.12,.05,-.31);e=vec3(.34,3.22,-.28);r=.49;}
 if(j==1){ b=vec3(-.14,.04,.01);e=vec3(-.12,2.77,.33);r=.445;}
 if(j==2){ b=vec3(.14,.08,.12);e=vec3(.87,2.59,.62);r=.40;}
 if(j==3){ b=vec3(-.13,.03,.22);e=vec3(-.41,1.75,.98);r=.375;}
 if(j==4){ b=vec3(.13,.04,.16);e=vec3(.84,1.62,1.06);r=.355;}
 if(j==5){ b=vec3(.03,.03,-.08);e=vec3(1.50,1.41,-.17);r=.30;}
 if(j==6){ b=vec3(-.18,.00,-.08);e=vec3(-.94,1.60,-.64);r=.31;}
 if(j==7){ b=vec3(-.20,.0,.13);e=vec3(-.88,1.23,.35);r=.275;}
 if(j==8){ b=vec3(-.09,.05,-.29);e=vec3(-.54,2.24,-.99);r=.36;}
 if(j==9){ b=vec3(.10,.05,-.24);e=vec3(.42,2.37,-1.01);r=.36;}
 if(j==10){b=vec3(-.12,.03,.27);e=vec3(-.16,.72,1.19);r=.235;}
 if(j==11){b=vec3(.12,.03,.06);e=vec3(.30,1.28,1.18);r=.28;}
 if(j==12){b=vec3(.13,.03,.10);e=vec3(1.0,.81,.77);r=.23;}
 if(j==13){b=vec3(-.1,.05,-.10);e=vec3(-1.20,.96,-.09);r=.20;}
 if(j==14){b=vec3(.09,.07,-.2);e=vec3(.75,1.16,-1.19);r=.255;}
 if(j==15){b=vec3(0.,.12,.0);e=vec3(-.14,-.23,.01);r=.34;}
 if(j<15){vec2 rad=e.xz; e.xz+=open*rad*(.30+.17*H(i+4.));e.y-= .13+(.10+.19*H(i+23.))*open;if(j==0){e.y-=.025+.17*exp(-pow((t-1.15)*1.72,2.));e.z+=.12*open;}if(j==1){e.z-=.11;e.y-=.13;}if(j==2){e.y-=.22;e.x-=.17;}if(j==3)e.y-=.055;if(j==5||j==13||j==14){ e.xz*=1.+open*.26; e.y-=open*.18;}if(j==8||j==9){e.xz*=1.+open*.20;e.y-=.22*open;}float sw=.10*open*sin(1.8*t+4.*i);e.xz=rot(sw)*e.xz;b.xz+=open*.18*rad;}
 if(j>=16 && j<27){float an=(i-16.)*2.39996+.48;vec2 d=vec2(cos(an),sin(an));float k=H(i+5.),v=H(i+1.8);b=vec3(d.x*(.22+.30*k+open*(.27+.45*v)),.00+(k-.4)*.17,d.y*(.22+.30*k+open*(.27+.45*v)));vec3 ax=normalize(vec3(d.x,.12+.91*v,d.y));e=b+ax*(.38+.53*k+open*.43);if(j==16||j==19||j==23){b.xz+=d*.29*open;e.xz+=d*.47*open;}r=.105+.095*H(i+10.);}
 if(j>=27){float an=(i-27.)*2.39996+1.1;vec2 d=vec2(cos(an),sin(an));float k=H(i+22.),v=H(i+13.8);float shell=.57+.53*k+open*(.61+.52*v);b=vec3(d.x*shell,-.23+.36*v+open*(-.40+.77*k)+.14*sin(t*1.45+i),d.y*shell);vec3 ax=normalize(vec3(cos(an+t*.71+i)*.83,sin(t*1.43+i*1.7),sin(an+t*.71+i)*.83));e=b+ax*(.20+.24*k+open*(.27+.24*v));r=.056+.065*v+open*.021;}
 b.xz=rot(turn)*b.xz;e.xz=rot(turn)*e.xz;b.yz=rot(.17*open+.19*open*sin(.98*t-1.1))*b.yz;e.yz=rot(.17*open+.19*open*sin(.98*t-1.1))*e.yz;
 e.x+=e.y*(.029+open*.075*sin(t*.66+.3))+wander*.18; e.xy=rot(.038*sin(t*.82))*e.xy;b.xy=rot(.038*sin(t*.82))*b.xy;
 Cry c;c.b=b;c.e=e;c.r=r;c.ang=a;c.bend=H(i+1.);return c;
}
struct Hit{float t;float farT;float edge;float idx;float endIdx;float yb;float yt;float len;vec3 p;vec3 op;vec3 n;vec3 bn;vec3 x;vec3 y;vec3 z;vec3 lv;};
void trace(vec3 ro,vec3 rd,Cry c,inout Hit h){vec3 v=c.e-c.b;float len=length(v);vec3 up=v/len;vec3 mid=c.b+v*.5;vec3 oc=mid-ro;float ss=dot(oc,rd);vec3 qq=oc-ss*rd;float r=c.r;if(dot(qq,qq)>len*len*.25+r*r*1.5||ss-len*.5-r>h.t)return;vec3 u=normalize(cross(up,abs(up.z)>.96?vec3(1,0,0):vec3(0,0,1)));vec3 w=cross(u,up);
 vec3 d=ro-c.b;vec3 rp=vec3(dot(d,u),dot(d,up),dot(d,w));vec3 rv=vec3(dot(rd,u),dot(rd,up),dot(rd,w));
 float lo=-1e4,hi=1e4;float id=0.,bi=0.;vec3 nn=vec3(0),fn=vec3(0);float yb=min(len*.27,r*(.62+.32*c.bend));float yt=max(yb+.055,len-min(len*.35,r*(1.05+.48*c.bend)));float R=r*.8660254;float rb=R*(.64+.22*c.bend);float m=(R-rb)/(yt-yb);float mb=(rb-R*.53)/yb;float mt=-R/(len-yt);vec2 dir=vec2(cos(c.ang),sin(c.ang));vec2 skew=r*(.22+.39*c.bend)*vec2(cos(c.ang*2.4),sin(c.ang*2.4))/(len-yt);
 for(int k=0;k<6;k++){float dz=dot(dir,rp.xz),dv=dot(dir,rv.xz);
 for(int l=0;l<3;l++){float sk=dot(skew,dir);float s=l==0?mb:(l==1?m:mt+sk);float b=l==0?R*.53:(l==1?rb-m*yb:-mt*len-sk*yt);float den=dv-s*rv.y;float dis=b-dz+s*rp.y;
 if(abs(den)<1e-7){if(dis<0.)return;}else{float t=dis/den;if(den<0.){if(t>lo){lo=t;nn=vec3(dir.x,-s,dir.y);id=float(k+l*6);}} else {if(t<hi){hi=t;fn=vec3(dir.x,-s,dir.y);bi=float(k+l*6);}} if(lo>hi)return;}
 }dir=vec2(.5*dir.x-.8660254*dir.y,.8660254*dir.x+.5*dir.y);}
 if(rv.y>0.){float k=-rp.y/rv.y;if(k>lo){lo=k;nn=vec3(0,-1,0);id=18.;}}else if(rv.y<0.){float k=-rp.y/rv.y;if(k<hi){hi=k;fn=vec3(0,-1,0);bi=18.;}}
 if(lo>=hi||lo<=0.||lo>=h.t)return;
 vec3 pt=rp+rv*lo;dir=vec2(cos(c.ang),sin(c.ang));float ed=pt.y;
 if(id==18.)ed=1e4;
 float rad=pt.y<yb? R*.53+mb*pt.y : (pt.y<yt?rb+m*(pt.y-yb):mt*(pt.y-len));
 float group=id<6.?0.:(id<12.?6.:12.);
 for(int k=0;k<6;k++){float dp=dot(dir,pt.xz);if(float(k)+group!=id)ed=min(ed,rad-dp+(group==12.?dot(skew,dir)*(pt.y-yt):0.));if(group==6.){ed=min(ed,(pt.y-yb)*.78+max(rad-dp,0.)*.32);ed=min(ed,(yt-pt.y)*.78+max(rad-dp,0.)*.43);}dir=vec2(.5*dir.x-.8660254*dir.y,.8660254*dir.x+.5*dir.y);}
 if(group==0.) ed=min(ed,(yb-pt.y)*.9);if(group==12.)ed=min(ed,(pt.y-yt)*.9);
 h.t=lo;h.farT=hi;h.idx=id;h.endIdx=bi;h.edge=max(0.,ed);h.yb=yb;h.yt=yt;h.len=len;h.p=pt;h.op=rp+rv*hi;h.n=normalize(u*nn.x+up*nn.y+w*nn.z);h.bn=normalize(u*fn.x+up*fn.y+w*fn.z);h.x=u;h.y=up;h.z=w;
}
vec3 pal(float k){vec3 a=vec3(.035,.084,.19),b=vec3(.05,.43,.61),c=vec3(.12,.22,.68),d=vec3(.45,.25,.48),e=vec3(.76,.29,.14);if(k<.31)return mix(a,c,k/.31);if(k<.57)return mix(c,b,(k-.31)/.26);if(k<.78)return mix(b,d,(k-.57)/.21);return mix(d,e,(k-.78)/.22);}
vec3 shade(Hit h,vec3 rd,int jj,float t,float px){float j=float(jj);float id=h.idx,bi=h.endIdx;vec3 p=h.p;float k=H(j*13.71+id*3.7);float bk=H(j*3.1+bi*3.51);float y=p.y/h.len;float angle=atan(h.n.z,h.n.x);vec3 ri=reflect(rd,h.n);float az=atan(ri.z,ri.x);
 float power=pow(.5+.5*cos(az*2.8+1.44*ri.y+.83*t),5.);float blue=pow(.5+.5*cos(3.5*az-1.6*ri.y-.78*t+1.),5.);float warm=pow(.5+.5*cos(az*1.02+ri.y*1.2-1.2*t+2.7),16.);float facing=abs(dot(rd,h.n));float fres=pow(1.-facing,2.7);
 float ms=H(j*12.3+id*2.63);float ref=H(j*5.1+bi*12.7);vec3 hue=pal(fract(k*.72+.20*blue+.2*ref));vec3 deep=vec3(.012,.022,.052);vec3 glass=vec3(.027,.063,.103);
 float roof=step(11.5,id)*(1.-step(17.5,id));float core=step(5.5,id)*(1.-step(11.5,id));
 float mist=n3(p*vec3(8.,3.2,8.)+j*1.27);float ph=H(j+12.9)*6.3;float band=pow(.5+.5*sin(p.y*9.1+ph+mist*1.2),4.);float band2=pow(.5+.5*sin(p.y*4.1+ph-1.3+.5*mist),3.);
 float clarity= .20+.66*pow(ms,2.)+.46*blue+.40*power;float grad=mist*.28+band*.16+band2*.30;
 vec3 col=deep+hue*(.13+grad)*clarity*(1.-roof*.64)+glass*(.47+.36*band);
 float pastel=pow(.5+.5*cos(az-2.8*ri.y+t*.47+1.55),9.)*pow(ms,1.4);col+=vec3(.31,.48,.57)*pastel*(.47+.53*band2)*(1.-.5*roof);
 float key=pow(max(dot(ri,normalize(vec3(cos(t*.9+.37),.32+sin(t*.5)*.58,sin(t*.9+.37)))),0.),27.);
 col+=key*vec3(.64,.61,.56)*(.62+.38*band2);
 col+=vec3(.40,.132,.051)*warm*(.1+.68*pow(k,1.5))*(.26+.74*band2);col+=vec3(.028,.136,.24)*blue*(.50+.50*band)*(1.-roof*.35);
 float selector=H(j*32.8+bi*9.1+floor(id/6.)*7.);float back=fract(h.op.y/(h.len*.82)+H(j*51.+bi));float slab=step(back,.69);float trapez=smoothstep(.022,.17,h.farT-h.t);vec3 transmit=pal(bk);float win=trapez*(.19+.31*slab)*(.30+.7*selector);col=mix(col,col*.42+transmit*(.28+.72*blue),win);col+=fres*vec3(.06,.11,.18)*(.6+.4*mist);
 vec3 through=refract(rd,h.n,.72);vec3 bounced=reflect(through,h.bn);float rayAng=atan(bounced.z,bounced.x);float ran=H(j*13.36+bi*2.72+id*8.11);float sweep=rayAng*1.22+1.87*bounced.y+t*.91+ran*1.7+1.9;float fglow=pow(.5+.5*cos(sweep),4.);float fglow2=pow(.5+.5*cos(sweep*1.37+2.6),3.);vec3 tint;if(ran<.23)tint=vec3(.13,.63,.76);else if(ran<.4)tint=vec3(.13,.33,.76);else if(ran<.56)tint=vec3(.55,.44,.73);else if(ran<.72)tint=vec3(.72,.28,.13);else if(ran<.86)tint=vec3(.74,.71,.59);else tint=vec3(.043,.17,.35);
 float cfog=(.30+.67*band2+.10*band);float stripe=trapez*(.40+.60*slab)*(.45+.55*smoothstep(.03,.86,ms));float flash=(.54*fglow+.29*fglow2)*stripe;col=col*(1.-.63*flash)+tint*flash*cfog*(1.-.31*roof);col+=vec3(.19,.32,.34)*exp(-pow((p.y-h.len*(.33+.18*sin(sweep)))/.22,2.))*stripe*(.26+.52*fglow2);
 if(roof>.5||id<5.5){float tip=(p.y-h.yt)/max(h.len-h.yt,.01);float g=fract(bk*1.7+mist*.08);vec3 refl=mix(vec3(.018,.035,.07),pal(fract(ms+bk*.6)),.82);float poly=step(.53,back)*step(.36,g)*(.26+.50*blue+.22*key);col=mix(col,col*.39+refl*(.53+.30*power),poly);if(roof>.5)col*=.80+.23*tip;}
 vec3 tangent=normalize(cross(h.y,h.n));float u=dot(h.x*p.x+h.z*p.z,tangent);float jitter=(noise(vec2(u*41.+j*2.,p.y*5.))-.5)*.034+(noise(vec2(u*122.+j,p.y*23.))-.5)*.016;
 float row=p.y*(6.5+1.5*H(j))+H(j*18.)+jitter*10.;float lyr=floor(row+.5);float cr=abs(fract(row+.5)-.5);float eu=noise(vec2(u*27.+j*5.,lyr*2.1+id*5.));float gold=(1.-smoothstep(.009,.045+px*3.,cr))*smoothstep(.61,.83,eu)*(.35+.65*H(lyr*3.71+j));
 float rnd=hash(gl_FragCoord.xy+floor(j*556.));float fine=n3(p*vec3(220.,89.,220.)+j*6.8);float cf=n3(p*vec3(65.,24.,65.)-j*3.5);col*=.84+.16*fine+.21*rnd+.19*cf;col+=vec3(.103,.111,.144)*pow(fine,6.)*.45;
 float line=sin(2200.*u+49.*noise(vec2(u*49.,p.y*6.)));col+=line*.010*(vec3(.53,.74,1.));float speck=pow(rnd,28.)*(.12+.33*fine);col+=vec3(.26,.34,.46)*speck;
 col+=vec3(.92,.51,.20)*gold*(.72+.42*key);col+=vec3(.21,.105,.033)*exp(-cr*cr/ .007)*smoothstep(.63,.90,eu)*.53;
 float ew=exp(-h.edge/(px*.75+.0016));float wide=exp(-h.edge/(px*1.75+.0015));float edgeVar=.36+.34*power+.34*key+.18*roof+.26*rnd;col+=vec3(.49,.68,.82)*ew*edgeVar+vec3(.094,.20,.30)*wide*(.50+.50*k);return col;}
void mainImage(out vec4 fragColor,in vec2 fc){vec2 p=(fc-iResolution.xy*.5)/iResolution.y;float t=iTime;
 float zoom=1.+.52*smoothstep(1.40,3.5,t)+.20*smoothstep(4.6,6.25,t)-.17*smoothstep(6.9,8.15,t)+.035*sin(1.95*t)*smoothstep(2.2,3.4,t);
 float scale=.276*zoom; float base=-.383-.029*sin(t*1.5)*exp(-.19*t)+.117*smoothstep(2.2,3.85,t)+.021*sin(t*.97)*smoothstep(2.2,3.85,t)+.045*smoothstep(9.5,11.8,t);vec2 q=(p-vec2(-.012+.023*sin(t*1.78),base))/scale;
 vec3 ro=vec3(0,1.35,10.5);vec3 rd=normalize(vec3(q.x,q.y-1.35,-10.5));Hit h;h.t=100.;int idx=-1;
 for(int j=0;j<41;j++){Cry c=model(j,t);float old=h.t;trace(ro,rd,c,h);if(h.t<old)idx=j;}
 vec3 bgc=bg(p,t);vec3 col=bgc;if(idx>=0){float px=h.t/(8.95*scale*iResolution.y);col=shade(h,rd,idx,t,px);col=mix(bgc,col,smoothstep(-.25,1.17,h.edge/(px*.64)+.18));}fragColor=vec4(clamp(col,0.,1.),1.);}
