class_name SejongBrush
extends RefCounted
## 세종 붓 선 사임당식 (12-20 사용자 승인): 한 번에 다 뜨던 FxLayer 붓 획(성좌진 별 선·남는 별자리 선)을 사임당 칼질 띠로 —
## 먹 밑칠이 앞서 0.24초 칠함 곡선(1-(1-k)²)으로 그어지고, 그 위 금빛 띠(SwingStripData sj_swing)가 그어져 다 그은 순간
## 가장 굵고 진하며(빛은 그때), 꼬리부터 갉아져 마른다. 그림만 — 판정·피해·박자는 부르는 기술 그대로.

const SWING := preload("res://data/vfx/skill/sj_new/sj_swing.tres")
## 먹 밑칠: 띠보다 넓게, 옅은 먹 (금빛 선이 밝은 바닥에 묻히지 않게), 띠보다 앞서 다 그어지는 몫.
const INK_W := 1.35
const INK := Color(0.06, 0.05, 0.08, 0.6)
const INK_LEAD := 0.75
## 미리 그어 둔 선 (link_ahead → link가 다시 긋지 않게): 열쇠 → true. 넘치면 비운다 (그만둔 별자리 몫).
const AHEAD_MAX := 64
static var _ahead: Dictionary = {}


## a→b 붓 선 하나 (data = 띠 그림·빛 SkillVfxData, w = 폭 px). hold ≥ 0이면 다 그은 뒤 그만큼 머묾. 반환: 그었는지 (시험).
static func line(data: SkillVfxData, a: Vector2, b: Vector2, w: float, level: int = 0, hold: float = -1.0) -> bool:
	var fb := Feedback.instance
	if fb == null or fb.decals == null or data == null or a.distance_squared_to(b) < 1.0:
		return false
	var tex := data.strip_at(0.0)
	if tex == null:
		return false
	var sw: SwingStripData = SWING
	if hold >= 0.0:
		sw = SWING.duplicate() as SwingStripData
		sw.hold = hold
	var ww := w * (data.strip_light.band_k(level) if data.strip_light else 1.0)
	Feedback.vfx_ink_strip(tex, a, b, ww * INK_W, INK, sw.life(), sw.draw * INK_LEAD)  # 먹 먼저
	fb.decals.swing(tex, a, b, ww, data.bright_for(level), sw, data)  # 색 → 빛 (StripLight 흰 심은 띠 위)
	return true


## 성좌진 별 잇기 (ConstellationSkill.link): 미리 그어 둔 선이면 넘어가고, 아니면 지금 긋는다. 반환: 지금 그었는지.
static func link(skill: ConstellationSkill, a: Vector2, b: Vector2) -> bool:
	if skill == null or skill.link_light == null:
		return false
	if _ahead.erase(_key(a, b)):
		return false
	return line(skill.link_light.link, a, b, skill.link_light.link_width, skill.vfx_level)


## 다음 별 선을 맞기 draw초 전부터 그어, 별이 박히는 순간(wait초 뒤) 가장 진하게 (StarChainRun). 반환: 예약했는지.
static func link_ahead(skill: ConstellationSkill, host: Node, a: Vector2, b: Vector2, wait: float) -> bool:
	if skill == null or skill.link_light == null or host == null:
		return false
	var lead := SWING.draw * SWING.peak_at
	if wait < lead:
		return false  # 별 사이가 짧으면 박힐 때 긋는다
	var data := skill.link_light.link
	var w := skill.link_light.link_width
	var lv := skill.vfx_level
	if TickDelay.after(host, wait - lead, func() -> void: line(data, a, b, w, lv)) == null:
		return false
	if _ahead.size() >= AHEAD_MAX:
		_ahead.clear()
	_ahead[_key(a, b)] = true
	return true


## 하늘에서 떨어지는 별 그림 (FxLayer.add_fall 기록)이 한 장으로 '뿅' 뜨지 않게: 0.24초 동안 칠함 곡선으로 먹빛 → 제 색,
## 0.6 → 1 크기로 스며 나온다 (공용 FxLayer는 그대로, 기록의 색·크기만 tween). fx = 그 FxLayer (tween 주인). 반환: rec 그대로.
static func fall_in(fx: Node, rec: Dictionary) -> Dictionary:
	if fx == null or rec.is_empty() or not fx.is_inside_tree():
		return rec
	var base: Color = rec.get("color", Color.WHITE)
	var size := float(rec.get("size", 0.0))
	rec["base_color"] = base  # 다 스민 뒤 색·크기 (시험·읽는 쪽)
	rec["base_size"] = size
	var ink := Color(INK.r, INK.g, INK.b, 0.0)
	var dur := minf(SWING.draw, float(rec.get("dur", SWING.draw)))
	var paint := func(k: float) -> void:
		var e := StrokeReveal.ease_out(k)
		rec["color"] = ink.lerp(base, e) if k < 1.0 else base  # 먹 → 색 (빛은 맞는 순간 터짐 그림이 맡음)
		rec["size"] = size * lerpf(0.6, 1.0, e)
	paint.call(0.0)
	fx.create_tween().tween_method(paint, 0.0, 1.0, dur)
	return rec


static func _key(a: Vector2, b: Vector2) -> String:
	return "%d,%d>%d,%d" % [roundi(a.x), roundi(a.y), roundi(b.x), roundi(b.y)]
