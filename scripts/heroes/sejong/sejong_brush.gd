class_name SejongBrush
extends RefCounted
## 세종 유성 사임당식 (12-20, 범위 = 유성만): 하늘에서 떨어지는 별이 한 장으로 '뿅' 뜨지 않고 먹빛에서 0.24초에 스며 나오며,
## 닿는 순간 터짐 그림은 사임당 칠함 값(stroke_reveal.tres paint "sejong_meteor")으로 바깥으로 그어진다. 그림만 — 판정·피해·박자 그대로.
## 다른 세종 조각(정음진·성좌진·해시계·평타)은 예전 값 그대로 (영웅 열쇠 "sejong"을 쓰지 않는다).

const KEY := "sejong_meteor"
const DRAW := 0.24
const INK := Color(0.06, 0.05, 0.08, 0.0)
## 유성 터짐 그림의 들인 사본 (원본 → 사본). 판이 바뀌면 StrokeReveal.register가 내보내니 다시 들인다.
static var _art: Dictionary = {}


## 유성 터짐 그림 d를 "sejong_meteor" 칠함 값으로 칠할 사본 (열쇠가 없으면 d 그대로).
static func meteor_art(d: SkillVfxData) -> SkillVfxData:
	if d == null or not StrokeReveal.data().paint.has(KEY):
		return d
	var c: SkillVfxData = _art.get(d.get_instance_id())
	if c == null:
		c = d.duplicate() as SkillVfxData
		_art[d.get_instance_id()] = c
	if StrokeReveal.hero_of(c) != KEY:
		StrokeReveal.adopt(c, KEY)
	return c


## 하늘에서 떨어지는 별 그림 (FxLayer.add_fall 기록): 0.24초 동안 칠함 곡선으로 먹빛 → 제 색, 0.6 → 1 크기로 스며 나온다
## (공용 FxLayer는 그대로, 기록의 색·크기만 tween). fx = 그 FxLayer (tween 주인). 반환: rec 그대로.
## draw = 스며 나오는 초 (작은 별은 짧게: 짧은 낙하 내내 먹빛이면 안 보인다, 36).
static func fall_in(fx: Node, rec: Dictionary, draw := DRAW) -> Dictionary:
	if fx == null or rec.is_empty() or not fx.is_inside_tree():
		return rec
	var base: Color = rec.get("color", Color.WHITE)
	var size := float(rec.get("size", 0.0))
	rec["base_color"] = base  # 다 스민 뒤 색·크기 (시험·읽는 쪽)
	rec["base_size"] = size
	var dur := minf(draw, float(rec.get("dur", draw)))
	var paint := func(k: float) -> void:
		var e := StrokeReveal.ease_out(k)
		rec["color"] = INK.lerp(base, e) if k < 1.0 else base  # 먹 → 색 (빛은 닿는 순간 터짐 그림이 맡음)
		rec["size"] = size * lerpf(0.6, 1.0, e)
	paint.call(0.0)
	fx.create_tween().tween_method(paint, 0.0, 1.0, dur)
	return rec
