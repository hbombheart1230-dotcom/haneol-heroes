extends GdUnitTestSuite
## 전장 명단 점검 ①② (12-08): 요동·신라·대마도·4군 6진이 다른 세력·시대 적(거란·임진 사무라이·1419 왜구 궁수)과
## 한산 배 소품·경복궁 기둥을 빌려 쓰던 것을 그 전장 자기 시트·만주(땅)·명량 노량(포구) 소품으로.
## 사본은 수치·움직임·성질이 원본 그대로이고 그림(시트)·이름·망령 색만 다르다.
## 4군 6진의 경복궁 여진 궁수·정예병·둥근 진과 사냥개는 승급 재사용·새 모델 몫이라 여기서 보지 않는다.

const E := "res://data/enemies/"
## [사본, 원본, 그 전장 시트 폴더]
const COPIES := [
	["yodong_bowman", "archer", "yodong_archer"],
	["yodong_elite_captain", "elite_warrior_captain", "yodong_elite_captain"],
	["yodong_ring_rider", "manchuria_ring_rider", "yodong_ring_rider"],
	["silla_elite_captain", "elite_warrior_captain", "silla_elite_captain"],
	["tsushima_elite_captain", "waegun_captain", "tsushima_elite_captain"],
	["fg_call_soldier", "chaser", "fg_call_soldier"],  # 12-10 밝기 고름: fg_soldier 사본 시트 (빌려 쓰는 전장 밝기 따로)
]
## 중장·정예 설계 12-13: 정예마다 제 성질을 단다 (검객 늦게 치기 ↔ 대마도 정예 버팀) — 성질 수는 따로.
const OWN_TRAITS := ["tsushima_elite_captain", "yodong_elite_captain", "silla_elite_captain"]  # 버팀 · 길막기 · 정면 막기(판갑)
## 전장마다 (끝까지 따라간 자료에) 나오면 안 되는 경로 조각.
const BANNED := {
	"yodong_402": ["res://assets/sprites/biryeo_", "res://assets/props/hansan/", "res://assets/props/gyeongbokgung/"],
	"silla_relief_400": ["res://assets/sprites/biryeo_", "res://assets/sprites/tsushima_", "res://assets/props/hansan/"],
	"tsushima_1419": ["res://assets/sprites/waegun_", "res://assets/sprites/biryeo_"],
	"four_garrisons_1443": ["res://assets/sprites/biryeo_", "res://assets/props/hansan/", "res://assets/props/gyeongbokgung/"],
}


func _e(id: String) -> EnemyData:
	return load(E + id + ".tres") as EnemyData


func test_copies_keep_numbers_and_take_own_sheet() -> void:
	for c: Array in COPIES:
		var n := _e(c[0])
		var o := _e(c[1])
		assert_str(String(n.id)).is_equal(c[0])
		assert_str(n.display_name).is_not_equal(o.display_name)
		assert_int(n.max_hp).is_equal(o.max_hp)
		assert_int(n.xp).is_equal(o.xp)
		assert_float(n.move_speed).is_equal(o.move_speed)
		assert_bool(n.is_elite).is_equal(o.is_elite)
		# 화면 크기 = 배율 × 칸 크기 (자기 시트가 256px로 구워져 배율이 160/256배가 된 것도 같은 크기)
		# 새 정예는 존재감 ×1.15 (사용자 12-09 대장 모습)라 원본보다 클 수 있다 — 작아지지만 않게
		var size_n := n.sprite_scale * n.sprite_sheet.frame_size
		var size_o := o.sprite_scale * o.sprite_sheet.frame_size
		if n.is_elite:
			assert_float(size_n).override_failure_message(c[0]).is_greater_equal(size_o - 0.05)
		else:
			assert_float(size_n).override_failure_message(c[0]).is_equal_approx(size_o, 0.05)
		assert_float(n.preferred_range).is_equal(o.preferred_range)
		assert_int(n.attack.kind).is_equal(o.attack.kind)
		assert_int(n.attack.damage).is_equal(o.attack.damage)
		assert_float(n.attack.windup).is_equal(o.attack.windup)
		assert_float(n.attack.cooldown).is_equal(o.attack.cooldown)
		if not OWN_TRAITS.has(c[0]):
			assert_int(n.traits.size()).is_equal(o.traits.size())
			assert_object(n.behaviour).is_equal(o.behaviour)
		else:  # 제 버릇을 받은 사본: 원본과 실제로 달라야 예외가 회귀를 숨기지 않는다
			assert_bool(n.traits != o.traits or n.behaviour != o.behaviour).override_failure_message(c[0]).is_true()
		assert_str(n.sprite_sheet.resource_path).contains("/%s/" % c[2])


func test_own_twins_match_the_borrowed_numbers() -> void:
	# 부르기 대상을 바꾼 짝: 그 전장 졸병·궁수는 원래 거란 졸병·궁수와 수치가 같아야 바꿔 끼워도 싸움이 같다.
	for pair: Array in [["yodong_soldier", "chaser"], ["silla_wae_soldier", "chaser"], ["silla_wae_archer", "archer"]]:
		var a := _e(pair[0])
		var b := _e(pair[1])
		assert_int(a.max_hp).is_equal(b.max_hp)
		assert_float(a.move_speed).is_equal(b.move_speed)
		assert_int(a.attack.damage).is_equal(b.attack.damage)
		assert_float(a.attack.windup).is_equal(b.attack.windup)


func test_stages_reach_no_borrowed_faction_or_ship_props() -> void:
	for stage: String in BANNED:
		var seen := {}
		_walk("res://data/stages/%s.tres" % stage, seen)
		for p: String in seen:
			for bad: String in BANNED[stage]:
				assert_bool(p.begins_with(bad)).override_failure_message("%s reaches %s" % [stage, p]).is_false()


func test_tsushima_scatters_port_props_not_hansan_ship() -> void:
	var text := FileAccess.get_file_as_string("res://data/stages/tsushima_1419.tres")
	assert_bool(text.contains("res://assets/props/hansan/")).is_false()
	assert_bool(text.contains("res://assets/props/tsushima/")).is_true()  # 대마도 포구 소품 (12-08 땅 전장 전용 소품)


## 땅 전장은 한산 배 소품을 쓰지 않고 자기 전장 소품(12-08 Codex 원화)만 흩뿌린다.
func test_land_stages_use_own_props_not_hansan() -> void:
	var own := {"yodong_402": "yodong", "silla_relief_400": "silla", "four_garrisons_1443": "four_garrisons", "tsushima_1419": "tsushima"}
	for stage: String in own:
		var t := load("res://data/stages/%s.tres" % stage) as StageTheme
		assert_int(t.prop_textures.size()).is_greater(0)
		var mine := 0
		for tex: Texture2D in t.prop_textures:
			assert_bool(tex.resource_path.begins_with("res://assets/props/hansan/")).is_false()
			if tex.resource_path.begins_with("res://assets/props/%s/" % own[stage]):
				mine += 1
		assert_int(mine).is_equal(t.prop_textures.size())
		for s: String in t.solid_props:  # 단단한 소품 이름은 흩뿌리는 그림 가운데 있어야 한다
			assert_bool(t.prop_textures.any(func(x: Texture2D) -> bool: return x.resource_path.get_file().get_basename() == s)).is_true()


func test_yodong_archers_keep_the_crescent_guard() -> void:
	var g := load("res://data/enemies/traits/manchuria_crescent_guard.tres") as EnemyTraitData
	assert_bool(g.ally_ids.has("yodong_bowman")).is_true()
	assert_bool(g.ally_ids.has("archer")).is_true()  # 만주는 그대로
	var w := load("res://data/enemies/traits/v05_shield_wall.tres") as EnemyTraitData  # 요동 방패병 (지옥) 앞 엄호
	assert_bool(w.ally_ids.has("yodong_bowman")).is_true()


func test_manchuria_still_uses_its_own_khitan() -> void:
	var seen := {}
	_walk("res://data/stages/manchuria_395.tres", seen)
	assert_bool(seen.has(E + "archer.tres")).is_true()
	assert_bool(seen.has(E + "elite_warrior_captain.tres")).is_true()
	assert_bool(seen.has(E + "yodong_bowman.tres")).is_false()


## .tres 글에서 path="res://…"를 끝까지 따라간다 (스크립트·그림은 적기만 하고 들어가지 않는다).
## 객귀 표(data/stages/guests/)는 따라가지 않는다: 다른 시대에서 끌려온 적장이 일부러 다른 세력 그림이다 (사용자 12-08, 어려움·지옥만).
func _walk(path: String, seen: Dictionary) -> void:
	if seen.has(path) or path.begins_with("res://data/stages/guests/"):
		return
	seen[path] = true
	if not path.ends_with(".tres"):
		return
	var text := FileAccess.get_file_as_string(path)
	var re := RegEx.create_from_string("path=\"(res://[^\"]+)\"")
	for m in re.search_all(text):
		_walk(m.get_string(1), seen)


## 기마를 부르는 기술은 말 탄 병사를 부른다 (39: 걷는 졸병이 나오던 것).
func test_rider_calls_bring_riders() -> void:
	for c: Array in [["gwanggaeto_mid/call_riders", "yodong_ring_rider"], ["sejong_saimdang_mid/fg_call", "fg_ring_rider"]]:
		var a := load("res://data/enemies/draw/%s.tres" % c[0]) as EnemyAttackData
		assert_str(String(a.spawn_on_strike.id)).is_equal(c[1])
		assert_bool(EnemyMotionData.new().mount_ids.has(c[1])).is_true()
	var n := _e("fg_ring_rider")
	var o := _e("manchuria_ring_rider")
	assert_int(n.max_hp).is_equal(o.max_hp)
	assert_float(n.move_speed).is_equal(o.move_speed)
	assert_float(n.lifetime).is_equal(o.lifetime)
	assert_int(n.attack.damage).is_equal(o.attack.damage)
	assert_float(n.attack.length).is_equal(o.attack.length)
	assert_float(n.sprite_scale * n.sprite_sheet.frame_size).is_equal_approx(o.sprite_scale * o.sprite_sheet.frame_size, 0.1)
