extends GdUnitTestSuite
## 전장 원소 색 띠 (12-27): 띠 칸을 열다섯 → 스물하나로 늘려도 쓰던 색은 한 칸도 안 바뀌고, 무대 원소가 있는 전장은 모두 제 띠를 가진다.

## 늘리기 전(f5533a67) 칸 0~11의 띠 그림 (칸마다 두 줄, RGBA8 바이트의 md5).
## 띠 색을 일부러 바꾸면 그 칸 값만 새로 적는다 — 칸을 늘리거나 옮기다가 바뀐 것이면 고칠 것은 이 표가 아니다.
const BEFORE := ["c463202f680d66969c1e3cf4b0174622", "049378072575a0ee5e14388b2277075f", "b8066343231238315532b9511ddeac62",
	"24c5178c346d4faf263531ee4907dd6e", "824dba446352367ccf0504df21019dde", "f1384d8bbd482c019b437f8059deea89",
	"e437c2796535a62ddd1b6fc24a2fc252", "e16a956ac7adb27ed6fec632aa3cc09d", "05fdd2f2dfa3e487ce8777a539dbd86d",
	"436f3af8c424cf276120207102af9d39", "0150aa7f696813502e59b5c9f9854629", "e0549b2ec95eb80ce7361ce4d0330c72"]
const NEW := ["powder", "earth", "snow", "blizzard", "ice", "fire", "iron", "wind", "typhoon"]
const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "silla_relief_400", "yodong_402", "four_garrisons_1443",
	"gyeongbokgung_1433", "tsushima_1419", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]


func after_test() -> void:
	EnemyFxSet.stage_now = null
	EnemyAttackFx._tinted.clear()


func test_old_rows_kept_every_pixel() -> void:
	var img := VfxRamp.atlas().get_image()
	for s in BEFORE.size():
		var got := img.get_region(Rect2i(0, s * 2, VfxRamp.ATLAS_W, 2)).get_data().hex_encode().md5_text()
		assert_str(got).override_failure_message("칸 %d의 색이 바뀜" % s).is_equal(BEFORE[s])


## 셰이더가 푸는 줄 수 = 띠 그림의 줄 수 (줄 찾기 둘, 감김 하나, 띠 읽기 둘).
func test_shader_reads_the_same_number_of_rows() -> void:
	var code := FileAccess.get_file_as_string("res://shaders/ink_decal.gdshader")
	var n := "%d.0" % VfxRamp.ROWS
	assert_int(code.count("vcol.b * " + n)).is_equal(2)
	assert_int(code.count("vcol.b * ")).is_equal(2)
	assert_int(code.count("(row + 0.5) / " + n)).is_equal(2)
	assert_int(code.count("(row + 0.5) / ")).is_equal(2)


## 정점 색은 32비트로 넘어간다: 모든 띠·감김에서 셰이더와 같은 식이 같은 줄과 감김을 찾는다.
func test_every_ramp_unpacks_to_its_row() -> void:
	for p in VfxRamp.ALL:
		var r := load(p) as VfxRamp
		for tw in [0.0, 0.3, 1.2, 3.9, 4.0]:
			var b := PackedFloat32Array([VfxRamp.pack(1.0, 0.5, tw, 1.0, r).b])[0] * VfxRamp.ROWS + 0.001
			assert_int(floori(b)).override_failure_message("%s 감김 %.1f" % [p, tw]).is_equal(VfxRamp.atlas_row(r))
			assert_float((b - floorf(b)) * 4.0).is_equal_approx(tw * 0.99, 0.006)


## 새 띠: 제 칸, 먹은 얇은 테만, 예고 빨강(색상 27도 아래·335도 위)과 보라(사임당)가 없다.
func test_new_ramps_colours() -> void:
	for n: String in NEW:
		var r := load("res://data/vfx/ramp/element_%s.tres" % n) as VfxRamp
		assert_bool(VfxRamp.ALL.has(r.resource_path)).override_failure_message(n).is_true()
		assert_int(r.slot).override_failure_message(n).is_between(12, VfxRamp.SLOTS - 1)
		assert_float(r.gradient.sample(0.0).v).override_failure_message(n).is_less(0.15)
		assert_float(r.gradient.sample(0.1).v).override_failure_message(n).is_greater(0.24)
		for i in range(1, 21):
			var c := r.gradient.sample(i / 20.0)
			var h := c.h * 360.0
			if c.s > 0.15 and c.v > 0.2:
				assert_bool(h < 27.0 or h > 250.0).override_failure_message("%s %s 색상 %.0f" % [n, c, h]).is_false()


## 열두 전장 모두 정예·중장의 기술 그림이 그 원소 띠로 물든다. 예고 꾸밈은 물들이지 않는다.
func test_stage_elements_tint_borrowed_moves_only() -> void:
	var shot := EnemyAttackData.new()
	shot.kind = EnemyAttackData.Kind.SHOOT
	shot.move_tag = &"원1"
	for id: String in STAGES:
		var el := (load("res://data/stages/%s.tres" % id) as StageTheme).element
		assert_object(el).override_failure_message(id).is_not_null()
		assert_object(el.move_ramp).override_failure_message(id).is_not_null()
		assert_str(el.move_ramp.resource_path.get_file()).override_failure_message(id).is_equal("element_%s.tres" % el.element)
		EnemyFxSet.stage_now = el
		EnemyAttackFx._tinted.clear()
		for a: String in ["waegun_fx", "waegun_mid_fx", "north_fx", "north_mid_fx", "garden_fx", "garden_mid_fx"]:
			var fx := load("res://data/vfx/enemy/%s.tres" % a) as EnemyFxSet
			var why := "%s %s" % [id, a]
			assert_object(EnemyAttackFx.pick(shot, fx, EnemyFxSet.Slot.STRIKE).ramp).override_failure_message(why).is_same(el.move_ramp)
			var tell := EnemyAttackFx.pick(shot, fx, EnemyFxSet.Slot.WINDUP)
			assert_bool(tell != null and tell.ramp == el.move_ramp).override_failure_message(why).is_false()
