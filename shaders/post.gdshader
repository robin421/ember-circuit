// Full-screen grade: saturation / contrast / tint, vignette, desaturation
// during super freezes and chromatic aberration on a decisive KO.
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float saturation = 1.06;
uniform float contrast = 1.05;
uniform vec3 tint = vec3(1.0);
uniform float vignette = 0.30;
uniform float desaturate = 0.0;
uniform float aberration = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = texture(screen_tex, uv).rgb;
	if (aberration > 0.001) {
		vec2 off = (uv - vec2(0.5)) * aberration * 0.014;
		c = vec3(texture(screen_tex, uv + off).r, c.g, texture(screen_tex, uv - off).b);
	}
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(luma), c, saturation * (1.0 - desaturate));
	c = (c - 0.5) * contrast + 0.5;
	c *= tint;
	float d = distance(uv, vec2(0.5));
	c *= 1.0 - vignette * smoothstep(0.32, 0.86, d);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
