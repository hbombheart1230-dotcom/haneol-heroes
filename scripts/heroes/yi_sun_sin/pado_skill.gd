class_name PadoSkill
extends SkillDef
## 이순신 · 파도격: 대시 방향 관통 연격 (경로 위 적을 hit_count번 타격).

@export var length: float = 320.0
@export var width: float = 90.0
@export var hit_count: int = 3
@export var damage_per_hit: int = 10
@export var hit_interval: float = 0.07
## 띠 그림 폭에 더하는 적 몸(px, 양쪽 각각): 띠 폭 = 판정 폭 + 몸 둘 (강화 패 "긴 물길" 폭이 보이게).
@export var strip_edge_px: float = 20.0
@export_group("큰 변형 · 물보라")
## 0보다 크면 마지막 타격 때 물길 끝에서 이 반경으로 터진다.
@export var end_burst_radius: float = 0.0
@export var end_burst_damage: int = 30
## 물보라 그림 (물길 끝, 반경 + 적 몸에 맞춤; 비면 그림 없음). 강화 패 점검 #229 "물보라 그림 없음".
@export var end_burst_vfx: SkillVfxData
@export var end_burst_edge_px: float = 20.0
@export_group("갈래 변형 · 물길 따라 (물결 갈래, 카드 개편 4a)")
## 남은 물길(YiWaterPath, 해일검기 물길 패)마다 그 길 위 적을 한 번 친다: 피해 = 이 파도격 한 번 총 피해 × 이 비율.
@export var path_follow_ratio: float = 0.6
@export_group("형 · 물길 남김 (사용자 12-13 '추천' 1)")
## 0보다 크면 파도격이 지나간 띠에 이 초만큼 물길(YiWaterPath)을 남긴다 — 다음 파도격마다 남은 물길이 다시 친다 (물길 따라).
@export var leave_path_time: float = 0.0
## 남긴 물길 그림 (비면 vfx_impact.strip).
@export var leave_path_tex: Texture2D

@export_group("연타 그림 (연파)")
## 한 타마다 물결 띠 한 줄 (vfx_impact.strip 그림): 판정 폭 × 이 배율 굵기, 줄 사이 간격(px), 남는 시간(초).
## 강화 패 "연파"(타수 +)가 줄 수로 보이게 (예전엔 가는 선 한 줄).
@export var hit_band_k: float = 0.45
@export var hit_band_gap: float = 16.0
@export var hit_band_time: float = 0.4
@export_group("마지막 타 물기둥 (사용자 2026-12-04 숏폼 A)")
## 연타마다 물결 띠가 이만큼씩 굵어진다 (n번째 타 = 1 + hit_band_grow × n).
@export var hit_band_grow: float = 0.0
## 있으면 마지막 타에 물길 끝에서 물기둥 그림이 솟는다 (그림만, 판정 없음) + 흔들림.
@export var pillar_vfx: SkillVfxData
@export var pillar_shake: float = 0.0
@export var pillar_sfx: StringName = &""


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var dir := ctx.player.get_dash_direction()
	if dir.length_squared() < 0.0001:
		dir = ctx.player.facing
	var a := ctx.player.global_position - dir * 30.0
	var b := ctx.player.global_position + dir * length
	ctx.brush_only = YiBrushCast.on()  # 사임당식 전체판: 띠·연타 줄·물기둥 대신 연타마다 물길을 따라 그어지는 붓획 (12-18)
	ctx.strip(a, b, width + 2.0 * strip_edge_px)  # 앞으로 밀려가는 물결 띠 (폭 = 판정 폭 + 적 몸 둘)
	if ctx.fx and not ctx.brush_only and (vfx_impact == null or vfx_impact.strip == null):
		ctx.fx.add_slash(a, b, width * 0.5, 0.3, fx_color)
	var run := PadoRun.new(self, ctx, a, b)
	if fx_beats and not ctx.brush_only:  # 짜인 연출: 물길 따라, 띠 위 적은 마지막 타 시각에 몸 위 호
		play_beats(a, dir, length, func(p: float) -> Vector2: return a.lerp(b, p),
			FxBeatPlay.hits_of(ctx.enemies_near_segment(a, b, width * 0.5), hit_interval * (hit_count - 1)))
	run.strike()
	run.hits += YiWaterPath.strike_all(ctx, roundi(damage_per_hit * hit_count * path_follow_ratio),
		vfx_impact.strip if vfx_impact else null)
	if leave_path_time > 0.0:  # 형 '물길 남김': 지금 친 띠를 물길로 (이번 타는 위에서 이미 쳤으니 다음 파도격부터)
		YiWaterPath.leave(ctx, a, b, width, leave_path_time, leave_path_tex if leave_path_tex else (vfx_impact.strip if vfx_impact else null))
	return run


## 마지막 타 물기둥 (pillar_vfx). 반환: 솟았는지 (시험).
func pillar(ctx: SkillContext, at: Vector2) -> bool:
	if pillar_vfx == null:
		return false
	Feedback.vfx_burst(pillar_vfx, at, Vector2.UP, vfx_level)
	if pillar_shake > 0.0:
		ctx.shake(pillar_shake)
	if pillar_sfx != &"" and Feedback.instance:
		Feedback.instance.play(pillar_sfx, 0.0)
	return true


## 연타 진행 상태.
class PadoRun extends SkillRun:
	var skill: PadoSkill
	var ctx: SkillContext
	var a: Vector2
	var b: Vector2
	var left: int
	var timer: float = 0.0

	func _init(p_skill: PadoSkill, p_ctx: SkillContext, p_a: Vector2, p_b: Vector2) -> void:
		skill = p_skill
		ctx = p_ctx
		a = p_a
		b = p_b
		left = p_skill.hit_count

	func strike() -> void:
		var last := left <= 1  # 마지막 연타는 크게 한 번 멈춤
		var struck := false
		for en in ctx.enemies_near_segment(a, b, skill.width * 0.5):
			if ctx.hit(en, skill.damage_per_hit):
				struck = true
			hits += 1  # 타격마다 경로 위 대상 수 (리팩터링 전과 동일한 집계)
		if last and struck:
			SkillMultiHit.finale(ctx)
		left -= 1
		timer += skill.hit_interval
		if ctx.fx and left >= 0:  # 한 타 = 물결 띠 한 줄 (가운데를 기준으로 번갈아 옆으로)
			var n := skill.hit_count - left - 1
			var side := (b - a).orthogonal().normalized() * skill.hit_band_gap * ceilf(n * 0.5) * (1.0 if n % 2 == 0 else -1.0)
			var tex: Texture2D = skill.vfx_impact.strip if skill.vfx_impact else null
			if ctx.brush_only:
				YiBrushCast.line(ctx, a + side, b + side, skill.vfx_level, YiFinisherFrame.get_default().cut_width_k * (1.0 + skill.hit_band_grow * n))
			elif tex:
				Feedback.vfx_strip(tex, a + side, b + side, skill.width * skill.hit_band_k * (1.0 + skill.hit_band_grow * n),
					skill.hit_band_time, 0.05)
			else:
				ctx.fx.add_slash(a + side, b + side, 10.0, 0.18, Color(0.7, 0.95, 1.0))
		if left <= 0:
			finished = true
			ctx.impact(b, b - a)  # 물보라
			if ctx.brush_only:
				YiBrushCast.apex(ctx, b, b - a, skill.vfx_level)
			else:
				skill.pillar(ctx, b)
			if skill.end_burst_radius > 0.0:
				for en in ctx.enemies_in_radius(b, skill.end_burst_radius):
					ctx.hit(en, skill.end_burst_damage)
					hits += 1
				if ctx.fx and skill.range_rings and not ctx.brush_only:
					ctx.fx.add_ring(b, skill.end_burst_radius, 0.4, skill.fx_color)
				if ctx.brush_only:  # 물보라 = 둥근 붓획 하나
					BrushArcFx.spawn(ctx, YiFinisherFrame.get_default().brush, b, b - a, skill.end_burst_radius, 360.0, 0.12, skill.vfx_level)
				elif skill.end_burst_vfx:  # 물보라: 물길 끝에 반경 + 몸에 맞춘 물결 판
					Feedback.vfx_burst(skill.end_burst_vfx, b, b - a, skill.vfx_level,
						skill.end_burst_radius + skill.end_burst_edge_px, skill.end_burst_radius)

	func tick(delta: float) -> bool:
		timer -= delta
		while not finished and timer <= 0.0:
			strike()
		return finished
