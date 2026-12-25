extends GdUnitTestSuite
## 봇 17의 패 고르기 (BotCardTaste, 12-25): 사람마다 다르고, 같은 씨앗이면 같고, 모으던 기술을 채우고, 어느 패도 0점이라 안 뽑히지 않는다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _mode: int


func before_test() -> void:
	_mode = SkillGrowthData.mode
	SkillGrowthData.mode = 0


func after_test() -> void:
	SkillGrowthData.mode = _mode


func _build(id: String) -> RunBuild:
	var b := RunBuild.new()
	b.own = false
	b.hero = (load("res://data/heroes/%s.tres" % id) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _card(b: RunBuild, slot: StringName, row: StringName) -> UpgradeDef:
	return b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == slot)[0]


func _p(over: Dictionary) -> Dictionary:
	var p := {"c_fill": 0.0, "c_many": 0.0, "c_speed": 0.0, "c_life": 0.0, "c_slot": 0.0, "c_noise": 0.0}
	p.merge(over, true)
	return p


func test_every_live_card_has_a_kind_and_none_is_other() -> void:
	for h in HEROES:
		for u in _build(h).hero.upgrade_pool.upgrades:
			if u.weight > 0.0:
				assert_int(BotCardTaste.kind(u)).override_failure_message("%s %s" % [h, u.id]).is_not_equal(BotCardTaste.Kind.OTHER)
	var b := _build("gwanggaeto")
	assert_int(BotCardTaste.kind(_card(b, &"charge", &"many"))).is_equal(BotCardTaste.Kind.MANY)  # 낙뢰가 0점이던 것
	assert_int(BotCardPick.score(_card(b, &"charge", &"many"), false, true)).is_equal(2)
	assert_int(BotCardPick.score(_card(b, &"charge", &"wide"), false, true)).is_equal(1)
	for u in b.hero.upgrade_pool.upgrades:
		if u.id == &"vitality":
			assert_int(BotCardTaste.kind(u)).is_equal(BotCardTaste.Kind.LIFE)
		elif u.id == &"dash_breath":
			assert_int(BotCardTaste.kind(u)).is_equal(BotCardTaste.Kind.SPEED)


func test_fill_prefers_the_started_skill_and_the_last_dot() -> void:
	var b := _build("gwanggaeto")
	for i in 3:
		b.apply(_card(b, &"charge", &"wide"))
	var hand: Array = [_card(b, &"tap", &"many"), _card(b, &"charge", &"many"), _card(b, &"dash", &"wide")]
	var even := func(_k: int) -> float: return 0.5
	assert_int(BotCardTaste.choose(_p({"c_fill": 1.0}), 0, hand, b, 1, even)).is_equal(1)
	assert_int(BotCardTaste.choose(_p({}), 0, hand, b, 1, even)).is_equal(0)  # 마음이 없으면 점을 안 본다
	assert_int(BotCardTaste.choose(_p({"c_many": -1.0}), 0, hand, b, 1, even)).is_equal(2)  # 넓게를 좋아하는 사람
	var u := _card(b, &"charge", &"many")
	var p := _p({"c_fill": 1.0})
	assert_float(BotCardTaste.score(p, 0, u, 5, 1, 6, 0.5)).is_greater(BotCardTaste.score(p, 0, u, 4, 1, 6, 0.5) + 0.5)  # 마지막 점


## 기준 여덟은 서로 다르고, 같은 사람은 늘 같다. 앞 봇의 손 값은 그대로 (봇 16까지의 숫자와 이어짐).
func test_panel_people_differ_and_repeat() -> void:
	var seen := {}
	for i: int in BotPersona.PANEL:
		var a := BotCardTaste.sample(i)
		assert_dict(BotCardTaste.sample(i)).is_equal(a)
		seen[str(a)] = true
		for k: String in BotCardTaste.AXES:
			assert_float(float(a[k])).is_between(float(BotCardTaste.AXES[k][0]) - 0.001, float(BotCardTaste.AXES[k][1]) + 0.001)
	assert_int(seen.size()).is_equal(BotPersona.PANEL.size())
	assert_str(BotHands.base_of("v17persona7")).is_equal("persona7")
	assert_str(BotHands.hand_of("v17panel", 11, 3)).is_equal("v17persona0")


## 영웅마다 여덟 사람 × 40번의 첫 손: 어느 패도 "한 번도 안 고름"이 아니고, 한 패가 뜬 것의 80%를 넘게 뽑히지 않는다.
func test_no_card_is_never_or_always_taken() -> void:
	for h in HEROES:
		var seen := {}
		var took := {}
		for who: int in BotPersona.PANEL:
			var p := BotCardTaste.sample(who)
			for s in 40:
				var b := _build(h) if s == 0 else null
				var pool := (load("res://data/heroes/%s.tres" % h) as HeroData).upgrade_pool
				var rng := RandomNumberGenerator.new()
				rng.seed = 100 + s
				var hand := pool.roll(rng, {}, 3)
				var i := BotCardTaste.choose(p, who, hand, b, 1, func(k: int) -> float: return fmod(0.137 + 0.618034 * (s * 3 + k + who * 7), 1.0))
				for u in hand:
					seen[u.id] = int(seen.get(u.id, 0)) + 1
				took[hand[i].id] = int(took.get(hand[i].id, 0)) + 1
		for id in seen:
			var share := float(int(took.get(id, 0))) / int(seen[id])
			assert_float(share).override_failure_message("%s %s %.0f%%" % [h, id, share * 100.0]).is_between(0.05, 0.8)
