#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uDistance;
uniform float uBlend;
uniform float uRadius;
uniform float uHeight;
uniform float uIor;
uniform float uRoughness;
uniform float uRefraction;
uniform float uSpecular;
uniform vec3 uAbsorption;
uniform float uRoute;
uniform float uShape;
uniform sampler2D uScene;
out vec4 fragColor;

float joinField(float a,float b) {
  float k=max(uBlend,.001);
  float h=clamp(.5+.5*(b-a)/k,0.,1.);
  return mix(b,a,h)-k*h*(1.-h);
}
float field(vec2 p) {
  float a=length(p-vec2(-uDistance*.5,0.))-uRadius;
  float b=length(p-vec2(uDistance*.5,0.))-uRadius;
  float d=joinField(a,b);
  if(uShape>.5) d=joinField(d,length(p-vec2(.08,-uRadius*.75))-uRadius*.72);
  return d;
}
// Rounded cap with finite slope at the contact line. A continuous field is
// sampled across the neck, not a pair of independent sphere normals.
float heightAt(vec2 p) {
  float t=clamp(-field(p)/max(uRadius,.001),0.,1.);
  return uHeight*(sqrt(.035+1.965*t-t*t)-sqrt(.035))/(sqrt(1.)-sqrt(.035));
}
vec3 scene(vec2 uv) {
  return pow(max(texture(uScene,clamp(uv,vec2(.001),vec2(.999))).rgb,vec3(0.)),vec3(2.2));
}
// Analytic studio environment: softbox above-left and narrow lower strip.
// Evaluate with reflected direction, not with 2D distance to outline.
vec3 studio(vec3 r) {
  float w=mix(.07,.25,uRoughness);
  float box=exp(-pow((r.x+.30)/(w*2.5),2.)-pow((r.y+.46)/w,2.));
  float strip=exp(-pow((r.x-.12)/.55,2.)-pow((r.y-.72)/(w*.6),2.));
  float sky=smoothstep(-.3,.65,-r.y);
  vec3 ambient=mix(vec3(.018,.032,.055),vec3(.44,.58,.82),sky);
  return ambient+vec3(4.8)*box+vec3(.95,1.25,1.7)*strip;
}
void main() {
  vec2 uv=FlutterFragCoord().xy/uSize;
  vec2 p=(FlutterFragCoord().xy-uSize*.5)/uSize.y;
  float d=field(p), aa=1.15/uSize.y;
  float alpha=1.-smoothstep(-aa,aa,d);
  vec3 bg=scene(uv);
  float shadow=exp(-max(0.,field(p-vec2(.008,.025)))*48.)*.22;
  bg*=1.-shadow*(1.-alpha);
  if(alpha<=.0001) {
    fragColor=vec4(pow(clamp(bg,0.,1.),vec3(1./2.2)),1.);
    return;
  }
  float e=max(.001,1./uSize.y);
  float z=heightAt(p);
  vec2 g=vec2(heightAt(p+vec2(e,0.))-heightAt(p-vec2(e,0.)),
              heightAt(p+vec2(0.,e))-heightAt(p-vec2(0.,e)))/(2.*e);
  vec3 n=normalize(vec3(-g,1.)), v=vec3(0.,0.,1.);
  vec3 ray=refract(-v,n,1./uIor);
  float thickness=max(.012,z);
  vec2 bend=ray.xy/max(.2,abs(ray.z))*thickness;
  float path=thickness/max(.2,abs(ray.z));
  // B approximates entry and planar exit interfaces plus a small air gap.
  // It is not a volumetric ray marcher and does not model internal bounces.
  if(uRoute>.5) {
    vec3 exitRay=refract(ray,vec3(0.,0.,1.),uIor);
    if(dot(exitRay,exitRay)>.0001) {
      bend+=exitRay.xy/max(.22,abs(exitRay.z))*.035;
    } else {
      bend*=1.5;
    }
    path*=1.7;
  }
  vec2 offset=bend*vec2(uSize.y/uSize.x,1.)*uRefraction;
  vec3 transmission=scene(uv+offset)*exp(-uAbsorption*path*7.);
  float f0=pow((uIor-1.)/(uIor+1.),2.);
  float fresnel=f0+(1.-f0)*pow(1.-clamp(n.z,0.,1.),5.);
  vec3 reflected=studio(reflect(-v,n));
  // Specular power controlled by material roughness.
  vec3 l=normalize(vec3(-.40,-.55,1.));
  vec3 h=normalize(l+v);
  float spec=pow(max(dot(n,h),0.),mix(180.,12.,uRoughness));
  float weight=clamp(fresnel*uSpecular*1.5,0.,.85);
  vec3 result=transmission*(1.-weight)+reflected*weight+
      vec3(spec*uSpecular*.48);
  // A thin bright rim comes from the Fresnel term; retain a restrained
  // directional contact glint to make the steep edge legible.
  float rim=exp(-max(-d,0.)*95.)*max(dot(n.xy,normalize(vec2(-.6,-1.))),0.);
  result+=vec3(.13,.16,.19)*rim*uSpecular;
  vec3 outColor=mix(bg,result,alpha);
  fragColor=vec4(pow(clamp(outColor,0.,1.),vec3(1./2.2)),1.);
}
