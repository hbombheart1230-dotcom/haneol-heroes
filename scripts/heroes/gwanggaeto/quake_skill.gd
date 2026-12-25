class_name QuakeSkill
extends SkillDef
## 광개토대왕 · 뇌진격(가칭): 대검으로 땅을 내리찍어 충격파 + 기절. fan이 있으면 앞으로만 땅이 갈라진다 (원은 3번 정복자의 일격).
## 충격파는 적마다 쿵-쾅 (beats번, BeatHits): 적은 타수에 무게, 총 피해는 그대로 나눠 마지막 타가 크게, 밀기·날리기는 마지막 타에.

@export var radius: float = 180.0
@export var damage: int = 30
@export var stun_time: float = 0.5
## 띄운 시간 덤(초, 12-23 '혼절' 고침): 띄운 졸병이 이만큼 더 뜬다 (기절은 공중이 대신해 졸병에겐 안 먹혔다). 큰 적은 안 떠서 stun_time이 그대로 먹는다.
@export var air_extra_time: float = 0.0
## 혼절: 맞은 적(큰 적 포함)이 daze_time초 동안 받는 영웅 기술 피해 늘림 (DamageMark, 비율).
@export var daze_expose: float = 0.0
@export var daze_time: float = 2.0
## 우두머리에게는 기절을 이만큼만 (1 = 그대로). 광개토는 4타 마무리·반격마다 기절을 다시 걸어, 공격 속도 패가 겹치면
## 우두머리가 싸움의 절반을 휘청였다 (0.4.5 우두머리 균형 seeds6, 37~52%). 잡몹·정예 기절은 그대로.
@export var boss_stun_mult: float = 1.0
@export var knockback: float = 160.0
## 0보다 크면 넉백 대신 이만큼(px) 바깥으로 크게 날린다 (큰 기술 = 크게 날림, EnemyLaunch).
@export var launch_px: float = 0.0
## 그림 끝 = 닿는 끝 + 적 몸 (왜군 병사 몸 20px, SkillContext.edge_of): 원이면 고리 그림(vfx_impact), 부채면 금 길이 — 해룡참·반격과 같음.
## 패 없을 때의 반경 (wide_k).
@export var radius_base: float = 180.0
@export var ring_edge_px: float = 20.0
## 앞 금 가르기 (사용자 12-09 '1번·3번 둘 다 제자리 원 + 날리기'): 있으면 원 대신 겨눈 쪽(SkillAim.cone_dir) 부채만 친다 —
## 닿는 끝 radius × fan.reach_mult (성장 배율 그대로), 뒤는 못 맞힘. 그림은 FanWaveFx 금(radial). 비면 예전 원.
@export var fan: FanWaveData
## 원일 때(fan 없음) 둘레로 갈라지는 금 그림 (사용자 12-14 '그림은 지금 게 좋다': 20.0 부채 금의 색·붓을 360°로 편 것, deg 360).
## 그림만 — 판정은 radius 원, 금 끝 = radius + ring_edge_px. 비면 금 없이 vfx_impact만.
@export var ring_crack: FanWaveData
## 지진 (사용자 20.13 '가', 12-18): 원일 때 가운데 쾅 자국 + 사방 갈라짐이 한 박자에 그어진다 (적 밑, 금빛 없음). 비면 없음.
@export var earth: EarthCrackData
## 여러 장 효과 (12-17): 착지 충격파가 칸을 넘기며 퍼진다 (원일 때). 비면 없음.
@export var flip_cue: FlipbookCue
## 화면 흔들림 배율 (박자마다 흔들림 × 이것). 사용자 12-13 '4타 범위·이펙트 키워': 범위 ×1.3과 같은 비율.
@export var shake_mult: float = 1.0
@export_group("끌어당기기 (사용자 12-15 '밀지 않고 당기는 걸로')")
## 0보다 크면 밀기·날리기 대신 맞은 적을 영웅 쪽으로 이만큼(px)까지 끌어당긴다 (EnemyLaunch, 적 배율 그대로 —
## 갑옷·우두머리는 덜 끌리거나 안 끌림). 0이면 예전처럼 launch_px·knockback으로 바깥으로.
@export var pull_px: float = 0.0
## 끌려온 적 몸 끝이 영웅 가운데에서 이만큼(px) 앞에서 선다 (몸 겹침 없이, 다음 2타 칼 거리 안).
@export var pull_stop_px: float = 40.0
@export var pull_time: float = 0.18
## 맞는 원 바깥 이만큼(px) 안의 적도 피해 없이 끌어모은다 (패 '끌어모음', 원일 때만). 바깥 적은 pull_px + gather_px까지 끌린다.
@export var gather_px: float = 0.0
## 켜면 우두머리급(대장·중간 우두머리, CritterSwat.is_boss_tier)은 안 끌린다 (3타 끌기 skip_bosses와 같은 규칙).
@export var pull_skip_bosses: bool = true
@export_group("박자 (BeatHits, 쿵-쾅)")
## 적마다 타수 (1이면 예전처럼 한 번에), 타 사이(초), 마지막 타 비중.
@export var beats: int = 2
@export var beat_interval: float = 0.12
@export var beat_last_weight: float = 2.0
@export var beat_sfx: StringName = &"thud"
@export_group("큰 변형 · 땅이 이어 솟음 (12-25 사용자 '뇌진격이 두번씩 나와': 같은 자리에 또 내리찍던 여진을 바꿈)")
## 0보다 크면 내리찍고 이 시간(초) 뒤부터 갈라진 금을 따라 땅이 가운데서 맞는 끝까지 이어 솟는다 (그림·소리·흔들림을 또 내지 않는다).
## 솟음이 지나가는 적에게 피해 aftershock_ratio배 한 번. 띄우거나 끌거나 기절시키지 않는다.
@export var aftershock_delay: float = 0.0
@export var aftershock_ratio: float = 0.7
## 가운데에서 맞는 끝까지 가는 시간(초) · 돌 구르는 여음 (이것 하나).
@export var heave_time: float = 0.5
@export var heave_sfx: StringName = &"rumble"
@export_group("많은 진동 그림 (31)")
## 이 타수까지는 예전 그림 그대로. 그 위 타마다 같은 금 위에서 돌이 더 솟는다 (갈수록 바깥, 땅을 또 가르지 않는다).
@export var shown_beats: int = 2
@export var rock_power: float = 0.6

@export_group("갈래 간판 · 땅 가르기 (땅 갈래 6장, 메인 12-16)")
## 0보다 크면 내리칠 때마다 땅이 이 수만큼 갈래로 갈라져, 갈라진 줄 위 적을 한 번씩 더 친다 (피해 split_ratio배, 갈래가 겹쳐도 한 번).
## 길이는 split_len, 뇌진격이 넓어지면 맞는 원보다 split_over만큼 더 나간다 (12-24: 원이 갈래보다 커지고 이미 맞은 적은 건너뛰어
## 3단계부터 거의, 4단계에선 아무 일도 없었다).
@export var split_lines: int = 0
@export var split_len: float = 320.0
@export var split_over: float = 80.0
@export var split_width: float = 44.0
@export var split_ratio: float = 0.6
@export var split_art: FanWaveData


func wide_k() -> float:
	return wider_than(radius, radius_base)


func cast(ctx: SkillContext, _charge: float) -> SkillRun:
	if land_delay() > 0.0 and BodyMotion.owns(ctx.player, self):  # 집 소환으로 빌려 쓰면 뛰지 않으니 누르는 순간
		return LandRun.new(self, ctx)
	return _strike_now(ctx)


## 뛰어올라 내리찍기(body_motion LEAP, 사용자 2026-12-08 안 '나')면 착지(BodyMotionData.leap_up초)에 판정·충격파. 아니면 0.
func land_delay() -> float:
	return body_motion.leap_up if body_motion and body_motion.kind == BodyMotionData.Kind.LEAP else 0.0


func _strike_now(ctx: SkillContext) -> SkillRun:
	var center := ctx.player.global_position
	var dir := aim_dir(ctx, center)
	shake_land()  # 한 번 내리찍기에 흔들림 한 번 (여진·뒤 박자엔 없음)
	var made := []
	var hits := strike(ctx, center, damage, dir, made)
	if fx_beats:  # 짜인 연출 (첫 내리찍기만): 부채면 금 가르기 쪽 길, 원이면 바깥 → 안 소용돌이 (끌어당김 '안으로 모임');
		# 맞은 적은 마지막 박자 + 끌려와 닿는 시각에 그 적의 그때 자리 몸 위 호 (FxBeatPlay가 적을 따라감)
		var r := reach() if fan else radius
		var fwd := dir if fan else Vector2.UP
		var land := beat_interval * maxf(beats - 1, 0) + (pull_time if pull_px > 0.0 else 0.0)
		play_beats(center, fwd, r, (func(p: float) -> Vector2: return center + fwd * lerpf(24.0, r, p)) if fan else
			(func(p: float) -> Vector2: return center + Vector2.from_angle(TAU * 0.6 * p - PI * 0.5) * r * lerpf(1.0, 0.35, p)),
			FxBeatPlay.hits_of(targets_at(ctx, center, dir), land))
	if aftershock_delay > 0.0:
		var run := AftershockRun.new(self, ctx, center, dir, made[0] if made else null)
		run.hits = hits
		return run
	return SkillRun.instant(hits)


## 충격파 한 번 (적마다 beats타). 맞을 적 수.
## made에 이번 땅 그림(QuakeEarthFx)을 담아 준다. dir = 앞 금 가르기 쪽 (여진은 첫 내리찍기 쪽 그대로 — 그사이 내닫아도 뒤로 갈라지지 않게, 검토 12-09). 비면 지금 겨눈 쪽.
func strike(ctx: SkillContext, center: Vector2, dmg: int, dir: Vector2 = Vector2.ZERO, made: Array = []) -> int:
	if fan and dir.length_squared() < 0.0001:
		dir = aim_dir(ctx, center)
	var targets := BeatHits.alive(targets_at(ctx, center, dir))
	if air_launch_px > 0.0:
		AirLook.fan(targets)  # 그림만: 함께 뜬 몸 높이 엇갈림 (위로 읽기, 좌우로는 안 비킴 12-17)
	if beats <= 1:
		for en in targets:
			_move(en, center)
			if ctx.hit(en, dmg):
				en.stun(stun_time * (boss_stun_mult if en.data and en.data.is_boss else 1.0))
	else:
		var rake := BeatHits.start(ctx, center, targets, dmg, beats, beat_interval, beat_last_weight, true, beat_sfx,
			func(en: Enemy) -> void: _move(en, center))
		for en in targets:  # 맡긴 뒤 묶는다 (기절이 공격을 끊어 처벌 배율이 사라지기 전에 판정을 잡는다)
			en.stun(stun_time * (boss_stun_mult if en.data and en.data.is_boss else 1.0))
		for b in range(1, beats):
			var last := b == beats - 1
			rake.schedule_fx(beat_interval * b, func() -> void:
				if b >= shown_beats and aftershock_delay <= 0.0 and made and is_instance_valid(made[0]):
					(made[0] as QuakeEarthFx).throw_at(0.3 + 0.65 * float(b - shown_beats + 1) / (beats - shown_beats), rock_power)
				_ring(ctx, center, 1.15 if last else 0.8, 0.35 if last else 0.2))
	if daze_expose > 0.0:
		for en in targets:
			DamageMark.put(en, daze_expose, daze_time)  # 표시는 머리 위 표식 (HeadMark) — 발밑 돌무더기는 몸을 덮어 뺌 (메인 12-24)
	_gather(ctx, center, targets)
	split(ctx, center, targets, dir, float(dmg) / maxf(damage, 1.0))  # 여진이면 여진 배율·처음 방향 그대로 (독립 검토 12-16)
	if fan:
		FanWaveFx.spawn(ctx, fan, center, dir, reach() + ring_edge_px, vfx_level)
		ctx.impact(center + dir * reach() * 0.5, dir, reach() * 0.75, reach() * 0.5)  # 쿵 소리·떨림은 부채 가운데, 무대 장치는 부채 귀퉁이까지 (0.74×)
	else:
		if ring_crack:
			FanWaveFx.spawn(ctx, ring_crack, center, Vector2.RIGHT, radius + ring_edge_px, vfx_level)
		FlipbookFx.cue(flip_cue, GrowthStep.stage(vfx_level), center, Vector2.RIGHT, radius + ring_edge_px)
		var quake := QuakeEarthFx.spawn(ctx, earth, center, radius + ring_edge_px, vfx_level, wide_k())
		if quake:
			made.append(quake)
			if aftershock_delay <= 0.0 and beats > shown_beats:
				quake.stay(beat_interval * (beats - 1))  # 는 타가 끝날 때까지 같은 금이 남는다
		ctx.impact(center, Vector2.ZERO, radius, radius + ring_edge_px)
	_ring(ctx, center, 1.0, 0.35 if beats <= 1 else 0.22)
	return targets.size()


## 땅 가르기 변형: 갈라진 줄 split_lines개 (바라보는 쪽 기준 고르게), 줄 위 적을 (이미 맞았어도) 한 번씩 더. 반환: 맞힌 수 (시험).
func split(ctx: SkillContext, center: Vector2, _hit: Array[Enemy], dir: Vector2 = Vector2.ZERO, scale: float = 1.0, art: bool = true) -> int:
	if split_lines <= 0 or ctx == null or ctx.player == null:
		return 0
	var face := dir.normalized() if dir.length_squared() > 0.0001 else ctx.player.facing
	if face.length_squared() < 0.0001:
		face = Vector2.RIGHT
	var done := {}
	var n := 0
	var far := maxf(split_len, radius + split_over)
	var dmg := maxi(roundi(damage * split_ratio * scale), 1)
	for i in split_lines:
		var d := face.rotated(lerpf(-PI, PI, (i + 0.5) / split_lines))  # FanWaveFx.crack_layout (deg 360, 흔들기 없음)과 같은 각
		for en in ctx.enemies_near_segment(center, center + d * far, split_width * 0.5):
			if done.has(en.get_instance_id()) or not en.health.is_alive():
				continue
			done[en.get_instance_id()] = true
			if ctx.hit(en, dmg, false):
				n += 1
	if split_art and art:
		FanWaveFx.spawn(ctx, split_art, center, face, far, 0)
	return n


## 맞은 적 움직이기: pull_px가 있으면 끌어당기기, 없으면 바깥으로 밀기·날리기.
func _move(en: Enemy, center: Vector2) -> void:
	if pull_px > 0.0:
		if not (pull_skip_bosses and CritterSwat.is_boss_tier(en)):
			ComboSteps.pull_in(en, center, pull_px, pull_stop_px, pull_time)
	else:
		ComboSteps.push_out(en, center, launch_px, knockback)
	AirJuggle.launch(en, air_px())  # 띄워서 패기: 끌려 모인 잡몹이 땅 충격에 곧장 위로 (기절 대신 공중, 끌림은 멈춤)


## 띄우는 높이(px): 덤 시간만큼 더 오래 뜨게 (공중 시간 = 2 × √(2h/g) → h = g × (t0 + 덤)² / 8).
func air_px() -> float:
	if air_extra_time <= 0.0 or air_launch_px <= 0.0:
		return air_launch_px
	var g := AirJuggleData.get_default().gravity()
	var t0 := 2.0 * sqrt(2.0 * air_launch_px / g)
	return g * pow(t0 + air_extra_time, 2.0) / 8.0


## 끌어모음: 맞는 원 바깥 gather_px 안의 산 적 (맞은 적 빼고)을 피해 없이 당긴다.
func _gather(ctx: SkillContext, center: Vector2, hit: Array[Enemy]) -> void:
	if pull_px <= 0.0 or gather_px <= 0.0 or fan:
		return
	for en in ctx.enemies_in_radius(center, radius + gather_px):
		if en in hit or en.is_queued_for_deletion() or en.health == null or en.health.is_dead() or en.launch.active() \
				or (en.data and not en.data.auto_target):  # 이미 날아가는 적은 그대로 (MeleePull과 같음)
			continue
		if not (pull_skip_bosses and CritterSwat.is_boss_tier(en)):
			ComboSteps.pull_in(en, center, pull_px + gather_px, pull_stop_px, pull_time)


## 앞 금 가르기 쪽 (해룡참 부채와 같은 규칙, SkillAim.cone_dir). 원이면 0.
func aim_dir(ctx: SkillContext, center: Vector2) -> Vector2:
	return SkillAim.cone_dir(ctx, center) if fan else Vector2.ZERO


## 맞을 적 (부채면 앞만, 아니면 원).
func targets_at(ctx: SkillContext, center: Vector2, dir: Vector2) -> Array[Enemy]:
	return fan.targets(ctx, center, dir, reach()) if fan else ctx.enemies_in_radius(center, radius)


## 닿는 끝 (px, 성장 배율 전): 부채면 radius × reach_mult.
func reach() -> float:
	return radius * reach_scale()


## 반지름보다 얼마나 멀리 닿나 (앞 금 가르기, SkillGrowthData.free_cap이 본다).
func reach_scale() -> float:
	return fan.reach_mult if fan else 1.0


## 충격파 고리 + 흔들림 (박자마다, 마지막이 크다).
func _ring(ctx: SkillContext, center: Vector2, scale: float, shake: float) -> void:
	if ctx.fx and range_rings and fan == null:
		ctx.fx.add_ring(center, radius * scale, 0.4, fx_color)
		ctx.fx.add_ring(center, radius * 0.5 * scale, 0.25, Color(1, 1, 1))
	if shake_once <= 0.0:
		ctx.shake(shake * shake_mult)


## 이어 솟는 땅: 첫 내리찍기의 금을 따라 가운데서 맞는 끝까지 (heave_time초), 지나가는 적에게 피해 한 번.
class AftershockRun extends SkillRun:
	var skill: QuakeSkill
	var ctx: SkillContext
	var center: Vector2
	var dir: Vector2
	var left: float
	var quake: QuakeEarthFx
	var _done := {}
	var _begun := false

	func _init(p_skill: QuakeSkill, p_ctx: SkillContext, p_center: Vector2, p_dir: Vector2 = Vector2.ZERO, p_quake: QuakeEarthFx = null) -> void:
		skill = p_skill
		ctx = p_ctx
		center = p_center
		dir = p_dir
		left = p_skill.aftershock_delay
		quake = p_quake
		if quake:
			quake.heave(left, p_skill.heave_time)

	## 구역 넘기: 옛 자리에 여진이 오지 않는다.
	func cancel() -> bool:
		if finished:
			return false
		if is_instance_valid(quake):
			quake.calm()
		finished = true
		cancelled = true
		return true

	func tick(delta: float) -> bool:
		if not finished and (not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree() or ctx.player.is_dead()):
			cancel()
			return true
		left -= delta
		if left > 0.0 or finished:
			return finished
		if not _begun:
			_begun = true
			if skill.heave_sfx != &"" and Feedback.instance:
				Feedback.instance.play(skill.heave_sfx, 0.0)
		var k := clampf(-left / maxf(skill.heave_time, 0.001), 0.0, 1.0)
		for en in BeatHits.alive(skill.targets_at(ctx, center, dir)):
			if _done.has(en.get_instance_id()) or en.global_position.distance_to(center) - SkillContext.edge_of(en) > skill.reach() * k:
				continue
			_done[en.get_instance_id()] = true
			FxLayer.stack_key = en.get_instance_id()  # 첫 내리찍기 숫자에 쌓는다
			if ctx.hit(en, roundi(skill.damage * skill.aftershock_ratio), false):
				hits += 1
				if BossBreak.immune(en):  # 우두머리는 기절 대신 무력화가 깎인다: 여진이 깎던 몫은 그대로 (몸은 안 묶는다, 검토 12-25)
					BossBreak.on_stun(en, skill.stun_time * (skill.boss_stun_mult if en.data and en.data.is_boss else 1.0))
			FxLayer.stack_key = 0
		if k >= 1.0:
			skill.split(ctx, center, [], dir, skill.aftershock_ratio, false)
			finished = true
		return finished


## 착지까지 기다렸다가 그 자리(착지한 곳 = 지금 플레이어 자리)에서 충격파. 여진이 있으면 이어서 그 진행으로.
class LandRun extends SkillRun:
	var skill: QuakeSkill
	var ctx: SkillContext
	var left: float
	var after: SkillRun

	func _init(p_skill: QuakeSkill, p_ctx: SkillContext) -> void:
		skill = p_skill
		ctx = p_ctx
		left = p_skill.land_delay()

	## 착지 전 (아직 내리찍지 않음): 구역 넘기로 그만두면 쿨타임을 돌려준다.
	func unfired() -> bool:
		return after == null and not finished

	## 구역 넘기: 착지 전이면 새 구역에서 내리찍지 않는다.
	func cancel() -> bool:
		if after == null and not finished:
			finished = true
			cancelled = true
			return true
		return after.cancel() if after else false

	func tick(delta: float) -> bool:
		if finished:
			return true
		if after == null:
			left -= delta
			if left > 0.0:
				return false
			if not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree() or ctx.player.is_dead():
				finished = true
				cancelled = true
				return true
			after = skill._strike_now(ctx)
			delta = 0.0  # 착지 프레임은 시작만 (여진 시계가 한 프레임 앞서지 않게)
		after.tick(delta)  # 늘 0을 넣어 여진이 영영 안 오던 것 (12-07부터, 12-24 고침)
		hits = after.hits
		finished = after.finished
		return finished
