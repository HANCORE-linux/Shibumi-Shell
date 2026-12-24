#version 440
// One quad per static run, independent of the text and all value bindings.
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 bounds, edge, thread, paper, border, cord;
};
float box(vec2 p) {
    vec2 d = abs(p-vec2(0.,bounds.w*.5))-vec2(17.,bounds.w*.5-2.);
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
void main() {
    vec2 p = qt_TexCoord0*bounds.xy-vec2(bounds.x*.5,bounds.z);
    float aa = length(dFdx(p));
    float dist = box(p);
    float shadow = box(p-vec2(-1.5*edge.x,3.5));
    float shade = edge.w/(1.+exp(clamp(shadow*.38,-12.,12.)));
    float twin = length(vec2(p.x-.9,p.y-.6-clamp(p.y-.6,-thread.x,thread.y)));
    vec4 c = vec4(0.,0.,0.,shade);
    if (dist < aa) {
        vec3 ink = mix(paper.rgb,border.rgb,edge.z*clamp(.5+(dist+1.)/aa,0.,1.));
        ink += grain(p);
        ink = mix(ink,vec3(1.),edge.y*clamp(.5+(edge.x*p.x-18.)/aa,0.,1.));
        ink *= 1.-.7*clamp(.5+(2.6-length(p-vec2(0.,thread.y)))/aa,0.,1.);
        c = mix(c,vec4(ink,1.),clamp(.5-dist/aa,0.,1.));
    }
    c = mix(c,vec4(0.,0.,0.,1.),.33*thread.z*clamp(.5+(1.1-twin)/aa,0.,1.));
    float line = length(vec2(p.x,p.y-clamp(p.y,-thread.x,thread.y)));
    fragColor = qt_Opacity*mix(c,cord,thread.z*clamp(.5+(.75-line)/aa,0.,1.));
}
