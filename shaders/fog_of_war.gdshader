shader_type canvas_item;

uniform vec2 rect_pos = vec2(-200.0, -200.0);
uniform vec2 rect_size = vec2(2000.0, 1400.0);

uniform vec2 light_pos_1 = vec2(-2000.0, -2000.0);
uniform vec2 light_pos_2 = vec2(-2000.0, -2000.0);
uniform vec2 light_pos_3 = vec2(-2000.0, -2000.0);
uniform vec2 light_pos_4 = vec2(-2000.0, -2000.0);
uniform vec2 light_pos_5 = vec2(-2000.0, -2000.0);
uniform vec2 light_pos_6 = vec2(-2000.0, -2000.0);
uniform float light_radius_1 = 145.0;
uniform float light_radius_2 = 90.0;
uniform float light_radius_3 = 90.0;
uniform float light_radius_4 = 85.0;
uniform float light_radius_5 = 85.0;
uniform float light_radius_6 = 85.0;

uniform float fog_alpha : hint_range(0.0, 1.0) = 0.0;
uniform vec4 fog_color : source_color = vec4(0.07, 0.09, 0.15, 0.97);
uniform vec4 mist_color : source_color = vec4(0.15, 0.19, 0.28, 0.90);
uniform vec4 rim_glow_color : source_color = vec4(1.0, 0.92, 0.65, 0.35);
uniform float time = 0.0;

void fragment() {
	if (fog_alpha <= 0.001) {
		discard;
	}

	vec2 world_pos = rect_pos + UV * rect_size;

	vec2 diff1 = world_pos - light_pos_1;
	float d1_sq = dot(diff1, diff1);
	float r1_in = light_radius_1 * 0.58;
	float r1_out = light_radius_1 * 1.15;
	float mask1 = smoothstep(r1_in * r1_in, r1_out * r1_out, d1_sq);

	float mask2 = 1.0;
	if (light_pos_2.x > -1500.0) {
		vec2 diff2 = world_pos - light_pos_2;
		float r2_in = light_radius_2 * 0.45;
		mask2 = smoothstep(r2_in * r2_in, light_radius_2 * light_radius_2, dot(diff2, diff2));
	}
	float mask3 = 1.0;
	if (light_pos_3.x > -1500.0) {
		vec2 diff3 = world_pos - light_pos_3;
		float r3_in = light_radius_3 * 0.45;
		mask3 = smoothstep(r3_in * r3_in, light_radius_3 * light_radius_3, dot(diff3, diff3));
	}
	float mask4 = 1.0;
	if (light_pos_4.x > -1500.0) {
		vec2 diff4 = world_pos - light_pos_4;
		float r4_in = light_radius_4 * 0.45;
		mask4 = smoothstep(r4_in * r4_in, light_radius_4 * light_radius_4, dot(diff4, diff4));
	}
	float mask5 = 1.0;
	if (light_pos_5.x > -1500.0) {
		vec2 diff5 = world_pos - light_pos_5;
		float r5_in = light_radius_5 * 0.45;
		mask5 = smoothstep(r5_in * r5_in, light_radius_5 * light_radius_5, dot(diff5, diff5));
	}
	float mask6 = 1.0;
	if (light_pos_6.x > -1500.0) {
		vec2 diff6 = world_pos - light_pos_6;
		float r6_in = light_radius_6 * 0.45;
		mask6 = smoothstep(r6_in * r6_in, light_radius_6 * light_radius_6, dot(diff6, diff6));
	}

	float base_mask = min(min(min(mask1, mask2), min(mask3, mask4)), min(mask5, mask6));

	float n1 = sin(world_pos.x * 0.007 + time * 0.38) * cos(world_pos.y * 0.008 + time * 0.22);
	float n2 = sin(world_pos.x * 0.015 - time * 0.25) * cos(world_pos.y * 0.013 + time * 0.32) * 0.5;
	float mist_cloud = clamp((n1 + n2) * 0.66 + 0.5, 0.0, 1.0);

	float wisp = (mist_cloud - 0.5) * 0.24;
	float final_mask = clamp(base_mask + wisp * base_mask, 0.0, 1.0);

	vec3 mist_rgb = mix(fog_color.rgb, mist_color.rgb, mist_cloud * 0.52);

	float rim1 = 4.0 * mask1 * (1.0 - mask1);
	float rim2 = 4.0 * mask2 * (1.0 - mask2);
	float rim3 = 4.0 * mask3 * (1.0 - mask3);
	float rim4 = 4.0 * mask4 * (1.0 - mask4);
	float rim5 = 4.0 * mask5 * (1.0 - mask5);
	float rim6 = 4.0 * mask6 * (1.0 - mask6);
	float rim_glow = max(max(max(rim1, rim2), max(rim3, rim4)), max(rim5, rim6));

	vec3 final_rgb = mix(mist_rgb, rim_glow_color.rgb, rim_glow * rim_glow_color.a);
	float final_a = final_mask * fog_alpha * fog_color.a;

	COLOR = vec4(final_rgb, final_a);
}
