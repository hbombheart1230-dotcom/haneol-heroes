extends GdUnitTestSuite
## 잔상 칸 자르기 (SpriteSheetSet.bake_cells): 잘라 둔 작은 그림이 시트에서 바로 잘라 쓰던 칸(AtlasTexture)과 화소까지 같고,
## 자르는 데 시트 그림이 올라온 채 남지 않는다 (순신 잔상 시트 4장 48MB).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func test_cut_cells_equal_atlas_cells_pixel_by_pixel() -> void:
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		var sheet := h.sprite_sheet
		var frame := h.dash_look.evade_frame if h.dash_look else 0
		for anim in HeroGhostAnims.anims(h):
			var f := clampi(frame, 0, sheet.frame_count(anim) - 1)
			assert_bool(sheet.bake_cells(anim, f)).is_true()
			assert_bool(sheet.is_loaded(sheet.anim_names.find(anim))).is_false()  # 시트를 올려 둔 채가 아니다
			for d in sheet.directions:
				var cut := sheet.cell_texture(anim, d, f).get_image()
				var old := sheet.frame_texture(anim, d, f).get_image()  # 예전 길 (시트를 읽는다)
				assert_int(cut.get_width()).is_equal(old.get_width())
				assert_int(cut.get_height()).is_equal(old.get_height())
				if cut.get_data() != old.get_data():
					fail("%s %s 방향 %d 칸 화소가 다르다" % [id, anim, d])
			sheet.release()


func test_warm_keeps_no_sheet_texture_loaded() -> void:
	var h := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var sheet := h.sprite_sheet
	sheet.release()
	DashLookFx.warm(h)
	for anim in HeroGhostAnims.anims(h):
		assert_bool(sheet.is_loaded(sheet.anim_names.find(anim))).is_false()
	sheet.release()
