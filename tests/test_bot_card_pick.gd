extends GdUnitTestSuite
## 패 고르는 손 (BotCardPick, 12-22): damage 점수는 패 데이터로만, random은 BotRng 열쇠로 같은 씨앗 = 같은 고르기.


func _card(id: StringName, mods: Array) -> UpgradeDef:
	var u := UpgradeDef.new()
	u.id = id
	for m in mods:
		var md := StatMod.new()
		md.target = m[0]
		md.property = m[1]
		md.op = m[2]
		md.value = m[3]
		u.mods.append(md)
	return u


func _pool(path: String) -> Dictionary:
	var out := {}
	for u in (load(path) as UpgradePool).upgrades:
		out[String(u.id)] = BotCardPick.score(u)
	return out


func test_scores_by_data() -> void:
	assert_int(BotCardPick.score(_card(&"a", [[&"tap", &"beats", StatMod.Op.ADD, 1.0]]))).is_equal(2)
	assert_int(BotCardPick.score(_card(&"b", [[&"attack", &"melee_interval", StatMod.Op.MUL, 0.83]]))).is_equal(2)
	assert_int(BotCardPick.score(_card(&"c", [[&"attack", &"melee_interval", StatMod.Op.MUL, 1.2]]))).is_equal(0)
	assert_int(BotCardPick.score(_card(&"d", [[&"tap", &"radius", StatMod.Op.MUL, 1.25]]))).is_equal(1)
	assert_int(BotCardPick.score(_card(&"e", [[&"hero", &"guard_charges", StatMod.Op.ADD, 1.0]]))).is_equal(0)
	assert_int(BotCardPick.score(_card(&"f", []))).is_equal(0)


## 사전 등록 표 (player_panel.md 12절)와 실제 순신 패 데이터가 같은지.
func test_sunsin_table_matches_registration() -> void:
	var s := _pool("res://data/upgrades/yi_sun_sin.tres")
	for id in ["haeil_more", "haeryong_deep", "pado_more", "haeil_fast", "blade"]:
		assert_int(int(s[id])).override_failure_message(id).is_equal(2)
	# 왜 counter_power가 1점인가 (12-25): 패 v4에서 이 패는 피해가 아니라 반격 범위·검기 길이(범위 쪽)를 늘린다 → 넓이 1점. 나머지 둘은 그대로.
	for id in ["haeryong_wide", "pado_long", "haeil_big", "counter_power"]:
		assert_int(int(s[id])).override_failure_message(id).is_equal(1)
	for id in ["haeryong_finish", "counter_window", "dash_breath", "vitality", "swift"]:
		assert_int(int(s[id])).override_failure_message(id).is_equal(0)
	var mj := _pool("res://data/upgrades/yi_sun_sin_major.tres")
	for id in ["major_whirl", "major_triple", "major_radial", "major_follow", "major_trail"]:
		assert_int(int(mj[id])).override_failure_message(id).is_equal(2)
	assert_int(int(mj["major_lance"])).is_equal(1)
	# 12-24 새 큰 변형: 검기 폭풍(sign_storm)은 타수를 늘려 2점, 물길 큰 변형(major_tide)은 시너지만 켜고 값을 안 건드려 0점
	assert_int(int(mj["sign_storm"])).is_equal(2)
	assert_int(int(mj["major_tide"])).is_equal(0)


func test_choose_modes() -> void:
	var offer := [_card(&"guard", [[&"hero", &"guard_charges", StatMod.Op.ADD, 1.0]]),
		_card(&"wide", [[&"tap", &"radius", StatMod.Op.MUL, 1.25]]),
		_card(&"deep", [[&"tap", &"beats", StatMod.Op.ADD, 1.0]]),
		_card(&"more", [[&"dash", &"hit_count", StatMod.Op.ADD, 1.0]])]
	assert_int(BotCardPick.choose(offer, "first", 0)).is_equal(0)
	assert_int(BotCardPick.choose(offer, "damage", 0)).is_equal(2)  # 같은 2점이면 앞
	assert_int(BotCardPick.choose(offer.slice(0, 2), "damage", 0)).is_equal(1)
	BotRng.game_seed = 11
	var a: Array = range(12).map(func(n: int) -> int: return BotCardPick.choose(offer, "random", n))
	BotRng.game_seed = 11
	var b: Array = range(12).map(func(n: int) -> int: return BotCardPick.choose(offer, "random", n))
	assert_array(a).is_equal(b)
	for i in a:
		assert_int(int(i)).is_between(0, 3)
	assert_int(a.reduce(func(acc: int, x: int) -> int: return acc | (1 << x), 0)).is_greater(1)  # 늘 같은 자리만은 아님
