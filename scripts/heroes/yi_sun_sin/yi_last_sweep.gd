class_name YiLastSweep
extends Resource
## 어려움·지옥의 완성 (30 시제품): 기술이 다 끝나고 gap초 뒤, 같은 획이 size배로 한 번 더 휩쓴다. 새 그림 없음.
## 켜는 값은 기술마다 last_sweep (SkillDef.top_plus_props가 맨 위 칸에서만 +1 → 보통에는 없다). 보이는 획 = 맞는 자리, 몫은 작게 (기술 총 피해 × ratio).

const PATH := "res://data/heroes/yi_sun_sin_last_sweep.tres"

@export var gap: float = 0.2
@export var size: float = 1.3
@export var ratio: float = 0.1

static var _default: YiLastSweep


static func get_default() -> YiLastSweep:
	if _default == null:
		_default = load(PATH) as YiLastSweep
	return _default


## 총 피해에서 이 한 번의 몫.
func share(total: float) -> int:
	return maxi(roundi(total * ratio), 1)


## 기술이 끝난 시각 at + gap초 뒤에 do를 부른다 (죽었거나 무대를 떠났으면 없음).
func later(ctx: SkillContext, at: float, do: Callable) -> void:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return
	TickDelay.after(ctx.player, at + gap, func() -> void:
		if not ctx.stopped and is_instance_valid(ctx.player) and ctx.player.is_inside_tree() and not ctx.player.is_dead():
			do.call())


## 해룡참: 마지막 용이 휘감고 나면 더 큰 용이 반대쪽으로 한 번 더.
static func dragon(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	var l := get_default()
	var dmg := l.share(s.damage * (1.0 + s.beat_ratio * (s.beats - 1)))
	l.later(ctx, s.beat_interval * (s.beats - 1), func() -> void:
		if ctx.player.global_position.distance_to(center) > s.radius * 3.0:
			return  # 구역을 넘은 뒤에는 옛 자리에서 베지 않는다
		var reach := s.fan_reach() * l.size
		var fx := InkDragonFx.spawn(ctx, YiFinisherFrame.get_default().clean_dragon, center, dir, reach + s.ring_edge_px, s.fan.deg, s.vfx_level)
		if fx:
			fx.size_k *= l.size
			if s.beats % 2 == 1:
				fx.side = -fx.side
			YiSwingStroke.brush_node(fx)
		for en in s.fan.targets(ctx, center, dir, reach):
			ctx.hit(en, dmg, false))


## 파도격: 지나온 길 전체를 굵은 물결 하나가 다시 (되짚는 벰이 있으면 그 뒤).
static func wave(s: PadoSkill, ctx: SkillContext, a: Vector2, b: Vector2) -> void:
	var l := get_default()
	var dmg := l.share(s.damage_per_hit * s.hit_count)
	l.later(ctx, s.echo_at() if s.echo_ratio > 0.0 else s.hit_at(s.hit_count - 1), func() -> void:
		var w := s.width * l.size
		if s.vfx_impact and s.vfx_impact.strip:
			YiSwingStroke.strip(ctx, s.vfx_impact.strip, a, b, w + 2.0 * s.strip_edge_px, s.hit_band_time, 0.05)
		ctx.remove_meta(PadoSkill.HOLD_PUSH)
		for en in ctx.enemies_near_segment(a, b, w * 0.5):
			ctx.hit(en, dmg, false))


## 칼바람: 막타의 붓 한 획이 반대쪽으로 더 크게 한 번 더 훑는다.
static func storm(s: BladeStormSkill, ctx: SkillContext, center: Vector2, dir: Vector2, total: float) -> void:
	var l := get_default()
	var dmg := l.share(total)
	var n := YiSweepStroke.spawn(ctx, s.look, s, center, dir, l.gap)
	if n:
		n.side = -1.0
		n.r1 *= l.size
		n.w *= l.size
	l.later(ctx, 0.0, func() -> void:
		ctx.blow_side = 0
		for en in ctx.enemies_in_radius(center, s.radius * l.size):
			if s.in_cone(center, dir, en.global_position):
				ctx.hit(en, dmg, false))


## 울돌목: 별 꼴 세 줄이 끝나면 영웅을 지나는 가장 긴 줄 하나 (겨눈 쪽 앞뒤로).
static func line(s: CounterSlashSkill, ctx: SkillContext, at: float) -> void:
	var l := get_default()
	var dmg := l.share(s.damage)
	l.later(ctx, at, func() -> void:
		var c := ctx.player.global_position
		var dir := s.cone_dir(ctx, c)
		var reach := s.radius * l.size
		var w := s.star_line_w() * l.size
		var ray := dir * (reach + s.ring_edge_px)
		s.draw_cut(ctx, c - ray, c + ray, w)
		for en in ctx.enemies_in_radius(c, reach):
			if absf((en.global_position - c).cross(dir)) <= w * 1.2 + en.body_radius:
				ctx.hit(en, dmg, false))
