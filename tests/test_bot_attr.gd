extends GdUnitTestSuite
## 맞음 붙이기 (BotAttr, 12-22 astra 2차 5-2): 게임 기록(친 적·원인)으로 붙인 이름과 옛 짐작(가장 가까운 최근 예고)을 고정 상황에서 견준다.
## 그리고 이름 없는 우두머리 공격이 대장 id 하나로 뭉치지 않는지 (구루시마: 뒤따르는 베기 · 물때 포격).

const KURU := "res://data/enemies/myeongnyang_kurushima.tres"


func _att(move: String, kind: EnemyAttackData.Kind, windup: float, radius: float) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.move_name = move
	d.kind = kind
	d.windup = windup
	d.radius = radius
	return d


## 자료 안의 EnemyAttackData를 모두 모은다 (저장되는 칸·배열을 따라, 깊이 제한).
func _collect(o: Variant, out: Array, seen: Dictionary, depth: int) -> void:
	if depth > 6 or o == null:
		return
	if o is Array:
		for x: Variant in o:
			_collect(x, out, seen, depth + 1)
		return
	if not (o is Resource) or seen.has(o):
		return
	seen[o] = true
	if o is EnemyAttackData:
		out.append(o)
	if o is Texture2D or o is PackedScene or o is Script or o is AudioStream:
		return
	for pd: Dictionary in (o as Object).get_property_list():
		if pd["usage"] & PROPERTY_USAGE_STORAGE and (pd["type"] == TYPE_OBJECT or pd["type"] == TYPE_ARRAY):
			_collect((o as Object).get(pd["name"]), out, seen, depth + 1)


func test_names_fall_back_in_order() -> void:
	assert_str(BotAttr.att_name(null)).is_equal("?")
	assert_str(BotAttr.att_name(_att("뱃칼 베기", EnemyAttackData.Kind.CONE, 0.85, 306.0))).is_equal("뱃칼 베기")
	var named := _att("", EnemyAttackData.Kind.SLAM, 2.0, 110.0)
	named.resource_name = "cannon_big"
	assert_str(BotAttr.att_name(named)).is_equal("cannon_big")
	assert_str(BotAttr.att_name(_att("", EnemyAttackData.Kind.CONE, 0.85, 306.0))).is_equal("cone_w85_r306")  # 길도 이름도 없으면 꼴·예고·반경


func test_kurushima_unnamed_attacks_get_distinct_stable_names() -> void:
	var out: Array = []
	_collect(load(KURU), out, {}, 0)
	assert_int(out.size()).is_greater(3)
	var unnamed := {}
	for d: EnemyAttackData in out:
		var n := BotAttr.att_name(d)
		assert_str(n).is_not_empty()
		assert_str(n).is_not_equal("?")
		assert_str(n).is_not_equal("myeongnyang_kurushima")  # 예전: 자료 파일 이름 = 대장 id 하나로 뭉침 ('K:K')
		assert_str(BotAttr.att_name(d)).is_equal(n)  # 같은 자료 = 같은 이름
		if d.move_name == "":
			unnamed[n] = int(unnamed.get(n, 0)) + 1
	assert_int(unnamed.size()).override_failure_message("이름 없는 공격 이름들: %s" % str(unnamed)).is_greater_equal(2)
	assert_bool(unnamed.has("cannon_big")).override_failure_message(str(unnamed)).is_true()  # 물때 포격 (resource_name)


func test_real_names_by_cause() -> void:
	assert_str(BotAttr.real("attack", "kuru", "뱃칼 베기", false, "")).is_equal("kuru:뱃칼 베기")
	assert_str(BotAttr.real("attack", "kuru", "", false, "")).is_equal("kuru:?")
	assert_str(BotAttr.real("mark", "", "", false, "kuru:cannon_big")).is_equal("kuru:cannon_big+mark")
	assert_str(BotAttr.real("mark", "", "", false, "")).is_equal("?:?+mark")
	assert_str(BotAttr.real("arrow", "archer", "활쏘기", true, "")).is_equal("archer:활쏘기")
	assert_str(BotAttr.real("arrow", "archer", "베기", false, "")).is_equal("archer:arrow")  # 탄이 날아오는 사이 다른 예고로 넘어감
	assert_str(BotAttr.real("contact", "grunt", "베기", false, "")).is_equal("grunt:contact")
	assert_str(BotAttr.real("lane", "", "", false, "")).is_equal("stage:lane")
	assert_str(BotAttr.real("fire", "", "", false, "")).is_equal("stage:fire")
	assert_str(BotAttr.real("pilsal", "kuru", "x", false, "")).is_equal("kuru:필살")
	assert_str(BotAttr.real("pilsal", "", "", false, "")).is_equal("?:필살")


## 고정 상황 셋: 옛 짐작과 게임 기록 이름을 나란히.
func test_guess_against_real_fixed_cases() -> void:
	# 1. 흔한 경우 — 방금 끝난 대장 베기가 영웅을 품었다: 둘이 같다.
	var live1 := [{"name": "kuru:뱃칼 베기", "ended": true, "has": true, "mark": false, "dist": 120.0}]
	var real1 := BotAttr.real("attack", "kuru", "뱃칼 베기", false, "")
	assert_str(BotAttr.guess(live1)).is_equal("kuru:뱃칼 베기")
	assert_bool(BotAttr.same(BotAttr.guess(live1), real1)).is_true()
	# 2. 의심하던 경우 — 대장이 뒤따르는 베기로 넘어가 같은 EnemyAttack의 영역이 바뀌었다 (품지 않음), 옆 졸개의 끝난 예고가 더 가깝다.
	#    옛 짐작은 졸개에 ~로 붙이고, 게임 기록은 친 적(대장)의 마지막 예고에 붙인다.
	var live2 := [{"name": "kuru:뱃칼 베기", "ended": true, "has": false, "mark": false, "dist": 300.0},
		{"name": "grunt:베기", "ended": true, "has": false, "mark": false, "dist": 60.0}]
	var real2 := BotAttr.real("attack", "kuru", "K_cone_read_follow", false, "")
	assert_str(BotAttr.guess(live2)).is_equal("~grunt:베기")
	assert_str(real2).is_equal("kuru:K_cone_read_follow")
	assert_bool(BotAttr.same(BotAttr.guess(live2), real2)).is_false()
	# 3. 표시에 맞음 — 옛 짐작도 표시를 보면 같은 공격을 가리킨다 (+mark).
	var live3 := [{"name": "kuru:cannon_big", "ended": true, "has": false, "mark": true, "dist": 400.0}]
	var real3 := BotAttr.real("mark", "", "", false, "kuru:cannon_big")
	assert_bool(BotAttr.same(BotAttr.guess(live3), real3)).is_true()
	# 4. 아직 예고 중인 것은 옛 짐작에서 빠진다 (끝난 것이 없으면 other) — 게임 기록은 그래도 원인을 안다 (몸통 닿기).
	var live4 := [{"name": "kuru:뱃칼 베기", "ended": false, "has": true, "mark": false, "dist": 10.0}]
	assert_str(BotAttr.guess(live4)).is_equal("other")
	assert_bool(BotAttr.same(BotAttr.guess(live4), BotAttr.real("contact", "grunt", "", false, ""))).is_false()
