#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform vec3 uReflectance;
uniform float uRoughness;
uniform float uBrushed;
uniform float uGrain;
uniform float uAngle;
uniform float uLightRotation;
uniform float uShape;
uniform float uBackground;
out vec4 fragColor;

mat2 rotation(float a) {
  float c=cos(a),s=sin(a);
  return mat2(c,s,-s,c);
}
float field(vec2 p) {
  if(uShape<.5) return length(p)-.31;
  vec2 q=abs(p)-vec2(.57,.225)+.17;
  return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.17;
}
// Rounded metal volume, distinct from glass/liquid transmission.
float heightAt(vec2 p) {
  float d=max(0.,-field(p));
  float radius=uShape<.5?.31:.225;
  float t=clamp(d/radius,0.,1.);
  return .19*sqrt(max(0.,1.-(1.-t)*(1.-t)));
}
float band(vec2 p,vec2 center,vec2 extent,float blur) {
  vec2 q=abs(p-center)-extent;
  float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.);
  return 1.-smoothstep(-blur,blur,d);
}
vec3 studio(vec3 r,float rough,float anisotropy) {
  vec2 p=rotation(uLightRotation)*r.xy;
  // Broad reflected light strips, dark flags, and a neutral horizon.
  vec2 axes=rotation(uAngle)*p;
  axes.x*=mix(1.,.42,anisotropy);
  p=rotation(-uAngle)*axes;
  float soften=mix(.012,.24,rough);
  float horizon=smoothstep(-.36,.30,-p.y);
  vec3 env=mix(vec3(.018,.022,.029),vec3(.44,.50,.59),horizon);
  env*=mix(.34,1.,smoothstep(-.8,.25,r.z));
  env+=vec3(3.6,3.7,3.8)*band(p,vec2(-.24,-.45),vec2(.39,.13),soften);
  env+=vec3(1.55,1.67,1.8)*band(p,vec2(.57,.08),vec2(.11,.62),soften);
  env+=vec3(.88,.94,1.)*band(p,vec2(-.05,.66),vec2(.5,.08),soften);
  float flag=band(p,vec2(-.31,.07),vec2(.43,.105),soften);
  return env*(1.-.76*flag);
}
vec3 background(vec2 uv) {
  if(uBackground<.5) return mix(vec3(.055,.075,.12),vec3(.32,.39,.49),1.-uv.y);
  if(uBackground<1.5) return vec3(1.);
  if(uBackground<2.5) return vec3(.004);
  return mix(vec3(.85,.06,.18),vec3(.035,.45,.93),clamp(uv.x+uv.y*.17,0.,1.));
}
void main() {
  vec2 uv=FlutterFragCoord().xy/uSize;
  vec2 p=(FlutterFragCoord().xy-uSize*.5)/uSize.y;
  float d=field(p);
  float aa=1.0/uSize.y;
  float coverage=1.-smoothstep(-aa,aa,d);
  vec3 bg=background(uv);
  float shadow=exp(-max(0.,field(p-vec2(.012,.031)))*36.)*.26;
  bg*=1.-shadow*(1.-coverage);
  if(coverage<=.0001) {
    fragColor=vec4(pow(clamp(bg,0.,1.),vec3(1./2.2)),1.);
    return;
  }
  float e=max(.003,1.2/uSize.y);
  vec2 grad=vec2(heightAt(p+vec2(e,0.))-heightAt(p-vec2(e,0.)),
    heightAt(p+vec2(0.,e))-heightAt(p-vec2(0.,e)))/(2.*e);
  vec3 n=normalize(vec3(-grad,1.));
  float anisotropy=clamp(uBrushed*uGrain,0.,1.);
  vec2 grainCoord=rotation(uAngle)*p;
  // Bounded directional micro-normal perturbation; avoid pixel-scale noise.
  float ridges=sin(grainCoord.y*146.+sin(grainCoord.x*8.)*1.8)
    +.38*sin(grainCoord.y*83.+grainCoord.x*2.);
  n=normalize(n+vec3(rotation(-uAngle)*vec2(0.,ridges*.025*anisotropy),0.));
  vec3 view=vec3(0.,0.,1.);
  vec3 reflected=reflect(-view,n);
  // RGB conductor F0 approximation (not measured spectral eta/k).
  vec3 fresnel=uReflectance+(vec3(1.)-uReflectance)*pow(1.-clamp(n.z,0.,1.),5.);
  vec3 light=studio(reflected,uRoughness,anisotropy);
  vec3 metal=light*fresnel;
  metal*=1.+ridges*.035*anisotropy;
  // Tone-map reflected studio radiance, no transmitted scene color.
  metal=metal/(vec3(1.)+metal);
  vec3 outColor=mix(bg,metal,coverage);
  fragColor=vec4(pow(clamp(outColor,0.,1.),vec3(1./2.2)),1.);
}
