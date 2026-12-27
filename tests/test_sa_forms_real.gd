extends GdUnitTestSuite
## 사임당 변형을 진짜 싸움 틀에서 (32): 진짜 연타 · 매화 · 대장의 공격과 털기 (BossShake·CritterSwat) 속 피해. [forms-real] 줄에 수를 남긴다.
## 대장은 매화 없이는 완성보다 세지 않고, 매화와 함께면 조금 세다 (풀벌레 너프 역사, 메인 12-26).

const Rig := preload("res://tests/hero_dps_rig.gd")
const SECS := 45.0
const FULL := {&"critter_more": 3, &"critter_long": 3, &"major_butterflies": 1, &"ink_dmg": 3, &"ink_long": 3, &"ink_splash": 1}
const FOES := {"떼": ["waegun_soldier"], "섞임": ["waegun_commander"], "대장": ["waegun_commander", "boss_general"], "정예": ["elite_warrior_captain"]}


## 대장(boss_general)·매화: 씨마다 서는 자리를 조금 달리한다 (각 ±34도, 거리 90~150). 한 자리에서는 씨 열둘이 거의 같은 싸움이라
## 러너 CPU가 다르면 (AMD·Intel) 한 틱 어긋나 열둘이 함께 갈려 대장 합이 16756~20204로 뛰었다 (12-27). 중장은 어디서나 같아 그대로.
static func _stand(run_seed: int) -> Vector2:
	return Vector2(0, -90.0 - 60.0 * fmod(run_seed * 0.618034, 1.0)).rotated(1.2 * (fmod(run_seed * 0.754878, 1.0) - 0.5))


func _fight(ground: String, foe: String, form: StringName, plum: bool, run_seed: int) -> Dictionary:
	await get_tree().physics_frame
	var rig := Rig.new(self)
	rig.setup(load("res://data/heroes/shin_saimdang.tres"))
	seed(run_seed)
	FightRng.seed_run(run_seed)
	var b := RunBuild.new()
	b.begin(rig.p, rig.caster, rig.atk)
	rig.all_skills = plum
	var cards := FULL.duplicate()
	if form != &"":
		cards[form] = 1
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades:
		for i in int(cards.get(u.id, 0)):
			b.apply(u)
	var d := (load("res://data/enemies/%s.tres" % foe) as EnemyData).duplicate() as EnemyData
	d.max_hp = 10000000
	if ground in ["떼", "섞임", "다섯"]:
		var troop := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
		troop.max_hp = 10000000
		for i in 10 if ground == "떼" else 5:
			rig.list.append(rig.enemy(troop, Vector2.from_angle(TAU * i / 5.0 + 0.3) * (120.0 + 70.0 * (i / 5))))
	var e: Enemy = null
	var big := [0]  # 벌레가 중장·대장·정예에게 준 피해
	if not ground in ["떼", "다섯"]:
		var at := Vector2(0, -120)
		if plum and foe == "boss_general":
			at = _stand(run_seed)
		e = rig.enemy(d, at)
		rig.list.append(e)
		e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, applied: int) -> void:
			big[0] += applied if rig.src.begins_with("1번") or rig.src.begins_with("3번") else 0)
	rig.run(SECS, func() -> void:
		if e:
			BossShake.tick(e))
	var bugs := 0
	var ink := 0
	for k: String in rig.tally:
		bugs += int(rig.tally[k]) if k.begins_with("1번") or k.begins_with("3번") else 0
		ink += int(rig.tally[k]) if k.begins_with("2번") else 0
	rig.teardown()
	return {"벌레": bugs, "먹": ink, "졸병": bugs - big[0]}


## 이 묶음이 재는 자리: 대장은 test_sa_forms_real_boss가 나란히 (혼자 16분까지 걸려 둘로 나눔, 12-27).
func _grounds() -> Array:
	return ["떼", "섞임", "정예"]


func test_forms_in_a_real_fight() -> void:
	print("[forms-real] CPU %s" % OS.get_processor_name())  # 값이 러너 CPU를 탄다: 떨어지면 이것부터 견준다
	for ground: String in _grounds():
		for plum: bool in [false, true]:
			var sums := {}
			for form: StringName in [&"", &"critter_flutter", &"major_focus", &"major_cloud", &"ink_spatter"]:
				var sum := {"벌레": 0, "먹": 0, "졸병": 0}
				for foe: String in FOES[ground]:
					var twice := plum and foe == "boss_general"  # 대장은 씨 스물넷을 열둘 몫으로 (중장과 같은 무게)
					var part := {"벌레": 0, "먹": 0, "졸병": 0}
					for s in range(5, 29 if twice else (17 if ground in ["대장", "정예"] and plum else 9)):  # 대장·정예 하나 앞은 씨 넷이면 ±15% 흔들린다
						var got: Dictionary = await _fight(ground, foe, form, plum, s)
						for k: String in part:
							part[k] += got[k]
					for k: String in part:
						sum[k] += roundi(part[k] / 2.0) if twice else part[k]
				sums[form] = sum
				print("[forms-real] %s|%s|%s|%s" % [ground, "매화" if plum else "벌레만", form if form else &"완성", sum])
			var bug := func(f: StringName) -> float: return float(sums[f]["벌레"]) / maxf(sums[&""]["벌레"], 1.0)
			if ground == "대장" and not plum:  # 붙어 물기만으로는 어느 변형도 완성보다 세지 않다
				for f: StringName in sums:  # 완성이 거의 0이라 배수 대신 숫자로: 한 싸움 (45초)에 서른 아래
					assert_int(int(sums[f]["벌레"])).override_failure_message(str(f)).is_less(30 * 4 * FOES[ground].size())
			elif ground == "대장":
				# 위쪽 0.88 → 0.92 (12-27 메인): 묶음·혼자 차이(0.01)가 여유보다 컸고, 완성보다 약하면 되는 쪽
				assert_float(bug.call(&"critter_flutter")).is_between(0.62, 0.92)  # 대장전에서 헛패가 되지 않게 매화로만 돌려받는다
				assert_float(bug.call(&"major_focus")).is_between(1.05, 1.3)
				assert_float(float(sums[&"major_cloud"]["먹"]) / maxf(sums[&""]["먹"], 1.0)).is_between(1.15, 1.35)
			elif ground == "떼":
				assert_float(bug.call(&"critter_flutter")).is_between(1.15, 1.35)
				assert_float(bug.call(&"major_focus")).is_between(0.7, 1.1)
				if plum:
					assert_float(float(sums[&"ink_spatter"]["먹"]) / maxf(sums[&""]["먹"], 1.0)).is_between(1.15, 1.35)
			elif ground == "섞임" and plum:
				assert_float(bug.call(&"critter_flutter")).is_greater_equal(1.0)
			elif ground == "섞임":
				# 완성의 1.6배 이하 → 같은 졸병 다섯만 있을 때 이하 (메인 12-27): 번지는 나비는 중장이 곁에 있어도 졸병부터 물고 완성의 벌레는 중장에게 끌려가, 완성과의 배수는 뜻이 없다
				var alone := 0
				for s in range(5, 9):
					alone += int((await _fight("다섯", FOES["떼"][0], &"critter_flutter", false, s))["졸병"])
				print("[forms-real] 번지는 나비 졸병 다섯: 중장과 함께 %d, 졸병만 %d" % [sums[&"critter_flutter"]["졸병"], alone])
				assert_int(sums[&"critter_flutter"]["졸병"]).is_less_equal(alone)
				assert_float(bug.call(&"major_focus")).is_greater_equal(0.5)  # 대장이 털어도 곁의 적으로 옮겨 앉는다
			elif ground == "정예":
				assert_float(bug.call(&"critter_flutter")).is_between(0.55, 1.15)
				assert_float(bug.call(&"major_focus")).is_between(1.08, 1.4)
