// Fighter sprite: stage ambient, two-sided rim light from the baked rim mask
// (R = sprite edges facing +x, G = edges facing -x) and a hit flash.
shader_type canvas_item;

uniform sampler2D rim_mask : filter_linear_mipmap, repeat_disable;
uniform float has_mask = 0.0;
uniform float facing = 1.0;
uniform vec3 ambient = vec3(1.0);
uniform vec3 rim_left = vec3(0.0);
uniform vec3 rim_right = vec3(0.0);
uniform vec4 flash = vec4(1.0, 1.0, 1.0, 0.0);

void fragment() {
	vec4 base = COLOR;
	vec2 m = texture(rim_mask, UV).rg * has_mask;
	float right_edge = facing > 0.0 ? m.r : m.g;
	float left_edge = facing > 0.0 ? m.g : m.r;
	vec3 lit = base.rgb * ambient + (rim_right * right_edge + rim_left * left_edge) * base.a;
	COLOR = vec4(mix(lit, flash.rgb, flash.a), base.a);
}
