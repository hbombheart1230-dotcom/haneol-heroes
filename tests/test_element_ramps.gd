extends GdUnitTestSuite
## 전장 원소 색 띠 (12-27): 띠 칸을 열다섯 → 스물하나로 늘려도 쓰던 색은 한 칸도 안 바뀌고, 무대 원소가 있는 전장은 모두 제 띠를 가진다.

## 늘리기 전(f5533a67) 줄 0~23의 색: 줄마다 열일곱 자리(0, 16 … 240, 255)의 RRGGBB. 셈 끝자리가 기기마다 다를 수 있어 ±1은 같은 색으로 본다.
## 띠 색을 일부러 바꾸면 그 줄만 새로 적는다 — 칸을 늘리거나 옮기다가 바뀐 것이면 고칠 것은 이 표가 아니다.
const BEFORE := [
	"101516171f221e2a2d2535392c4045334a4f3a5258415a604763684e6b70577479637e826f878c7a919585999d8fa1a498a7aa",
	"0e14161721251f2d33283a4230475038535e3f5e684668734c727e537c895b8592648d986d949e769ca57fa2aa89a6ad92aab0",
	"0707070e0c0a14110e1a1611211a142f23175a3c1a84551eaf6d21da8624f39d2ef6b541facc55fde368fff288fff7b8fffce5",
	"0705050f0a07170f0a1f150d271a0f372312633a158e5117ba681ae67f1dff9625ffae36ffc547ffdd57fae76befe183e5db99",
	"0a0a0f191311281d13362615453017563c1b6f502388652ba07933b98d3bcca048d9b25be6c46ef2d681fae49cfdeebffff7e0",
	"0a050a1a0d0a2a160a3a1e0a4a270a5c320a78460e945a11af6f14cb8317df9620e8a62ff1b73efac74efdd35ff8d772f4db84",
	"0c0711190c222511323116433d1a534d23656b397c884e94a664abb77abba390b78ea5b47abbb074cfb29bdec7c1ecdce5f9ef",
	"0c02141a042627053834074a42085c520d706b1c88852ca19e3bb9ac4ec9946bbd7c89b263a6a65abfa27fcab4a4d5c5c6e0d6",
	"0c0705211106351b074925085d2f0a8a490fba6716ea841cfba632fdca50ffec78fff8c7fff18cfff7c0fffad0fffce0ffffef",
	"0c05022311043a1d06512a08673609924e0ec16913ef8317ffa32affc644ffe769fff5bcffee7cfff5adfff7c0fffad3fffce5",
	"0505050908070d0b09110e0b16110d2219104a2f147246189a5c1dc27221dc8b2de6a742f0c258f9de6efded8cf8eeb5f4efdb",
	"0505050a08060f0b08150e091a110b27190d522f117d4615a75c18d2721cec8a26f1a43af7bd4dfcd760ffe87fffeeacfff4d6",
	"0a07052d3a4d364861364861364861364861384a643c4f6b405472435979485f81526d935c7aa56788b785a2ccbdcbe3f2f2f9",
	"0a070529354732425933435b394c67405572475d7e6f82a199a9c6c3cfeadce6ffe0eaffe4edffe7f0ffebf3ffeef6fff2f9ff",
	"050a0c0d34420f3f510f3f510f3f510f3f51124b5c196776208390279faa31b9c352c7d073d6dd93e5ebb4f0f4d4f8faf2ffff",
	"050a0c113b49144959164c5c286572397e874b979c6bafb28cc7c8acdfdec2eeebcaf1eed2f3f0daf6f2e2f9f5eafcf7f2fff9",
	"070a05306e1c3f85244d9a2c57a43161ae376bb83c75c2427fcc478dd2569bd965a9df73b6e582c4ec91d4f2a8e7f9caf9ffea",
	"070a053e75223e75224076234276244476254676264877274c782b507a2f557b33597c385d7e3c6381426e894e7a915a849966",
	"0e100a12160e171c111c2215202818252e1c2c3621374027414a2e4c5535575f3d676e4a767d56858b63979c74abae8abdc09f",
	"0e100a12160e171c111c2215202818252e1c2c3621374027414a2e4c5535575f3d676e4a767d56858b63979c74abae8abdc09f",
	"100d0917130e1f1914261f192e261e352c233f342a4b4033584c3d6457477163517e705b8b7d64988a6ea79a7cb8ab8ec7bb9f",
	"100d0917130e1f1914261f192e261e352c233f342a4b4033584c3d6457477163517e705b8b7d64988a6ea79a7cb8ab8ec7bb9f",
	"0e0b0814110b1b160f221c12292115302618392f1f473d2b544a376258436f654f7f735a8e82659d9070aea07fc0b394d2c5a8",
	"0e0b0814110b1b160f221c12292115302618392f1f473d2b544a376258436f654f7f735a8e82659d9070aea07fc0b394d2c5a8",
]
const NEW := ["powder", "earth", "snow", "blizzard", "ice", "fire", "iron", "wind", "typhoon"]
const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "silla_relief_400", "yodong_402", "four_garrisons_1443",
	"gyeongbokgung_1433", "tsushima_1419", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]


func after_test() -> void:
	EnemyFxSet.stage_now = null
	EnemyAttackFx._tinted.clear()


func test_old_rows_kept() -> void:
	var img := VfxRamp.atlas().get_image()
	for y in BEFORE.size():
		for i in 17:
			var got := img.get_pixel(mini(i * 16, 255), y)
			var was := Color.html(String(BEFORE[y]).substr(i * 6, 6))
			var off := maxi(maxi(absi(got.r8 - was.r8), absi(got.g8 - was.g8)), absi(got.b8 - was.b8))
			assert_int(off).override_failure_message("줄 %d 자리 %d의 색이 바뀜: %s → %s" % [y, i, was, got]).is_less_equal(1)


## 띠마다 제 줄에 제 색이 담긴다 (칸 번호가 겹치거나 밀리면 걸림).
func test_every_ramp_is_on_its_own_row() -> void:
	var img := VfxRamp.atlas().get_image()
	for p in VfxRamp.ALL:
		var r := load(p) as VfxRamp
		for u in [0.0, 0.2, 0.6, 1.0]:
			var x := roundi(u * (VfxRamp.ATLAS_W - 1))
			var want := r.gradient.sample(pow(clampf((float(x) / (VfxRamp.ATLAS_W - 1) - r.fit.x) / (r.fit.y - r.fit.x), 0.0, 1.0), r.fit.z))
			var got := img.get_pixel(x, VfxRamp.atlas_row(r) - VfxRamp.atlas_row(r) % 2)
			assert_float(maxf(absf(got.r - want.r), maxf(absf(got.g - want.g), absf(got.b - want.b)))).override_failure_message(p).is_less(0.006)


## 셰이더가 푸는 줄 수 = 띠 그림의 줄 수 (줄 찾기 둘, 감김 하나, 띠 읽기 둘).
func test_shader_reads_the_same_number_of_rows() -> void:
	var code := FileAccess.get_file_as_string("res://shaders/ink_decal.gdshader")
	var n := "%d.0" % VfxRamp.ROWS
	assert_int(code.count("vcol.b * " + n)).is_equal(2)
	assert_int(code.count("vcol.b * ")).is_equal(2)
	assert_int(code.count("(row + 0.5) / " + n)).is_equal(2)
	assert_int(code.count("(row + 0.5) / ")).is_equal(2)
	# 군대 줄부터 띠 색만, 새 원소 줄(NEW의 첫 칸)부터 칠하는 차례를 그림 밝기로 (밝은 띠가 늦게 칠해지지 않게)
	assert_int(code.count("row >= %d.0;" % (VfxRamp.ARMY_SLOT * 2))).is_equal(1)
	var first := load("res://data/vfx/ramp/element_%s.tres" % NEW[0]) as VfxRamp
	assert_int(code.count("army && row >= %d.0)" % (first.slot * 2))).is_equal(1)


## 정점 색은 32비트로 넘어간다: 모든 띠·감김에서 셰이더와 같은 식이 같은 줄과 감김을 찾는다.
func test_every_ramp_unpacks_to_its_row() -> void:
	for p in VfxRamp.ALL:
		var r := load(p) as VfxRamp
		for tw in [0.0, 0.3, 1.2, 3.9, 4.0]:
			var b := PackedFloat32Array([VfxRamp.pack(1.0, 0.5, tw, 1.0, r).b])[0] * VfxRamp.ROWS + 0.001
			assert_int(floori(b)).override_failure_message("%s 감김 %.1f" % [p, tw]).is_equal(VfxRamp.atlas_row(r))
			assert_float((b - floorf(b)) * 4.0).is_equal_approx(tw * 0.99, 0.006)


## 새 띠: 제 칸, 먹은 얇은 테만. 예고 빨강(색상 25도 아래·250도 위)·보라(사임당)·무력화 금빛(밝고 노란 30~65도)이 없다.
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
				assert_bool(h < 24.9 or h > 250.0).override_failure_message("%s %s 색상 %.0f" % [n, c, h]).is_false()
			if c.s > 0.3 and c.v > 0.45:
				assert_bool(h > 30.0 and h < 65.0).override_failure_message("%s %s 금빛 %.0f" % [n, c, h]).is_false()


## 열두 전장 모두 정예·중장의 기술 그림이 그 원소 띠로 물든다 (치는 그림·맞닿음 그림). 예고 꾸밈은 물들이지 않는다.
## 전장 사이에 물들인 사본(_tinted)을 비우지 않는다: 다음 전장에서 앞 전장 색이 남으면 걸리게.
func test_stage_elements_tint_borrowed_moves_only() -> void:
	EnemyAttackFx._tinted.clear()
	for id: String in STAGES:
		var el := (load("res://data/stages/%s.tres" % id) as StageTheme).element
		assert_object(el).override_failure_message(id).is_not_null()
		assert_object(el.move_ramp).override_failure_message(id).is_not_null()
		assert_str(el.move_ramp.resource_path.get_file()).override_failure_message(id).is_equal("element_%s.tres" % el.element)
		EnemyFxSet.stage_now = el
		for a: String in ["waegun_fx", "waegun_mid_fx", "north_fx", "north_mid_fx", "garden_fx", "garden_mid_fx"]:
			var fx := load("res://data/vfx/enemy/%s.tres" % a) as EnemyFxSet
			for row: Array in [[EnemyAttackData.Kind.SHOOT, &"원1", EnemyFxSet.Slot.STRIKE], [EnemyAttackData.Kind.CHARGE, &"기1", EnemyFxSet.Slot.STRIKE],
					[EnemyAttackData.Kind.SLAM, &"칼1", EnemyFxSet.Slot.IMPACT], [EnemyAttackData.Kind.SHOCKWAVE, &"지2", EnemyFxSet.Slot.IMPACT]]:
				var d := EnemyAttackData.new()
				d.kind = row[0]
				d.move_tag = row[1]
				var why := "%s %s %s" % [id, a, row[1]]
				assert_object(EnemyAttackFx.pick(d, fx, row[2]).ramp).override_failure_message(why).is_same(el.move_ramp)
				var tell := EnemyAttackFx.pick(d, fx, EnemyFxSet.Slot.WINDUP)
				assert_bool(tell != null and tell.ramp == el.move_ramp).override_failure_message(why).is_false()
