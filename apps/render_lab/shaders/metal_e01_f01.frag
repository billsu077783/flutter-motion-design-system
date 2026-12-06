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
uniform float uExposure;
uniform float uReflection;
uniform float uKey;
uniform float uFill;
uniform float uAmbient;
uniform float uContrast;
uniform float uLightSize;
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

  float soften=.018;
  float horizon=smoothstep(-.36,.30,-p.y);
  vec3 env=mix(vec3(.018,.022,.029),vec3(.44,.50,.59),horizon)*uAmbient;
  env*=mix(.34,1.,smoothstep(-.8,.25,r.z));
  float facing=mix(.20,1.,smoothstep(-.45,.35,r.z));
  env+=vec3(8.,8.3,8.6)*band(p,vec2(-.24,-.45),vec2(.30,.13)*uLightSize,soften)*uKey*facing;
  env+=vec3(3.5,3.8,4.1)*band(p,vec2(.57,.08),vec2(.085,.40)*uLightSize,soften)*uKey*facing;
  env+=vec3(1.5,1.65,1.9)*band(p,vec2(-.05,.66),vec2(.40,.11)*uLightSize,soften)*uFill;
  float flag=band(p,vec2(-.31,.07),vec2(.43,.105),soften);
  return env*(1.-.76*flag);
}
// Fixed nine-sample angular filter: spreads reflections, not diffuse paint.
// Artistic approximation, not a calibrated microfacet BRDF.
vec3 filteredStudio(vec3 r,float rough,float anis) {
  vec3 axis=vec3(cos(uAngle),sin(uAngle),0.);
  vec3 t=axis-r*dot(axis,r);
  if(length(t)<.001)t=cross(r,vec3(0.,0.,1.));
  if(length(t)<.001)t=vec3(1.,0.,0.);
  t=normalize(t);
  vec3 b=normalize(cross(r,t));
  float spread=.012+rough*rough*1.85;
  // For isotropic reflection, fix the filter orientation independently of
  // the brush angle. Neutral brushing is exactly the polished path.
  if(anis<=.0001){
    t=normalize(cross(abs(r.z)>.94?vec3(0.,1.,0.):vec3(0.,0.,1.),r));
    b=cross(r,t);
  }
  vec3 tx=t*spread*(1.+1.8*anis),by=b*spread*(1.-.68*anis);
  vec3 sum=studio(r,rough,0.)*.20;
  sum+=studio(normalize(r+tx),rough,0.)*.12+studio(normalize(r-tx),rough,0.)*.12;
  sum+=studio(normalize(r+by),rough,0.)*.12+studio(normalize(r-by),rough,0.)*.12;
  sum+=studio(normalize(r+tx+by),rough,0.)*.08+studio(normalize(r-tx+by),rough,0.)*.08;
  sum+=studio(normalize(r+tx-by),rough,0.)*.08+studio(normalize(r-tx-by),rough,0.)*.08;
  vec3 broad=vec3(.36,.40,.46)*uAmbient+vec3(.55,.56,.59)*uKey+vec3(.16,.18,.21)*uFill;
  float matte=smoothstep(.42,.92,rough);
  return mix(sum,broad*(.65+.35*smoothstep(-.65,.65,-r.y)),matte*.88);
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
  if(uShape<.5){vec2 q=p/.31;n=normalize(vec3(q,sqrt(max(.0001,1.-dot(q,q)))));}
  float anisotropy=clamp(uBrushed,0.,1.);
  vec2 grainCoord=rotation(uAngle)*p;
  // Bounded directional micro-normal perturbation; avoid pixel-scale noise.
  float ridges=.62*sin(grainCoord.y*245.+sin(grainCoord.x*11.)*.8)+.26*sin(grainCoord.y*121.+grainCoord.x*4.)+.12*sin(grainCoord.y*67.-grainCoord.x*6.);
  float grain=anisotropy*uGrain*(1.-smoothstep(.7,2.4,245./uSize.y));
  n=normalize(n+vec3(rotation(-uAngle)*vec2(0.,ridges*.045*grain),0.));
  vec3 view=vec3(0.,0.,1.);
  vec3 reflected=reflect(-view,n);
  // RGB conductor F0 approximation (not measured spectral eta/k).
  vec3 fresnel=uReflectance+(vec3(1.)-uReflectance)*pow(1.-clamp(n.z,0.,1.),5.);
  vec3 light=filteredStudio(reflected,uRoughness,anisotropy);
  vec3 metal=light*fresnel*uReflection*exp2(uExposure);
  metal*=max(0.,1.+ridges*.095*grain);
  float l=dot(metal,vec3(.2126,.7152,.0722));
  float mapped=pow(clamp(1.-exp(-max(l,0.)),0.,1.),uContrast);
  metal=clamp(metal*mapped/max(l,.00001),0.,1.);
  vec3 outColor=mix(bg,metal,coverage);
  fragColor=vec4(pow(clamp(outColor,0.,1.),vec3(1./2.2)),1.);
}
