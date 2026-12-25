#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 box; // strip width, card height, radius, right side
    vec4 ink;
};
void main() {
    vec2 p = abs(qt_TexCoord0-vec2(box.w,.5))*box.xy;
    vec2 q = vec2(-p.x,p.y-box.y*.5)+box.z;
    float d = length(max(q,0.))+min(max(q.x,q.y),0.)-box.z;
    float line = clamp(.5+(.5-abs(d+.5))/length(dFdx(p)),0.,1.);
    fragColor = ink*(line*(1.-smoothstep(0.,box.x,p.x))*qt_Opacity);
}
