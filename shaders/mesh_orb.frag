#version 460 core
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;
uniform float uTime;
uniform float uIntensity;   // 归一化运动强度 0.0 ~ 1.0 (绑定平滑步频)
uniform vec3 uBaseColor;
uniform vec3 uOrbPrimary;
uniform vec3 uOrbSecondary;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec2 center = vec2(0.5, 0.44);
  vec2 p = uv - center;
  p.x *= uSize.x / uSize.y;

  float dist = length(p);
  float angle = atan(p.y, p.x);

  // 随步频强度动态变形的有机流体半径
  float wave = sin(angle * 3.0 + uTime * 1.8) * 0.025 * (0.4 + uIntensity)
             + cos(angle * 5.0 - uTime * 2.4) * 0.015 * uIntensity;
  float deformedDist = dist + wave;

  // 核心呼吸光斑弥散混合
  float orbMask = smoothstep(0.48 + uIntensity * 0.12, 0.02, deformedDist);
  float innerCore = smoothstep(0.24, 0.0, deformedDist);

  // 步频同步声波涟漪环
  float rippleFreq = 18.0 + uIntensity * 14.0;
  float ripple = sin(deformedDist * rippleFreq - uTime * (2.5 + uIntensity * 4.5));
  float rippleMask = smoothstep(0.92, 1.0, ripple) * smoothstep(0.55, 0.12, deformedDist) * (0.15 + 0.35 * uIntensity);

  vec3 color = mix(uBaseColor, uOrbPrimary, orbMask);
  color = mix(color, uOrbSecondary, innerCore + rippleMask);

  fragColor = vec4(color, 1.0);
}
