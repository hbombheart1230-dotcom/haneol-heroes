extends GdUnitTestSuite
## 사임당 변형을 진짜 싸움 틀에서 (32): 진짜 연타 · 매화 · 대장의 공격과 털기 (BossShake·CritterSwat) 속 피해. [forms-real] 줄에 수를 남긴다.
## 대장은 매화 없이는 (붙어 물기만으로는) 온 피해의 6% 아래고, 매화와 함께면 조금 세다 (풀벌레 너프 역사, 메인 12-26).

const Rig := preload("res://tests/hero_dps_rig.gd")
const Ttk := preload("res://tests/hero_boss_ttk.gd")
const SECS := 45.0
## 떼 변형 두 칸에서만 재는 오차 (메인 12-29): 같은 값이 러너 CPU를 타 번지는 나비 벌레만이 1.146 (AMD EPYC 9V45) ~ 1.165 (Intel 6975P)였다.
## 정한 창 1.15~1.35는 그대로. 오차를 늘려 통과시키지 않는다: 다음에 걸리면 값을 고친다.
const CPU_WOBBLE := 0.02
## 매화 없이 풀벌레만으로 대장·중장에게 낸 피해 / 매화까지 쓴 싸움의 피해, 이보다 크면 안 된다 (메인 12-31). 앞서는 여덟 싸움 합 240 아래였다:
## 갑옷에 0으로 사라지던 입을 갚자 완성 652, 한 놈 물기 926 (약 4%·5%). 갚기 전 판(704954bc)은 옛 한도 240 아래로 통과, 갚기만 넣은 판(ad71807e)에서 넘었다 (12-31).
const BARE_SHARE := 0.06
const HOME := {"waegun_commander": "hansan_1592", "boss_general": "manchuria_395"}  ## 대장전 (매화)은 이 전장의 진짜 체력으로: 큰 나비의 체력 12% 상한이 걸려야 터지는 횟수가 보인다 (12-28)
const FULL := {&"critter_more": 3, &"critter_long": 3, &"major_butterflies": 1, &"ink_dmg": 3, &"ink_long": 3, &"ink_splash": 1}
const FOES := {"떼": ["waegun_soldier"], "섞임": ["waegun_commander"], "대장": ["waegun_commander", "boss_general"], "정예": ["elite_warrior_captain"]}


## 대장(boss_general)·매화: 씨마다 서는 자리를 조금 달리한다 (각 ±34도, 거리 90~150). 한 자리에서는 씨 열둘이 거의 같은 싸움이라
## 러너 CPU가 다르면 (AMD·Intel) 한 틱 어긋나 열둘이 함께 갈려 대장 합이 16756~20204로 뛰었다 (12-27). 중장은 어디서나 같아 그대로.
static func _stand(run_seed: int) -> Vector2:
	return Vector2(0, -90.0 - 60.0 * fmod(run_seed * 0.618034, 1.0)).rotated(1.2 * (fmod(run_seed * 0.754878, 1.0) - 0.5))


func _fight(ground: String, foe: String, form: StringName, plum: bool, run_seed: int, beat: float = 6.0) -> Dictionary:
	await get_tree().physics_frame
	var rig := Rig.new(self)
	rig.setup(load("res://data/heroes/shin_saimdang.tres"))
	seed(run_seed)
	FightRng.seed_run(run_seed)
	var b := RunBuild.new()
	b.begin(rig.p, rig.caster, rig.atk)
	rig.all_skills = plum
	rig.counter_gap = beat
	var cards := FULL.duplicate()
	if form != &"":
		cards[form] = 1
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades:
		for i in int(cards.get(u.id, 0)):
			b.apply(u)
	var d := (load("res://data/enemies/%s.tres" % foe) as EnemyData).duplicate() as EnemyData
	var real := ground == "대장" and plum
	if real:
		d = Ttk.boss_for(HOME[foe], load("res://data/heroes/shin_saimdang.tres")).duplicate() as EnemyData
	else:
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
		if real:
			e.global_position = _stand(run_seed)  # 진짜 체력으로 재는 대장전은 둘 다
		e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, applied: int) -> void:
			big[0] += applied if rig.src.begins_with("1번") or rig.src.begins_with("3번") else 0)
	rig.run(SECS, func() -> void:
		if e:
			BossShake.tick(e)
			if real:
				e.health.current = e.health.max)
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
		var bare := {}
		var fights := {false: 0, true: 0}  # 완성으로 싸운 판 수 (변형마다 같다)
		for plum: bool in [false, true]:
			var sums := {}
			for form: StringName in [&"", &"critter_flutter", &"major_focus", &"major_cloud", &"ink_spatter"]:
				if ground == "대장" and plum and form == &"ink_spatter":
					continue  # 견주지 않는 칸: 진짜 체력의 대장전은 느리다
				var sum := {"벌레": 0, "먹": 0, "졸병": 0}
				for foe: String in FOES[ground]:
					var beats := ground == "대장" and plum
					for s in range(5, 23 if beats else 17 if ground == "정예" and plum else 9):  # 대장·정예 하나 앞은 씨 넷이면 ±15% 흔들린다
						# 대장전의 매화는 싸움마다 5~7초로 고르게 다른 간격 (12-28): 늘 6초면 씨앗이 달라도 같은 박자만 되풀이해, 큰 나비 한 방이 나오고 안 나오고가 러너마다 갈렸다 (같은 SHA가 0.99배·1.29배)
						var got: Dictionary = await _fight(ground, foe, form, plum, s, 5.0 + 2.0 * fposmod(s * 0.618034, 1.0) if beats else 6.0)
						fights[plum] += 1 if form == &"" else 0
						for k: String in sum:
							sum[k] += got[k]
				sums[form] = sum
				print("[forms-real] %s|%s|%s|%s" % [ground, "매화" if plum else "벌레만", form if form else &"완성", sum])
			var bug := func(f: StringName) -> float: return float(sums[f]["벌레"]) / maxf(sums[&""]["벌레"], 1.0)
			if ground == "대장" and not plum:
				bare = sums
			elif ground == "대장":
				for f: StringName in sums:  # 매화 없이 붙어 물기만으로는 대장에게 약하다: 한 싸움 (45초)의 풀벌레만 / 매화까지 다 쓴 풀벌레 + 먹
					var alone: float = float(bare[f]["벌레"]) / fights[false]
					var whole: float = float(sums[f]["벌레"] + sums[f]["먹"]) / fights[true]
					print("[forms-real] 풀벌레만 %s %.1f / %.0f = %.2f%%" % [f if f else &"완성", alone, whole, alone / whole * 100.0])
					assert_float(alone / whole).override_failure_message("%s 풀벌레만 %.3f" % [f, alone / whole]).is_between(0.001, BARE_SHARE)
				# 진짜 체력으로 (12-28): 상한이 안 걸리는 체력에서는 큰 나비가 터지는 횟수가 안 보여, 한 놈 물기가 벌레만 견주면 완성의 두 배인 것을 놓쳤다. 매화 꽃잎까지 더한 수라 벌레만 견준 배수보다 1에 가깝다.
				# 열여덟 싸움: 한 놈 물기 1.07배 (입마다 힘을 남기던 때는 1.45배), 번지는 나비 0.96배 (힘 5이던 때는 1.25배)
				assert_float(bug.call(&"critter_flutter")).is_between(0.8, 1.15)  # 대장전에서 헛패가 되지 않게 매화로만 돌려받는다
				assert_float(bug.call(&"major_focus")).is_between(0.95, 1.3)
				assert_float(float(sums[&"major_cloud"]["먹"]) / maxf(sums[&""]["먹"], 1.0)).is_between(1.15, 1.35)
			elif ground == "떼":
				assert_float(bug.call(&"critter_flutter")).is_between(1.15 - CPU_WOBBLE, 1.35 + CPU_WOBBLE)
				assert_float(bug.call(&"major_focus")).is_between(0.7, 1.1)
				if plum:
					assert_float(float(sums[&"ink_spatter"]["먹"]) / maxf(sums[&""]["먹"], 1.0)).is_between(1.15 - CPU_WOBBLE, 1.35 + CPU_WOBBLE)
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
