#include <flutter/runtime_effect.glsl>

uniform vec2  uSize;
uniform float uThreshold;
uniform float uSharpness;
uniform float uBrightness;
uniform sampler2D uTexture;

out vec4 fragColor;

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec4 color = texture(uTexture, uv);

  // Luminance - human eye weighted grayscale
  float lum = dot(color.rgb, vec3(0.299, 0.587, 0.114));

  // Soft thresholding via smoothstep
  float halfBand = 1.0 / uSharpness;
  float binary = smoothstep(
    uThreshold - halfBand,
    uThreshold + halfBand,
    lum + uBrightness
  );

  fragColor = vec4(vec3(binary), color.a);
}
