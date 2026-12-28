class_name BladeLineFly
extends RefCounted
## 순신 칼바람 외줄기 (32, 메인 12-26 마지막 방식): 초승달 넷이 한 줄로 칼끝에서 line_len까지 정말로 날아가 꿰뚫는다.
## 앞 셋 = 큰 초승달 (0.75 → 0.9 → 1.05배), 각각 FLY초에 지나가 사라진다 (0.1초 간격). 숨 BREATH초. 막타 = 1.5배, 같은 그림,
## FINAL_FLY초에 대장을 뚫고 지나가며 먹 튐 한 번, 지나간 줄에 가는 먹 자국 0.15초. 배는 늘 앞. 맞는 때 = 초승달이 지나는 순간 (그때 줄 밖이면 빗나감).
## 그림만 BladeCutFx (한 번 긋고 옮긴다), 판정은 여기서 (거리/속도 뒤).

const FROM := 60.0  ## 칼끝 자리 (영웅에서 px)
const FLY := 0.2
const FINAL_FLY := 0.16
const GAP := 0.1
const BREATH := 0.12
const SIZES := [0.6, 0.75, 0.9]
const FINAL_K := 1.2  ## 막타 크기 (셋째 0.9와 차이를 크게)
const WIDTH_K := 0.9  ## 맞는 폭 = 막타 초승달 보이는 폭(현) × 이 값 + 적 몸 어림 ON_LINE_PAD×2 (보이는 폭의 90~105%)
const ON_LINE_PAD := 8.0

static var _cache: Dictionary = {}


## total초 뒤 막타 판정 순간 (cast 시작 기준). 앞 셋은 막타 날아감이 시작되기 BREATH 전부터 0.1초 간격으로 출발.
static func fire(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, total: float, dmg_hit: Callable, draw := true) -> void:
	if ctx == null:
		return
	var l: YiCrescentData = s.look.crescent if s.look != null else null
	draw = draw and l != null
	for j in (3 if draw else 0):
		var start := maxf(total - BREATH - FLY - (2 - j) * GAP, 0.0)
		_later(ctx, start, func() -> void:
			_fly(s, ctx, _data(l.last, FLY), center, dir, SIZES[j], FLY))
	_later(ctx, total, func() -> void:
		if draw:
			_fly(s, ctx, _data(l.last, FINAL_FLY), center, dir, FINAL_K, FINAL_FLY)
			_trace(s, ctx, center, dir)
		_pierce(s, ctx, center, dir, dmg_hit))


## 서 있던 큰 푸른 초승달(YiCrescentFx.last)과 같은 그림·같은 각, 크기만 size배. 배(바깥 날)가 칼끝 FROM에서 line_len까지 나아간다.
static func _fly(s: BladeStormSkill, ctx: SkillContext, d: BladeCutData, center: Vector2, dir: Vector2, size: float, flight: float) -> void:
	if ctx.fx == null or d == null:
		return
	var deg := arc_deg(s)
	var r := final_radius(s) * size / FINAL_K  # 막타(FINAL_K)의 현 = 맞는 줄 폭, 앞 셋은 그 비율로
	var fx := YiCrescentFx.cone(ctx, ctx.fx, d, center + dir * (FROM - r), dir, r, deg, 1.0, s.look.crescent)
	if fx == null:
		return
	var tw := fx.create_tween()
	tw.tween_property(fx, "global_position", fx.global_position + dir * (s.line_len - FROM), flight)


static func _trace(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if s.look.streak_tex != null:
		YiSwingStroke.strip(ctx, s.look.streak_tex, center + dir * FROM, center + dir * s.line_len, 9.0, 0.15, 0.0, 0.55)


## 줄 위 적: 초승달이 지나는 순간(거리/속도 뒤) 아직 줄 안이면 맞는다. 처음 맞은 적 자리에 먹 튐 한 번.
static func _pierce(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, dmg_hit: Callable) -> void:
	var speed := (s.line_len - FROM) / FINAL_FLY
	var splashed := [false]
	for en in ctx.enemies_in_radius(center, s.line_len + 40.0):
		var rel := en.global_position - center
		var along := rel.dot(dir)
		if along < 0.0 or along > s.line_len:
			continue
		var id := en.get_instance_id()  # 번호로 쥔다: 나는 동안 지워진 적을 쥔 람다는 오류 줄을 낸다
		var r := final_radius(s)  # 그림(_fly)과 같은 반경
		var lag := r - sqrt(maxf(r * r - minf(absf(rel.dot(dir.orthogonal())), r) ** 2, 0.0))  # 초승달 호는 옆으로 갈수록 배보다 뒤: 그림이 그 자리를 지날 때 맞는다
		TickDelay.after(ctx.player, minf(maxf(along - FROM + lag, 0.0) / speed, FINAL_FLY), func() -> void:  # 그림이 멎는 틀(FINAL_FLY) 뒤로 넘기지 않는다
			var who: Enemy = instance_from_id(id) if is_instance_id_valid(id) else null
			if ctx.stopped or who == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			if not s.on_line(center, dir, who.global_position):
				return  # 비켜섰다
			dmg_hit.call(who)
			if not splashed[0] and s.vfx_hit != null and not (who.reaction != null and who.reaction.is_down()):  # 누운 몸이 첫 먹 튐을 가져가지 않는다
				splashed[0] = true
				Feedback.vfx_burst(s.vfx_hit, who.global_position, dir, s.vfx_level))


## 날아가는 초승달 자료: 그어지는 0.04초, 나는 동안 머물고, 끝에서 0.08초에 사라진다.
static func _data(src: BladeCutData, flight: float) -> BladeCutData:
	var key := "%d:%d" % [src.get_instance_id(), roundi(flight * 1000.0)]
	if not _cache.has(key):
		var d := src.duplicate() as BladeCutData
		d.draw = 0.04
		d.hold = flight
		d.dry = 0.08
		d.span = 2.0
		d.start_k = 0.6
		_cache[key] = d
	return _cache[key]


static func _later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	YiSwingStroke.later(ctx, delay, fn)


## 날아가는 초승달의 휜 각 (도): 완성의 막타와 같은 각. 줄로 좁힌 부채각(cone_k)이 아니라 좁히기 전 부채에서 구한다 — 각을 따라 크기가 줄어 작은 조각이 되던 것 (메인 12-27).
static func arc_deg(s: BladeStormSkill) -> float:
	var l := s.look.crescent
	return minf(s.cone_deg / maxf(s.cone_k, 0.01) * l.last_arc_k, l.last_max_deg)


## 막타 초승달의 그린 반경 (_fly와 _pierce가 같이 쓴다).
static func final_radius(s: BladeStormSkill) -> float:
	return visible_width(s) / (2.0 * sin(deg_to_rad(arc_deg(s)) * 0.5))


## 막타 초승달의 보이는 폭 (px, 날아가는 방향에 수직인 현) — 맞는 폭은 이것의 WIDTH_K배.
static func visible_width(s: BladeStormSkill) -> float:
	return 2.0 * s.radius * FINAL_K * sin(deg_to_rad(YiCrescentFx.last_deg(s)) * 0.5)


## 다 채움(넓게·많이 모두 가득) 새 붓획 막타: 길이 끝(radius) 너머 겨눈 쪽 화면 끝까지 날아간다 (사용자 12-28, 상한 1100).
static func exits(s: BladeStormSkill) -> bool:
	var lv := s.vfx_level
	return s.look != null and s.look.crescent != null and s.look.crescent.tex_stroke and not s.is_line() and SkillRows.packed(lv) \
		and SkillRows.wide_of(lv) >= SkillRows.full() and SkillRows.many_of(lv) >= SkillRows.full()


## 길이 끝 너머로 더 나갈 거리 (화면 끝은 지금 카메라가 보는 곳, 폴드 펼침도 그대로). 아니면 0.
static func exit_px(ctx: SkillContext, s: BladeStormSkill, center: Vector2, dir: Vector2) -> float:
	if not exits(s) or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return 0.0
	var vp := ctx.player.get_viewport()
	var r: Rect2 = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	var t := INF
	if absf(dir.x) > 0.001:
		t = minf(t, ((r.end.x if dir.x > 0.0 else r.position.x) - center.x) / dir.x)
	if absf(dir.y) > 0.001:
		t = minf(t, ((r.end.y if dir.y > 0.0 else r.position.y) - center.y) / dir.y)
	return maxf(minf(t + 60.0, 1100.0) - s.radius, 0.0)


## 길이 끝 밖 적: 막타 앞날이 그 자리를 지나는 때 한 번 (한 적은 한 번, 폭은 그려진 현 안쪽).
static func exit_hits(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, dmg_hit: Callable) -> void:
	var out := exit_px(ctx, s, center, dir)
	if out <= 0.0:
		return
	var chord := 2.0 * s.radius * sin(deg_to_rad(s.cone_deg) * 0.5)
	var rc := YiBowStroke.crescent_rc(s.radius, chord)
	for en in ctx.enemies_in_radius(center, s.radius + out):
		var rel := en.global_position - center
		var y := absf(rel.dot(dir.orthogonal()))
		if rel.length() <= s.radius or rel.dot(dir) <= 0.0 or y > chord * 0.5:
			continue
		var z := maxf(rel.dot(dir) + rc - sqrt(maxf(rc * rc - y * y, 0.0)) - s.radius, 0.0) / YiBowStroke.EXIT_V
		var id := en.get_instance_id()
		TickDelay.after(ctx.player, (-1.0 + sqrt(1.0 + 12.0 * z)) / 6.0, func() -> void:
			var who: Enemy = instance_from_id(id) if is_instance_id_valid(id) else null
			if not ctx.stopped and who != null and is_instance_valid(ctx.player) and not ctx.player.is_dead():
				dmg_hit.call(who))
