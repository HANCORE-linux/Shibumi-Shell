#version 440
// One quad per static run, independent of the text and all value bindings.
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 bounds, edge, thread, paper, border, cord;
};
// thread.x is the preceding gap for strips, negative half-width for cards.
float box(vec2 p, float halfWidth) {
    vec2 d = abs(p-vec2(0.,bounds.w*.5))-vec2(halfWidth-2.,bounds.w*.5-2.);
    return min(max(d.x,d.y),0.)+length(max(d,0.))-2.;
}
// One short fibre per 8px tile, feathered before the tile boundary.
float grain(vec2 p) {
    p.y += thread.w*37.;
    vec3 a = fract(floor(p.xyx/8.)*vec3(.1031,.11369,.13787));
    a += dot(a,a.yzx+19.19);
    vec3 r = fract((a.xxy+a.yzz)*a.zyx);
    vec2 v = mod(p,8.)-4.;
    float d = dot(v,vec2(cos(6.28*r.x),sin(6.28*r.x))) + r.y*3.-1.5;
    return (1.-smoothstep(0.,.85,abs(d)))*(1.-smoothstep(2.,4.,length(v)))*(r.z-.5)*.055;
}
float strand(vec2 q, bool card) {
    if (!card) return length(vec2(q.x,q.y-clamp(q.y,-thread.x,thread.y)));
    // Distance along the chord from the hole to the rim of the strip.
    float x = edge.x*q.x, t = clamp(x/thread.z,0.,1.);
    float slope = 12.8*(1.-2.*t)/thread.z;
    return length(vec2(x-thread.z*t,(q.y-12.8*t*(1.-t))/sqrt(1.+slope*slope)));
}
void main() {
    vec2 p = qt_TexCoord0*bounds.xy-vec2(bounds.x*.5,bounds.z);
    float aa = length(dFdx(p));
    bool card = thread.x < 0.;
    float halfWidth = card ? -thread.x : thread.z;
    vec2 hole = vec2(card ? edge.x*(halfWidth-8.) : 0.,thread.y);
    vec2 q = card ? p-hole : p;
    // Interior ink covers the shadow. Skip the edge, hole and strand work
    // outside their reach, especially on the large Control Center sheet.
    bool clear = card ? (edge.x*q.x < -4.-aa || abs(q.y) > 7.+aa)
                      : (abs(q.x) > 4.+aa || p.y > thread.y+4.+aa);
    float inset = min(halfWidth-abs(p.x),min(p.y,bounds.w-p.y));
    if (inset > max(3.,aa) && clear) {
        fragColor = qt_Opacity*vec4(paper.rgb+grain(p),paper.a);
        return;
    }
    float shadow = box(p-(card ? vec2(0.,4.) : vec2(-1.5*edge.x,3.5)),halfWidth);
    float shade = edge.w/(1.+exp(clamp(shadow*(card ? .285 : .38),-12.,12.)));
    float dist = box(p,halfWidth);
    vec4 c = vec4(0.,0.,0.,shade);
    if (dist < aa) {
        // QML supplies premultiplied colours. Only the stock is translucent;
        // lay the border, fibres, burnished edge and punched hole over it.
        vec4 ink = mix(paper,border,edge.z*clamp(.5+(dist+1.)/aa,0.,1.));
        ink.rgb += grain(p);
        ink = mix(ink,vec4(1.),edge.y*clamp(.5+(edge.x*p.x-(halfWidth-1.))/aa,0.,1.));
        float punch = clamp(.5+(2.6-length(p-hole))/aa,0.,1.);
        ink.rgb *= 1.-.7*punch;
        ink.a += (1.-ink.a)*punch;
        c = mix(c,ink,clamp(.5-dist/aa,0.,1.));
    }
    if (clear) {
        fragColor = qt_Opacity*c;
        return;
    }
    float twin = strand(q-vec2(.9,.6),card);
    c = mix(c,vec4(0.,0.,0.,1.),.33*clamp(.5+(1.1-twin)/aa,0.,1.));
    float line = strand(q,card);
    fragColor = qt_Opacity*mix(c,cord,clamp(.5+(.75-line)/aa,0.,1.));
}
