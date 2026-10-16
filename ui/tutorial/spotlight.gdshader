shader_type canvas_item;
// Dims everything except a soft circle. Coordinates are viewport units, matching the canvas.

uniform vec2 center = vec2(540.0, 1330.0);
uniform float radius = 220.0;
uniform float softness = 16.0;
uniform float dim = 0.72;
uniform vec2 rect_size = vec2(1080.0, 1920.0);

void fragment() {
	vec2 p = UV * rect_size;
	float inside = 1.0 - smoothstep(radius - softness, radius, distance(p, center));
	COLOR = vec4(0.0, 0.0, 0.0, dim * (1.0 - inside));
}
