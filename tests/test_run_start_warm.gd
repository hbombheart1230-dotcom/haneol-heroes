extends GdUnitTestSuite
## 판 시작 예열이 빠뜨리던 것 (S20 초반 끊김 12-11):
##   1. 순간이동 잔상(BodyMotionData.blink_ghost)이 쓰는 구운 동작 — 순신 첫 공격 때 attack·attack2·attack3를 읽느라 60~100ms ×3.
##   2. 기술 모습 3·4단계 그림(SkillStageLook) — FxWarmup 따라가기 깊이 6에서 잘려 첫 사용 때 처음 올렸다.
## 영웅 자료에서 모으는지 영웅 넷 모두로 본다 (순신만이 아니라).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id) as HeroData


func test_sun_sin_blink_ghost_anims_are_warmed() -> void:
	var anims := DashLookFx.warm_anims(_hero("yi_sun_sin"))
	for a in ["attack", "attack2", "attack3"]:
		assert_bool(anims.has(a)).override_failure_message("%s 없음: %s" % [a, anims]).is_true()


func test_every_blink_ghost_anim_of_every_hero_is_in_the_list() -> void:
	for id in HEROES:
		var h := _hero(id)
		var anims := DashLookFx.warm_anims(h)
		for m in DashLookFx._ghost_motions(h):
			for a in m.anims:
				if h.sprite_sheet.has_anim(String(a)):
					assert_bool(anims.has(String(a))).override_failure_message("%s: %s" % [id, a]).is_true()
		if h.dash_look:  # 내닫기 잔상 동작은 예전처럼 들어 있다
			assert_bool(anims.is_empty()).override_failure_message(id).is_false()


func test_list_has_no_duplicates_and_only_sheet_anims() -> void:
	for id in HEROES:
		var h := _hero(id)
		var anims := DashLookFx.warm_anims(h)
		var seen := {}
		for a in anims:
			assert_bool(seen.has(a)).override_failure_message("%s 겹침 %s" % [id, a]).is_false()
			seen[a] = true
			assert_bool(h.sprite_sheet.has_anim(a)).override_failure_message("%s 시트에 없음 %s" % [id, a]).is_true()


func test_warm_loads_only_the_ghost_anims() -> void:
	var h := _hero("yi_sun_sin")
	var sheet := h.sprite_sheet
	sheet.release()
	DashLookFx.warm(h)
	var want := DashLookFx.warm_anims(h)
	for i in sheet.anim_names.size():
		var loaded: bool = i < sheet._loaded.size() and sheet._loaded[i] != null
		assert_bool(loaded).override_failure_message(sheet.anim_names[i]).is_equal(want.has(sheet.anim_names[i]))
	sheet.release()


func test_stage_look_art_is_collected_for_every_hero() -> void:
	for id in HEROES:
		var f := FxWarmup.collect([_hero(id)])
		var have := {}
		for t in f["textures"]:
			have[(t as Texture2D).get_instance_id()] = true
		var n := 0
		for v in f["vfx"]:
			var d := v as SkillVfxData
			if d.stage_look == null:
				continue
			for t in FxWarmup.collect([d.stage_look])["textures"]:
				n += 1
				assert_bool(have.has((t as Texture2D).get_instance_id())).override_failure_message("%s: %s" % [id, (t as Texture2D).resource_path]).is_true()
		assert_int(n).override_failure_message(id + ": 단계 모습 그림이 하나도 없음 (자료가 바뀌었으면 시험을 고칠 것)").is_greater(0)


func test_hero_cut_in_is_collected() -> void:
	for id in HEROES:
		var h := _hero(id)
		if h.line_art == null:
			continue
		assert_bool(FxWarmup.collect([h])["textures"].has(h.line_art)).override_failure_message(id).is_true()
