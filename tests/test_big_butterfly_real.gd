extends GdUnitTestSuite
## 큰 나비가 진짜 싸움에서 나오나 (12-24): 진짜 연타 · 반격 · 우두머리의 털기와 공격 속에서 60초. 벌레를 손으로 붙여 놓고 보면
## 털려 나가는 것을 놓친다. [butterfly] 줄에 수를 남긴다.

const Rig := preload("res://tests/hero_dps_rig.gd")
const SECS := 60.0
const BOSSES := ["waegun_commander", "boss_general"]


## {slam: 나온 수, dmg: 나비 피해, max: 가장 많이 붙은 수}
func _fight(boss: String, cards: Dictionary) -> Dictionary:
	await get_tree().physics_frame
	seed(5)
	var rig := Rig.new(self)
	rig.setup(load("res://data/heroes/shin_saimdang.tres"))
	var b := RunBuild.new()
	b.begin(rig.p, rig.caster, rig.atk)
	rig.p.grant_invulnerability(100000.0)
	for u: UpgradeDef in b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades:
		for i in int(cards.get(u.id, 0)):
			b.apply(u)
	var d := (load("res://data/enemies/%s.tres" % boss) as EnemyData).duplicate() as EnemyData
	d.max_hp = 10000000
	var e := rig.enemy(d, Vector2(0, -120))
	rig.list.append(e)
	var got := {"slam": 0, "dmg": 0, "max": 0}
	var was_slam := CritterPile.on_slam
	var was_launch := CritterPile.on_launch
	CritterPile.on_launch = Callable()
	CritterPile.on_slam = func(_c: SkillContext, _e: Enemy, _n: int, dmg: int) -> void:
		got["slam"] += 1
		got["dmg"] += dmg
	rig.run(SECS, func() -> void: got["max"] = maxi(got["max"], CritterPile.on_body(get_tree(), rig.p, e).size()))
	CritterPile.on_slam = was_slam
	CritterPile.on_launch = was_launch
	rig.teardown()
	print("[butterfly] %s %s: %s" % [boss, cards, got])
	return got


func test_three_worm_cards_bring_the_butterfly_in_a_real_fight() -> void:
	for boss: String in BOSSES:
		assert_int(int((await _fight(boss, {}))["slam"])).is_equal(0)  # 패가 없으면 26처럼 흩어져 문다
		var two: Dictionary = await _fight(boss, {&"critter_more": 2})
		var three: Dictionary = await _fight(boss, {&"critter_more": 3})
		assert_int(int(two["slam"])).override_failure_message(boss).is_greater(0)
		assert_int(int(three["slam"])).override_failure_message(boss).is_greater_equal(4)  # 메인: 세 장이면 60초에 4~6번
		assert_int(int(three["dmg"])).is_greater(int(two["dmg"]))


## 한 입 더: 센 적은 다 물기 전에 털어 내므로, 늘어난 입은 나비가 되어 돌아온다.
func test_one_more_bite_makes_a_stronger_butterfly() -> void:
	for boss: String in BOSSES:
		var plain: Dictionary = await _fight(boss, {&"critter_more": 3})
		var more: Dictionary = await _fight(boss, {&"critter_more": 3, &"critter_long": 3})
		assert_int(int(more["dmg"])).override_failure_message(boss).is_greater(int(plain["dmg"]))
		var two: Dictionary = await _fight(boss, {&"critter_long": 2})
		var three: Dictionary = await _fight(boss, {&"critter_long": 3})
		assert_int(int(three["dmg"])).override_failure_message(boss).is_greater(int(two["dmg"]))  # 마지막 장도 헛패가 아니다


## 모으기가 켜지는 조합이면 (벌레 패 두 장, 한 놈 물기) 몰리기만 하고 끝나지 않는다: 나비가 정말 나온다.
func test_every_way_to_turn_it_on_brings_a_butterfly() -> void:
	for cards: Dictionary in [{&"critter_more": 1, &"critter_long": 1}, {&"critter_long": 2}, {&"critter_long": 3}, {&"major_focus": 1}, {&"major_focus": 1, &"critter_more": 1}]:
		var n := 0
		for boss: String in BOSSES:
			n += int((await _fight(boss, cards))["slam"])
		assert_int(n).override_failure_message(str(cards)).is_greater(0)
