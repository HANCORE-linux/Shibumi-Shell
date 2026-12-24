#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 extent;
    vec4 line;
    float radius, rise, progress, pen, lit, heat, blur, bloom;
    float sweep;
    int corners;
    vec4 rail, body, core, glow, accent, hot, halo;
};
const float pi = 3.14159265;
float segment(vec2 p, vec2 a, vec2 b) {
    vec2 v = b-a;
    return length(p-a-v*clamp(dot(p-a,v)/max(dot(v,v),0.00001),0.,1.));
}
// Start at twelve o'clock. Mirror the second half about the vertical axis.
vec2 tip(float s, float halfLen) {
    float side = s > halfLen ? -1. : 1.;
    s = min(s, 2.*halfLen-s);
    float y = clamp(s-pi*radius*.5,0.,2.*rise);
    float a = (s-y)/radius;
    return vec2(side*radius*sin(a), y-rise-radius*cos(a));
}
vec4 over(vec4 a, vec4 b) { return a+b*(1.-a.a); }
// Gaussian across the strip (sigma = canvas blur/2), attenuated at caps.
float profile(vec2 p, float d, float span, float b) {
    float k = pen/b;
    float along = 1.;
    if (radius == 0. && corners == 0) {
        // Equal-area straight extension for both semicircular caps. Integrate
        // along the segment, not radially out from its nearest endpoint.
        vec2 axis = line.zw-line.xy;
        float x = dot(p-line.xy,axis)/max(length(axis),.001);
        vec2 z = (vec2(x,span-x)+.393*pen)/b;
        along = .5*dot(tanh(1.6*z+.29*z*z*z),vec2(1.));
        d = sqrt(max(0.,d*d-pow(max(0.,max(-x,x-span)),2.)));
    }
    return along*(1.-exp(-.8*k-.33*k*k))*exp(-2.*d*d/(b*b+.25*pen*pen));
}
void main() {
    vec2 p = (qt_TexCoord0-.5)*extent;
    float aa = length(dFdx(p));
    float d, span, full;
    if (radius > 0.) {
        vec2 v = p-vec2(0.,clamp(p.y,-rise,rise));
        full = abs(length(v)-radius);
        float halfLen = pi*radius+2.*rise;
        span = 2.*halfLen*sweep;
        float s = radius*atan(abs(v.x)+.00001,-v.y)+clamp(p.y+rise,0.,2.*rise);
        if (p.x < 0.) s = 2.*halfLen-s;
        float start = length(p+vec2(0.,rise+radius));
        if (s > span) full = min(length(p-tip(span,halfLen)),start);
        span *= progress;
        d = s <= span ? full : min(length(p-tip(span,halfLen)),start);
    } else {
        vec2 a = line.xy, b = line.zw;
        d = segment(p,a,b);
        span = length(a-b);
        if (corners > 0) {
            vec2 c = corners == 1 ? vec2(a.x,-a.y) : -b;
            d = min(d,min(segment(p,b,c),segment(p,c,corners == 1 ? a : -a)));
            span *= 3.;
        }
        full = d;
        if (progress < 1.) {
            d = segment(p,a,mix(a,b,progress));
            span *= progress;
        }
    }
    vec4 col = rail*qt_Opacity*clamp(.5+(.5*pen-full)/aa,0.,1.);
    float alpha = qt_Opacity*lit;
    float coverage = clamp(.5+(.5*pen-d)/aa,0.,1.);
    if (alpha > 0. && progress > 0.) {
        if (heat < .99) {
            col = over(glow*(alpha*profile(p,d,span,blur)),col);
            col = over(body*(alpha*coverage),col);
            col = over(core*(alpha*coverage),col);
        }
        if (heat > .01) {
            float h = heat*alpha;
            vec4 a = over(accent*(h*coverage),halo*(h*profile(p,d,span,bloom)));
            col = over(hot*(h*coverage),over(a,over(a,col)));
        }
    }
    fragColor = col;
}
