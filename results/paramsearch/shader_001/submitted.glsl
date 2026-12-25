const float TAU=6.28318530718;
const float H=216.0;
const float GRID_K=480.0;
const float GRID_SPEED=1.8;
const float CLOUD_REPEAT=720.0;
const vec3 SKY=vec3(9.,33.,39.)/255.;
const vec3 NIGHT=vec3(4.,19.,24.)/255.;
const vec3 IVORY=vec3(1.,.950,.831);
float aa;
float g(float x,float w){float z=x/w;return exp(-z*z);}
float fill(float d){return 1.-smoothstep(-aa,aa,d);}
float sway(float t,float start,float speed,float amp,float freq,float peak){return start+speed*t+amp*(sin(freq*(t-peak))-sin(-freq*peak));}
float cap(vec2 p,float a,float b,float y){return length(vec2(p.x-clamp(p.x,a+13.5,b-13.5),p.y-y))-13.5;}
float box(vec2 p,vec2 b){vec2 q=abs(p)-b;return length(max(q,0.))+min(max(q.x,q.y),0.);}
float join(float a,float b){float r=7.1;return max(r,min(a,b))-length(max(vec2(r-a,r-b),0.));}
vec3 cloud(vec3 col,vec2 p,float leftTop,float rightTop,float leftBot,float rightBot,float neck,float y,bool second){
    p.x-=CLOUD_REPEAT*floor((p.x-leftTop+260.)/CLOUD_REPEAT);
    float a=cap(p,leftTop,rightTop,y), b=cap(p,leftBot,rightBot,y+45.);
    float stem=box(p-vec2(neck,y+22.5),vec2(7.25,22.5));
    float d=join(min(a,b),stem);
    float u=smoothstep(y+5.,y+56.,p.y);
    vec3 shade=mix(vec3(.205,.352,.355),second?vec3(.057,.178,.198):vec3(.079,.207,.220),u);
    col+=vec3(.105,.081,.025)*g(d,5.8)+vec3(.038,.035,.018)*g(d,13.);
    col=mix(col,shade+vec3(.037,.053,.042)*g(d+1.,5.),fill(d));
    col=mix(col,vec3(1.,.851,.541),1.-smoothstep(.56-aa*.68,.95+aa*.68,abs(d)));
    col=mix(col,vec3(1.,.952,.739),.67*g(d+.16,.48));
    return col;
}
void mainImage(out vec4 fragColor,in vec2 fragCoord){
    vec2 p=vec2((fragCoord.x-.5*iResolution.x)*360./iResolution.y+320.,(iResolution.y-fragCoord.y)*360./iResolution.y);
    aa=.65*360./iResolution.y;
    float t=iTime, x=p.x,y=p.y, h=y-H;
    vec3 col=SKY;
    vec2 sc=p-vec2(185.,110.0);
    float sr=length(sc);
    col+=vec3(.420,.209,.070)*g(sr,64.0)+vec3(.045,.013,.0)*g(sr,102.);
    col+=vec3(.039,.352,.249)*g(h,22.)+vec3(.16,.345,.277)*g(h+1.,7.7);
    float sy=mod(y-84.0-33.85*t+5.65,11.30)-5.65;
    float halfBand=clamp((155.1-y)*.065,0.,5.75);
    float band=fill(abs(sy)-halfBand)*smoothstep(156.,153.5,y);
    vec3 sun=mix(vec3(1.,.817,.406),vec3(1.,.449,.214),clamp((y-57.)/102.,0.,1.));
    col=mix(col,sun,fill(sr-53.25)*band);
    float m=max(abs(x-455.)-36.,0.);
    float mt=73.+.675*m-.00000199*m*m*m;
    mt=mix(mt,231.,smoothstep(288.,328.,m));
    float md=(mt-y)/sqrt(1.+pow(m>0.?(.675-.00000597*m*m):0.,2.));
    float s=clamp((208.-y)/99.,0.,1.);
    float l=pow(smoothstep(0.,1.,s),1.13);
    vec3 mountain=mix(vec3(.012,.084,.105),vec3(.012,.715,.499),l);
    mountain=mix(NIGHT,mountain,smoothstep(211.,173.,y));
    float snow=108.9-9.0*cos(TAU*(x-418.9+18.*t)/56.7);
    mountain=mix(mountain,IVORY,fill(y-snow));
    col=mix(col,mountain,fill(md));
    col=mix(col,IVORY,.96*fill(abs(md)-.72));
    float ta=sway(t,10.,18.,16.7,.46,1.9);
    float ba=sway(t,-26.8,18.65,15.87,.52,8.1);
    float wa=79.2+1.6*sin(.57*t+.4);
    float wb=197.1+2.1*sin(.49*t-1.9);
    float necka=ta-1.5;
    col=cloud(col,p,ta-wa*.5,ta+wa*.5,ba,ba+wb,necka,118.8,false);
    float tb=sway(t,412.,17.77,-17.5,.45,4.8);
    float rb=tb+186.7+26.0*cos(.424*(t-6.66));
    float bb=sway(t,507.6,17.65,17.4,.47,6.72);
    float eb=sway(t,591.4,18.45,15.8,.485,5.30);
    float nb=bb+39.5+15.1*sin(.46*t-.44);
    col=cloud(col,p,tb,rb,bb,eb,nb,136.8,true);
    if(h>=0.){
        float z=max(h,.06), dx=x-320.;
        float gx=dx/(z*.35556);
        float ix=floor(gx)+.5;
        float slope=.35556*ix;
        float dv=abs(dx-slope*z)/sqrt(1.+slope*slope);
        float phase=fract(.33333333-4.2*t);
        float depth=GRID_K/z;
        float n=max(.015,floor(depth-phase+.5)+phase);
        float dh=abs(z-GRID_K/n);
        float narrow=.52;
        float pv=z*.35556/sqrt(1.+slope*slope);
        float ph=z*z/GRID_K;
        float cv=1.-smoothstep(narrow-aa*.70,narrow+aa*.70,dv);
        float ch=1.-smoothstep(narrow-aa*.70,narrow+aa*.70,dh);
        cv=mix(min(.94,1.04/max(.35,pv)),cv,smoothstep(.70,1.6,pv));
        ch=mix(min(.96,.98/max(.35,ph)),ch,smoothstep(.75,1.85,ph));
        float broadv=.30*g(dv,1.6)+.105*g(dv,3.8);
        float broadh=.30*g(dh,1.6)+.105*g(dh,3.8);
        float core=max(cv,ch)+.17*min(cv,ch);
        col=NIGHT+vec3(.143,.997,.815)*(.70*core+broadv+broadh);
        col+=vec3(.335,.091,.148)*core;
        col+=vec3(.01,.21,.17)*g(h,28.);
    }
    col+=vec3(.25,.42,.345)*g(h,6.0)+vec3(.75,.91,.87)*g(h,.99);
    fragColor=vec4(clamp(col,0.,1.),1.);
}