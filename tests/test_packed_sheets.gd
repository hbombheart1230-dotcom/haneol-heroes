extends GdUnitTestSuite
## 빈 여백을 빼고 담은 적 시트 (tools/art/pack_sheets.gd, 끊김 12-04): 조각 둘레 여유가 그 시트를 쓰는 모든 적의 테두리 셰이더가
## 닿는 거리 이상이고, 칸은 AtlasTexture region + margin으로 원래 칸 크기를 그대로 되살린다.


func test_pad_covers_every_enemy_rim_reach() -> void:
	var add := SheetPack.max_affix_add()
	var n := 0
	for d: EnemyData in SheetPack.all_enemies():
		var s := d.sprite_sheet
		if s == null or not s.is_packed():
			continue
		assert_int(s.packed_pad).override_failure_message("%s pad %d < reach %d" % [d.resource_path, s.packed_pad, SheetPack.reach(d, add)]) \
			.is_greater_equal(SheetPack.reach(d, add))
		n += 1
	assert_int(n).is_greater(10)


## 담은 시트의 칸 그림은 원래 칸 크기이고, 담긴 조각은 시트 그림 안에 있다.
func test_packed_cells_keep_their_size_and_stay_inside_the_atlas() -> void:
	for p: String in SheetPack.sheet_files():
		var s := load(p) as SpriteSheetSet
		if not s.is_packed():
			continue
		assert_int(s.cell_sizes.size()).is_equal(s.anim_names.size())
		for i in s.anim_names.size():
			var cell := s.cell_size(i)
			var size := s.texture(i).get_size()
			for d in s.directions:
				for f in s.frame_counts[i]:
					var at := s.frame_texture(s.anim_names[i], d, f)
					assert_that(at.get_size()).override_failure_message(p).is_equal(Vector2(cell, cell))
					assert_bool(Rect2(Vector2.ZERO, size).encloses(at.region)).override_failure_message("%s %d %d %d" % [p, i, d, f]).is_true()


## 격자 시트(담지 않은 것)는 전과 같다.
func test_grid_sheet_still_reads_cells_by_position() -> void:
	var s := load("res://assets/sprites/yi_sun_sin/yi_sun_sin.tres") as SpriteSheetSet
	assert_bool(s.is_packed()).is_false()
	var at := s.frame_texture("idle", 2, 1)
	var c := float(s.cell_size(s.anim_names.find("idle")))
	assert_that(at.region).is_equal(Rect2(c, 2 * c, c, c))


## 담은 그림을 격자로 읽으면 네모 조각이 보인다 (12-05: 빌려 쓴 우두머리 넷 + 합치며 줄이 빠진 개구리).
## 적 시트의 격자 동작은 그림 크기가 격자와 꼭 맞아야 한다 — 안 맞으면 담은 그림인데 packed_regions가 없는 것.
func test_unpacked_enemy_sheets_match_their_grid() -> void:
	for d: EnemyData in SheetPack.all_enemies():
		var s := d.sprite_sheet
		if s == null:
			continue
		for i in s.texture_count():
			if s.is_packed(i):
				continue
			var cell := s.cell_size(i)
			assert_that(s.texture(i).get_size()).override_failure_message("%s %s: grid != texture" % [d.resource_path, s.anim_names[i]]) \
				.is_equal(Vector2(s.frame_counts[i] * cell, s.directions * cell))


## 남의 담은 그림을 빌리는 시트는 자리 정보도 같아야 한다 (원본을 다시 담으면 여기서 걸린다).
func test_sheets_sharing_a_packed_texture_share_its_regions() -> void:
	var seen := {}
	for p: String in SheetPack.sheet_files():
		var s := load(p) as SpriteSheetSet
		for i in s.texture_paths.size():
			var regions: PackedInt32Array = s.packed_regions[i] if s.is_packed(i) else PackedInt32Array()
			var key := s.texture_paths[i]
			if not seen.has(key):
				seen[key] = regions
				continue
			assert_that(regions).override_failure_message("%s %s: regions differ for %s" % [p, s.anim_names[i], key]).is_equal(seen[key])


## 활잡이 (12-29): 쏘는 동작은 두 방향 옆 줄을 쓴다 (활이 과녁 쪽). 다른 동작은 그대로.
## 화살이 나가는 자리(tip)는 옮기지 않는다: 옮기면 화살이 옆으로 비켜 나가 맞는 사람이 달라진다 (독립 검토).
func test_bow_attack_uses_the_row_two_directions_on() -> void:
	for id: String in ["biryeo_archer", "jurchen_archer", "silla_wae_archer", "tsushima_archer", "yodong_archer"]:
		var s := load("res://assets/sprites/%s/%s.tres" % [id, id]) as SpriteSheetSet
		var plain := s.duplicate() as SpriteSheetSet
		plain.row_shifts = PackedInt32Array()
		for d in s.directions:
			assert_that(s.frame_texture("attack", d, 5).region).override_failure_message(id) \
				.is_equal(plain.frame_texture("attack", (d + 2) % 8, 5).region)
			assert_that(s.frame_texture("run", d, 0).region).override_failure_message(id).is_equal(plain.frame_texture("run", d, 0).region)
			assert_vector(s.tip("attack", d, 5)).is_equal(plain.tip("attack", d, 5))
