#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uHalfWidth;
uniform float uHalfHeight;
uniform float uRadius;
uniform float uHeight;
uniform float uIor;
uniform float uRoughness;
uniform float uRefraction;
uniform float uSpecular;
uniform vec3 uAbsorption;
uniform float uRoute;
uniform float uCorner;
uniform float uBodyDepth;
uniform float uSoftHighlight;
uniform float uInternalBend;
// 1.0 is the previous local normalization. .32 maps the button-height
// viewport back to the C2 reference viewport scale.
uniform float uOpticalScale;
// 0 preserves E03/F01, 1 preserves rejected F02, 2 selects radial dome.
uniform float uRoundedCrown;
uniform sampler2D uScene;
out vec4 fragColor;

// Component-local rounded rectangle SDF. C2 optical functions below retain
// their original coefficients; only geometry and compositing differ.
float field(vec2 p) {
  vec2 q=abs(p)-vec2(uHalfWidth,uHalfHeight)+uCorner;
  return length(max(q,0.))+min(max(q.x,q.y),0.)-uCorner;
}
// C: steep but bounded contact curvature, high contrast angular studio,
// two-interface transmission with an explicit exit-reflection budget.
// Radial gauge of the *actual* rounded rectangle. The boundary along
// each ray is the intersection with a straight side or corner circle.
// Unlike multiplying the F01 height by a masked shoulder, a single
// monotone cap of this convex gauge introduces no internal valleys.
float radialGauge(vec2 p) {
  vec2 q=abs(p);
  float l=length(q);
  if(l<.000001)return 0.;
  vec2 dir=q/l;
  vec2 h=max(vec2(uHalfWidth,uHalfHeight),vec2(.001));
  float r=clamp(uCorner,0.,min(h.x,h.y));
  vec2 sides=h/max(dir,vec2(.000001));
  float boundary=min(sides.x,sides.y);
  if(r>.000001) {
    bool straightX=sides.x<=sides.y && sides.x*dir.y<=h.y-r;
    bool straightY=sides.y<=sides.x && sides.y*dir.x<=h.x-r;
    if(!straightX&&!straightY){
      vec2 c=h-vec2(r);
      float along=dot(c,dir);
      float discriminant=max(0.,along*along-dot(c,c)+r*r);
      boundary=along+sqrt(discriminant);
    }
  }
  return l/max(boundary,.000001);
}
float heightAt(vec2 p) {
  if(uRoundedCrown>1.5){
    // The whole surface is derived from a single gauge, not a blend of
    // nearest-edge and axial slopes. Preserve the C2 height response and
    // center thickness; silhouette/AA still use the exact SDF.
    float depth=max(0.,1.-radialGauge(p))*min(uHalfWidth,uHalfHeight)*
      uOpticalScale/max(.001,uRadius);
    float t=1.-exp(-2.1*depth);
    return (uHeight/uOpticalScale)*(sqrt(.006+1.994*t-t*t)-sqrt(.006))/(1.-sqrt(.006));
  }
  float localDepth=max(0.,-field(p));
  // Keep the rounded-rectangle silhouette and edge distance. Blend toward
  // a differentiable broad cap inside, not a saturated nearest-edge plateau.
  if(uOpticalScale<.99) {
    vec2 q=clamp(p/max(vec2(uHalfWidth,uHalfHeight),vec2(.001)),vec2(-1.),vec2(1.));
    float broad=min(uHalfWidth,uHalfHeight)*(1.-q.x*q.x)*(1.-q.y*q.y);
    localDepth=mix(localDepth,broad,smoothstep(.06,.28,localDepth));
  }
  float depth=localDepth*uOpticalScale/max(.001,uRadius);
  float t=1.-exp(-2.1*depth);
  float z=(uHeight/uOpticalScale)*(sqrt(.006+1.994*t-t*t)-sqrt(.006))/(1.-sqrt(.006));
  if(uRoundedCrown>.5) {
    // A capsule's nearest-edge field is nearly invariant along its long
    // axis. Add a smooth, bounded axial crown while retaining the original
    // contact geometry and peak height. Use the short-axis length as the
    // curvature scale rather than stretching the dome with the component.
    bool horizontal=uHalfWidth>=uHalfHeight;
    float axial=horizontal?p.x:p.y;
    float shortRadius=max(.001,min(uHalfWidth,uHalfHeight));
    float longRadius=max(uHalfWidth,uHalfHeight);
    // Fade out for nearly square surfaces, which already have biaxial
    // curvature. The Gaussian shoulder has zero slope on the centerline.
    float aspect=longRadius/shortRadius;
    float strength=.46*smoothstep(1.05,2.2,aspect);
    float shoulder=1.-exp(-pow(axial/(shortRadius*1.35),2.));
    float edgeDepth=max(0.,-field(p))*uOpticalScale;
    // Guard the C2 contact band. All coefficients of the optical model,
    // material presets and silhouette remain identical.
    float body=smoothstep(.024,.085,edgeDepth);
    z*=1.-strength*shoulder*body;
  }
  return z;
}
vec3 scene(vec2 uv) {
  return pow(max(texture(uScene,clamp(uv,vec2(.001),vec2(.999))).rgb,vec3(0.)),vec3(2.2));
}
float panel(vec2 p,vec2 center,vec2 extent,float softness) {
  vec2 q=abs(p-center)-extent;
  float d=length(max(q,0.))+min(max(q.x,q.y),0.);
  return 1.-smoothstep(-softness,softness,d);
}
vec3 studio(vec3 r) {
  // Directional environment, including a dark horizon and two bright panels.
  // The z coordinate distinguishes the steep outer edge from the top face.
  vec2 uv=r.xy/(1.+abs(r.z)*.40);
  float a=mix(.009,.105,uRoughness);
  float sky=smoothstep(-.15,.45,-r.y);
  vec3 color=mix(vec3(.008,.013,.025),vec3(.50,.68,.96),sky);
  color*=mix(.26,1.,smoothstep(-.85,.3,r.z));
  float key=panel(uv,vec2(-.20,-.38),vec2(.38,.105),a);
  float fill=panel(uv,vec2(.08,.60),vec2(.48,.075),a*.7);
  return color+vec3(8.8,9.3,10.)*key+vec3(3.2,4.5,6.4)*fill;
}
// Rounded studio source for the interior only. The accepted C contact
// reflection remains exactly the original angular studio.
vec3 bodyStudio(vec3 r) {
  vec2 uv=r.xy/(1.+abs(r.z)*.40);
  float softness=mix(.022,.12,uRoughness);
  vec2 q=abs(uv-vec2(-.20,-.38))-vec2(.30,.065);
  float sd=length(max(q,0.))+min(max(q.x,q.y),0.)-.045;
  float key=1.-smoothstep(-softness,softness,sd);
  float secondary=exp(-pow((uv.x-.08)/.48,2.)-pow((uv.y-.60)/(.085+uRoughness*.10),2.));
  float sky=smoothstep(-.15,.45,-r.y);
  vec3 color=mix(vec3(.008,.013,.025),vec3(.50,.68,.96),sky);
  color*=mix(.26,1.,smoothstep(-.85,.3,r.z));
  return color+vec3(8.8,9.3,10.)*key+vec3(3.2,4.5,6.4)*secondary;
}
float fresnel(float cosine,float ior) {
  float f0=pow((ior-1.)/(ior+1.),2.);
  return f0+(1.-f0)*pow(1.-clamp(cosine,0.,1.),5.);
}
void main() {
  vec2 uv=FlutterFragCoord().xy/uSize;
  vec2 p=(FlutterFragCoord().xy-uSize*.5)/uSize.y;
  float d=field(p), aa=1.15/uSize.y;
  float alpha=1.-smoothstep(-aa,aa,d);
  if(alpha<=.0001) {
    fragColor=vec4(0.);
    return;
  }
  float e=max(.003/uOpticalScale,1.25/uSize.y);
  float z=heightAt(p);
  // Wider central differences reduce the discontinuity at the fusion neck.
  vec2 g=vec2(heightAt(p+vec2(e,0.))-heightAt(p-vec2(e,0.)),
              heightAt(p+vec2(0.,e))-heightAt(p-vec2(0.,e)))/(2.*e);
  vec3 n=normalize(vec3(-g,1.)), v=vec3(0.,0.,1.);
  vec3 ray=refract(-v,n,1./uIor);
  float thickness=max(.006/uOpticalScale,z);
  // Keep absorption in reference optical units, bend in local UV units.
  float path=thickness*uOpticalScale/max(.18,abs(ray.z));
  vec3 exitRay=refract(ray,vec3(0.,0.,1.),uIor);
  bool tir=dot(exitRay,exitRay)<.00001;
  vec2 bend=ray.xy/max(.18,abs(ray.z))*thickness;
  if(!tir) bend+=exitRay.xy/max(.18,abs(exitRay.z))*(.055/uOpticalScale);
  vec2 offset=bend*vec2(uSize.y/uSize.x,1.)*uRefraction;
  vec3 absorb=exp(-uAbsorption*path*7.0);
  vec3 through=scene(uv+offset)*absorb;
  float fTop=fresnel(n.z,uIor);
  float fExit=tir?1.:fresnel(abs(ray.z),uIor);
  float topWeight=clamp(fTop*uSpecular,0.,1.);
  float bottomWeight=clamp(fExit*uSpecular,0.,1.);
  vec3 topReflection=studio(reflect(-v,n));
  vec3 bottomReflection=studio(reflect(ray,vec3(0.,0.,1.)))*absorb;
  // A bounded artistic contact belt strengthens the dark optical boundary.
  // It uses normal slope, depth and directional light, not a flat outline.
  float slope=length(n.xy);
  float contact=exp(-max(0.,-d)*uOpticalScale*55.)*smoothstep(.40,.93,slope);
  float lower=smoothstep(-.45,.65,n.y);
  float belt=clamp(contact*(.16+.46*lower)*uSpecular,0.,.72);
  vec3 result=mix(through,bottomReflection,bottomWeight);
  result=mix(result,topReflection,topWeight);
  result*=1.-belt;
  // Secondary return glint, an explicit artistic approximation rather than
  // an internal-bounce solver. Keep it directional and narrow.
  float depth=max(-d,0.)*uOpticalScale;
  float band=exp(-pow((depth-.010)/(.004+uRoughness*.014),2.));
  float side=pow(max(dot(n.xy,normalize(vec2(.24,1.))),0.),2.);
  result+=vec3(.46,.68,.94)*band*side*slope*uSpecular*.65;
  // Protect the accepted rim and contact belt. Tuning is exactly zero
  // within the first .024 viewport-height units inside the silhouette.
  float interior=smoothstep(.024,.085,depth);
  float cap=clamp(z*uOpticalScale/max(uHeight,.001),0.,1.);
  // Variable optical path through the liquid body: retain transparent water,
  // deepen absorption for colored liquids as the body becomes thicker.
  float bodyPath=path*(1.+uBodyDepth*(.32+.70*cap));
  vec3 bodyAbsorb=exp(-uAbsorption*bodyPath*7.);
  // A bounded extra internal path approximation; no displacement when
  // refraction is disabled. No true caustic or multiple-bounce solver.
  vec2 bodyOffset=offset*(1.+uInternalBend*(.28+.48*cap));
  vec3 bodyThrough=scene(uv+bodyOffset)*bodyAbsorb;
  vec3 roundedTop=bodyStudio(reflect(-v,n));
  vec3 bodyTop=mix(topReflection,roundedTop,uSoftHighlight);
  vec3 bodyBottom=mix(studio(reflect(ray,vec3(0.,0.,1.))),bodyStudio(reflect(ray,vec3(0.,0.,1.))),uSoftHighlight)*bodyAbsorb;
  vec3 tuned=mix(bodyThrough,bodyBottom,bottomWeight);
  tuned=mix(tuned,bodyTop,topWeight);
  // Preserve baseline directional shading, with a broad, bounded transmission
  // modulation from the lower cap. This is artistic transmitted light shaping.
  float lightShape=clamp(.85+.30*smoothstep(-.55,.65,n.y),0.,1.2);
  tuned*=mix(1.,lightShape,uBodyDepth);
  tuned*=1.-belt;
  tuned+=vec3(.46,.68,.94)*band*side*slope*uSpecular*.65;
  // Neutral controls preserve C exactly, including the original edge.
  float tuningEnabled=step(.000001,max(uBodyDepth,max(uSoftHighlight,uInternalBend)));
  result=mix(result,tuned,interior*tuningEnabled);
  // uRoute remains the same base uniform ABI as the original A/B painter.
  result=mix(through,result,clamp(uRoute-1.,0.,1.));
  fragColor=vec4(pow(clamp(result,0.,1.),vec3(1./2.2))*alpha,alpha);
}
