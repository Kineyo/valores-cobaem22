shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float cell_size = 32.0;
uniform float pixel_step = 4.0;
uniform vec2 screen_size = vec2(800.0, 450.0);
uniform bool reverse = false;
uniform vec4 color : source_color = vec4(0.07, 0.06, 0.13, 1.0);

void fragment() {
	vec2 frag = UV * screen_size;
	vec2 local_px = floor(mod(frag, cell_size) / pixel_step) * pixel_step + pixel_step * 0.5;
	vec2 local = local_px / cell_size - 0.5;
	float diamond = abs(local.x) + abs(local.y);

	vec2 cell_center = (floor(frag / cell_size) + 0.5) * cell_size / screen_size;
	float sweep = clamp(cell_center.x * 0.75 + cell_center.y * 0.25, 0.0, 1.0);
	if (reverse) {
		sweep = 1.0 - sweep;
	}

	float t = clamp(progress * 2.1 - sweep, 0.0, 1.05);
	if (diamond >= t) {
		discard;
	}
	COLOR = color;
}
