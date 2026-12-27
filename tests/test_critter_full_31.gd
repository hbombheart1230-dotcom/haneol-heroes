extends GdUnitTestSuite
## 풀벌레 나비 수와 피해 (31): 진짜 연타 · 털기 속에서 잰다. [critter-full] 줄: 판|손|패|떼 피해|대장 피해|가장 많을 때|평균 마릿수.
## 완성에서 서른이 화면을 덮던 것을 29처럼 크고 적은 나비 여덟 (갈라지는 순간 열, 대장에게는 다섯)로. 줄인 몫은 옆 졸병으로 옮겨 앉아 문다.

const Rig := preload("res://tests/hero_dps_rig.gd")
const SECS := 30.0
const HANDS := {
	"0장": {},
	"많이1": {&"critter_long": 1},
	"많이3": {&"critter_long": 3},
	"완성": {&"critter_more": 3, &"critter_long": 3, &"major_butterflies": 1},
}


func _fight(ground: String, cards: Dictionary, plum: bool, run_seed: int) -> Dictionary:
	await get_tree().physics_frame
	var rig := Rig.new(self)
	rig.setup(load("res://data/heroes/shin_saimdang.tres"))
	seed(run_seed)
	FightRng.seed_run(run_seed)
	var b := RunBuild.new()
	b.begin(rig.p, rig.caster, rig.atk)
	rig.all_skills = plum
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades:
		for i in int(cards.get(u.id, 0)):
			b.apply(u)
	if ground == "정예":
		rig.list.append(rig.enemy(_tough("elite_warrior_captain"), Vector2(0, -120)))
	if ground == "중장병":
		rig.list.append(rig.enemy(_tough("waegun_heavy"), Vector2(0, -120)))
	if ground in ["떼", "섞임", "중장떼"]:
		for i in 10 if ground == "떼" else 5:
			rig.list.append(rig.enemy(_tough("waegun_soldier"), Vector2.from_angle(TAU * i / 5.0 + 0.3) * (120.0 + 70.0 * (i / 5))))
	var boss: Enemy = null
	var big := [0]
	if ground in ["섞임", "대장", "중장떼"]:
		boss = rig.enemy(_tough("waegun_heavy" if ground == "중장떼" else "waegun_commander"), Vector2(0, -120))
		rig.list.append(boss)
		boss.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, applied: int) -> void:
			big[0] += applied if rig.src.begins_with("1번") or rig.src.begins_with("3번") else 0)
	var got := {"most": 0, "sum": 0, "n": 0}
	rig.run(SECS, func() -> void:
		if boss:
			BossShake.tick(boss)
		var n := get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()
		got["most"] = maxi(got["most"], n)
		got["sum"] += n
		got["n"] += 1)
	var dmg := 0
	for k: String in rig.tally:
		dmg += int(rig.tally[k]) if k.begins_with("1번") or k.begins_with("3번") else 0
	rig.teardown()
	return {"dmg": dmg - big[0], "boss": big[0], "most": got["most"], "mean": float(got["sum"]) / got["n"]}


func _tough(id: String) -> EnemyData:
	var d := (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate() as EnemyData
	d.max_hp = 10000000
	return d


## 고치기 전 31 (81068f88, 보통): [벌레만, 매화 함께]
const BOSS_WAS := [188, 1888]
const BOSS_PLUM_29 := 594
const ELITE_WAS := [2692, 9247]
const HEAVY_WAS := [8201, 5990]
const CROWD_29 := [3695, 3167]
const BESIDE_HEAVY_29 := [9653, 2948]  ## 중장병 하나 + 졸병 다섯에서 졸병이 받은 피해 (29, 씨 열둘)


func test_full_is_few_big_butterflies_and_the_damage_holds() -> void:
	SkillGrowthData.mode = 0
	for ground: String in ["떼", "섞임", "정예", "중장병", "대장", "중장떼"]:
		for plum: bool in [false, true]:
			var last := {"dmg": 0, "boss": 0, "mean": 0.0}
			var i := 1 if plum else 0
			for hand: String in HANDS:
				var sum := {"dmg": 0, "boss": 0, "most": 0, "mean": 0.0}
				for s in [5, 6, 7, 8]:
					var r: Dictionary = await _fight(ground, HANDS[hand], plum, s)
					sum["dmg"] += int(r["dmg"]) / 4
					sum["boss"] += int(r["boss"]) / 4
					sum["most"] = maxi(sum["most"], r["most"])
					sum["mean"] += r["mean"] / 4.0
				print("[critter-full] %s|%s|%s|%d|%d|%d|%.1f" % [ground, "매화" if plum else "벌레만", hand, sum["dmg"], sum["boss"], sum["most"], sum["mean"]])
				assert_int(sum["most"]).override_failure_message("%s %s" % [ground, hand]).is_less_equal(5 if ground == "대장" else 10)
				if ground == "떼" and not plum:
					assert_float(sum["mean"]).override_failure_message(hand).is_greater(last["mean"])
				if hand == "완성" and ground == "떼":
					assert_int(sum["dmg"]).is_greater(last["dmg"])
					assert_float(float(sum["dmg"]) / CROWD_29[i]).is_between(1.3, 2.0)
				if hand == "완성" and ground == "중장떼":  # 큰 벌레가 중장병에 묶여도 졸병은 29만큼 (메인 12-26)
					# 매화 위쪽 1.6 → 1.75 (12-27 메인): 발묵·화폭 크기·채움이 바뀌어 졸병이 밀려나는 자리가 달라짐 (두 값만 f3f90abb로 되돌리면 1.46)
					assert_float(float(sum["dmg"]) / BESIDE_HEAVY_29[i]).is_between([0.85, 1.0][i], [1.2, 1.75][i])
				if hand == "완성" and ground == "정예":
					assert_float(float(sum["dmg"]) / ELITE_WAS[i]).is_between(0.9, 1.2)
				if hand == "완성" and ground == "중장병":
					assert_float(float(sum["dmg"]) / HEAVY_WAS[i]).is_between(0.85, 1.1)
				if hand == "완성" and ground == "대장":  # 많이 3장보다 약하지 않고, 고치기 전보다 세지 않다
					assert_int(sum["boss"]).is_greater_equal(last["boss"] + i)
					assert_int(sum["boss"]).is_less_equal(BOSS_WAS[i])
					if plum:
						assert_int(sum["boss"]).is_greater(BOSS_PLUM_29)
				last = sum
	SkillGrowthData.mode = -1


## 번지는 나비 (쓸어버리기, 32): 대장급이 떼와 함께 서도 졸병이 완성보다 덜 맞지 않는다 (벌레가 모두 대장에게 가 떨쳐지면 0.5배였다). 대장 몫은 완성을 안 넘는다.
func test_flutter_sweeps_the_soldiers_beside_a_boss() -> void:
	SkillGrowthData.mode = 0
	for plum: bool in [false, true]:
		var sums := []
		for form: int in [0, 1]:
			var hand: Dictionary = HANDS["완성"].duplicate()
			hand[&"critter_flutter"] = form
			var sum := Vector2.ZERO
			for s in range(5, 13):
				var r: Dictionary = await _fight("섞임", hand, plum, s)
				sum += Vector2(r["dmg"], r["boss"])
			sums.append(sum)
		print("[flutter-mixed] %s 완성 %s 번지는 나비 %s = 졸병 %.2f 대장 %.2f" % ["매화" if plum else "벌레만", sums[0], sums[1], sums[1].x / sums[0].x, sums[1].y / maxf(sums[0].y, 1.0)])
		assert_float(sums[1].x / sums[0].x).is_greater_equal(1.0)
		assert_float(sums[1].y / maxf(sums[0].y, 1.0)).is_less_equal(1.0)
	SkillGrowthData.mode = -1


## 0장의 벌레는 넓이도 그림도 그대로다. 패가 있을 때의 그림은 사임당 몸을 비킨다.
func test_bare_worms_stay_and_carded_worms_leave_her_body() -> void:
	var c: SummonCritter = auto_free((load("res://data/heroes/shin_saimdang.tres") as HeroData).kit.tap.duplicate().make_critter(SkillContext.new(), SummonCritter.Kind.BUTTERFLY, null, 5.0, 4))
	assert_float(c.hop).is_equal(0.0)
	assert_float(c.boss_k).is_equal(1.0)
	assert_bool(c.vary).is_false()  # 0장은 29 그대로
	assert_vector(CritterLook.clear_of(Vector2(0, -50), Vector2.ZERO, 40.0)).is_not_equal(Vector2(0, -50))
	assert_vector(CritterLook.clear_of(Vector2(300, 0), Vector2.ZERO, 40.0)).is_equal(Vector2(300, 0))


## 완성의 갈라지는 나비는 자리가 다 차 있어도 (지옥 네 장 + 네 장) 부를 때마다 나온다.
func test_every_cast_still_splits_when_the_screen_is_full() -> void:
	await get_tree().physics_frame
	var rig := Rig.new(self)
	rig.setup(load("res://data/heroes/shin_saimdang.tres"))
	var b := RunBuild.new()
	b.begin(rig.p, rig.caster, rig.atk)
	rig.all_skills = false
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades:
		for i in int({&"critter_more": 4, &"critter_long": 4, &"major_butterflies": 1}.get(u.id, 0)):
			b.apply(u)
	for i in 6:
		rig.list.append(rig.enemy(_tough("waegun_soldier"), Vector2.from_angle(TAU * i / 6.0) * 150.0))
	var split := {}
	rig.run(12.0, func() -> void:
		for c: Node in get_tree().get_nodes_in_group(CritterSkill.GROUP):
			if (c as SummonCritter).spilled:
				split[c.get_instance_id()] = true)
	rig.teardown()
	assert_int(split.size()).is_greater_equal(6)
