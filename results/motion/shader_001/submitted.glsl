float aa(float d){return 1.-smoothstep(-.56,.56,d);}
vec3 rgb(int r,int g,int b){return vec3(r,g,b)/255.;}
float seg(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));}
float capEnd(vec2 p,float x,float y,float s){vec2 q=vec2((p.x-x)*s,p.y-y);return q.x>=0.?abs(length(q)-13.5):length(vec2(q.x,abs(q.y)-13.5));}
float arc(vec2 p,vec2 center,vec2 signv){vec2 q=(p-center)*signv;return q.x>=0.&&q.y>=0.?abs(length(q)-8.):min(length(q-vec2(8,0)),length(q-vec2(0,8)));}
vec3 cloud(vec3 co,vec2 p,float y,float a,float b,float c,float e,float n){
 if(p.x<min(a,c)-19.||p.x>max(b,e)+19.||p.y<y-33.||p.y>y+78.) return co;
 float v=p.y-y;vec2 q=vec2(p.x,v);float d=1000.;
 d=min(d,capEnd(q,a+13.5,0.,-1.));d=min(d,capEnd(q,b-13.5,0.,1.));
 d=min(d,capEnd(q,c+13.5,45.,-1.));d=min(d,capEnd(q,e-13.5,45.,1.));
 d=min(d,seg(q,vec2(a+13.5,-13.5),vec2(b-13.5,-13.5)));
 d=min(d,seg(q,vec2(c+13.5,58.5),vec2(e-13.5,58.5)));
 for(int i=0;i<2;i++){
 float s=float(i)*2.-1.;float k=n+15.2*s;
 d=min(d,seg(q,vec2(k,13.5),vec2(i==0?a+13.5:b-13.5,13.5)));
 d=min(d,seg(q,vec2(k,31.5),vec2(i==0?c+13.5:e-13.5,31.5)));
 d=min(d,arc(q,vec2(k,21.5),vec2(-s,-1.)));
 d=min(d,arc(q,vec2(k,23.5),vec2(-s,1.)));
 d=min(d,seg(q,vec2(n+s*7.2,21.5),vec2(n+s*7.2,23.5)));
 }
 float top=length(vec2(p.x-clamp(p.x,a+13.5,b-13.5),v))-13.5;
 float bot=length(vec2(p.x-clamp(p.x,c+13.5,e-13.5),v-45.))-13.5;
 float w=15.2-sqrt(max(0.,64.-pow(max(abs(v-22.5)-1.,0.),2.)));
 bool inside=min(top,bot)<0.||(v>=13.5&&v<=31.5&&abs(p.x-n)<w);
 vec3 fill=mix(rgb(54,91,91),rgb(17,47,50),smoothstep(-7.,56.,v));
 co=mix(co,fill,aa(inside?-d:d));
 co+=rgb(77,82,54)*(.37*exp(-d/3.)+.20*exp(-d/9.));
 return mix(co,rgb(255,224,153),aa(d-.88));
}
// Independent spline tracks for the drifting cloud lobes; extend with a smooth periodic drift.
vec4 path(float t,int which){
 const vec4 A[13]=vec4[13](vec4(10, -22,170,14),vec4(33.5,-13,180,33.5),vec4(59,-2,190,59),vec4(84.5,8,202.5,87.5),vec4(108,20,217,108),vec4(129.5,36,235,129.5),vec4(147,57,257,147),vec4(161.5,81,281,161.5),vec4(173.5,108,309,173.5),vec4(184,135,333,184),vec4(194.5,159,357,198),vec4(207,180,378,211),vec4(222.5,197,396,230));
 const vec4 B[13]=vec4[13](vec4(412,573,507.5,138.5),vec4(432,597.5,516.5,139),vec4(449,624,527,140),vec4(463,649,541,144),vec4(475,674,559,149),vec4(485,690,582,157),vec4(495.5,707,607.5,164),vec4(508,721,632,171),vec4(523,732,653,174),vec4(541,742,671,172),vec4(562,754,686,167),vec4(586,768,697,155),vec4(611.5,785,726,144));
 float ft=max(t,0.);int k=int(min(floor(ft),11.));float f=ft-float(k);vec4 p=which==0?A[k]:B[k],q=which==0?A[k+1]:B[k+1];
 vec4 pp=which==0?A[max(k-1,0)]:B[max(k-1,0)],qq=which==0?A[min(k+2,12)]:B[min(k+2,12)];
 vec4 m=k==0?q-p:(q-pp)*.5, n=k==11?q-p:(qq-p)*.5;
 if(f>1.){float z=f-1.;return q+z*(which==0?vec4(18,18,18,18):vec4(19,19,19,0))+(n-(which==0?vec4(18):vec4(19,19,19,0)))*sin(z*.48)/.48;}
 return mix(p,q,f*f*(3.-2.*f))+f*(1.-f)*(m*(1.-f)-n*f);
}
float gridL(float u,float g,float w){float a=abs(fract(u+.5)-.5)/max(g,1e-5);return (1.-smoothstep(.19,w,a))*.77+.23*exp(-a*a/4.8);}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
 vec2 p=vec2(fragCoord.x,iResolution.y-fragCoord.y)*(360./iResolution.y);p.x+=(640.-iResolution.x*360./iResolution.y)*.5;
 float t=iTime;float h=216.;
 vec3 co=rgb(9,33,39);
 co+=rgb(20,126,99)*exp(-pow((p.y-217.)/24.,2.))*smoothstep(176.,205.,p.y);
 vec2 sp=p-vec2(185.,110.);float rs=length(sp);
 co+=rgb(94,46,17)*exp(-pow(rs/73.,2.))*smoothstep(129.,64.,rs);
 float sy=p.y;float band=mod(sy-78.-32.4*t,11.25);
 float gap=clamp((sy-73.)*.103,0.,11.25);
 float stripes=sy<72.?1.:smoothstep(gap-.38,gap+.38,band)*(1.-smoothstep(10.87,11.25,band));
 stripes=mix(1.,stripes,smoothstep(73.,79.,sy));
 co=mix(co,mix(rgb(255,211,107),rgb(255,113,46),clamp((sy-56.5)/103.,0.,1.)),aa(rs-53.25)*stripes);
 float mx=max(0.,abs(p.x-455.)-36.);
 float ridge=73.4+.658*mx-1.78e-6*mx*mx*mx;
 float md=(ridge-p.y)*.86;
 vec3 mt=mix(rgb(2,21,27),rgb(0,179,127),smoothstep(208.,109.,p.y));
 float snow=109.+9.*cos((p.x-390.3)*.111+1.92*t);
 mt=mix(mt,rgb(252,242,216),aa(p.y-snow));
 float edge=aa(md);co=mix(co,mt,edge);
 co=mix(co,rgb(253,243,215),aa(abs(md)-.73)*float(mx>1.));
 vec4 a=path(t,0),b=path(t,1);
 float shiftA=floor((p.x-a.x+360.)/720.)*720.;a+=shiftA;
 co=cloud(co,p,118.8,a.x-39.6,a.x+39.6,a.y,a.z,a.w);
 float shiftB=floor((p.x-b.x+250.)/720.)*720.;b.xyz+=shiftB;
 float bottomW=85.+23.*smoothstep(0.,6.,t)-12.*smoothstep(7.,11.5,t);
 // Lower lobe after wrap uses the same continuing cloud.
 float bl=b.z, br=bl+bottomW;
 co=cloud(co,p,136.8,b.x,b.y,bl,br,b.x+b.w-10.);
 float dy=p.y-h;
 if(dy>=0.){
 float z=max(dy,0.65),x=p.x-320.;
 float gx=x*2.825/z, gy=466./z+4.2*t-.247;
 float ly=gridL(gy,466./(z*z),.83),lx=gridL(gx,2.825/z*sqrt(1.+x*x/(z*z)),.83);
 float line=1.-(1.-lx)*(1.-ly);
 float g=exp(-dy/14.);
 co=rgb(2,16,21)+rgb(49,246,193)*line+rgb(19,105,92)*g;
 co+=rgb(28,61,54)*max(0.,lx+ly-.65);
 }
 float hz=p.y-216.7;
 co+=rgb(38,153,131)*exp(-pow(hz/8.,2.));
 co=mix(co,rgb(245,255,249),.99*exp(-pow(hz/2.35,2.)));
 fragColor=vec4(co,1.);
}