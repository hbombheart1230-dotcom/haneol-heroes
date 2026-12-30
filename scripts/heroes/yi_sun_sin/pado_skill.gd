class_name PadoSkill
extends SkillDef
## 이순신 · 파도격: 대시 방향 관통 연격 (경로 위 적을 hit_count번 타격).

@export var length: float = 320.0
@export var width: float = 90.0
@export var hit_count: int = 3
@export var damage_per_hit: int = 10
@export var hit_interval: float = 0.07
## 이 타수까지는 hit_interval, 그 위 (한 번 더 패)는 more_gap초씩 벌려 번갈아 반대로 긋는다: 하나씩 세어지게 (30).
@export var base_hits: int = 3
@export var more_gap: float = 0.0
## 덧타를 이만큼(도) 번갈아 비켜 긋는다 (길의 more_pivot 자리를 축으로, 맞는 줄도 같이 비킨다).
@export var more_tilt: float = 0.0
@export var more_pivot: float = 0.35
## 완성의 모습: 끔 = 29에 가깝게, 켬 = 발전시킨 것 (YiGrandFinish).
@export var grand: bool = false
## 띠 그림 폭에 더하는 적 몸(px, 양쪽 각각): 띠 폭 = 판정 폭 + 몸 둘 (강화 패 "긴 물길" 폭이 보이게).
@export var strip_edge_px: float = 20.0
## 넓은 물길 (31): 판정 폭이 spread_from.x → .y로 자라는 동안 띠들이 벌어져 바깥 띠의 끝이 맞는 끝(폭의 절반 + 이만큼)에 닿는다. 0 = 끔. x까지는 예전 그대로.
@export var spread_edge_px: float = 0.0
## 다 벌어졌을 때 띠 굵기 배율: 띠 사이가 비지 않고 한 물결로 이어지게.
@export var spread_thick: float = 1.0
@export var spread_from: Vector2 = Vector2(36.0, 50.0)
## 사임당식 물결 칼 띠 그림 폭 배율 (판정 폭은 그대로, 12-20 astra '물기둥처럼 굵음').
@export var brush_w_k: float = 1.0
## 물길 두께 패(굵은 물길)로 판정 폭이 이 값을 넘으면, 넘은 만큼 물살의 몸 (푸른 먹빛 물 자국)을 맞는 폭 가득 칠한다 (12-24: 가는 띠라 +50%가 안 보였다). 0 = 끔.
@export var body_from: float = 0.0
@export var body_color: Color = Color(0.08, 0.27, 0.5, 1.0)
## 사임당식 물결 칼 띠 그림 박자·모양 (비면 맞음 띠 swing_hit).
@export var brush_swing: SwingStripData
## 사임당식 타 띠 사이 간격 배율 (hit_band_gap ×, 판정 그대로).
@export var brush_gap_k: float = 1.0
## 사임당식 칼 띠 먹 밑칠 색 (a 0 = 없음: 가는 띠엔 넓은 먹 밑칠이 네모 머리로 보임, 12-20).
@export var brush_ink: Color = Color(0.02, 0.06, 0.12, 0.55)
## 사임당식 칼 띠 그림을 화면 안 (가장자리에서 이 화면 px 안쪽)에서 끝냄 — 붓끝이 달려가는 게 보이게, 판정 길이 그대로. 음수 = 자르지 않음.
@export var brush_edge_margin: float = -1.0
@export_group("큰 변형 · 넓은 파도 (12-18 사용자 '칼질 우선', 물보라 대신)")
## 마지막 연타에 더하는 피해 (예전 물길 끝 물보라 터짐 피해를 합침). 넓이는 패가 width를 키운다.
@export var last_bonus_damage: int = 0
@export_group("갈래 변형 · 물길 따라 (물결 갈래, 카드 개편 4a)")
## 남은 물길(YiWaterPath, 해일검기 물길 패)마다 그 길 위 적을 한 번 친다: 피해 = 이 파도격 한 번 총 피해 × 이 비율.
@export var path_follow_ratio: float = 0.6
@export_group("긴 물길 · 다시 한 번 (12-23 헛패 고침: 길이 덤 대신)")
## 0보다 크면 지나간 길을 echo_delay초 뒤 한 번 더 벤다 (피해 = 한 번 총 피해 × 이 비율). 이름에 ratio라 성장 배율이 다시 키우지 않는다.
@export var echo_ratio: float = 0.0
@export var echo_delay: float = 0.5
## 1.0 = 같은 밝기. 붓 띠는 밝기를 낮추면 옅어지지 않고 먹빛으로 검어진다 (12-26 세로 검은 줄), 그래서 낮추지 않는다.
@export var echo_bright: float = 1.0
@export_group("형 · 물길 남김 (사용자 12-13 '추천' 1)")
## 0보다 크면 파도격이 지나간 띠에 이 초만큼 물길(YiWaterPath)을 남긴다 — 다음 파도격마다 남은 물길이 다시 친다 (물길 따라).
@export var leave_path_time: float = 0.0
## 남긴 물길 그림 (비면 그림 없이 판정만 — 12-18 '칼질 우선' 되짚어 베기: 다시 벨 때 연타 띠 한 줄만).
@export var leave_path_tex: Texture2D
## 남긴 물길 그림의 굵기·밝기 배 (1 = 그대로). 미는 물살(내달린 길이 또렷이 남는 변형)만 패가 키운다. 판정 폭은 그대로.
@export var leave_path_thick: float = 1.0
@export var leave_path_bright: float = 1.0
## 연타 띠의 토막을 이만큼 잘게 이어 그린다 (SwingStripData.fine). 미는 물살만 패가 켠다: 흰 물거품이 네모 칸으로 잘려 보였다 (38). 0 = 예전 토막.
@export var band_fine: int = 0

@export_group("형 · 분신 (32, 되짚어 베기)")
## 0보다 크면 파도격을 쓸 때마다 delay초 뒤 남색 분신이 지난 길을 그대로 내달리며 벤다 (한 타 피해 × 이 비율, 가장 센 적에게 가장 크게). 0이면 없음.
@export var shade_ratio: float = 0.0
## 분신이 가장 센 적에게 주는 몫 배 (0 = HeroShade.STRONG_K 그대로).
@export var shade_strong_k: float = 0.0
## 가장 센 적이 아닌 적이 맞는 몫 배 (1 = 같게).
@export var shade_crowd_k: float = 1.0
@export var shade_data: MirrorCopyData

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


const HOLD_PUSH := &"hold_push"


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var dir := ctx.player.get_dash_direction()
	if dir.length_squared() < 0.0001:
		dir = ctx.player.facing
	var a := ctx.player.global_position - dir * 30.0
	var b := ctx.player.global_position + dir * length
	if YiSwingStroke.on() and brush_swing and vfx_impact and vfx_impact.strip:  # 가는 칼 띠 (12-20, brush_swing 있을 때만; 12-21 정리판 띠 = 아래 ctx.strip): 물결 띠도 사임당 붓획 (0.24초 그어짐, 꼬리부터 마름)
		HeroLine.note(ctx.player, self, a, b)
		YiSwingStroke.paint(ctx, brush_swing if brush_swing else YiFinisherFrame.get_default().swing_hit, vfx_impact.strip, a, brush_end(a, b), (width + 2.0 * strip_edge_px) * brush_w_k,
			vfx_impact.bright_for(vfx_level), 0.0, brush_ink)
	else:
		ctx.strip(a, b, width + 2.0 * lerpf(strip_edge_px, maxf(spread_edge_px, strip_edge_px), spread()))  # 앞으로 밀려가는 물결 띠 (폭 = 판정 폭 + 적 몸 둘)
	if ctx.fx and (vfx_impact == null or vfx_impact.strip == null):
		ctx.fx.add_slash(a, b, width * 0.5, 0.3, fx_color)
	if ctx.fx and body_from > 0.0 and width > body_from + 0.5:
		ctx.fx.add_slash(a, b, width / 2.4, 0.5, body_color)  # 물살 몸: 그림 폭 = 맞는 폭 (add_slash는 폭×2.4로 그린다). 푸른 먹빛 (바닥 청록과 겹치지 않게)
	var run := PadoRun.new(self, ctx, a, b)
	run.swing = YiSwingStroke.on()  # 12-21: brush_swing 없으면 정리판 띠 자리·폭 그대로 사임당 시간 층만 (band → YiSwingStroke.strip)
	if run.swing:  # 사임당식 (12-18): 연타 띠마다 그 타 0.12초 전부터 칠해져 맞는 순간 가득
		for n in hit_count:
			run.band(n, hit_at(n))
	if fx_beats:  # 짜인 연출: 물길 따라, 띠 위 적은 마지막 타 시각에 몸 위 호
		play_beats(a, dir, length, func(p: float) -> Vector2: return a.lerp(b, p),
			FxBeatPlay.hits_of(ctx.enemies_near_segment(a, b, width * 0.5), hit_at(hit_count - 1)))
	ctx.set_meta(HOLD_PUSH, true)  # 물살: 이 물길의 마지막 벰(메아리가 있으면 메아리)에만 민다 — 먼저 밀려나면 남은 벰을 다 헛친다
	run.strike()
	run.hits += YiWaterPath.strike_all(ctx, roundi(damage_per_hit * hit_count * path_follow_ratio),
		vfx_impact.strip if vfx_impact else null, hit_band_k, band_fine)
	if echo_ratio > 0.0:
		_echo(ctx, a, b)
	if shade_ratio > 0.0:  # 형 '되짚어 베기' (32): 남색 분신이 0.5초 뒤 같은 길을 벤다
		HeroShade.spawn(ctx, a, dir, length, width, maxi(roundi(damage_per_hit * hit_count * shade_ratio), 1), shade_data, self)
	if leave_path_time > 0.0:  # 형 '되짚어 베기': 지금 친 띠를 기억 (이번 타는 위에서 이미 쳤으니 다음 파도격부터)
		YiWaterPath.leave(ctx, a, b, width, leave_path_time, leave_path_tex, leave_path_thick, leave_path_bright)
	return run


## 긴 물길: 지나간 띠를 echo_delay초 뒤 한 번 더 (적마다 한 번, 가벼운 벰). 반환: 예약했는지 (시험).
func _echo(ctx: SkillContext, a: Vector2, b: Vector2) -> bool:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return false
	var dmg := maxi(roundi(damage_per_hit * hit_count * echo_ratio), 1)
	var w := width
	var tex: Texture2D = vfx_impact.strip if vfx_impact else null
	var big := grand and leave_path_time > 0.0  # 완성
	if big:
		YiGrandFinish.wave_back(self, ctx, a, b, echo_at())
	var gen := CastLife.zone_of(ctx)  # 시전 때의 구역: 넘긴 뒤에는 옛 자리를 치지 않는다 (아스트라 12-27)
	TickDelay.after(ctx.player, echo_at(), func() -> void:
		if CastLife.over(ctx, gen):
			return
		if tex and not big:
			YiSwingStroke.strip(ctx, tex, a, b, w * hit_band_k, hit_band_time, 0.05, echo_bright)  # 첫 벰과 같은 밝기로 한 번 더
		var first := true
		ctx.remove_meta(HOLD_PUSH)
		for en in ctx.enemies_near_segment(a, b, w * 0.5):
			if ctx.hit(en, dmg, first):
				first = false)
	return true


## 마지막 타 물기둥 (pillar_vfx, 비면 그림 없이 흔들림·소리만 — 12-18 '칼질 우선'). 반환: 그림이 솟았는지 (시험).
func pillar(ctx: SkillContext, at: Vector2) -> bool:
	if pillar_vfx:
		Feedback.vfx_burst(pillar_vfx, at, Vector2.UP, vfx_level)
	if pillar_shake > 0.0:
		ctx.shake(pillar_shake)
	if pillar_sfx != &"" and Feedback.instance:
		Feedback.instance.play(pillar_sfx, 0.0)
	return pillar_vfx != null


## 연타 진행 상태.


## 사임당식 칼 띠 그림 끝: 판정 끝 b가 화면 밖이면 화면 가장자리 brush_edge_margin 안쪽에서 끝냄 (판정 그대로).
func brush_end(a: Vector2, b: Vector2) -> Vector2:
	var tree := Engine.get_main_loop() as SceneTree
	var vp: Viewport = tree.root if tree and brush_edge_margin >= 0.0 else null
	if vp == null:
		return b
	var inv := vp.get_canvas_transform().affine_inverse()
	var r := vp.get_visible_rect().grow(-brush_edge_margin)
	var lo := inv * r.position
	var hi := inv * r.end
	var rect := Rect2(lo, Vector2.ZERO).expand(hi)
	if not rect.has_point(a) or rect.has_point(b):
		return b
	var t := 1.0
	var d := b - a
	for ax in 2:  # 선분이 사각형을 나가는 첫 지점
		if absf(d[ax]) > 0.0001:
			var edge := rect.end[ax] if d[ax] > 0.0 else rect.position[ax]
			t = minf(t, (edge - a[ax]) / d[ax])
	return a + d * clampf(t, 0.0, 1.0)


## n째 타의 시각 (첫 타 0).
func hit_at(n: int) -> float:
	if more_gap <= 0.0 or n < base_hits:
		return hit_interval * n
	return hit_interval * (base_hits - 1) + more_gap * (n - base_hits + 1)


## 되짚는 벰의 시각.
func echo_at() -> float:
	return maxf(echo_delay, hit_at(hit_count - 1) + 0.3)


## n째 타가 긋는 줄 [시작, 끝]: 덧타는 번갈아 more_tilt도 비켜서.
func seg(n: int, a: Vector2, b: Vector2) -> PackedVector2Array:
	if more_tilt <= 0.0 or n < base_hits:
		return PackedVector2Array([a, b])
	var mid := a.lerp(b, more_pivot)
	var r := deg_to_rad(more_tilt) * (1.0 if (n - base_hits) % 2 == 0 else -1.0)
	return PackedVector2Array([mid + (a - mid).rotated(r), mid + (b - mid).rotated(r)])


## 넓은 물길이 얼마나 벌어졌나 (0 = 패 0장, 1 = 바깥 띠가 맞는 끝에).
func spread() -> float:
	return clampf(inverse_lerp(spread_from.x, spread_from.y, width), 0.0, 1.0) if spread_edge_px > 0.0 else 0.0


## n째 띠의 굵기와 가운데에서 비킨 px (부호 = 옆).
func band_w(n: int) -> float:
	var w := width * hit_band_k * (1.0 + hit_band_grow * n)
	return maxf(w, minf(w * lerpf(1.0, spread_thick, spread()), (width * 0.5 + spread_edge_px) * 1.5)) if spread() > 0.0 else w


func band_off(n: int) -> float:
	var step := ceilf(n * 0.5)
	var was := band_gap() * step
	var out := was
	if n > 0 and spread() > 0.0:
		out = maxf(lerpf(was, width * 0.5 + spread_edge_px - band_w(n) * 0.5, spread()), 0.0)  # 다 벌어지면 덧타도 맞는 끝을 넘지 않는다
	return out * (1.0 if n % 2 == 0 else -1.0)


## 연타 띠 사이: 물길이 굵어진 만큼 벌어져 맞는 폭을 채운다 (굵은 물길, 12-25: 한 장이 눈에 안 보였다).
func band_gap() -> float:
	return hit_band_gap * pow(maxf(width / maxf(body_from - 5.0, 1.0), 1.0), 2.0) if body_from > 5.0 else hit_band_gap


class PadoRun extends SkillRun:
	var skill: PadoSkill
	var ctx: SkillContext
	var a: Vector2
	var b: Vector2
	var left: int
	var timer: float = 0.0
	## 사임당식: 연타 띠를 시전 때 미리 (맞는 시각에 다 칠해지게) 걸어 둠.
	var swing := false

	func _init(p_skill: PadoSkill, p_ctx: SkillContext, p_a: Vector2, p_b: Vector2) -> void:
		skill = p_skill
		ctx = p_ctx
		a = p_a
		b = p_b
		ctx.blow_flight = b - a  # 물결이 밀고 가는 쪽
		left = p_skill.hit_count

	func strike() -> void:
		var last := left <= 1  # 마지막 연타는 크게 한 번 멈춤
		var struck := false
		if last and skill.echo_ratio <= 0.0:
			ctx.remove_meta(PadoSkill.HOLD_PUSH)
		var dmg := skill.damage_per_hit + (skill.last_bonus_damage if last else 0)  # 넓은 파도: 마지막 타가 더 세다
		var line := skill.seg(skill.hit_count - left, a, b)
		for en in ctx.enemies_near_segment(line[0], line[1], skill.width * 0.5):
			if ctx.hit(en, dmg):
				struck = true
			hits += 1  # 타격마다 경로 위 대상 수 (리팩터링 전과 동일한 집계)
		if last and struck:
			SkillMultiHit.finale(ctx)
		left -= 1
		timer += skill.hit_at(skill.hit_count - left) - skill.hit_at(skill.hit_count - left - 1)
		if ctx.fx and left >= 0 and not swing:  # 한 타 = 물결 띠 한 줄 (가운데를 기준으로 번갈아 옆으로)
			band(skill.hit_count - left - 1, 0.0)
		if left <= 0:
			finished = true
			ctx.impact(b, b - a)  # 물길 끝 (impact_art가 꺼지면 무대 장치·진동만)
			skill.pillar(ctx, b)

	## n째 타의 물결 띠 (가운데를 기준으로 번갈아 옆으로), hit_in초 뒤 판정.
	func band(n: int, hit_in: float) -> void:
		var side := (b - a).orthogonal().normalized() * skill.band_off(n)
		var tex: Texture2D = skill.vfx_impact.strip if skill.vfx_impact else null
		var w := skill.band_w(n)
		if tex and YiSwingStroke.on() and skill.brush_swing:  # 가는 칼 띠 (12-20 메인, brush_swing 있을 때만): 타마다 가늘고 날카로운 칼 띠 (판정 폭 그대로)
			var f := YiFinisherFrame.get_default()
			var o := side * skill.brush_gap_k  # 타 띠를 가운데로 모아 한 칼 띠로 읽히게 (astra 12-20 '물줄기 묶음')
			YiSwingStroke.paint(ctx, skill.brush_swing if skill.brush_swing else f.swing_hit, tex, a + o, skill.brush_end(a, b) + o, w * skill.brush_w_k,
				1.0, hit_in, skill.brush_ink)
		elif tex:
			var back := skill.more_gap > 0.0 and n >= skill.base_hits and (n - skill.base_hits) % 2 == 0  # 덧타는 되돌아오는 쪽부터 번갈아
			var line := skill.seg(n, a, b)
			YiSwingStroke.strip(ctx, tex, line[1 if back else 0] + side, line[0 if back else 1] + side, w, skill.hit_band_time, 0.05, 1.0, hit_in,
				Color(0, 0, 0, 0), 1.3, skill.band_fine)
		elif ctx.fx:
			ctx.fx.add_slash(a + side, b + side, 10.0, 0.18, Color(0.7, 0.95, 1.0))

	func tick(delta: float) -> bool:
		timer -= delta
		while not finished and timer <= 0.0:
			strike()
		return finished
