class_name GwBolt
extends RefCounted
## 광개토 낙뢰 사임당식 (12-21 사용자 '그림은 그대로 두고 효과만 사임당식으로'): 벼락 그림(20.18 줄기 마디·색·굵기·땅 그림·판정)은
## 그대로, 나타나고 사라지는 방식만 바꾼다.
## - 하늘 줄기: 맞기 draw_on초 앞서 위 → 아래로 그어져 (1-(1-k)², 먹 → 제 색 → 빛 심지) 맞는 순간 땅에 닿아 가장 진하다.
##   그 뒤 꼬리(위)부터 마르며 굵기 1.0 → grow. 줄기 기록은 FxLayer.add_bolt 그대로 (공용 코드 고침 없음, 기록 값만 tween).
## - 땅 그림: 사본을 낙뢰 전용 칠함 열쇠 "gwanggaeto_bolt"로 StrokeReveal.adopt (세종 유성 SejongBrush.meteor_art와 같은 길).
##   사본은 줄기를 빼 두고 (줄기는 위에서 앞서 그었으므로) 맞은 자리에서 바깥으로 그어진다. 다른 광개토 조각은 예전 값 그대로.

const KEY := "gwanggaeto_bolt"
const INK := Color(0.05, 0.04, 0.03, 1.0)
## 앞서 긋기 가장 짧은 시간 (첫 벼락처럼 맞기까지 틈이 없을 때).
const MIN_DRAW := 0.08
## 마를 때 꼬리(위)에서 갉아 먹는 몫 (수명 끝에 줄기 길이의 이만큼).
const DRY_SHARE := 0.6
## 땅 그림 사본 (원본 → 사본). 판이 바뀌면 StrokeReveal.register가 내보내니 다시 들인다.
static var _art: Dictionary = {}


## 낙뢰 칠함 값이 있는가 (없으면 20.18 그대로).
static func on() -> bool:
	return StrokeReveal.enabled and StrokeReveal.data().paint.has(KEY)


static func paint() -> Dictionary:
	var p: Variant = StrokeReveal.data().paint.get(KEY)
	return p if p is Dictionary else {}


static func draw_on() -> float:
	return float(paint().get("draw_on", 0.24))


static func grow() -> float:
	return float(paint().get("grow", 1.35))


## 맞기 delay초 전에 줄기를 긋기 시작할 때: [시작 시각, 긋는 시간]. 틈이 짧으면 MIN_DRAW로 (맞는 순간보다 조금 늦게 닿음).
static func lead(delay: float) -> Vector2:
	var d := clampf(delay, MIN_DRAW, draw_on())
	return Vector2(maxf(delay - d, 0.0), d)


## 땅 그림 d를 낙뢰 칠함 값으로 칠할 사본 (줄기 없음). 열쇠가 없으면 d 그대로.
static func ground_art(d: SkillVfxData) -> SkillVfxData:
	if d == null or not on():
		return d
	var c: SkillVfxData = _art.get(d.get_instance_id())
	if c == null:
		c = d.duplicate() as SkillVfxData
		c.bolt_segments = 0  # 줄기는 GwBolt.line이 앞서 긋는다
		c.paint_sweep = 1.0  # 맞은 자리에서 바깥으로 그어진다 (세종 유성 터짐과 같은 결) — 먹 그림자도 함께 칠해져
		c.paint_out = true  # 그림보다 먼저 검은 얼룩으로 뜨지 않는다 (astra 12-21)
		c.paint_from = 0.12
		_art[d.get_instance_id()] = c
	if StrokeReveal.hero_of(c) != KEY:
		StrokeReveal.adopt(c, KEY)
	return c


## 하늘 줄기 (20.18 SkillContext.impact의 줄기와 같은 값): draw초 동안 위 → 아래로 그어진다. 반환: 줄기 기록 (없으면 빈 사전).
static func line(ctx: SkillContext, v: SkillVfxData, at: Vector2, draw: float) -> Dictionary:
	if ctx == null or ctx.fx == null or v == null or not v.has_bolt() or ctx.skill == null:
		return {}
	if not GrowthStep.on(v.bolt_from_stage, ctx.skill.vfx_level) or not ctx.fx.is_inside_tree():
		return {}
	var bs := LookDecor.bolt_style(v)  # 기술 모습 성장: 색·먹 그림자 (20.18 그대로)
	var top := at + Vector2(0, -v.bolt_height)
	ctx.fx.add_bolt(top, at, v.bolt_width, v.bolt_time, bs[0], v.bolt_segments, v.bolt_jitter,
		SkillCtxFx.bolt_alpha(ctx, v), bs[1], bs[2])
	var rec: Dictionary = ctx.fx._fx.back()  # 방금 넣은 줄기 기록 (add_bolt는 상한으로 앞을 빼지 않는다)
	descend(ctx.fx, rec, draw)
	SkillCtxFx.accent_arc(ctx, v, top, at, v.bolt_width, v.bolt_time)
	return rec


## 줄기 기록 rec를 draw초에 위 → 아래로 긋고, 그 뒤 수명(rec.dur) 동안 꼬리부터 마르며 부푼다.
## 반환: 그 tween (시험이 custom_step으로 돌린다, 없으면 null).
static func descend(fx: Node, rec: Dictionary, draw: float) -> Tween:
	if fx == null or rec.is_empty() or not fx.is_inside_tree():
		return null
	var full: PackedVector2Array = rec["pts"]
	var base: Color = rec["color"]
	var w := float(rec["w"])
	var a := float(rec["a"])
	var sh: Color = rec.get("sh", Color(0, 0, 0, 0))
	var life := float(rec["dur"])
	var g := grow()
	var step := func(tt: float) -> void:
		if tt < draw:  # 그어짐: 먹 → 제 색, 빛 심지는 닿을 때 가장 밝게
			var e := StrokeReveal.ease_out(tt / draw)
			rec["t"] = 0.0
			rec["pts"] = cut(full, 0.0, e)
			rec["color"] = Color(INK.lerp(base, e), base.a)
			rec["a"] = a * lerpf(0.6, 1.0, e)  # 내려오는 붓끝이 어려움 바닥에서도 읽히게 (astra 12-21)
			rec["sh"] = Color(sh, sh.a * e)
			return
		var q := clampf((tt - draw) / life, 0.0, 1.0)  # 마름: 꼬리(위)부터 갉아지며 부푼다
		rec["t"] = minf(tt - draw, life * 0.999)
		rec["pts"] = cut(full, DRY_SHARE * q * q, 1.0)
		rec["color"] = base
		rec["a"] = a
		rec["sh"] = sh
		rec["w"] = w * lerpf(1.0, g, StrokeReveal.ease_out(q))
	step.call(0.0)
	var tw := fx.create_tween()
	tw.tween_method(step, 0.0, draw + life, draw + life)
	return tw


## 꺾은선 pts의 길이 몫 s~e 부분 (0 = 첫 점). 순수 (시험).
static func cut(pts: PackedVector2Array, s: float, e: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 2:
		return pts
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i].distance_to(pts[i - 1])
	var from := clampf(s, 0.0, 1.0) * total
	var to := maxf(clampf(e, 0.0, 1.0) * total, from + 0.001)
	var run := 0.0
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var b := pts[i]
		var l := a.distance_to(b)
		var r0 := run
		var r1 := run + l
		run = r1
		if r1 <= from or r0 >= to or l <= 0.0:
			continue
		if out.is_empty():
			out.append(a.lerp(b, clampf((from - r0) / l, 0.0, 1.0)))
		out.append(a.lerp(b, clampf((to - r0) / l, 0.0, 1.0)))
	if out.size() < 2:
		out = PackedVector2Array([pts[0], pts[0]])
	return out
