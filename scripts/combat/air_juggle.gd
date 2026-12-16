class_name AirJuggle
extends RefCounted
## 띄워서 패기 (사용자 12-16 광개토 안 B): 적마다 EnemyAir 하나 (메타), 잡몹만 띄운다.
## - 띄우기 launch: 기술 칸 air_launch_px (광개토 뇌진격 마지막 박·정복자의 일격). 뜬 동안 쫓지도 치지도 못한다 (공격 예고 끊김,
##   기절 대신 공중 — 뇌진격 기절이 띄운 몸을 바로 내려놓던 것).
## - 다시 띄우기 relift: 평타 air_relift(광개토 2타)·기술 air_hold(낙뢰·벽력돌파)가 공중 적을 맞히면. 상한은 난이도마다 (낙법).
## - 내리꽂기 slam: 평타 air_slam 강타(광개토 3타)가 공중 적을 바닥으로. 닿으면 착지 묶임 (어려움부터 서서 내려옴).
## - 살짝 뜸 pop: 그림만 (순신 칼바람), 싸움은 그대로.
## 잡몹만: 우두머리·정예급(맞음 반응 등급이 졸병이 아님)은 안 뜬다, 무거운 잡몹은 반 높이, 못 움직이는 것은 안 뜬다.

const META := &"air"


static func data() -> AirJuggleData:
	return AirJuggleData.get_default()


static func of(en: Enemy) -> EnemyAir:
	return en.get_meta(META) as EnemyAir if en != null and en.has_meta(META) else null


static func _air_of(en: Enemy) -> EnemyAir:
	var a := of(en)
	if a == null:
		a = EnemyAir.new()
		en.set_meta(META, a)
	return a


## 높이 배율: 0 = 안 뜸 (우두머리·정예급·숨은 적·죽은 적·못 움직이는 것), 무거운 잡몹 heavy_mult, 그 밖 1.
## 스위치와 상관없다 (EnemyLaunch 끌려 뜸도 이 배율을 쓴다 — 정예가 40% 높이로 뜨던 것).
static func lift_scale(en: Enemy) -> float:
	if en == null or not is_instance_valid(en) or en.data == null or en.health == null or en.health.is_dead():
		return 0.0
	if en.data.is_boss or en.data.is_elite or en.data.boss_feel != null or EnemyLeap.is_hidden(en):
		return 0.0
	if en.reaction and en.reaction.tier != HitReaction.Tier.TRASH:
		return 0.0
	var d := data()
	var k := en.data.knockback_scale * (en.poise.knockback_mult() if en.poise else 1.0)
	if k <= d.still_k:
		return 0.0
	return d.heavy_mult if k < d.heavy_below else 1.0


## 띄우기 (px = 높이). 띄웠으면 true.
static func launch(en: Enemy, px: float) -> bool:
	var d := data()
	if not d.enabled or px <= 0.0:
		return false
	var s := lift_scale(en)
	if s <= 0.0:
		return false
	var a := _air_of(en)
	var fresh := not a.active()
	var ok := a.launch(px * s, d.gravity(), d.cap_for(en.difficulty_mode), true)
	if ok and fresh and AirLook.on():
		AirSlamFx.on_launch(en, AirLook.lift(px * s))  # 땅에서 처음 뜸: 발밑 흙기둥 (위로 읽기)
	if ok or a.flying_held():  # 상한에 걸려 안 올라도 이미 띄워진 몸이면 같은 기술의 기절을 지운다 (독립 검토 12-16)
		en._stun_left = 0.0  # 공중이 기절을 대신한다 (내려앉으면 착지 묶임)
		if en.attack:
			en.attack.cancel()  # 뜬 몸은 치지 못한다: 공격 예고 끊김
	return ok


## 띄우며 벌릴 방향 (뇌진격): 띄울 수 있는 잡몹을 가운데 둘레 각으로 줄 세워, 평균 각을 가운데로 고른 간격 부채.
## 반환: 인스턴스 id → 바깥 방향 (못 뜨는 적은 없음). 같은 판·같은 자리면 늘 같은 결과 (난수 없음).
static func spread_dirs(targets: Array, center: Vector2) -> Dictionary:
	var d := data()
	var out := {}
	var list: Array = []
	var sum := Vector2.ZERO
	for t in targets:
		var en := t as Enemy
		if en == null or lift_scale(en) <= 0.0:
			continue
		var off := en.global_position - center
		var dir := off.normalized() if off.length_squared() > 0.01 else Vector2.RIGHT
		sum += dir
		list.append([dir.angle(), en])
	if list.is_empty() or d.spread_px <= 0.0:
		return out
	var mean := sum.angle() if sum.length_squared() > 0.0001 else 0.0
	list.sort_custom(func(a: Array, b: Array) -> bool: return angle_difference(mean, a[0]) < angle_difference(mean, b[0]))
	var n := list.size()
	var step := minf(deg_to_rad(d.spread_step_deg), PI / maxf(n - 1, 1))  # 다 합쳐 ±90° 안
	for i in n:
		out[(list[i][1] as Enemy).get_instance_id()] = Vector2.from_angle(mean + (i - (n - 1) * 0.5) * step)
	return out


## 띄운 몸을 dir 쪽으로 spread_px만큼 (넉백 — 끌어당김 위에 더해진다, 무거운 잡몹은 반).
static func spread(en: Enemy, dir: Vector2) -> void:
	if dir == Vector2.ZERO or not flying(en):
		return
	en.knockback += dir * data().spread_px * en.knockback_damping * lift_scale(en)  # 감쇠 knockback_damping → 간 거리 ≈ v / damping


## 공중에서 맞음: 다시 띄우기 (상한 안). 다시 띄웠으면 true.
static func relift(en: Enemy) -> bool:
	var d := data()
	var a := of(en)
	if not d.enabled or a == null or not a.disabled:
		return false
	return a.relift(d.relift_px * maxf(lift_scale(en), 0.0))


## 강타가 공중 적을 바닥으로. 내리꽂았으면 true.
static func slam(en: Enemy) -> bool:
	var a := of(en)
	if not data().enabled or a == null or not a.disabled:
		return false
	var h := AirLook.height(en)
	var side := AirLook.side_px(en)
	if not a.slam(data().slam_speed):
		return false
	AirSlamFx.on_slam(en, h, side)  # 맞은 (그린) 높이·좌우 → 발 먹 자취
	return true


## 그림만 살짝 뜸 (싸움 그대로). 이미 떠 있으면 그대로.
static func pop(en: Enemy, px: float) -> bool:
	var d := data()
	if not d.enabled or px <= 0.0:
		return false
	var s := lift_scale(en)
	var a := of(en)
	if s <= 0.0 or (a and a.active()):
		return false
	_air_of(en).launch(px * s, d.gravity(), 0, false)
	return true


## Enemy 물리 걸음마다 (기절보다 먼저): 높이를 굴리고, 쫓지도 치지도 못하는 공중이면 true.
static func tick(en: Enemy, delta: float) -> bool:
	var a := of(en)
	if a == null or not a.active():
		return false
	var d := data()
	if a.tick(delta, d.drop_after, d.drop_mult):
		var held := a.disabled
		if a.slammed:
			AirSlamFx.on_land(en)  # 내리꽂힌 몸이 땅에: 발밑 먹 먼지·흔들림
		a.clear()
		AirLook.land(en)
		if held and en.difficulty_mode < d.tech_mode and d.land_stun > 0.0:
			en._stun_left = maxf(en._stun_left, d.land_stun)  # 내려앉은 뒤 잠깐 무방비
		return held
	return a.disabled


## 기술이 맞힘 (SkillContext.hit): air_hold면 공중 잡몹 다시 띄우기, air_pop_px면 살짝 뜸.
static func on_skill_hit(skill: SkillDef, en: Enemy) -> void:
	if skill.air_hold:
		relift(en)
	if skill.air_pop_px > 0.0:
		pop(en, skill.air_pop_px)


## 평타가 맞힘 (MeleeStrike): 강타면 air_slam 내리꽂기, 아니면 air_relift 다시 띄우기.
static func on_melee(en: Enemy, d: BasicAttackData, heavy: bool) -> void:
	if heavy and d.air_slam:
		slam(en)
	elif not heavy and d.air_relift:
		relift(en)


## 그림 높이 (px).
static func height(en: Enemy) -> float:
	var a := of(en)
	return a.h if a else 0.0


## 띄워서 패는 중 (나는 동작).
static func flying(en: Enemy) -> bool:
	var a := of(en)
	return a != null and a.active() and a.disabled


## 죽으면 공중 몸을 내려놓는다 (쓰러지는 몸이 허공에 남지 않게 — 죽은 몸은 물리가 멈춘다).
static func on_died(en: Enemy) -> void:
	var a := of(en)
	AirLook.land(en)
	if a:
		a.clear()
