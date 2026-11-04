#version 300 es
precision highp float;

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;

uniform sampler2D tex;

void main() {
    vec4 color = texture(tex, v_texcoord);
    color.rgb = pow(color.rgb, vec3(1.0 / 1.20));
    fragColor = color;
}
