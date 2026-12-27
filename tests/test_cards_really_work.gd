extends GdUnitTestSuite
## 헛패 없음 — 정말 써서 (메인 12-24, '여진'이 값 줄은 있는데 게임에선 한 번도 안 오던 것 뒤): 네 영웅의 기술 패와 큰 변형마다
## 진짜 자료 · 진짜 시전 길(SkillCaster → SkillFlow → 진행)로 기술을 한 번 내고, 같은 단계의 패 없는 판과 견준다.
## 맞은 수 · 피해 · 기절 · 느림 · 뜸 · 밀린 거리 · 체력 되찾음 · 쿨타임 가운데 하나도 안 다르면 헛패. 결정적이라 (같은 씨·같은 자리) 다르면 정말 그 패 때문이다.
## 모습 단계는 견주는 두 판을 똑같이 맞춘다 (단계가 올라 달라진 것을 패 몫으로 세지 않게). 모으기·쿨타임·막기 같은 기본 패는 여기 없다 (기술을 안 바꾼다).

const Rig := preload("res://tests/hero_dps_rig.gd")
const SLOTS := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE, &"counter": SkillCaster.Slot.COUNTER}
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const LEAD := "res://data/enemies/waegun_commander.tres"
const SECS := 7.0
const FOES := 36  ## 70~450px에 10px쯤 간격: 한 장 넓어진 몫(11px~)도 잡힌다
const STAGES := [0, 3]  ## 모습 단계
const STRICT := [&"critter_more"]  ## 센 적 앞에서도 꼭 달라져야 하는 패 (벌레는 센 적에게 몰린다: 물기 전에 털리면 헛패가 된다. 한 입 더는 센 적 앞에선 큰 나비로 돌아온다: test_big_butterfly_real)

const TIMES := {&"sign_storm": 3, &"major_trail": 2}  ## 여러 번 써야 켜지는 패: 셋째 해룡참 · 앞 파도격이 남긴 길 (견주는 판도 같은 번 쓴다)
const GAP := 90  ## 거듭 쓰는 사이 틀
const THIN := [&"pado_long", &"jeong_wide", &"star_dmg"]  ## 한 장 차이가 적 간격(10px)보다 얇은 패: 세 장을 한꺼번에 얹어 견준다

var _base := {}
var _top := false
var _mode := -1


func before_test() -> void:
	_top = SkillGrowthData.top_open
	_mode = SkillGrowthData.mode


func after_test() -> void:
	SkillGrowthData.top_open = _top
	SkillGrowthData.mode = _mode
	SynergyState.reset()


## [맞은 수, 피해, 기절 틀, 느림 몫, 뜬 틀, 밀린 px, 되찾은 체력, 쿨타임]
func _use(hero: String, slot: StringName, stage: int, id: StringName = &"", stacks: int = 0, lead: bool = true, times: int = 1) -> Array:
	await get_tree().physics_frame
	seed(5)
	var rig := Rig.new(self)
	rig.setup(load("res://data/heroes/%s.tres" % hero))
	SkillGrowthData.mode = -1
	SkillGrowthData.top_open = true
	var b := RunBuild.new()
	b.begin(rig.p, rig.caster, rig.atk)
	rig.p.grant_invulnerability(100000.0)
	for i in stacks:
		b.apply(_cards(b.hero)[id])
	var def := b.hero.kit.get(slot) as SkillDef
	var rowed := id != &"" and (_cards(b.hero)[id] as UpgradeDef).row != &""
	if not rowed:  # 두 줄 패(넓게·많이)는 장 수가 모습 단계를 정한다 (SkillRows): 시험이 덮어쓰면 단계로 크기가 바뀌는 칼바람·울돌목이 안 바뀐 것으로 보인다
		def.vfx_level = SkillGrowthData.get_default().stage_from[stage]
	var hits := [0]
	for i in FOES:
		var d := (load(LEAD if i == 0 and lead else SOLDIER) as EnemyData).duplicate() as EnemyData
		d.max_hp = 1000000
		d.move_speed = 0.0
		d.attack = null
		var e := rig.enemy(d, Vector2.from_angle(i * 2.39996) * (70.0 + 380.0 * i / FOES))  # 70~450px에 고르게: 조금만 넓어져도 새로 닿는 적이 있다
		e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: hits[0] += 1)
		rig.list.append(e)
	var h := rig.p.get_node("Health") as Health
	h.current = 1
	var at: Array = rig.list.map(func(e: Enemy) -> Vector2: return e.global_position)
	rig.solo(SLOTS[slot], 0.0)
	var cd := float(rig.caster._cd[SLOTS[slot]])
	var stun := 0
	var slow := 0.0
	var air := 0
	for f in roundi(SECS * 60.0):
		if f > 0 and f % GAP == 0 and f / GAP < times:
			rig.caster._cd[SLOTS[slot]] = 0.0
			rig.solo(SLOTS[slot], 0.0)
		_tick(rig)
		if f == 40:
			cd = maxf(cd, float(rig.caster._cd[SLOTS[slot]]))
		for e: Enemy in rig.list:
			stun += 1 if e._stun_left > 0.0 else 0
			slow += 1.0 - e.speed_scale()
			air += 1 if AirJuggle.flying(e) else 0
	var moved := 0.0
	for i in FOES:
		moved += (rig.list[i] as Enemy).global_position.distance_to(at[i])
	var out := [hits[0], rig.total(), stun, snappedf(slow, 0.01), air, snappedf(moved, 0.1), h.current - 1, snappedf(cd, 0.001)]
	rig.teardown()
	return out


## 한 틱 (HeroDpsRig.solo의 몸과 같은 차례).
func _tick(rig: Rig) -> void:
	rig.t += Rig.DT
	rig.p._physics_process(Rig.DT)
	rig.caster.tick(Rig.DT, rig.t)
	rig._world()
	for e: Enemy in rig.list:
		e._physics_process(Rig.DT)
	Rig.World.step_tweens(get_tree(), Rig.DT)


func _cards(h: HeroData) -> Dictionary:
	var out := {}
	for u: UpgradeDef in h.upgrade_pool.upgrades + (h.major_pool.upgrades if h.major_pool else []):
		if u:
			out[u.id] = u
	for br in h.upgrade_pool.branches:
		if br and br.reward:
			out[br.reward.id] = br.reward
	return out


func _slot_of(u: UpgradeDef) -> StringName:
	for m in u.mods:
		if m and SLOTS.has(m.target):
			return m.target
	return &""


func _dead(hero: String) -> Array:
	var bad := []
	var all := _cards(load("res://data/heroes/%s.tres" % hero))
	for id: StringName in all:
		var u: UpgradeDef = all[id]
		var slot := _slot_of(u)
		if u.weight <= 0.0 or slot == &"":
			continue
		if id == &"pado_long":
			continue  # 굵기 상한 56 (사용자 규칙 "3단계의 절반 이하")이라 드문 떼에서는 더 맞는 적이 없을 수 있다: 굵기는 test_skill_rows_heroes
		for stage: int in STAGES:
			if u.row != &"" and stage > 0:
				continue  # 두 줄 셈에는 따로 오르는 단계가 없다
			for k in ([u.max_stacks] if THIN.has(id) else [1] if u.max_stacks <= 1 or stage == 0 else [1, u.max_stacks]):
				var same := 0
				var times := int(TIMES.get(id, 1))
				var before: int = 0 if THIN.has(id) or u.row == &"wide" else k - 1  # 넓게 (두 줄 셈): 장마다의 크기는 test_skill_rows_heroes가 보고, 여기서는 한 줄을 통째로
				for lead: bool in [true, false]:  # 중장이 끼어 있을 때, 졸병뿐일 때
					var was: Array = await _use(hero, slot, stage, id, before, lead, times) if before > 0 or times > 1 else await _bare(hero, slot, stage, lead)  # 마지막 장도 앞 장보다 달라야 한다
					var now: Array = await _use(hero, slot, stage, id, k, lead, times)
					print("[works] %s %s %d단계 %d장 %s %s → %s" % [hero, id, stage, k, "중장" if lead else "졸병", was, now])
					if now == was:
						same += 1
						if lead:
							print("[중장 앞 헛패] %s %s %d단계 %d장째" % [hero, id, stage, k])
					elif lead:
						break  # 달라졌으면 졸병 판은 볼 것 없다
				if same == 2 or (same == 1 and slot == &"tap" and hero == "shin_saimdang" and STRICT.has(id)):
					bad.append("%s %s %d단계 %d장째" % [hero, id, stage, k])
	return bad


func _bare(hero: String, slot: StringName, stage: int, lead: bool) -> Array:
	var key := "%s %s %d %s" % [hero, slot, stage, lead]
	if not _base.has(key):
		_base[key] = await _use(hero, slot, stage, &"", 0, lead)
		assert_array(await _use(hero, slot, stage, &"", 0, lead)).override_failure_message("같은 판이 두 번 다르게 돎: " + key).is_equal(_base[key])
		assert_int(int(_base[key][0])).override_failure_message("기술이 하나도 안 맞음: " + key).is_greater(0)
	return _base[key]


func _check(hero: String) -> void:
	var bad := await _dead(hero)
	for line: String in bad:
		print("[헛패] ", line)
	assert_array(bad).override_failure_message("써도 아무것도 안 달라지는 패: %s" % [bad]).is_empty()


## 영웅마다 하나씩 (시험 돌리는 도구가 test_parameters를 못 센다).
func test_yi_sun_sin_cards_change_a_real_cast() -> void:
	await _check("yi_sun_sin")


func test_gwanggaeto_cards_change_a_real_cast() -> void:
	await _check("gwanggaeto")


func test_sejong_cards_change_a_real_cast() -> void:
	await _check("sejong")


func test_shin_saimdang_cards_change_a_real_cast() -> void:
	await _check("shin_saimdang")
