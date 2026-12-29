extends RefCounted
## 화면 글마다 크기(px → dp)와 바탕과의 밝기 대비를 한 줄(tsv)로 적는다 (글자 가독성 훑기 12-29, 촬영 tools/shots/menu_sweep.gd가 부른다).
## dp는 가장 좁은 폰으로 셈: 720 폭 = 360dp. 폴드 안쪽(1153 폭)은 약 750dp, 태블릿(960)은 약 600dp.

const DP := {720: 360.0, 1153: 750.0, 960: 600.0}
const HEAD := "lang\tsize\tscreen\towner\ttext\tpx\tdp\tcontrast\tx\ty\tw\troom"


static func dp(px: float, view_w: int) -> float:
	return px * float(DP.get(view_w, view_w * 0.5)) / view_w


static func rows(log: Array[Dictionary], img: Image, lang: String, size_name: String, id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for e in log:
		if e["kind"] != "text" or float(e["base"]) <= 0.5:
			continue
		var r: Rect2 = e["rect"]
		var who: Script = e["owner"].get_script()
		out.append("\t".join([lang, size_name, id, who.resource_path.get_file() if who else "?", String(e["text"]).replace("\n", " "),
			str(e["px"]), "%.1f" % dp(e["px"], img.get_width()), "%.1f" % contrast(e["ink"], behind(img, r)),
			str(roundi(r.position.x)), str(roundi(r.position.y)), str(roundi(r.size.x)), str(roundi(e["width"]))]))
	return out


## 글 자리 둘레 띠의 가운데값 색 (글자 획을 피해 바탕만).
static func behind(img: Image, r: Rect2) -> Color:
	var got: Array[Color] = []
	var g := r.grow(8.0)
	for k in 24:
		var x := lerpf(g.position.x, g.end.x, k / 23.0)
		for y: float in [g.position.y, g.end.y]:
			if x >= 0.0 and y >= 0.0 and x < img.get_width() and y < img.get_height():
				got.append(img.get_pixel(int(x), int(y)))
	if got.is_empty():
		return Color.BLACK
	got.sort_custom(func(a: Color, b: Color) -> bool: return a.get_luminance() < b.get_luminance())
	return got[got.size() / 2]


## WCAG 밝기 대비 (글자 색은 투명도만큼 바탕과 섞어서).
static func contrast(ink: Color, bg: Color) -> float:
	var a := _lum(bg.lerp(Color(ink, 1.0), ink.a))
	var b := _lum(bg)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


static func _lum(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b
