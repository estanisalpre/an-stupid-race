shader_type canvas_item;
// Fullscreen overlay: darkens + warps the screen edges outward as speed
// climbs, easing back to nothing below the threshold. See DebugHUD.gd,
// which drives `intensity` (0.0-1.0) from the vehicle's current km/h.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = SCREEN_UV - vec2(0.5);
	float dist = length(centered);

	vec2 warped_uv = SCREEN_UV + centered * dist * intensity * 0.15;
	vec4 scene = texture(screen_tex, clamp(warped_uv, vec2(0.0), vec2(1.0)));

	float vignette = smoothstep(0.3, 0.9, dist) * intensity * 0.6;
	COLOR = mix(scene, vec4(0.0, 0.0, 0.0, 1.0), vignette);
}
