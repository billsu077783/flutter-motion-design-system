#include <flutter/runtime_effect.glsl>
uniform vec2 uSize;
uniform float uDistance;
uniform float uBlend;
uniform float uRadius;
uniform float uDark;
uniform vec3 uLightBody;
uniform vec3 uDarkBody;
uniform float uRim;
uniform float uFalloff;
uniform float uHighlight;
uniform float uOpacity;
out vec4 fragColor;

float field(vec2 p) {
  float a = length(p - vec2(-uDistance * .5, 0.0)) - uRadius;
  float b = length(p - vec2(uDistance * .5, 0.0)) - uRadius;
  float k = max(uBlend, .0001);
  float h = clamp(.5 + .5 * (b-a)/k, 0.0, 1.0);
  return mix(b,a,h)-k*h*(1.0-h);
}
void main() {
  vec2 p = (FlutterFragCoord().xy-uSize*.5)/uSize.y;
  float d = field(p);
  float aa = 1.2/uSize.y;
  float alpha = 1.0-smoothstep(-aa,aa,d);
  float e = .002;
  vec2 g = vec2(field(p+vec2(e,0))-field(p-vec2(e,0)),
                field(p+vec2(0,e))-field(p-vec2(0,e)));
  vec2 n = g/max(length(g),.00001);
  float rim = exp(-abs(d)*uFalloff);
  float light = max(dot(n,normalize(vec2(-.6,-1.0))),0.0);
  vec3 body = mix(uLightBody,uDarkBody,uDark);
  vec3 color = body + vec3(.24,.39,.42)*rim*light*uRim + vec3(.06,.14,.18)*exp(-length(p+vec2(.08,.1))*5.0)*uHighlight;
  alpha *= uOpacity;
  fragColor = vec4(clamp(color,0.0,1.0)*alpha,alpha);
}
