extends GdUnitTestSuite
## 기록 머리줄의 판 종류 (RunKind): 진짜 판을 종류마다 열어 세 기록의 머리줄 끝이 맞는지, 판을 나가며 켬이 풀려도 그대로인지,
## 앞 칸의 차례는 옛 머리줄 그대로인지 (읽는 도구: tools/sim/record_compare.py · tools/bench/bench_phone.py).

const YI := "res://data/heroes/yi_sun_sin.tres"
const HIT_KEYS := ["hero", "stage", "difficulty", "result", "device", "rec", "toggles", "vc", "sha", "build"]
const FRAME_KEYS := ["hero", "stage", "difficulty", "result"]
const TOUCH_KEYS := ["device", "window", "view", "unit", "dpi", "hz", "dash_sense", "charge_start", "rows", "vc", "sha", "build"]


func before_test() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.remove_save_files()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.stage_picked = false
	GameSettings.want_stage_list = false
	GameSettings.lesson_heroes = PackedStringArray()
	GameSettings.save_settings()
	FrameLog.dir = "user://framelog_kind_test"
	HitRecordLog.dir = "user://hitlog_kind_test"
	FrameLog.force = true
	HitRecordLog.force = true
	_all_off()


func after_test() -> void:
	_all_off()
	FrameLog.force = false
	HitRecordLog.force = false
	for d: String in [FrameLog.dir, HitRecordLog.dir]:
		if not DirAccess.dir_exists_absolute(d):
			continue
		for n in DirAccess.get_files_at(d):
			DirAccess.remove_absolute(d.path_join(n))
	FrameLog.dir = FrameLog.DIR
	HitRecordLog.dir = HitRecordLog.DIR
	GameSettings.stage_picked = false
	GameSettings.remove_save_files()
	get_tree().paused = false
	GameTime.reset()


func _all_off() -> void:
	SideMode.stop()
	FoeHunt.stop()
	BossRush.armed = false
	RushPath.reset()
	CardFree.on = false  # 곁 모드 판이 켠 채 남아 뒤 스위트의 한 줄 장 수가 4로 바뀌지 않게


func _open() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(auto_free(main))
	await get_tree().process_frame
	if main.waiting_pick:
		main.begin_run()
	return main


## 도구와 같은 읽기 (record_compare.py game): 빈칸으로 나눠 = 앞이 이름.
func _read(line: String) -> Dictionary:
	var out := {}
	for kv in line.trim_prefix("# ").split(" "):
		if kv.contains("="):
			out[kv.get_slice("=", 0)] = kv.substr(kv.find("=") + 1)
	return out


## 세 기록의 머리줄이 모두 tail로 끝나고, 그 앞은 옛 칸 차례 그대로.
func _check(main: Node, tail: String) -> void:
	var touch := auto_free(TouchLog.new()) as TouchLog  # 화면 없는 시험에서는 안 붙는다: 머리줄만
	touch._main = main
	var added := _read(tail).keys()
	for pair: Array in [[(main.get_node("FrameLog") as FrameLog).header()[0], FRAME_KEYS],
			[(main.get_node("HitRecordLog") as HitRecordLog).header()[0], HIT_KEYS], [touch.header(), TOUCH_KEYS]]:
		assert_str(pair[0]).ends_with(" " + tail)
		assert_array(_read(pair[0]).keys()).is_equal(pair[1] + added)


func test_main_run() -> void:
	var main := await _open()
	_check(main, "kind=본편")


func test_boss_rush_and_its_cards() -> void:
	for c: Array in [[&"", "표대로"], [RushPath.MIXED, "표대로"], [RushPath.HAND, "손으로"]]:
		BossRush.armed = true
		RushPath.picked = c[0]
		var main := await _open()
		_check(main, "kind=대장바로 cards=%s" % c[1])
		_all_off()  # 결과 화면에서 길을 바꾸거나 끈 뒤에 쓰는 기록도 그 판의 것
		_check(main, "kind=대장바로 cards=%s" % c[1])
		main.free()
		get_tree().paused = false


class BuildStub extends Node:
	var build := RunBuild.new()


## 갈래 길과 표에 패가 없는 판 (지금 네 영웅은 갈래가 없어 지은 영웅으로).
func test_branch_and_empty_table() -> void:
	var br := BranchDef.new()
	br.id = &"blade"
	var h := HeroData.new()
	h.upgrade_pool = UpgradePool.new()
	h.upgrade_pool.branches.append(br)
	var m: BuildStub = auto_free(BuildStub.new())
	m.build.hero = h
	RunKind.rush(m)
	assert_str(RunKind.text(m)).is_equal(" kind=대장바로 cards=-")  # 길을 묻는 중
	RunKind.rush_cards(m, &"blade", {"stacks": {"a": 1}})
	assert_str(RunKind.text(m)).is_equal(" kind=대장바로 cards=갈래:blade")
	RunKind.rush_cards(m, RushPath.MIXED, {})
	assert_str(RunKind.text(m)).is_equal(" kind=대장바로 cards=-")


func test_endless() -> void:
	assert_bool(SideMode.start(SideMode.ENDLESS, load(YI))).is_true()
	GameSettings.save_settings()
	BossRush.armed = true  # 켜 둔 채 곁 모드에 들어가도 곁 모드
	var main := await _open()
	_check(main, "kind=무한")
	SideMode.stop()
	_check(main, "kind=무한")


func test_foe_hunt() -> void:
	var heroes: Array = [load(YI)]
	assert_bool(FoeHunt.setup(heroes[0], heroes, FoeHuntIndex.get_default().stages.keys().map(func(k: String) -> StringName: return StringName(k)), 11)).is_true()
	assert_bool(SideMode.start(SideMode.HUNT, heroes[0])).is_true()
	var main := await _open()
	_check(main, "kind=적장사냥")
	_all_off()
	_check(main, "kind=적장사냥")


## 판이 서기 전(목록 화면)이나 판이 없으면 모른다고 적는다. 옛 머리줄은 kind 없이 그대로 읽힌다.
func test_unknown_and_old_header() -> void:
	assert_str(RunKind.text(null)).is_equal(" kind=-")
	assert_str(RunKind.text(auto_free(Node.new()))).is_equal(" kind=-")
	var old := _read("# hero=yi_sun_sin stage=hansan_1592 difficulty=0 result=이김 device=X rec=3 toggles=- vc=83 sha=14796bf54 build=33.83.test-14796bf54")
	assert_array(old.keys()).is_equal(HIT_KEYS)
	assert_str(old["stage"]).is_equal("hansan_1592")
	assert_bool(old.has("kind")).is_false()
