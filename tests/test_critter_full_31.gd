extends GdUnitTestSuite
## 풀벌레 나비 수와 피해 (31): 진짜 연타 · 털기 속에서 잰다. [critter-full] 줄: 판|손|패|떼 피해|대장 피해|가장 많을 때|평균 마릿수.
## 정예 매화는 60초·씨 여덟로 잰다 (메인 12-29): 30초는 매화가 한 번 더 나가느냐가 끝에 걸려 1.29로 튀었다 (60초에선 화폭 앞의 0.975).
## 완성에서 서른이 화면을 덮던 것을 29처럼 크고 적은 나비 여덟 (갈라지는 순간 열, 대장에게는 다섯)로. 줄인 몫은 옆 졸병으로 옮겨 앉아 문다.

const Rig := preload("res://tests/hero_dps_rig.gd")
const SECS := 30.0
const MINUTE := 60.0
const ELITE_PLUM_MINUTE := 19372.0  ## 화폭 바꾸기 전(304f1e60) 정예 완성 매화, 60초 씨 1~8 평균
var secs := SECS
const HANDS := {
	"0장": {},
	"많이1": {&"critter_long": 1},
	"많이3": {&"critter_long": 3},
	"완성": {&"critter_more": 3, &"critter_long": 3, &"major_butterflies": 1},
}


## 큰 나비의 한 방 상한이 진짜 체력대로 걸리는 칸 (메인 12-29): 허수아비 체력 천만에는 상한이 없어, 한 방 1,600이 그대로 세어졌다 (진짜 중장병은 42, 중장은 450~540).
## WAS = 35에서 자리를 흔든 씨 서른여섯의 평균 [벌레만, 매화], GIVE = 씨 열둘 평균의 95% 폭을 넉넉히 (매화 쪽은 큰 나비가 나오는 수가 판마다 달라 넓다).
const REAL := {"중장병": "waegun_heavy", "중장": "waegun_elite", "중장2": "elite_warrior"}
const REAL_WAS := {"중장병": [740, 557], "중장": [173, 1252], "중장2": [153, 1839]}
const REAL_GIVE := {"중장병": [0.1, 0.2], "중장": [0.1, 0.4], "중장2": [0.1, 0.2]}
const REAL_SEEDS := 12
const REAL_SEEDS_STEADY := 4  ## 중장 둘의 벌레만: 판마다 2%도 안 달라 넷이면 넉넉하다 (3분 안에)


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
	var pile: CritterPileData = (rig.p.hero.kit.tap as CritterSkill).pile
	var cap := pile.cap_mid
	var mid: Enemy = null
	var firm := [0, 0]  # 대장급이 맞은 벌레의 입 [모두, 움찔한 것]
	if REAL.has(ground):  # 몸은 안 쓰러지고 상한만 진짜 체력대로. 영웅이 가만히 서 있어 한 자리면 씨마다 거의 같은 판이 된다: 시작 자리를 흔든다
		pile.cap_mid = cap * (load("res://data/enemies/%s.tres" % REAL[ground]) as EnemyData).max_hp / 10000000.0
		var rng := RandomNumberGenerator.new()
		rng.seed = run_seed * 7919
		mid = rig.enemy(_tough(REAL[ground]), Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(90.0, 220.0))
		rig.list.append(mid)
		mid.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _applied: int) -> void:
			if rig.src.begins_with("1번"):
				firm[0] += 1
				firm[1] += 0 if mid.soft_hit else 1)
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
	rig.run(secs, func() -> void:
		if boss:
			BossShake.tick(boss)
		elif mid and CritterSwat.is_boss_tier(mid):
			BossShake.tick(mid)
		var n := get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()).size()
		got["most"] = maxi(got["most"], n)
		got["sum"] += n
		got["n"] += 1)
	var dmg := 0
	for k: String in rig.tally:
		dmg += int(rig.tally[k]) if k.begins_with("1번") or k.begins_with("3번") else 0
	var shaken := int(mid.get_meta(BossShake.COUNT, 0)) if mid else 0
	pile.cap_mid = cap
	rig.teardown()
	return {"firm": firm, "shaken": shaken, "dmg": dmg - big[0], "boss": big[0], "most": got["most"], "mean": float(got["sum"]) / got["n"]}


func _tough(id: String) -> EnemyData:
	var d := (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate() as EnemyData
	d.max_hp = 10000000
	return d


## 고치기 전 31 (81068f88, 보통): [벌레만, 매화 함께]
const BOSS_WAS := [188, 1888]
const BOSS_PLUM_29 := 594
const ELITE_WAS := [2692, 9247]
const CROWD_29 := [3695, 3167]
const BESIDE_HEAVY_29 := [9653, 2948]  ## 중장병 하나 + 졸병 다섯에서 졸병이 받은 피해 (29, 씨 열둘)


## 3분 안에 돌게 판정에 쓰는 칸만 (메인 12-29): 완성은 씨 넷 그대로, 견줄 앞의 패는 씨 하나 (차이가 몇 배라 넉넉하다).
const BEFORE := {"떼벌레만": ["0장", "많이1", "많이3"], "떼매화": ["많이3"], "대장벌레만": ["많이3"], "대장매화": ["많이3"]}


func test_full_is_few_big_butterflies_and_the_damage_holds() -> void:
	SkillGrowthData.mode = 0
	for ground: String in ["떼", "섞임", "정예", "대장", "중장떼"]:
		for plum: bool in [false, true]:
			var last := {"dmg": 0, "boss": 0, "mean": 0.0}
			var i := 1 if plum else 0
			for hand: String in BEFORE.get(ground + ("매화" if plum else "벌레만"), []) + ["완성"]:
				var seeds := [5, 6, 7, 8] if hand == "완성" and ground != "섞임" else [5]  # 섞임은 마릿수만 본다
				var n := seeds.size()
				var sum := {"dmg": 0, "boss": 0, "most": 0, "mean": 0.0}
				for s: int in seeds:
					var r: Dictionary = await _fight(ground, HANDS[hand], plum, s)
					sum["dmg"] += int(r["dmg"]) / n
					sum["boss"] += int(r["boss"]) / n
					sum["most"] = maxi(sum["most"], r["most"])
					sum["mean"] += r["mean"] / float(n)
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
				if hand == "완성" and ground == "정예" and not plum:  # 매화는 아래 1분 시험
					assert_float(float(sum["dmg"]) / ELITE_WAS[i]).is_between(0.9, 1.2)
				if hand == "완성" and ground == "대장":  # 많이 3장보다 약하지 않고, 고치기 전보다 세지 않다
					assert_int(sum["boss"]).is_greater_equal(last["boss"] + i)
					assert_int(sum["boss"]).is_less_equal(BOSS_WAS[i])
					if plum:
						assert_int(sum["boss"]).is_greater(BOSS_PLUM_29)
				last = sum
	SkillGrowthData.mode = -1


func test_elite_plum_holds_over_a_minute() -> void:
	SkillGrowthData.mode = 0
	secs = MINUTE
	var sum := 0.0
	for s in range(1, 9):
		var r: Dictionary = await _fight("정예", HANDS["완성"], true, s)
		sum += float(r["dmg"]) / 8.0
	secs = SECS
	print("[critter-minute] 정예|매화|%.0f|%.3f" % [sum, sum / ELITE_PLUM_MINUTE])
	assert_float(sum / ELITE_PLUM_MINUTE).is_between(0.9, 1.2)
	SkillGrowthData.mode = -1


## 중장병·중장: 진짜 체력의 상한 안에서 완성이 받던 만큼 그대로다. 중장은 떨쳐내고, 벌레의 입에 움찔하지 않는다 (풀벌레 규칙).
func test_full_on_heavies_under_the_real_cap() -> void:
	SkillGrowthData.mode = 0
	for ground: String in REAL:
		for plum: bool in [false, true]:
			var i := 1 if plum else 0
			var sum: float = 0.0
			var n := REAL_SEEDS if plum or ground == "중장병" else REAL_SEEDS_STEADY
			for s in range(1, n + 1):
				var r: Dictionary = await _fight(ground, HANDS["완성"], plum, s)
				sum += float(r["dmg"]) / n
				assert_int(r["most"]).override_failure_message(ground).is_less_equal(10)
				if ground != "중장병":  # 중장병은 대장급이 아니다
					assert_int(r["shaken"]).override_failure_message("%s 씨 %d: 안 떨쳐냄" % [ground, s]).is_greater(0)
					assert_int(r["firm"][0]).is_greater(0)
					assert_int(r["firm"][1]).override_failure_message("%s 씨 %d: 벌레에 움찔" % [ground, s]).is_equal(0)
			var k: float = sum / REAL_WAS[ground][i]
			print("[critter-real] %s|%s|%.0f|%.2f" % [ground, "매화" if plum else "벌레만", sum, k])
			assert_float(k).override_failure_message("%s %s: %.0f" % [ground, "매화" if plum else "벌레만", sum]).is_between(1.0 - REAL_GIVE[ground][i], 1.0 + REAL_GIVE[ground][i])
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
