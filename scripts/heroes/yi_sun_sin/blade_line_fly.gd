class_name BladeLineFly
extends RefCounted
## 순신 칼바람 외줄기 (32, 메인 12-26 마지막 방식): 초승달 넷이 한 줄로 칼끝에서 line_len까지 정말로 날아가 꿰뚫는다.
## 앞 셋 = 큰 초승달 (0.75 → 0.9 → 1.05배), 각각 FLY초에 지나가 사라진다 (0.1초 간격). 숨 BREATH초. 막타 = 1.5배, 안쪽을 짙은 남색 먹으로 채워 무게,
## FINAL_FLY초에 대장을 뚫고 지나가며 먹 튐 한 번, 지나간 줄에 가는 먹 자국 0.15초. 배는 늘 앞. 맞는 때 = 초승달이 지나는 순간 (그때 줄 밖이면 빗나감).
## 그림만 BladeCutFx (한 번 긋고 옮긴다), 판정은 여기서 (거리/속도 뒤).

const FROM := 60.0  ## 칼끝 자리 (영웅에서 px)
const FLY := 0.2
const FINAL_FLY := 0.16
const GAP := 0.1
const BREATH := 0.12
const SIZES := [0.75, 0.9, 1.05]
const FINAL_K := 1.5
const NAVY_BODY := Color(0.04, 0.09, 0.25)
const NAVY_DEEP := Color(0.02, 0.04, 0.14)

static var _cache: Dictionary = {}


## total초 뒤 막타 판정 순간 (cast 시작 기준). 앞 셋은 막타 날아감이 시작되기 BREATH 전부터 0.1초 간격으로 출발.
static func fire(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, total: float, dmg_hit: Callable) -> void:
	if s.look == null or s.look.crescent == null or ctx == null:
		return
	var l := s.look.crescent
	for j in 3:
		var start := maxf(total - BREATH - FLY - (2 - j) * GAP, 0.0)
		_later(ctx, start, func() -> void:
			_fly(s, ctx, _data(l.cut, FLY, false), center, dir, s.line_crescent * SIZES[j] , FLY))
	_later(ctx, total, func() -> void:
		var d := _data(l.last, FINAL_FLY, true)
		_fly(s, ctx, d, center, dir, s.line_crescent * SIZES[2] * FINAL_K, FINAL_FLY)
		_trace(s, ctx, center, dir)
		_pierce(s, ctx, center, dir, dmg_hit))


static func _fly(s: BladeStormSkill, ctx: SkillContext, d: BladeCutData, center: Vector2, dir: Vector2, length: float, flight: float) -> void:
	if ctx.fx == null or d == null:
		return
	var l := s.look.crescent
	var bend := length * (l.bend_k.x + l.bend_k.y) * 0.5
	var mid := center + dir * (FROM + bend * 0.5)
	var along := dir.orthogonal() * length * 0.5
	var fx := BladeCutFx.play(ctx.fx, d, mid - along, mid + along, bend, dir)
	if fx == null:
		return
	var go := dir * maxf(s.line_len - FROM - bend, 0.0)
	var tw := fx.create_tween()
	tw.tween_property(fx, "global_position", fx.global_position + go, flight)


static func _trace(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	if s.look.streak_tex != null:
		YiSwingStroke.strip(ctx, s.look.streak_tex, center + dir * FROM, center + dir * s.line_len, 9.0, 0.15, 0.0, 0.55)


## 줄 위 적: 초승달이 지나는 순간(거리/속도 뒤) 아직 줄 안이면 맞는다. 처음 맞은 적 자리에 먹 튐 한 번.
static func _pierce(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, dmg_hit: Callable) -> void:
	var speed := (s.line_len - FROM) / FINAL_FLY
	var splashed := [false]
	for en in ctx.enemies_in_radius(center, s.line_len + 40.0):
		var along := (en.global_position - center).dot(dir)
		if along < 0.0 or along > s.line_len:
			continue
		var who := en
		TickDelay.after(ctx.player, maxf(along - FROM, 0.0) / speed, func() -> void:
			if ctx.stopped or not is_instance_valid(who) or not is_instance_valid(ctx.player) or ctx.player.is_dead():
				return
			if not s.on_line(center, dir, who.global_position):
				return  # 비켜섰다
			dmg_hit.call(who)
			if not splashed[0] and s.vfx_hit != null:
				splashed[0] = true
				Feedback.vfx_burst(s.vfx_hit, who.global_position, dir, s.vfx_level))


## 날아가는 초승달 자료: 그어지는 0.04초, 나는 동안 머물고, 끝에서 0.08초에 사라진다. 막타는 안쪽을 짙은 남색 먹으로 채운다.
static func _data(src: BladeCutData, flight: float, navy: bool) -> BladeCutData:
	var key := "%d:%d:%s" % [src.get_instance_id(), roundi(flight * 1000.0), navy]
	if not _cache.has(key):
		var d := src.duplicate() as BladeCutData
		d.draw = 0.04
		d.hold = flight
		d.dry = 0.08
		d.span = 2.0
		d.start_k = 0.6
		if navy and d.palette != null:
			d.palette = d.palette.duplicate() as FlowPaletteData
			d.palette.body = NAVY_BODY
			d.palette.deep = NAVY_DEEP
			d.inner_fade = 0.0
			d.cover = maxf(d.cover, 0.5)
		_cache[key] = d
	return _cache[key]


static func _later(ctx: SkillContext, delay: float, fn: Callable) -> void:
	YiSwingStroke.later(ctx, delay, fn)
