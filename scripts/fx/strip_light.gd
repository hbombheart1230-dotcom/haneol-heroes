class_name StripLight
extends RefCounted
## 그림 띠 빛 그리기 (StripLightData, VfxDecals가 부름). 띠 하나에 사각 한 장씩: 빛 번짐(가산 층, 띠 밑)·흰 심(가산 위 층).
## 매 프레임 띠 수만큼만 (점·조각 반복 없음). 띠 사전(s)은 VfxDecals._strips 한 칸 (a·b·w·t·life·reveal·data·level).


static func light_of(s: Dictionary) -> StripLightData:
	var d: SkillVfxData = s.get("data")
	return d.strip_light if d else null


## [보이는 길이, 펴짐 0~1, 남은 수명 0~1].
static func progress(s: Dictionary) -> Vector3:
	var t := float(s["t"])
	var k := minf(t / float(s["reveal"]), 1.0)
	var life := clampf(1.0 - t / float(s["life"]), 0.0, 1.0)
	return Vector3(((s["b"] as Vector2) - (s["a"] as Vector2)).length() * k, k, life)


## 길 양옆 빛 번짐: 붓 번짐 그림을 길이로 늘여 한 장 (끝은 둥글게 넘침).
static func draw_bleed(c: CanvasItem, s: Dictionary, glow_tex: Texture2D) -> void:
	var sl := light_of(s)
	if sl == null or glow_tex == null:
		return
	var al := sl.bleed_alpha(int(s.get("level", 0)))
	if al <= 0.0:
		return
	var p := progress(s)
	var w := float(s["w"]) * sl.bleed_k
	var a: Vector2 = s["a"]
	c.draw_set_transform(a, ((s["b"] as Vector2) - a).angle(), Vector2.ONE)
	c.draw_texture_rect(glow_tex, Rect2(-w * 0.25, -w * 0.5, p.x + w * 0.5, w), false,
		Color(sl.bleed, al * pow(p.z, 0.8)))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 가운데 흰 심: 띠 그림을 가늘게 (띠와 같이 펴짐).
static func draw_core(c: CanvasItem, s: Dictionary) -> void:
	var sl := light_of(s)
	if sl == null:
		return
	var al := sl.core_alpha(int(s.get("level", 0)))
	var tex: Texture2D = s["tex"]
	if al <= 0.0 or tex == null:
		return
	var p := progress(s)
	if p.x < 1.0:
		return
	var w := float(s["w"]) * sl.core_k
	var a: Vector2 = s["a"]
	var tw := float(tex.get_width())
	c.draw_set_transform(a, ((s["b"] as Vector2) - a).angle(), Vector2.ONE)
	c.draw_texture_rect_region(tex, Rect2(0.0, -w * 0.5, p.x, w), Rect2(tw * (1.0 - p.y), 0.0, tw * p.y, tex.get_height()),
		Color(sl.core, al * pow(p.z, sl.core_fade)))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 그을린 길 (먹 그림자 층에 띠 모양 한 장, 띠보다 오래). 반환: 그었는지.
static func scorch(ink: VfxInkShadow, d: SkillVfxData, tex: Texture2D, a: Vector2, b: Vector2, w: float) -> bool:
	var sl := d.strip_light if d else null
	if sl == null or ink == null or sl.scorch.a <= 0.0:
		return false
	ink.add_strip(sl.scorch_tex if sl.scorch_tex else tex, a, b, w * sl.scorch_k, sl.scorch, sl.scorch_time)
	return true
