extends GdUnitTestSuite
## 사임당 변형을 진짜 싸움 틀에서 (32): 진짜 연타 · 매화 · 대장의 공격과 털기 (BossShake·CritterSwat) 속 피해. [forms-real] 줄에 수를 남긴다.
## 대장은 매화 없이는 완성보다 세지 않고, 매화와 함께면 조금 세다 (풀벌레 너프 역사, 메인 12-26).

const Rig := preload("res://tests/hero_dps_rig.gd")
const SECS := 45.0
const FULL := {&"critter_more": 3, &"critter_long": 3, &"major_butterflies": 1, &"ink_dmg": 3, &"ink_long": 3, &"ink_splash": 1}
const FOES := {"대장": ["waegun_commander", "boss_general"], "정예": ["elite_warrior_captain"]}


func _fight(foe: String, form: StringName, plum: bool, run_seed: int, tune: Dictionary) -> Dictionary:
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
	var e := rig.enemy(d, Vector2(0, -120))
	rig.list.append(e)
	rig.run(SECS, func() -> void: BossShake.tick(e))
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
			for row: Array in [[&"", {}], [&"critter_flutter", {"flutter_to_boss": 0.1}], [&"critter_flutter", {"flutter_to_boss": 0.45}],
					[&"major_focus", {"prey_ratio": 4.5, "prey_hold": 0.3, "prey_to_boss": 0.3, "bites": 10}], [&"major_focus", {"prey_ratio": 2.0, "prey_hold": 0.6, "prey_to_boss": 0.3, "bites": 10}],
					[&"major_cloud", {"burst_ratio": 14.0}], [&"major_cloud", {"burst_ratio": 24.0}]]:
				var form: StringName = row[0]
				var tune: Dictionary = row[1]
				var sum := {"벌레": 0, "먹": 0}
				for foe: String in FOES[ground]:
					for s in [5, 6, 7, 8]:
						var got: Dictionary = await _fight(foe, form, plum, s, tune)
						for k: String in sum:
							sum[k] += got[k]
				sums[form] = sum
				print("[forms-real] %s|%s|%s%s|%s" % [ground, "매화" if plum else "벌레만", form if form else &"완성", tune, sum])
