#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 box;   // quad size, gap length, radius of the island ends
    vec4 beat;  // mode, phase (Pulse 2: gap), time or local path head, seed or direction
    vec4 look;  // vertical, light on dark, gap origin (Pulse 2: end padding), ring inset
    vec4 ink, hot;
};
const float PI = 3.14159265;
float hash(float n) { return fract(sin(n*127.1)*43758.5453); }
float bell(float d, float w) { d /= w; return exp(-d*d); }
float wide(float d, float w) { return w*w/(d*d+w*w); }
float knots(float x) { float i = floor(x); return mix(hash(i),hash(i+1.),x-i); }
float smin(float a, float b, float k) { float h = max(k-abs(a-b),0.)/k; return min(a,b)-h*h*k*.25; }
float ease(float t) { t = clamp(t,0.,1.); return t*t*(3.-2.*t); }
// A jagged path pinned to both islands; the slope keeps its width even.
float path(float x, float L, float amp, float s) {
    float u = clamp(x/L,0.,1.), pin = pow(max(4.*u*(1.-u),0.),.6);
    return amp*pin*(1.5*(knots(x*.13+s)-.5)+.7*(knots(x*.34+s*1.7)-.5));
}
float arc(vec2 p, float L, float amp, float s) {
    float y = path(p.x,L,amp,s), d = path(p.x+.5,L,amp,s)-y;
    float e = abs(p.y-y); return e/mix(1.,sqrt(1.+4.*d*d),exp(-e*.45));
}
// Measure one half of a rounded rectangle, folded about the bar axis.
// A small V1 corner leaves a straight section on each side of the split.
vec2 pulse(vec2 p, float L, float R, float side) {
    float r = R-look.w, y = abs(p.y), d, s;
    if (p.x < L) {
        vec2 v = vec2(p.x-clamp(p.x,R,L-R),max(0.,y-side));
        d = abs(length(v)-r);
        s = side+r*atan(v.y+.00001,-v.x)+clamp(p.x-R,0.,L-2.*R);
        s += sign(v.x)*max(0.,side-y);
    } else {
        d = y;
        s = 2.*side+PI*r+p.x-2.*R;
    }
    float k = (beat.z-s)*beat.w;
    float tail = k > 0. ? exp(-k/62.) : bell(k,2.2);
    float after = .26*exp(-max(0.,k)/198.4)*smoothstep(0.,20.,k);
    float core = tail*bell(d,1.05)+after*bell(d,1.);
    float glow = tail*(.55*bell(d,3.2)+.22*exp(-d/5.))+.5*bell(k-1.,7.)*bell(d,4.5)+after*.4*bell(d,3.);
    return vec2(1.-exp(-1.5*glow),min(core,1.));
}
// Pulse 2: one envelope for every rim. Only the gap has a local seed.
vec2 strike(vec2 p, float L, float R, float side, float lane) {
    float t = beat.z, after = t-2.1, load = min(t/2.1,1.), seed = beat.w;
    float on = after < 0. ? .6*load*load : exp(-3.*after);
    p.x -= look.z; // leading halo allowance
    float x = p.x-L, gap = beat.y, tip = min(x,gap-x);
    bool between = gap > 0. && x >= 0.;
    // Continue the nearest rounded end through each gap and both outside margins.
    float end = between ? tip+R : p.x-clamp(p.x,R,L-R);
    float d = abs(length(vec2(end,max(0.,abs(p.y)-side)))-(R-look.w));
    float glow = on*(.55*bell(d,3.2)+.22*exp(-d/5.))*(1.-smoothstep(5.,10.,d));
    float core = on*bell(d,1.05);
    if (between) {
        vec2 q = vec2(x,p.y);
        float amp = min(lane*1.1,11.), pick = seed+(after < .15 ? 0. : 17.);
        float a = arc(q,gap,after < 0. ? 1.5+4.5*load : amp,after < 0. ? seed+floor(t*13.) : pick);
        float g, c;
        if (after < 0.) {
            float reach = tip-gap*.5*ease(load), head = length(vec2(reach,a));
            float grown = (.22+.4*load)*(1.-smoothstep(-3.,1.,reach));
            g = grown*wide(a,1.7)+.8*load*bell(head,2.4);
            c = grown*bell(a,.85)+.7*load*bell(head,1.3);
            // Short, independently flickering forks at either end.
            if (tip < 14.) for (int i=0; i<4; ++i) {
                float k = t*5.+float(i)*.37, n = seed+float(i)*9.1+floor(k)*3.7;
                if (hash(n) > load*.9) continue;
                float len = min(gap*.5,6.+hash(n+3.)*8.), s = hash(n+2.) < .5 ? x : gap-x;
                float e = abs(p.y-(hash(n+4.)-.5)*lane*.5-s*.6*(hash(n+5.)-.5)-3.2*(knots(s*.45+n)-.5)*min(1.,s*.4));
                float o = (1.-fract(k))*(1.-smoothstep(len*.5,len,s));
                g += .6*o*wide(e,1.6); c += .8*o*bell(e,.8);
            }
        } else {
            float hit = after < .09 ? exp(-after*9.) : after < .15 ? .3 : .95*exp(-3.2*(after-.15));
            float b = arc(q,gap,amp*1.25,pick+5.);
            g = hit*(.9*wide(a,2.6)+.12*bell(p.y,6.)+.25*wide(b,1.2));
            c = hit*(1.2*bell(a,1.05)+.4*bell(b,.65));
        }
        float veil = smoothstep(0.,1.5,tip)*(1.-smoothstep(lane*.72,lane,abs(p.y)));
        glow += veil*g; core += veil*c;
    }
    return vec2(1.-exp(-1.5*glow),min(core,1.));
}
vec4 paint(float glow, float core, float cover) {
    vec3 c = mix(ink.rgb,hot.rgb,core);
    float alpha = clamp(.7*glow+.95*core,0.,1.)*cover;
    return qt_Opacity*vec4(c*alpha,alpha*mix(1.,.72+.28*core,look.y));
}
void main() {
    bool vertical = look.x > .5;
    vec2 q = qt_TexCoord0*box.xy;
    float across = vertical ? box.x : box.y, r = box.w, L = box.z;
    vec2 p = vertical ? q.yx : q;
    p.y -= across*.5;
    float side = max(0.,(vertical ? 15. : across*.5)-r);
    if (beat.x == 9. || beat.x == 10.) {
        vec2 light = beat.x == 9. ? pulse(p,L,r,side) : strike(p,L,r,side,across*.5);
        // Leave the ring intact and feather the halo into the side margin.
        float room = across*.5-abs(p.y);
        fragColor = paint(light.x,light.y,vertical ? smoothstep(.5,2.,room) : 1.);
        return;
    }
    p.x -= r;
    float y = p.y, ay = abs(y), x = p.x;
    float a = length(vec2(x+r,max(0.,ay-side)))-r;
    float b = length(vec2(L+r-x,max(0.,ay-side)))-r;
    float near = min(a,b);
    if (near < -.5) { fragColor = vec4(0.); return; }
    int mode = int(beat.x+.5);
    float f = beat.y, t = beat.z, seed = beat.w, glow = 0., core = 0., rimA = 0., rimB = 0.;
    float lane = across*.5;
    float u = clamp(x/L,0.,1.), left = L*.5-abs(x-L*.5), pinned = sin(PI*u);
    if (mode == 1) {
        // String: pulled aside, let go, rings out between the two islands.
        float s = f*2.4, A = min(lane*.62,3.+L*.28), pull = ease(s/.22), free = max(s-.26,0.), e = exp(-free*1.7);
        float tri = min(u/.34,(1.-u)/.66), y0, slope;
        if (free <= 0.) { y0 = A*tri*pull; slope = A*pull*(u < .34 ? 1./.34 : -1./.66)/L; }
        else {
            float c1 = cos(free*25.), c2 = .42*exp(-free*1.4)*cos(free*50.+.4), c3 = .2*exp(-free*2.6)*cos(free*75.);
            y0 = A*e*(pinned*c1+sin(2.*PI*u)*c2+sin(3.*PI*u)*c3);
            slope = A*e*PI/L*(cos(PI*u)*c1+2.*cos(2.*PI*u)*c2+3.*cos(3.*PI*u)*c3);
        }
        float d = abs(y-y0)/sqrt(1.+slope*slope), out1 = 1.-ease((f-.72)/.28), on = min(1.,f*14.)*out1;
        float swell = A*e*pinned*step(.0001,free);
        glow = on*(.62*bell(d,2.8)+.34*e*clamp(swell-ay+.5,0.,1.)*(.35+.65*ay/max(swell,1.)));
        core = on*bell(d,.95); rimA = rimB = on*(.35+.9*e*step(.0001,free));
    } else if (mode == 6) {
        // Aurora: slow curtains hang between the islands. Short gaps show
        // closer folds, so the veil still reads as a curtain.
        float dense = mix(2.1,1.,clamp((L-20.)/90.,0.,1.));
        for (int i = 0; i < 2; ++i) {
            float n = float(i), dir = i == 1 ? -1. : 1., X = (look.z+x)*dense;
            float foot = lane*(.5-.42*n)+lane*.17*sin(X*(.045+.02*n)+dir*t*(.6+.25*n)+n*2.3)+lane*.07*sin(X*.13-t*.8+n);
            float fold = .3+.7*ease(knots(X*.11+dir*t*.7+n*17.)), ray = fold*(.62+.38*knots(X*.42+dir*t*1.6+n*3.));
            float up = foot-y, tall = lane*(.42+.36*fold), v = up > 0. ? exp(-up/tall)*(1.-exp(-up/.9)) : 0.;
            glow += (1.05-.3*n)*ray*v+.3*fold*bell(up-1.,2.6); core += (.8-.3*n)*fold*bell(up-1.2,1.05);
        }
        float veil = 1.-smoothstep(lane*.5,lane*.98,ay); glow *= veil; core *= veil;
        rimA = rimB = .3;
    } else if (mode == 5) {
        // Bond: the edges turn liquid, reach for each other, neck and part.
        float reach = f < .34 ? ease(f/.34) : f < .66 ? 1. : 1.-ease((f-.66)/.16), h = L*.5*reach+.01;
        float thin = f < .34 ? 1. : 1.-.97*ease((f-.36)/.3), wob = f > .82 ? sin((f-.82)*60.)*exp(-(f-.82)*22.) : 0.;
        float R = min(lane*.3,5.)*(f < .66 ? ease(f/.2) : reach), rad = R*mix(1.,mix(.55,thin*.6,step(.34,f)),pinned);
        float lift = 1.6*wob;
        float d = length(vec2(max(left-h,0.),y))-rad;
        d = smin(near-lift,d,min(9.,2.+L*.3)*(.25+.75*reach));
        float seen = bell(y,lane*.62)*min(1.,f*9.)*(1.-smoothstep(.9,1.,f));
        float bead = f > .62 ? length(p-vec2(L*.5,0.))-2.3*(1.-ease((f-.7)/.2)) : 99.;
        d = min(d,bead);
        float inside = clamp(.5-d,0.,1.);
        core = seen*(bell(d,.95)+.12*inside); glow = seen*(.42*inside*(.6+.4*pinned)+.55*exp(-max(d,0.)/2.6));
    } else if (mode == 2) {
        // Stitch: crosses are sewn from island to island, then pulled tight.
        float m = max(1.,floor(L/11.+.5)), c = L/m, i = clamp(floor(x/c),0.,m-1.), lx = x-i*c;
        float tight = ease((f-.6)/.16), h = min(lane*.42,c*.62)*(1.-tight), q1 = f/.5*(m+.6)-i, on = 1.-ease((f-.8)/.2);
        vec2 way = vec2(c,2.*h); float len2 = dot(way,way);
        for (int j = 0; j < 2; ++j) {
            float grown = clamp(q1*2.-float(j),0.,1.), sg = j == 0 ? 1. : -1.; if (grown <= 0.) continue;
            vec2 q2 = vec2(lx,sg*y+h); float al = clamp(dot(q2,way)/len2,0.,grown), d = length(q2-way*al);
            float needle = grown < 1. ? bell(length(q2-way*grown),2.2) : 0.;
            glow += on*(.5*bell(d,2.2)+.9*needle); core += on*(.8*bell(d,.85)+needle);
        }
        float snap = bell(f-.76,.045); glow += snap*.9*wide(y,2.6); core += snap*bell(y,1.);
        rimA = on*(.3+snap); rimB = on*(.3*step(.5,f)+snap);
    } else if (mode == 3) {
        float charge = f < .8 ? pow(f/.8,1.5) : 0., fall = f < .8 ? 0. : (f-.8)/.2;
        float live = max(charge,pow(1.-fall,2.)*step(.8,f));
        float pin = pinned, amp = min(lane*.62,7.)*(.35+.65*live);
        float k = max(2.*PI/70.,PI/L);
        for (int i = 0; i < 3; ++i) {
            float n = float(i), s = pin*amp*sin(x*k*(1.+.35*n)+t*(2.2+.9*n)*(i == 1 ? -1. : 1.)+n*2.1);
            float d = abs(y-s);
            glow += (.14+.36*live)*wide(d,1.9); core += (.14+.50*live)*bell(d,.85);
        }
        rimA = rimB = .25+.55*live;
        if (f > .8) {
            float s1 = pow(clamp(1.-fall/.45,0.,1.),1.6), s2 = fall > .38 ? pow(clamp(1.-(fall-.38)/.55,0.,1.),1.8) : 0.;
            float d1 = arc(p,L,min(lane*1.1,11.),seed), d2 = arc(p,L,min(lane*1.1,11.),seed+31.);
            glow += s1*(.9*wide(d1,2.8)+.2*bell(y,8.))+s2*(.8*wide(d2,2.8)+.15*bell(y,8.));
            core += s1*1.2*bell(d1,1.05)+s2*bell(d2,1.);
            rimA += s1+s2; rimB += s1+s2;
        }
    } else if (mode == 4) {
        for (int i = 0; i < 4; ++i) {
            float n = seed+float(i)*9.1, at = float(i)*.13+hash(n)*.05, k = (f-at)/.12;
            if (k < 0. || k > 1.) continue;
            bool from = hash(n+2.) < .5; float reach = min(L*.62,9.+hash(n+3.)*9.), s = from ? x : L-x;
            float d = abs(y-(hash(n+4.)-.5)*lane*.7-s*.25*(hash(n+5.)-.5)-3.2*(knots(s*.45+n)-.5)*min(1.,s*.4));
            float on = (1.-k)*(1.-smoothstep(reach*.55,reach,s));
            glow += .75*on*wide(d,1.9); core += on*bell(d,.85);
            if (from) rimA += .7*(1.-k); else rimB += .7*(1.-k);
        }
        float k = (f-.62)/.38;
        if (k > 0.) {
            float on = (k < .2 ? 1. : k < .34 ? .25 : k < .5 ? .85 : .85*pow(1.-(k-.5)/.5,1.6));
            float s = seed+(k < .34 ? 0. : 17.), d = arc(p,L,min(lane*1.15,11.),s), e = arc(p,L,min(lane*1.4,13.),s+5.);
            glow += on*(.95*wide(d,2.9)+.12*bell(y,6.)+.25*wide(e,1.2)); core += on*(1.2*bell(d,1.05)+.4*bell(e,.65));
            rimA += on; rimB += on;
        }
    }
    // Where light meets an island it warms the rim instead of stopping at a cut.
    float touch = rimA*exp(-max(a,0.)/2.4)+rimB*exp(-max(b,0.)/2.4);
    touch *= mode == 5 ? 1. : bell(y,6.5);
    glow += .95*touch; core += .42*touch*bell(near,.9);
    float cover = clamp(near+.5,0.,1.)*(1.-smoothstep(lane*.72,lane,ay));
    fragColor = paint(1.-exp(-1.6*glow),min(core,1.),cover);
}
