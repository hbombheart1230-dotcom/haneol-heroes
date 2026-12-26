extends GdUnitTestSuite
## 사임당 변형을 진짜 싸움 틀에서 (32): 진짜 연타 · 매화 · 대장의 공격과 털기 (BossShake·CritterSwat) 속 피해. [forms-real] 줄에 수를 남긴다.
## 대장은 매화 없이는 완성보다 세지 않고, 매화와 함께면 조금 세다 (풀벌레 너프 역사, 메인 12-26).

const Rig := preload("res://tests/hero_dps_rig.gd")
const SECS := 45.0
const FULL := {&"critter_more": 3, &"critter_long": 3, &"major_butterflies": 1, &"ink_dmg": 3, &"ink_long": 3, &"ink_splash": 1}
const FOES := {"떼": ["waegun_soldier"], "섞임": ["waegun_commander"], "대장": ["waegun_commander", "boss_general"], "정예": ["elite_warrior_captain"]}


func _fight(ground: String, foe: String, form: StringName, plum: bool, run_seed: int, tune: Dictionary) -> Dictionary:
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
	for k: String in tune:
		var on: SkillDef = b.hero.kit.dash if k == "burst_ratio" else b.hero.kit.tap
		if float(on.get(k)) > 0.0:
			on.set(k, tune[k])
	var d := (load("res://data/enemies/%s.tres" % foe) as EnemyData).duplicate() as EnemyData
	d.max_hp = 10000000
	if ground in ["떼", "섞임"]:
		var troop := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
		troop.max_hp = 10000000
		for i in 10 if ground == "떼" else 5:
			rig.list.append(rig.enemy(troop, Vector2.from_angle(TAU * i / 5.0 + 0.3) * (120.0 + 70.0 * (i / 5))))
	var e: Enemy = null
	if ground != "떼":
		e = rig.enemy(d, Vector2(0, -120))
		rig.list.append(e)
	rig.run(SECS, func() -> void:
		if e:
			BossShake.tick(e))
	var bugs := 0
	var ink := 0
	for k: String in rig.tally:
		bugs += int(rig.tally[k]) if k.begins_with("1번") or k.begins_with("3번") else 0
		ink += int(rig.tally[k]) if k.begins_with("2번") else 0
	rig.teardown()
	return {"벌레": bugs, "먹": ink}


func test_forms_in_a_real_fight() -> void:
	for ground: String in FOES:
		for plum: bool in [false, true]:
			var sums := {}
			for row: Array in [[&"", {}], [&"critter_flutter", {}], [&"major_focus", {}], [&"major_cloud", {}], [&"ink_spatter", {}]]:
				var form: StringName = row[0]
				var tune: Dictionary = row[1]
				var sum := {"벌레": 0, "먹": 0}
				for foe: String in FOES[ground]:
					for s in range(5, 17 if ground == "대장" and plum else 9):  # 대장 앞은 씨 넷이면 ±15% 흔들린다
						var got: Dictionary = await _fight(ground, foe, form, plum, s, tune)
						for k: String in sum:
							sum[k] += got[k]
				if tune.is_empty():
					sums[form] = sum
				print("[forms-real] %s|%s|%s%s|%s" % [ground, "매화" if plum else "벌레만", form if form else &"완성", tune, sum])
			var bug := func(f: StringName) -> float: return float(sums[f]["벌레"]) / maxf(sums[&""]["벌레"], 1.0)
			if ground == "대장" and not plum:  # 붙어 물기만으로는 어느 변형도 완성보다 세지 않다
				for f: StringName in sums:  # 완성이 거의 0이라 배수 대신 숫자로: 한 싸움 (45초)에 서른 아래
					assert_int(int(sums[f]["벌레"])).override_failure_message(str(f)).is_less(30 * 4 * FOES[ground].size())
			elif ground == "대장":
				assert_float(bug.call(&"critter_flutter")).is_between(0.62, 0.88)  # 대장전에서 헛패가 되지 않게 매화로만 돌려받는다
				assert_float(bug.call(&"major_focus")).is_between(1.05, 1.3)
				assert_float(float(sums[&"major_cloud"]["먹"]) / maxf(sums[&""]["먹"], 1.0)).is_between(1.15, 1.35)
			elif ground == "떼":
				if plum:
					assert_float(bug.call(&"critter_flutter")).is_between(1.15, 1.35)
				assert_float(bug.call(&"major_focus")).is_less_equal(1.1)
				if plum:
					assert_float(float(sums[&"ink_spatter"]["먹"]) / maxf(sums[&""]["먹"], 1.0)).is_between(1.15, 1.32)
			elif ground == "섞임" and not plum:
				assert_float(bug.call(&"critter_flutter")).is_less_equal(1.6)
				assert_float(bug.call(&"major_focus")).is_greater_equal(0.5)  # 대장이 털어도 곁의 적으로 옮겨 앉는다
			elif ground == "정예":
				assert_float(bug.call(&"major_focus")).is_between(1.08, 1.4)
