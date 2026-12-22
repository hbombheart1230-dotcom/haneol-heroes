extends GdUnitTestSuite
## 손맛 비교 스위치 (TestToggles, 18.1 시험판만): 후보 길이 다 맞고, 고르면 판 시작에 들어가고, 기본으로 돌리면 자원 값이 돌아오고,
## 시험판이 아니면 아무것도 안 바뀐다. 숫자는 데이터에서 읽는다 (기준 4절).
## 12-20: 실제 후보는 대장 필살 다섯만 — 장치 시험은 가짜 목록으로 (새 후보가 한 줄로 다시 들어올 수 있게).

const GW := "res://data/heroes/gwanggaeto.tres"
const YI := "res://data/heroes/yi_sun_sin.tres"


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.test_toggles = {}


func after_test() -> void:
	TestToggles.restore_all()
	TestToggles.data_override = null
	HitRecordLog.force = false
	GameSettings.test_toggles = {}
	GameSettings.save_settings()  # cycle이 저장한 고른 값이 뒤 시험에 남지 않게


## 가짜 목록: 숫자 후보 하나 + 자원을 통째로 갈아 끼우는 후보 하나. 기본 차례 = 지금 자원 파일 값.
func _fake() -> TestTogglesData:
	var gw := load(GW) as HeroData
	var yi := load(YI) as HeroData
	var r: float = gw.kit.counter.radius
	var d := TestTogglesData.new()
	d.items.assign([
		{"id": &"t_radius", "label": "시험 반경", "res": GW, "prop": "kit:counter:radius", "values": [r - 30.0, r, r + 30.0],
			"names": ["좁게", "지금", "넓게"], "default": 1},
		{"id": &"t_fan", "label": "시험 모양", "res": YI, "prop": "kit:tap:fan", "values": [yi.kit.tap.fan, null], "names": ["부채", "원"], "default": 0}])
	return d


## 데이터의 모든 후보: 길이가 자원 속성에 닿고, 값 2~5개·이름 같은 수, 기본 차례가 그 안, 이름은 우리말.
func test_every_candidate_resolves() -> void:
	assert_int(TestToggles.items().size()).is_equal(6)  # 12-22 광폭 전/뒤 빠르기 나눔 + 광폭 시점 (지금/무작위) 더함. 12-20: 대장 빠르기 (사용자가 직접 맞춤) + 시마즈 필살 (반격 방식으로 다시 만듦) + 적장 행동 (정예·중장·대장, 메인 12-20) + 대장 원소 (지금/새로, 대장마다 원소 이어 감)
	for it in TestToggles.items():
		var n := (it["values"] as Array).size()
		assert_int(n).is_between(2, 5)
		assert_int((it["names"] as Array).size()).is_equal(n)
		assert_int(int(it["default"])).is_between(0, n - 1)
		var tp := TestToggles._resolve(String(it["res"]), String(it["prop"]))
		assert_bool(tp.is_empty()).override_failure_message("%s %s" % [it["id"], it["prop"]]).is_false()
		var now_value: Variant = (tp[0] as Object).get(tp[1])  # 기본 = 지금 게임 값 (자원 파일)
		assert_that(now_value).override_failure_message("%s %s" % [it["id"], it["prop"]]).is_equal((it["values"] as Array)[int(it["default"])])
		assert_bool(RegEx.create_from_string("[A-Za-z]").search(String(it["label"])) == null).is_true()


## force는 headless에서도 넣는다 (시뮬), 기본으로 돌리면 파일 값, 모르는 id는 거짓.
func test_force() -> void:
	var gw := load(GW) as HeroData
	var r := gw.kit.counter.get("radius") as float
	TestToggles.data_override = _fake()
	assert_bool(TestToggles.force(&"t_radius", 2)).is_true()
	assert_float(gw.kit.counter.get("radius")).is_equal_approx(r + 30.0, 0.001)
	assert_bool(TestToggles.force(&"t_radius", 1)).is_true()
	assert_float(gw.kit.counter.get("radius")).is_equal_approx(r, 0.001)
	assert_bool(TestToggles.force(&"none", 1)).is_false()


func test_off_outside_test_build_changes_nothing() -> void:
	TestToggles.data_override = _fake()
	var it: Dictionary = TestToggles.items()[0]
	var tp := TestToggles._resolve(String(it["res"]), String(it["prop"]))
	var before: Variant = (tp[0] as Object).get(tp[1])
	GameSettings.test_toggles[String(it["id"])] = (int(it["default"]) + 1) % (it["values"] as Array).size()
	TestToggles.apply()  # headless = 출시와 같은 조건
	assert_that((tp[0] as Object).get(tp[1])).is_equal(before)


## 고르면 그 값, 기본으로 돌리면 자원 파일 값.
func test_choose_applies_and_default_restores() -> void:
	HitRecordLog.force = true
	TestToggles.data_override = _fake()
	for it in TestToggles.items():
		var tp := TestToggles._resolve(String(it["res"]), String(it["prop"]))
		var obj := tp[0] as Object
		var file_value: Variant = obj.get(tp[1])
		var vals := it["values"] as Array
		for i in vals.size():
			GameSettings.test_toggles[String(it["id"])] = i
			TestToggles.apply()
			assert_that(obj.get(tp[1])).is_equal(file_value if i == int(it["default"]) else vals[i])
		TestToggles.cycle(it)  # 끝에서 한 번 더 → 처음 차례
		assert_int(TestToggles.chosen(it)).is_equal(0)
		assert_str(TestToggles.value_text(it, int(it["default"]))).ends_with("기본")


## 다른 세션이 한 줄로 더한 후보도 같은 길로 (가짜 목록).
func test_one_line_candidate_works() -> void:
	HitRecordLog.force = true
	var d := TestTogglesData.new()
	d.items.assign([{"id": &"t", "label": "시험", "res": "res://data/heroes/gwanggaeto.tres", "prop": "kit:counter:stun_time",
		"values": [0.5, 2.0], "names": ["짧게", "길게"], "default": 1}])
	TestToggles.data_override = d
	GameSettings.test_toggles["t"] = 0
	TestToggles.apply()
	var tp := TestToggles._resolve("res://data/heroes/gwanggaeto.tres", "kit:counter:stun_time")
	assert_float(float((tp[0] as Object).get(tp[1]))).is_equal(0.5)
	assert_str(TestToggles.summary()).contains("t=0.5")


## 후보가 늘어도 줄이 닫기 단추 위에 다 든다 (720×1280, 18.2 때 많던 후보 18개 = 가짜 목록 9벌).
func test_rows_fit_above_close_button() -> void:
	var many := TestTogglesData.new()
	for k in 9:
		many.items.append_array(_fake().items)
	TestToggles.data_override = many
	var sc: TestSettingsScreen = auto_free(TestSettingsScreen.new())
	sc.size = Vector2(720, 1280)
	var last := sc.row_rect(sc.row_count() - 1)
	assert_float(last.end.y).is_less_equal(sc.close_rect().position.y)
	assert_float(last.size.y).is_greater_equal(44.0)  # 손가락으로 누를 만큼
