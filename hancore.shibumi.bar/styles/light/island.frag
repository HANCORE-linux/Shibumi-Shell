#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 bounds, neck, edge, light, nearSign, plate, border, shadow, rail, ink;
};
// Each island owns half the free space on either side. Union the necks
// before applying coverage so transparent plates never double up.
void main() {
    vec2 p = (qt_TexCoord0-.5)*bounds.xy + vec2(0.,bounds.z);
    float aa = length(dFdx(p)), rise = bounds.w;
    vec2 v = p-vec2(0.,clamp(p.y,-rise,rise));
    float d = length(v)-15., x = abs(p.x);
    float w = p.y < 0. ? neck.x : neck.y;
    float plateD = (w > 0. ? min(d,x-w) : d) - neck.w;
    if (neck.z > 0.) {
        vec2 q = vec2(x-15.-3.*neck.z, max(edge.x-p.y,p.y-edge.y)) - neck.w;
        // Carry the three outside strokes past the screen during the morph.
        // The desktop-facing distance and the 36 px allocation stay fixed.
        q -= 2.*neck.z*vec2(step(0.,p.x*edge.w),1.);
        float box = max(q.x,q.y);
        if (neck.z < 1.) {
            float r = 15.*(1.-neck.z) + neck.w;
            box = min(box+r,0.) + length(max(q+r,0.)) - r;
        }
        plateD = min(plateD,box);
    }
    float a = clamp(.5-plateD/aa,0.,1.);
    vec4 c = mix(plate,border,edge.z*clamp(.5+(plateD+1.)/aa,0.,1.))*a;
    float sd = max(0.,plateD+clamp(p.x/max(length(v),1.),-1.,1.)*edge.w);
    c += shadow*((1.-c.a)*.55*exp(-sd*sd/32.));
    float cover = clamp(.5+(1.-abs(d+2.))/aa,0.,1.);
    if (cover > 0.) {
        vec4 track = rail*cover;
        c = track+c*(1.-track.a);
        float k = light.y;
        if (light.z > 0.) {
            vec2 dist = max(nearSign.xz-p.y,p.y-nearSign.yw);
            k *= clamp(1.-min(dist.x,dist.y)/16.,0.,1.);
        } else if (light.x > 0.) {
            float len = 81.68141+4.*rise;
            float s = 13.*atan(abs(v.x)+.00001,-v.y)+clamp(p.y+rise,0.,2.*rise);
            if (p.x < 0.) s = len-s;
            float endAt = len*light.x;
            // Preserve the round start cap across the seam and close full rings.
            if (light.w > 0. && light.x < 1. && s < len-1.)
                k *= clamp((endAt-s)/min(20.,endAt),0.,1.);
            float cap = max(0.,min(s-endAt,len-s));
            cover = clamp(.5+(1.-length(vec2(d+2.,cap)))/aa,0.,1.);
        } else k = 0.;
        vec4 mark = ink*(cover*k);
        c = mark+c*(1.-mark.a);
    }
    fragColor = c*qt_Opacity;
}
