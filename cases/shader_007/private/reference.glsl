// Tiny Xmas by Espeset (2026) - https://www.shadertoy.com/view/7cjczd
// CC BY-NC-SA 4.0 - https://creativecommons.org/licenses/by-nc-sa/4.0/
// Preview adapted with OpenAI Codex from the supplied Image shader.
// Replay the first 21 s. Replace the channel texture with procedural moon detail.
// Initialize accumulators and make evaluation order explicit for WebGL2 and wgpu.
int I[21]=int[21](963108845,494320365,760666770,368500717,25251,124,257,282,124,1024,1142,1221,1001,1,746,875,691,583,691,875,1051); int k;
float N(vec3 p){
    vec4 a=dot(floor(p),vec3(1,57,21))+vec4(0,57,21,78);
    p=fract(p);
    a=mix(fract(sin(a)*4e4),fract(sin(a+1.)*4e4),p.x);
    a=mix(a,a.zwzw,p.z);
    return mix(a.x,a.y,p.y);
}
float D(vec3 p, float time){
    float f=.5,d=-p.y;
    if(d>.4)
        for(p.z+=time/8.;f<20.;f+=f)d+=N(p*f)/f;
    return d-3.8;
}
void mainImage(out vec4 o,vec2 u){
    vec3 r=iResolution,p,d=normalize(vec3((u+u-r.xy)/r.y,1.5)),L=vec3(-.7,.44,1.48),b=vec3(0),q=vec3(0),B=vec3(1,2,5)*.03,Y=vec3(1,.8,.5),A=vec3(0),c,P=vec3(0);
    u=(u+u-r.xy)/r.y;
    float z=0.,e,s=0.,T=1.,j=0.,W=0.,t=mod(iTime,21.);
    for(int stepIndex=0;stepIndex<110;stepIndex++){
        if(z>=18.){j+=1.;if(j>1.)break;}
        p=d*z;
        e=min(D(p,t)*s*9.,1.)*T;
        if(T>0.&&e>j){
            A+=e*(B+B+Y*(5.+.43*pow(dot(d,L),8.))*(1.-tanh(3.*D(p+L*.35,t)))/(10.+z)); T-=e;W+=e; P+=(p-P)*e/W;
        }
        if(mod(z,2.)<s&&W*T>-j){
            for(k=134;k>=0;k--)
                if((I[k/30] & (1 << (k%30)))!=0){
                    c=cos(vec3(k/15)+vec3(0,2,4))+1.;
                    q=sin(vec3(k*7,k*9,k)+t);
                    q=mix(sin((t-vec3(k)/10.7)*vec3(.5,1,1))*vec3(5,1.6,1.8)-vec3(0,1.5,-7)+.35*q,vec3(k/15*4+k%3+k/75,k%15/3+9,37)*.2+.03*q,(1.-smoothstep(0.,.5,cos(t/4.)+vec3(k%9)/18.)))-P;
                    e=dot(q,q)+.45;
                    s=dot(q,d);
                    A+=c*c*(W/e/e/31.+(j-W/(1.+exp(-8.*s)))/(e-s*s-.4488)/1e3);
                }
            W=0.;
        }
        s=.04+z*.03;z+=s;
    }
    p=vec3(u*20.,.5);e=N(floor(p));
    p=(fract(p)-.5-.3*sin(e*vec3(99,77,0)))*r.y;
    z=length(u-L.xy);
    c=mix(Y*Y*(3.5*(.30+.15*N(vec3(u*9.,.25))+.05*N(vec3(u*24.,.625)))-.3),max(0.,.044/pow(1.-e,.75)-.06)*exp(-dot(p,p)/2e3)*pow(N(vec3(e*99.+t*12.))*2.,.6-d.y)+Y*Y/z/z/z/80.,smoothstep(.24,.25,z));
    z=mod(t*10.,5e2)-150.;
    u=u*1e2-vec2(z-86.,49.-z*z/1500.+sin(t*5.));
    u.y+=u.x*z/750.;
    for(int i=5; i<21; i++){
        vec3 point=vec3(I[i]/100-8,I[i]/10%10-4,I[i]%10);
        vec3 segment=point-b;
        p=b+segment*clamp(dot(u-b.xy,segment.xy)/dot(segment.xy,segment.xy),0.,1.);
        b=point;
        s=min(s,length(u-p.xy)-p.z*p.z*.04-.15);
    }
    for(j=3.;j<=6.;j+=1.){u.x-=9.;e=sin(j+t*5.);u.y+=e;s=min(s,min(min(length(u*vec2(1,2.5))-3.,length(u-vec2(3.5,2))-1.),min(max(abs(abs(u.x)-2.+u.y*e*e)-.4,abs(u.y+2.)-2.),min(max(abs(abs(u.x+u.y*.3-4.4)-u.y*.5+1.5)-.2,abs(u.y-4.)-1.),max(abs(u.x+4.5)-4.5,abs(u.y+u.x*e/9.-1.)-.15)))));
    }
    u-=vec2(4.6,2);o.a=1.;
    o.rgb=tanh(A+T*(min(s*3.,1.)*(B/(d.y+.6)+c)+vec3(.6,.1,.1)/dot(u,u)));
}
