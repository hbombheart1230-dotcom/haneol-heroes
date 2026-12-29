// 그 자리의 무대 바닥이 화면에 보이는 색 (BrokenGroundFx._floor가 값을 싣는다): 광개토의 땅 그림들이 같이 쓴다. noise_tex는 부르는 쪽에.
uniform sampler2D floor_tex : repeat_enable, filter_linear;
uniform bool has_floor = false;
uniform bool graded = false;  // 무대에 색 보정 재질이 있다: floor_grade는 COLOR(이미 그림이 곱해진 값)에 그림을 또 곱하므로 여기서도 두 번
uniform vec2 floor_at = vec2(0.0);      // 땅 가운데의 UV
uniform vec2 floor_step = vec2(0.001);  // 1px의 UV
uniform vec4 floor_tint : source_color = vec4(1.0);
uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform float detail_strength = 0.0;
uniform vec2 map_px = vec2(1.0);
uniform float detail_px = 512.0;
uniform float value_mult = 1.0;
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float pivot = 0.3;
uniform vec4 shadow_tint : source_color = vec4(1.0);
uniform vec4 light_tint : source_color = vec4(1.0);
uniform float tint_mix = 0.0;
uniform float tint_split = 0.3;
uniform sampler2D over_tex : filter_linear;  // 무대가 바닥 위에 덮는 어둠 (StageLook.overlay_texture)
uniform float over = 0.0;
uniform vec2 over_at = vec2(0.0);
uniform vec2 over_step = vec2(0.001);
const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 ground(vec2 p) {
	vec3 c = has_floor ? texture(floor_tex, floor_at + p * floor_step).rgb * floor_tint.rgb : floor_tint.rgb * (0.85 + 0.3 * texture(noise_tex, p / 120.0).r);
	if (graded) {
		c *= texture(floor_tex, floor_at + p * floor_step).rgb;
	}
	if (detail_strength > 0.0) {  // 무대의 결: 빠지면 대비 때문에 판만 하얗게 뜬다
		c *= 1.0 + (texture(detail_tex, (floor_at + p * floor_step) * map_px / detail_px).r - 0.5) * 2.0 * detail_strength;
	}
	c = mix(vec3(dot(c, LUMA)), c, saturation) * value_mult;
	c = max((c - pivot) * contrast + pivot, vec3(0.0));
	float y = dot(c, LUMA);
	vec3 tint = mix(shadow_tint.rgb, light_tint.rgb, smoothstep(tint_split * 0.4, tint_split * 1.8, y));
	c = mix(c, tint * (y / max(dot(tint, LUMA), 0.02)), tint_mix);
	if (over > 0.0) {
		vec4 dark = texture(over_tex, over_at + p * over_step);
		c = mix(min(c, vec3(1.0)), dark.rgb, dark.a * over);
	}
	return c;
}
