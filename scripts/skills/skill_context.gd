class_name SkillContext
extends RefCounted
## 기술이 세계와 상호작용하는 공통 도구 (대상 찾기, 피해, 투사체, 이펙트).
## 영웅별 기술은 이 도구만 사용해 노드 구조에 의존하지 않는다.

## 기술이 실제로 친 자리를 무대 장치에 알리는 성질 이름 (ElementEvents, 화약통이 듣는다): 내리꽂힘(impact)과 적 명중(hit).
## 겨눔·찾기 조회(enemies_in_radius 등)는 알리지 않는다 (치지 않은 곳의 통이 터지지 않게, 독립 검토).
const STRIKE := &"strike"

var player: Player
var world: Node
var fx: FxLayer
var projectile_scene: PackedScene
var enemy_source: Callable
var hit_stop_enabled: bool = true
## 지금 발동 중인 기술 (이펙트 데이터를 읽는다). 없으면 이펙트 없음.
var skill: SkillDef
## 휘감는 기술(sweep) 중: 적마다 멈추지 않고 휘감기가 끝날 때 한 번 크게 (CombatFeelData.sweep_final_stop).
var defer_stop: bool = false
## 충전 조준 (SkillDef.charge_aim): 모으는 동안 잡은 방향. ZERO면 없음.
var aim_dir: Vector2 = Vector2.ZERO
## 모으는 동안 끌어서 잡았는지 (끌지 않았으면 자동인 기술은 예전처럼, SkillDef.charge_aim_auto).
var aim_steered: bool = false
## 끈 세기 0~1 (ChargeAim.power): 거리를 고르는 기술(세종 성좌진)이 끝점 거리로.
var aim_power: float = 1.0
## 손가락으로 끌어 거리까지 골랐는지 (SkillFlow 모으기만).
var aim_reach_chosen: bool = false
var _thud_done: bool = false
## 계속 치는 기술의 첫 닿음 진동을 냈는지 (first_tick_buzz; _thud_done과 따로 → 마지막 닿음 hit()의 퍽·진동이 남는다).
var _tick_buzz_done: bool = false
## 넷째 탭 마무리의 칼 박힘 (BladeBiteData 마무리 칸, TapChain → SkillCaster.finisher_bite). 없으면 예전대로.
var finisher_bite: BladeBiteData
var bite_done: bool = false
## hit_vfx_once 기술: 이 시전에서 맞음 그림을 이미 낸 적.
var _vfx_hit_done: Dictionary = {}
## 다 모아 놓은 시전만: 맞힌 대형 구성원을 세어 대형을 무너뜨린다 (FormationRout, 0.4.5 C3). 없으면 아무것도 안 함.
var rout: FormationRout
## 기술 무력화 종류 (BossSkillBreak.Kind, SkillFlow.cast_def가 칸·다 모음으로 넣음): 맞는 우두머리 게이지 배율. 0이면 기술 밖.
var break_kind: int = 0
## 사임당 알에서 깬 벌레 (BranchRuleEgg)의 물기: 틀 우두머리 갑옷 없이 (BossFrame.SUMMON). 함께 싸우기로 불려 온 영웅은 쓰지 않는다 (12-24).
var summon: bool = false
## 기술이 나가는 자리를 고정 (칼바람: 영웅이 떠나고 그림자가 시전 자리에서 이어 벨 때). INF = 영웅 자리.
var origin := Vector2.INF
## 그만둔 기술: 미리 걸어 둔 붓 획(YiSwingStroke·YiSweepStroke)도 더 긋지 않는다.
var stopped: bool = false
## 지금 타가 지나가는 쪽 (HitBlow): 번갈아 베는 기술은 blow_side, 줄·날아가는 기술은 blow_flight. 비면 SkillDef.blow.
var blow_side: int = 0
var blow_flight: Vector2 = Vector2.ZERO


## 치는 쪽의 자리: 맞음 방향·밀침·탄이 나가는 곳 (보통 영웅, origin이 있으면 그 자리).
func from_pos() -> Vector2:
	return origin if origin != Vector2.INF else player.global_position


## 히트스톱: 아주 짧게 게임 시간을 거의 멈춘다 (엔진 기본 time_scale + 실시간 타이머, GameTime 공용).
func hit_stop(duration: float, scale: float = 0.05) -> void:
	if not hit_stop_enabled or duration <= 0.0 or player == null or not player.is_inside_tree():
		return
	GameTime.stop(player.get_tree(), duration, scale, 0.0, false, 0.0, &"skill_hit_ctx")


func enemies() -> Array:
	return enemy_source.call() if enemy_source.is_valid() else []


## 가장자리 판정 (LoL식): 적 몸이 범위에 걸치면 맞는다 (중심점 + 몸 반경 × skill_edge_scale).
func enemies_in_radius(center: Vector2, radius: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var k := Feedback.feel_data().skill_edge_scale
	for e in enemies():
		if not is_instance_valid(e):  # 풀린 적을 as로 바꾸면 SCRIPT ERROR (판이 끝난 뒤 남은 풀벌레)
			continue
		var en := e as Enemy
		if en and en.global_position.distance_to(center) <= radius + en.body_radius * en.size_mult * k:  # = edge_of(en)
			out.append(en)
	return out


## 적 몸이 판정에 더해지는 폭(px).
static func edge_of(en: Enemy) -> float:
	return en.body_radius * en.size_mult * Feedback.feel_data().skill_edge_scale


func enemies_near_segment(a: Vector2, b: Vector2, half_width: float) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var k := Feedback.feel_data().skill_edge_scale
	for e in enemies():
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en == null:
			continue
		var p := Geometry2D.get_closest_point_to_segment(en.global_position, a, b)
		if p.distance_to(en.global_position) <= half_width + en.body_radius * en.size_mult * k:  # = edge_of(en)
			out.append(en)
	return out


## 살아 있는 적에게 피해. 반환: 실제로 맞았으면 true.
## stop: 기술 명중 멈춤 공통 규칙(SkillHitStop)에 알림. 계속 닿는 장판·도는 글자·벌레는 false.
## power = 맞은 반응 세기 (기본 4타·기술 = 가장 큰 반응, 칼바람 잔 칼처럼 잘게 많이 치는 타는 LIGHT: 넘어짐·큰 움찔 없이).
func hit(en: Enemy, dmg: int, stop: bool = true, power: int = HitReaction.Power.BIG) -> bool:
	var h := en.get_node_or_null("Health") as Health
	if h == null or not h.is_alive():
		return false
	HitBlow.from_skill(self, en)
	en.hit_power = power  # 4타·기술 = 가장 큰 반응 (HitWeightData.power_flinch)
	dmg = SynergyState.adjust(self, en, dmg)  # 강화 패 짝 (표식·배율)
	dmg = DamageMark.adjust(en, dmg)  # 해시계 표 같은 '받는 피해 늘림' (12-23)
	if skill:
		dmg = skill.filled(dmg, en)
	BossSkillBreak.mark(en, break_kind)  # 틀 우두머리: 기술 종류별 무력화 몫
	if summon:
		BossFrame.summon_begin(en)  # 깬 벌레: 갑옷 없이 제 몫, 그로기 상한 안에서
		dmg = BossFrame.summon_clamp(en, dmg)
	var prev_from := HeroRally.from
	HeroRally.from = player  # 되찾기: 영웅이 준 피해만 센다 (안에서 다른 피해가 나도 앞 값으로 되돌림)
	var by_was := DealtBy.enter(player, skill.id if skill else &"")  # 놀이 기록: 어느 기술의 피해인가 (읽는 곳은 기록뿐)
	h.damage(dmg)
	DealtBy.leave(by_was)
	HeroRally.from = prev_from
	SynergyState.on_hit(self, en, dmg)  # 갈래 규칙 물살: 피해 뒤 밀기 (날림 주사위 EnemyFling.maybe보다 먼저 — 한 기술 한 날림)
	if skill:
		AirJuggle.on_skill_hit(skill, en)  # 띄워서 패기: 공중 붙잡기(air_hold)·살짝 뜸(air_pop_px)
	if summon:
		BossFrame.summon_end(en)
	BossSkillBreak.clear(en)
	en.hit_power = HitReaction.Power.LIGHT
	ElementEvents.emit(STRIKE, en.global_position, edge_of(en))  # 친 적 바로 옆 무대 장치도 (화약통)
	if stop and player and not AirJuggle.flying(en) and not has_meta(PadoSkill.HOLD_PUSH):  # (파도격이 마지막 벰까지 미루는 동안은 날림 주사위도 쉰다) 센 타격에 졸병이 가끔 날아가 길의 적을 치고 벽에 박힌다 (EnemyFlingData) — 띄워진 몸은 그대로
		EnemyFling.maybe(self, en, dmg, player)
	HitBlow.clear()
	BossCounter.on_skill_hit(en, skill, player)  # 금빛 창 안의 반격 → 무력화 크게
	if rout:
		rout.note(self, en)
	if finisher_bite and player and skill and skill.bite_last_beat:
		pass  # 박자 마지막 타가 건다 (WaveRake._strike)
	elif finisher_bite and player and (stop or (not bite_done and BigMomentData.get_default().flag(&"soft_finisher_bite"))):  # 마무리: 첫 닿음에 칼 박힘 멈춤·흔들림·소리·진동 한 번 (기술 멈춤 규칙 대신)
		FinisherBite.on_contact(self, en)
	elif stop and not defer_stop and hit_stop_enabled and player and player.is_inside_tree():
		SkillHitStop.request(player.get_tree(), dmg)
	if stop and player:  # 한 번에 끊어 치는 명중: 닿는 자리 섬광·튐 줄기 + 퍽 소리 (평타와 같은 한 타 충격)
		HardHit.on_hit(player, en, from_pos())  # 단단한 적: 묵직함 (영웅 데이터, 피해 그대로)
		HitImpact.on_enemy(en, from_pos(), HitImpact.data().skill_step, spark_color(), hit_style())
		if not _thud_done:  # 퍽 소리·진동은 발동 한 번에 한 번 (기술 소리 층과 겹쳐 한꺼번에 울리지 않게)
			_thud_done = true
			HitImpact.on_swing(HitImpact.data().skill_step)
	var first_fx := not (skill and skill.hit_vfx_once and _vfx_hit_done.has(en.get_instance_id()))  # 다시 칠 때 터짐·고리 없음
	if skill and skill.hit_vfx_once:
		_vfx_hit_done[en.get_instance_id()] = true
	if stop and player and first_fx:
		ImpactExtras.on_hit(self, en)  # 먹 튀김·일렁임 (heroes 영웅만, 12-16 '라')
	var spot := en.global_position - Vector2(0.0, GwSlabRide.mark_up(en))  # 들린 땅 위의 적은 자국도 그만큼 위에
	if fx:
		fx.add_spark(spot, spark_color())  # 흰 불꽃 대신 영웅색 (밝은 바닥에서 묻히지 않게)
	if skill and skill.vfx_hit and player and first_fx:
		var dir := en.global_position - from_pos()
		HitSpread.put(en, Feedback.vfx_burst.bind(skill.vfx_hit, spot, dir, skill.vfx_level))
		if stop:  # 한 번에 끊어 치는 명중만 (계속 닿는 장판·글자는 자국·밀림 없음)
			SkillStageFx.on_hit(skill.vfx_hit, spot, dir, dmg, skill.vfx_level, skill.hit_layer_sfx, skill.shake_once > 0.0)
	return true


## 졸병 채움(SkillDef.soldier_fill)만 뺀 같은 시전: 채움은 가늘어지거나 좁아진 자리의 몫이라, 그렇지 않은 타(하늘 벼락, 터지는 먹의 큰 한 방)는 이것으로 친다. 시전마다 한 번만 만든다 (퍽 소리·칼 박힘을 이미 냈는지는 나누지 않는다).
func unfilled() -> SkillContext:
	if skill == null or skill.soldier_fill.is_empty():
		return self
	var c := SkillContext.new()
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			c.set(p.name, get(p.name))
	c.skill = skill.duplicate() as SkillDef
	c.skill.soldier_fill = PackedFloat32Array()
	return c


## 이 적의 맞음 그림(먹 튀김·터짐)은 이미 낸 셈으로 친다 (hit_vfx_once 기술만; 피해·숫자·반응은 그대로).
func plain_hit(en: Enemy) -> void:
	_vfx_hit_done[en.get_instance_id()] = true


## 계속 닿는 장판·도는 글자·벌레·여러 번 치는 기술의 한 번 닿음 (SkillMultiHit): 평소엔 가벼운 타격(멈춤 없음),
## last = 그 원천의 마지막 타 → 한 번에 끊어 치는 명중 + 큰 멈춤 한 번.
func tick_hit(en: Enemy, dmg: int, last: bool = false) -> bool:
	if last:
		var ok := hit(en, dmg, true)
		if ok:
			SkillMultiHit.finale(self)
		return ok
	var ok2 := hit(en, dmg, false)
	if ok2:
		SkillMultiHit.tick(self, en)
		if not _tick_buzz_done and skill and skill.first_tick_buzz:  # 발동의 첫 닿음은 한 번에 끊어 치는 명중만큼 진동 (세종 정음진 4타: 틱엔 진동이 없어 4초 뒤 마지막 타까지 조용했다)
			_tick_buzz_done = true
			HitImpact.on_swing(HitImpact.data().skill_step)
	return ok2


## 기술 탄(해일검기·사방 검기)이 적에게 닿을 때마다 한 번에 끊어 치는 명중처럼 (섬광·자국·밀림·퍽). 피해는 탄이 넣었다.
func on_projectile_hit(p: Projectile, hb: HurtBox2D) -> void:
	var en := hb.get_parent() as Enemy if hb else null
	if en == null or not is_instance_valid(en) or player == null:
		return
	SynergyState.on_projectile_hit(self, p, en)
	ImpactExtras.on_projectile_hit(self, en)  # 날아가는 글자 맞힘 (세종 "projectile" 영웅만, 12-16)
	if rout:
		rout.note(self, en)
	var from := en.global_position - p.direction * 200.0
	HitImpact.on_enemy(en, from, HitImpact.data().skill_step, spark_color(), hit_style())
	if not _thud_done:
		_thud_done = true
		HitImpact.on_swing(HitImpact.data().skill_step)
	if skill and skill.vfx_hit:  # 멈춤은 없다: 관통하는 물결이 적마다 끊기지 않고 밀고 나간다
		SkillStageFx.on_hit(skill.vfx_hit, en.global_position, p.direction, p.damage, skill.vfx_level, skill.hit_layer_sfx, skill.shake_once > 0.0)


## 기술이 내리꽂히는 자리: vfx_impact 입자 + (설정돼 있으면) 하늘에서 번개 줄기.
## radius > 0이면 그림을 그 판정 반경에 맞춘다 (판정과 그림 크기가 같아야 "맞을 것 같은" 대로 맞는다).
## fit_radius ≥ 0이면 그림만 그 반지름에 맞춘다 (판정·무대 반응은 radius 그대로; 해룡참 고리 = 칼이 닿는 끝),
## 고리 띠 두께는 radius에 맞췄을 때 그대로 (SkillVfxData.band_inner_uv가 켜진 그림만).
## device_radius >= 0이면 무대 장치는 그림 자리 대신 device_pos·device_radius로 친다 (그림만 옮겨도 판정 그대로).
func impact(pos: Vector2, dir: Vector2 = Vector2.ZERO, radius: float = 0.0, fit_radius: float = -1.0,
		device_pos: Vector2 = Vector2.ZERO, device_radius: float = -1.0) -> void:
	var dp := device_pos if device_radius >= 0.0 else pos
	var dr := device_radius if device_radius >= 0.0 else radius
	if skill and skill.element != &"":
		ElementEvents.emit(skill.element, dp, dr)  # 무대 장치 반응 (들불 붙이기·끄기)
	else:
		ElementEvents.emit(STRIKE, dp, dr)  # 성질 없는 기술도 무대 장치를 친다 (화약통)
	if skill == null or skill.vfx_impact == null:
		return
	var v := skill.vfx_impact
	if v.has_bolt() and fx and GrowthStep.on(v.bolt_from_stage, skill.vfx_level):
		var bs := LookDecor.bolt_style(v)  # 기술 모습 성장: 색·먹 그림자
		fx.add_bolt(pos + Vector2(0, -v.bolt_height), pos, v.bolt_width, v.bolt_time, bs[0], v.bolt_segments,
			v.bolt_jitter, SkillCtxFx.bolt_alpha(self, v), bs[1], bs[2])
		SkillCtxFx.accent_arc(self, v, pos + Vector2(0, -v.bolt_height), pos, v.bolt_width, v.bolt_time)
	if dir.length_squared() < 0.0001 and v.piece_count > 0 and player:
		dir = player.facing  # 조각은 바라보는 방향부터 휘감는다 (SweepRun과 같은 시작)
	if skill.impact_art:
		FxCoverage.cap_k = skill.wide_k()
		Feedback.vfx_burst(v, pos, dir, skill.vfx_level, fit_radius if fit_radius >= 0.0 else radius,
			radius if fit_radius >= 0.0 else 0.0)
		SkillCtxFx.edge_marks(self, v, pos, fit_radius if fit_radius >= 0.0 else radius)
		FxCoverage.cap_k = 1.0
	Feedback.impact_haptic()
	SkillStageFx.play(SkillFxGate.impact_sound(skill), 0.06)


## 늦게 닿는 여운: 그사이 이 시전의 기술(skill)이 다른 것이어도 s의 그림·소리·무대 장치 성질로 (피해는 부르는 쪽이 그대로).
func impact_as(s: SkillDef, pos: Vector2, radius: float, fit_radius: float) -> void:
	var was := skill
	skill = s
	impact(pos, Vector2.ZERO, radius, fit_radius)
	skill = was


## 지연 기술의 예고 (vfx_impact.gather_*): 떨어질·펼쳐질 자리로 기운이 모인다.
func foretell(pos: Vector2) -> void:
	if skill and skill.vfx_impact:
		SkillStageFx.gather(skill.vfx_impact, pos, skill.vfx_level)


## 휘감는 기술: 바라보는 방향부터 vfx_impact.piece_sweep초에 한 바퀴 돌며 targets를 차례로 strike.
## 그림(조각 등장·바늘)도 같은 방향·같은 시간으로 펼친다. 눈금이 있으면 지날 때마다 번쩍.
func sweep(center: Vector2, targets: Array[Enemy], strike: Callable, turns: int = 1) -> SweepRun:
	var v := skill.vfx_impact if skill else null
	var start := player.facing.angle() if player and player.facing.length_squared() > 0.0001 else -PI * 0.5
	var dir_sign := v.piece_dir if v else 1.0
	var t := v.piece_sweep if v and v.piece_count > 0 else 0.0
	var ticks := v.tick_count if v else 0
	var level := skill.vfx_level if skill else 0
	var on_tick := func(i: int) -> void: SkillStageFx.tick(v, center, start, i, level)
	defer_stop = t > 0.0 and Feedback.feel_data().sweep_final_stop > 0.0  # 시작 방향 적(누르는 순간)부터 미룬다
	return SweepRun.new(strike, center, targets, start, dir_sign, t, ticks, on_tick if ticks > 0 else Callable(), _sweep_done, turns)


## 앞으로 펴지는 파도 (해룡참 부채): 적마다 정한 시각(delays)에 벤다. 멈춤은 휘감기와 같이 끝에 한 번 크게 (sweep_final_stop).
func sweep_timed(center: Vector2, targets: Array[Enemy], strike: Callable, t: float, delays: PackedFloat32Array) -> SweepRun:
	defer_stop = t > 0.0 and Feedback.feel_data().sweep_final_stop > 0.0
	return SweepRun.new(strike, center, targets, 0.0, 1.0, t, 0, Callable(), _sweep_done, 1, delays)


## 휘감기가 끝남: 맞힌 적이 있으면 한 번 크게 멈춤 (기술 멈춤 상한 skill_stop_cap × sweep_final_stop 안에서).
func _sweep_done(hits: int) -> void:
	var was := defer_stop
	defer_stop = false
	var f := Feedback.feel_data()
	if was and hits > 0 and hit_stop_enabled and player and player.is_inside_tree() and not FinisherBite.skips_sweep_slow(self):
		GameTime.stop(player.get_tree(), f.skill_stop_cap * clampf(f.sweep_final_stop, 0.0, 1.0), f.sweep_final_scale, 0.0, false, 0.0, &"sweep_final")


## 직선 기술 경로 a→b에 그림 띠 (vfx_impact.strip). 띠가 없으면 아무것도 안 한다.
## hit_width > 0이면 띠 폭 = 그 값 (판정 폭 + 적 몸; 강화 패로 폭이 커지면 그림도 — #229 "긴 물길·넓은 벼락 폭 안 보임").
func strip(a: Vector2, b: Vector2, hit_width: float = -1.0) -> void:
	HeroLine.note(player, skill, a, b)  # 줄 기술(counter_tags "line")이면 그 줄을 적어 둔다 (노량 그림자 닌자)
	if skill and skill.vfx_impact:
		Feedback.vfx_strip_for(skill.vfx_impact, a, b, skill.vfx_level, hit_width)


## a→b 번개 줄기 (vfx_impact에 번개 설정이 있으면 꺾인 번개, 없으면 붓 획). 연쇄·벼락길에 쓴다.
func bolt(a: Vector2, b: Vector2, width: float, duration: float, color: Color) -> void:
	if fx == null:
		return
	var v := skill.vfx_impact if skill else null
	if v and v.has_bolt():
		var bs := LookDecor.bolt_style(v)  # 기술 모습 성장: 색·먹 그림자
		fx.add_bolt(a, b, width, duration, bs[0], v.bolt_segments, v.bolt_jitter, SkillCtxFx.bolt_alpha(self, v), bs[1], bs[2])
		SkillCtxFx.accent_arc(self, v, a, b, width, duration)
	else:
		fx.add_slash(a, b, width, duration, color)


## 화면 흔들림 (Feedback이 없으면 아무 일도 안 함).
func shake(amount: float) -> void:
	Feedback.shake(amount)


## 기술이 남기는 노드(소용돌이 등)를 월드에 붙인다.
func add_to_world(node: Node2D, at: Vector2) -> void:
	var parent := world if world else player.get_parent()
	TickDelay.hold(node, parent)
	parent.add_child(node)
	node.global_position = at
	SkillArtLayer.place(node, fx)  # 바닥 웅덩이는 적 아래 층


## 투사체 생성. configure는 트리에 들어가기 전(_ready 전)에 호출된다.
func spawn_projectile_configured(configure: Callable) -> Projectile:
	if projectile_scene == null:
		return null
	var p := projectile_scene.instantiate() as Projectile
	p.by = player  # 되찾기에 센다 (근접과 같게)
	configure.call(p)
	if summon:
		p.set_meta(BossFrame.SUMMON, true)  # 탄도 갑옷 없이 (Projectile이 맞을 때)
	if break_kind != 0:
		p.set_meta(BossSkillBreak.KIND, break_kind)  # 기술 탄도 기술 무력화 (Projectile이 맞을 때 적에 붙임)
	if DealtBy.on and skill:
		p.set_meta(DealtBy.SHOT, skill.id)
	if skill and skill.element != &"":
		p.set_meta(&"element", skill.element)  # 날아가는 길에 무대 장치 반응 (물결이 불을 끈다)
	p.action_applied.connect(func(hb: HurtBox2D) -> void: on_projectile_hit(p, hb))  # 기술 탄도 맞을 때마다 타격감
	p.global_position = from_pos()
	var parent := world if world else player.get_parent()
	TickDelay.hold(p, parent)
	parent.add_child(p)
	SkillArtLayer.place(p, fx)  # 그림 탄(해일검기 물결 등)은 적 아래 층
	return p


## 타격 불꽃 색: 영웅 근접 색 (없으면 흰색).
func spark_color() -> Color:
	if skill and skill.hit_color.a > 0.0:
		return skill.hit_color
	var a := player.hero.attack if player and player.hero else null
	return Color(a.swing_color, 1.0) if a else Color.WHITE


## 맞은 적 충격 줄기 (HitImpactLayer.Style, -1 = 영웅 것, HitImpact.NO_FLASH = 줄기 없음): 기술이 정했으면 그것 (SkillDef.hit_style).
func hit_style() -> int:
	var hs := skill.effective_hit_style() if skill else 0
	if hs == 0:
		return -1
	return HitImpact.NO_FLASH if hs == 6 else hs - 1
