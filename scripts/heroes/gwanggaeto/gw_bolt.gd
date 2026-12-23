class_name GwBolt
extends RefCounted
## 광개토 낙뢰 사임당식 (12-21 사용자: '그림 덩어리 = 땅에 한 장 뿅', '줄기가 너무 네모나고 위아래 끝 퀄이 떨어짐').
## 판정·피해·박자 그대로, 그림만:
## - 하늘 줄기 (GwBoltLayer): 같은 색·굵기 값으로 마디를 둥글게 이은 붓 획, 위아래 끝은 붓끝. 맞기 line_on초 앞서 위 → 아래로
##   그어져 (1-(1-k)², 먹 → 제 색) 맞는 순간 땅에 닿아 가장 진하고, 꼬리(위)부터 마르며 1.0 → grow로 부푼다.
## - 벼락마다: 땅 그림(lightning.png) 대신 가벼운 먹 자국 — 맞는 점에 작고 진한 먹 점(즉시) + 판정 끝까지 번져 나가는 얇은 먹 고리.
##   흰 빛 없음, 짧게 마름. 여러 개 겹쳐도 적 몸이 보이게.
## - 끝 큰 벼락만: 원래 땅 그림 한 장을 칠함 열쇠 "gwanggaeto_bolt"로 StrokeReveal.adopt — 맞은 자리에서 바깥으로 draw_on초에
##   번지며 드러난다 (젖은 앞머리, 뇌진격 지진 결). 빛 번짐은 glow로 낮춘다. 다른 광개토 조각은 예전 값 그대로.
## 값은 data/vfx/stroke_reveal.tres paint "gwanggaeto_bolt".

const KEY := "gwanggaeto_bolt"
const RING := preload("res://assets/vfx/ink_ring.png")
const DOT := preload("res://assets/vfx/brush_splat.png")
## ink_ring.png 고리 바깥 끝 = 그림 지름의 이 몫.
const RING_FILL := 0.94
## 앞서 긋기 가장 짧은 시간 (첫 벼락처럼 맞기까지 틈이 없을 때).
const GOLD := Color(1.0, 0.74, 0.16, 1.0)
## 금황 섞기 0 (12-21 사용자 21 폰 '광개토 다른 번개들과 색 맞추기'): 벽력돌파·정복자처럼 데이터 bolt_color(1, 0.93, 0.3) + 모습 단계(LookDecor) 그대로.
## 예전 0.55 = 낙뢰만 더 짙은 금 (1, 0.83, 0.22).
const GOLD_MIX := 0.0
const MIN_DRAW := 0.08
## 원본 → 사본 (판이 바뀌면 StrokeReveal.register가 내보내니 다시 들인다).
static var _art: Dictionary = {}
static var _marks: Dictionary = {}


## 낙뢰 칠함 값이 있는가 (없으면 예전 그대로).
static func on() -> bool:
	return StrokeReveal.enabled and StrokeReveal.data().paint.has(KEY)


static func paint() -> Dictionary:
	var p: Variant = StrokeReveal.data().paint.get(KEY)
	return p if p is Dictionary else {}


static func val(key: String, fallback: float) -> float:
	return float(paint().get(key, fallback))


## 하늘 줄기 그어지는 시간.
static func line_on() -> float:
	return val("line_on", 0.24)


static func grow() -> float:
	return val("grow", 1.35)


## 맞기 delay초 전에 줄기를 긋기 시작할 때: [시작 시각, 긋는 시간]. 틈이 짧으면 MIN_DRAW로 (맞는 순간보다 조금 늦게 닿음).
static func lead(delay: float) -> Vector2:
	var d := clampf(delay, MIN_DRAW, line_on())
	return Vector2(maxf(delay - d, 0.0), d)


## 끝 큰 벼락 땅 그림 사본: 줄기 없음, 맞은 자리에서 바깥으로 draw_on초에 번지며 드러남, 빛 번짐 glow로.
## 수명은 드러나는 시간만큼 늘린다 (드러나는 동안 옅어져 다 드러났을 때 비지 않게). 열쇠가 없으면 d 그대로.
static func ground_art(d: SkillVfxData) -> SkillVfxData:
	if d == null or not on():
		return d
	var c: SkillVfxData = _art.get(d.get_instance_id())
	if c == null:
		c = d.duplicate() as SkillVfxData
		c.bolt_segments = 0  # 줄기는 GwBoltLayer가 앞서 긋는다
		c.paint_sweep = 1.0  # 맞은 자리에서 바깥으로 (세종 유성 터짐과 같은 결) — 먹 그림자도 함께 칠해져
		c.paint_out = true  # 그림보다 먼저 검은 얼룩으로 뜨지 않는다
		c.paint_from = 0.12
		c.decal_time = d.decal_time + val("draw_on", 0.42)
		c.glow = val("glow", 0.25)
		_art[d.get_instance_id()] = c
	if StrokeReveal.hero_of(c) != KEY:
		StrokeReveal.adopt(c, KEY)
	return c


## 벼락마다 쓰는 사본: 땅 그림·불똥·모습 꾸밈 없이 (소리·떨림·무대 장치는 SkillContext.impact가 그대로). 자국은 mark가 그린다.
static func mark_art(d: SkillVfxData) -> SkillVfxData:
	if d == null or not on():
		return d
	var c: SkillVfxData = _marks.get(d.get_instance_id())
	if c == null:
		c = d.duplicate() as SkillVfxData
		c.bolt_segments = 0
		c.decal = null
		c.count = 0
		c.stage_look = null
		c.stack = null
		c.ground_time = 0.0
		_marks[d.get_instance_id()] = c
	return c


## 가벼운 먹 자국: 맞는 점에 작고 진한 먹 점 (즉시) + 판정 끝(edge)까지 번져 나가는 얇은 먹 고리 (짧게 마름). 땅 먹 그림자 층에.
static func mark(at: Vector2, edge: float) -> void:
	if Feedback.instance == null or Feedback.instance.decals == null or edge <= 0.0 or not on():
		return
	var sh := Feedback.instance.decals.ink_shadow
	var ink := Color(0.05, 0.04, 0.03, 1.0)
	var life := val("mark_life", 0.4)
	var start := val("mark_start", 0.18)
	var size := edge * 2.0 / RING_FILL
	sh.add(RING, at, VfxRng.f() * TAU, size * start, Color(ink, val("mark_alpha", 0.55)), life, 1.0 / start)
	sh.add(DOT, at, VfxRng.f() * TAU, val("dot_px", 46.0), Color(ink, val("dot_alpha", 0.85)), life * 0.8, 1.25)


## 하늘 줄기: v.bolt_height 위 → at, 20.18 줄기 값(마디·흔들림·굵기·색·먹 그림자). draw초 동안 위 → 아래로 그어진다.
## 반환: 줄기 기록 (없으면 빈 사전).
static func line(ctx: SkillContext, v: SkillVfxData, at: Vector2, draw: float) -> Dictionary:
	if ctx == null or ctx.fx == null or v == null or not v.has_bolt() or ctx.skill == null:
		return {}
	if not GrowthStep.on(v.bolt_from_stage, ctx.skill.vfx_level) or not ctx.fx.is_inside_tree():
		return {}
	var bs := LookDecor.bolt_style(v)  # 기술 모습 성장: 색·먹 그림자
	var top := at + Vector2(0, -v.bolt_height)
	var pts := PackedVector2Array()
	var n := maxi(v.bolt_segments, 1)
	var side := (at - top).orthogonal().normalized()
	for i in n + 1:  # FxLayer.add_bolt와 같은 꺾음 (VfxRng 같은 수)
		var off := 0.0 if i == 0 or i == n else VfxRng.range_f(-v.bolt_jitter, v.bolt_jitter)
		pts.append(top.lerp(at, float(i) / n) + side * off)
	# 붓 줄기 진하기: 4단계 모습의 줄기 옅게(stage_look.bolt_alpha 0.35)를 line_alpha 밑으로는 따르지 않는다 (어려움에서 묻힘, 12-21)
	var gold := (bs[0] as Color).lerp(GOLD, GOLD_MIX)  # 황록 → 금황 (먹 위에서 풀빛으로 뜨지 않게)
	gold.a = (bs[0] as Color).a
	var rec := GwBoltLayer.of(ctx.fx).add(pts, v.bolt_width, gold, maxf(SkillCtxFx.bolt_alpha(ctx, v), val("line_alpha", 1.0)), bs[1], float(bs[2]),
		draw, v.bolt_time, grow())
	SkillCtxFx.accent_arc(ctx, v, top, at, v.bolt_width, v.bolt_time)
	return rec
