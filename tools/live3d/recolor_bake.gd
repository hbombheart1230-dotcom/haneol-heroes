extends RefCounted
## 굽기의 다시 칠하기(tools/bake/recolor.gdshader, 굽기 작업 "recolor")를 실시간 3D 텍스처에 미리 구워 넣는다 (pack_model 1단계).
## 셰이더와 같은 식: 선형 색에서 밝기 l = dot(rgb, 0.299/0.587/0.114) × gain → 대비 → 4단 색(c0~c3) 사이 섞기 → mix_amount만큼.
## 셰이더의 텍스처·색은 source_color(sRGB → 선형)이고 결과 ALBEDO도 선형이라, 픽셀을 선형으로 바꿔 셈한 뒤 sRGB로 되돌린다.
## 게임에서 따로 셰이더를 돌리지 않아 비용 0, 굽기 그림과 같은 색.


static func apply(img: Image, cfg: Dictionary) -> void:
	var stops: Array = cfg.get("stops", [])
	var c: Array[Color] = [Color(0.08, 0.1, 0.18), Color(0.42, 0.14, 0.12), Color(0.66, 0.52, 0.29), Color(0.91, 0.86, 0.75)]
	for k in mini(stops.size(), 4):
		c[k] = Color(stops[k])
	for k in 4:
		c[k] = c[k].srgb_to_linear()
	var mix_amount := float(cfg.get("mix", 0.85))
	var contrast := float(cfg.get("contrast", 1.25))
	var gain := float(cfg.get("gain", 1.0))
	for y in img.get_height():
		for x in img.get_width():
			var t := img.get_pixel(x, y).srgb_to_linear()
			var l := (t.r * 0.299 + t.g * 0.587 + t.b * 0.114) * gain
			l = clampf((l - 0.5) * contrast + 0.5, 0.0, 1.0)
			img.set_pixel(x, y, t.lerp(ramp(c, l), mix_amount).linear_to_srgb())


static func ramp(c: Array[Color], l: float) -> Color:
	if l < 0.33:
		return c[0].lerp(c[1], l / 0.33)
	if l < 0.66:
		return c[1].lerp(c[2], (l - 0.33) / 0.33)
	return c[2].lerp(c[3], (l - 0.66) / 0.34)
