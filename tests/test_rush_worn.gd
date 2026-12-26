extends GdUnitTestSuite
## 대장 바로 입은 패 보기 (RushWorn, 시험판, 사용자 12-24 "패가 먹는 건지 모르겠다, 둘이 차이가 없다"):
## 1. 입은 패 목록이 판의 장 수와 같다. 2. '섞어서' 이름에 쏠린 갈래가 보인다. 3. 결과 화면 길 바꾸기가 길을 돈다.
## 4. 영웅 넷 × 두 갈래 × 섞어서를 단추로 여는 길(BossRush._later → 물음 → dress) 그대로 입히고, 기술의 실제 값(타수·반경·간격…)이
##    정말 다른지, 입은 패마다 값이 하나라도 바뀌는지(안 먹는 패)를 잰다. 표는 [rush-table] 줄로 나온다.

const HEROES := ["yi_sun_sin/hansan_1592", "gwanggaeto/manchuria_395", "sejong/four_garrisons_1443", "shin_saimdang/chochungdo"]
const TARGETS: Array[StringName] = [&"tap", &"dash", &"charge", &"counter", &"kit", &"hero", &"attack"]


func after_test() -> void:
	RushPath.reset()
	RushWorn.reset()
	BossRush.armed = false
	SkillGrowthData.mode = -1
	get_tree().paused = false
	GameTime.reset()


class MainStub extends Node:
	var build: RunBuild
	var progress: RunProgress


func _row(k: String) -> Dictionary:
	return BossRush.table().rows[k]


func _hero(k: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % k.get_slice("/", 0)) as HeroData


func _stub(k: String) -> MainStub:
	var p: Player = auto_free(Player.new())
	p.hero = _hero(k)
	add_child(p)
	var m := MainStub.new()
	add_child(auto_free(m))
	m.build = RunBuild.new()
	m.build.begin(p, null, null)
	m.progress = RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
	SkillGrowthData.mode = 0
	return m


## 값 찍기: 여섯 대상(기술 넷·묶음·영웅)의 수·참거짓 속성.
func _snap(build: RunBuild) -> Dictionary:
	var d := {}
	for t in TARGETS:
		var o := build.target_of(t)
		if o == null:
			continue
		for pr in o.get_property_list():
			if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(pr["type"]) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
				d["%s.%s" % [t, pr["name"]]] = o.get(pr["name"])
	return d


## 단추로 여는 길 그대로: 물음 화면을 열고 그 길의 단추를 눌러 입는다.
func _dress_by_ask(k: String, way: StringName) -> Array:
	var m := _stub(k)
	var base := _snap(m.build)
	BossRush._later(m, _row(k), &"")
	var ask: RushPathAsk = (m.get_child(m.get_child_count() - 1) as CanvasLayer).get_child(0)
	ask.choose(ask.ways.find(way))
	return [m, base, _snap(m.build)]


func test_worn_list_matches_the_stacks() -> void:
	for k in HEROES:
		var m := _stub(k)
		BossRush.dress(m, _row(k), RushPath.MIXED)
		var list := RushWorn.entries(m.build.hero, m.progress.stacks)
		var total := 0
		for e in list:
			total += int(e["count"])
		var want := 0
		for id in m.progress.stacks:
			want += int(m.progress.stacks[id])
		assert_int(total).override_failure_message(k).is_equal(want)
		assert_int(list.size()).is_greater(0)
		assert_bool(list[0].has("header")).is_true()  # 갈래마다 머리 줄로 묶는다
		for j in range(1, list.size() - 1):  # 한 묶음 안에서 큰 패가 일반 패보다 앞
			if not list[j].has("header") and not list[j + 1].has("header") and list[j + 1]["major"]:
				assert_bool(list[j]["major"]).override_failure_message(k).is_true()
		assert_bool(RushWorn.last.is_empty()).is_false()  # dress가 입은 것을 기억한다
		assert_str(String(RushWorn.last["way"])).is_not_empty()


func test_mixed_title_names_the_leaning_branch() -> void:
	for k in HEROES:
		var h := _hero(k)
		var t := RushPath.title(h, RushPath.MIXED, _row(k))
		print("[rush-table] 섞어서 이름 ", k, " = ", t)
		assert_str(t).starts_with("평소처럼")
	assert_str(RushPath.title(_hero(HEROES[0]), RushPath.MIXED, {})).is_equal("평소처럼")


func test_next_way_cycles_through_all_ways() -> void:
	var h := _hero(HEROES[0])
	var seen: Array[StringName] = []
	for i in RushPath.ways(h).size():
		RushPath.picked = RushPath.next_way(h)
		seen.append(RushPath.picked)
	assert_array(seen).contains_exactly_in_any_order(RushPath.ways(h))
	assert_str(String(RushPath.next_way(h))).is_equal(String(seen[0]))  # 한 바퀴 돌면 처음으로


func test_branches_really_differ_and_every_card_takes_effect() -> void:
	var bad: Array[String] = []
	for k in HEROES:
		var h := _hero(k)
		var runs := {}
		for br in h.upgrade_pool.branches:
			runs[br.id] = _dress_by_ask(k, br.id)
		runs[RushPath.MIXED] = _dress_by_ask(k, RushPath.MIXED)
		var ids: Array = runs.keys()
		for i in ids.size():
			var base: Dictionary = runs[ids[i]][1]
			var after: Dictionary = runs[ids[i]][2]
			var m: MainStub = runs[ids[i]][0]
			var diff := 0
			for key in after:
				if after[key] != base[key]:
					diff += 1
			print("[rush-table] %s 길=%s 바뀐 값 %d개, 입은 패 %s" % [k.get_slice("/", 0), ids[i], diff, m.progress.stacks])
			for id in m.progress.stacks:  # 안 먹는 패: 이 패의 값 중 하나도 바뀌지 않았다
				var u := BossRush.find(h, StringName(id))
				var moved := false
				for md in u.mods:
					var key := "%s.%s" % [md.target, md.property]
					moved = moved or (after.has(key) and after[key] != base[key])
				if not moved and not u.mods.is_empty():
					bad.append("%s/%s/%s" % [k.get_slice("/", 0), ids[i], id])
		for i in ids.size():  # 두 갈래·섞어서가 서로 다른 값을 만든다 (표 한 줄: 값이 다른 속성 수와 예)
			for j in range(i + 1, ids.size()):
				var a: Dictionary = runs[ids[i]][2]
				var b: Dictionary = runs[ids[j]][2]
				var rows: Array[String] = []
				for key in a:
					if a[key] != b[key]:
						rows.append("%s %s|%s" % [key, a[key], b[key]])
				print("[rush-table] %s %s vs %s: 다른 값 %d개 → %s" % [k.get_slice("/", 0), ids[i], ids[j], rows.size(), ", ".join(rows.slice(0, 14))])
				if ids[i] != RushPath.MIXED and ids[j] != RushPath.MIXED:
					assert_int(rows.size()).override_failure_message("%s: 두 갈래가 같은 값" % k).is_greater(0)
	assert_array(bad).override_failure_message("안 먹는 패: %s" % [bad]).is_empty()


class ResultStub extends Node:
	var player: Player
	var hud: Hud


## 결과 화면 패 길 단추 (대장 바로 판, 시험판): 다시 하기·전장 목록과 안 겹치고, 누를 때마다 다음 길로 돌며 (판은 그대로),
## 그 길로 다시 열면 정말 그 갈래로 입는다.
func test_result_path_button_is_clear_and_the_chosen_way_is_worn() -> void:
	var view := Vector2(720, 1280)
	var pr := ResultDrawer.path_rect(view)
	assert_bool(pr.intersects(ResultDrawer.replay_rect(view))).is_false()
	assert_bool(pr.intersects(ResultDrawer.list_rect(view))).is_false()
	assert_bool(Rect2(Vector2.ZERO, view).encloses(pr)).is_true()
	BossRush.armed = true
	HitRecordLog.force = true  # 시험판 켜짐 (BossRush.on)
	var k := HEROES[0]
	var m := _stub(k)
	var hud: Hud = auto_free(Hud.new())
	hud.player = m.build.player
	var rs := ResultStub.new()
	add_child(auto_free(rs))
	rs.player = m.build.player
	rs.hud = hud
	assert_bool(ResultDrawer.path_shown(hud)).is_true()
	assert_str(String(RunEnd.action_at(view, pr.get_center(), hud))).is_equal("path")
	assert_str(String(RunEnd.action_at(view, ResultDrawer.replay_rect(view).get_center(), hud))).is_equal("replay")
	assert_str(String(RunEnd.action_at(view, ResultDrawer.list_rect(view).get_center(), hud))).is_equal("list")
	var h := m.build.hero
	var seen: Array[StringName] = []
	for i in RushPath.ways(h).size():
		assert_bool(RunEnd.press(rs, &"path")).is_true()  # 판을 다시 열지 않는다 (restart가 없는 stub이라 부르면 오류)
		seen.append(RushPath.picked)
	assert_array(seen).contains_exactly_in_any_order(RushPath.ways(h))
	for br in h.upgrade_pool.branches:  # 그 길로 다시 열면 그 갈래로 입는다
		RushPath.picked = br.id
		var m2 := _stub(k)
		BossRush.dress(m2, _row(k), RushPath.way_for(m2.build.hero))
		assert_str(String(BranchLock.locked(m2.build.hero.upgrade_pool, m2.progress.stacks))).is_equal(String(br.id))
	HitRecordLog.force = false


## 변형과 짝패는 고르는 화면과 같은 그림으로 그린다: 줄마다 패가 달려 있고, 기술 그림이 다 있어 FormPairArt가 그릴 수 있다. 짝패는 두 기술 이름이 붙는다.
func test_forms_and_pairs_use_the_choice_screen_picture() -> void:
	for k in ["yi_sun_sin/", "sejong/"]:
		var h := _hero(k)
		var stacks := {}
		for u: UpgradeDef in h.major_pool.upgrades:
			if FormPairArt.special(u):
				stacks[u.id] = 1
		var b := RushWorn.look(h)
		var n := 0
		for e in RushWorn.entries(h, stacks):
			if e.has("header"):
				continue
			var u: UpgradeDef = e["def"]
			n += 1
			assert_bool(FormPairArt.special(u)).is_true()
			assert_str(String(e["skill"])).override_failure_message(String(u.id)).is_not_empty()
			for slot: StringName in (u.pair if FormPairArt.is_pair(u) else [u.form_of] as Array[StringName]):
				assert_object(FormPairArt.skill_at(b, slot).icon).override_failure_message(String(u.id)).is_not_null()
			if FormPairArt.is_pair(u):
				assert_str(String(e["skill"])).contains(" + ")
		assert_int(n).is_greater_equal(8)
