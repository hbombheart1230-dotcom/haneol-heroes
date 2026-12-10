extends GdUnitTestSuite
## 적이 죽는 프레임의 비용 줄이기 (2026-12-03): 효과음·기합은 무압축 wav, 한 프레임 새 소리 상한, 시체 그림 묶어 그리기.

const BANK := preload("res://data/audio/sfx_bank.tres")


func test_every_bank_sound_is_wav() -> void:
	# ogg는 play()마다 머리말을 풀어 약 1ms: 효과음 묶음에 다시 들어오지 않게
	for kind in BANK.sounds:
		for s in BANK.sounds[kind]:
			assert_bool(s is AudioStreamWAV).override_failure_message("%s: %s" % [kind, (s as Resource).resource_path]).is_true()
			if kind != &"step":
				assert_int((s as AudioStreamWAV).format).override_failure_message(String(kind)).is_equal(AudioStreamWAV.FORMAT_16_BITS)


func test_frame_cap_per_kind_and_total() -> void:
	var v := SfxVoices.new(12)
	for kind in [&"a", &"a"]:
		assert_bool(v.admit(kind, 1, 10, 2, 5, 2)).is_true()
		v.note(kind, 1, 2)
	assert_bool(v.admit(&"a", 1, 10, 2, 5, 2)).is_false()  # 같은 소리 둘까지
	for kind in [&"b", &"c", &"d"]:
		assert_bool(v.admit(kind, 1, 10, 2, 5, 2)).is_true()
		v.note(kind, 1, 2)
	assert_bool(v.admit(&"e", 1, 10, 2, 5, 2)).is_false()  # 모두 다섯까지
	assert_bool(v.admit(&"die", 2, 10, 2, 5, 2)).is_true()  # 중요한 소리는 늘
	assert_bool(v.admit(&"a", 1, 11, 2, 5, 2)).is_true()  # 다음 프레임은 새로
	for i in 5:
		v.note(&"die", 2, 2)  # 중요한 소리는 세지 않는다
	assert_bool(v.admit(&"w", 1, 11, 2, 5, 2)).is_true()
	for i in 20:
		assert_bool(v.admit(&"a", 0, 12, 0, 0, 9)).is_true()  # 0 = 제한 없음
		v.note(&"a", 0, 9)


func test_feedback_skips_extra_layers_but_keeps_important_ones() -> void:
	var fb: Feedback = auto_free(Feedback.new())
	fb.bank = BANK
	add_child(fb)
	await get_tree().process_frame
	for kind in [&"hit", &"mat_water", &"mat_blade", &"w_sword", &"mat_fire", &"thud", &"mat_ink", &"die"]:
		fb.play(kind, 0.0)
	var playing: Array[StringName] = []
	for i in fb._voices.kinds.size():
		if fb._voices.kinds[i] != &"":
			playing.append(fb._voices.kinds[i])
	assert_array(playing).contains([&"hit", &"die", &"thud"])
	assert_array(playing).not_contains([&"mat_ink"])  # 겹 소리 여섯째는 건너뜀
	assert_int(BANK.frame_max_total).is_equal(5)


func test_corpse_quad_matches_atlas_region() -> void:
	var img := Image.create(64, 32, false, Image.FORMAT_RGBA8)
	var base := ImageTexture.create_from_image(img)
	var tex := AtlasTexture.new()
	tex.atlas = base
	tex.region = Rect2(32, 0, 16, 32)
	var k: KillFx = auto_free(KillFx.new())
	k._corpse_quad(tex, Vector2(100, 50), 0.0, 2.0, Color.WHITE)
	k._corpse_quad(tex, Vector2(0, 0), PI * 0.5, 1.0, Color.WHITE)
	assert_int(k._corpse_batches.size()).is_equal(1)  # 같은 바탕 그림은 한 묶음
	var b: InkBatch = k._corpse_batches[base]
	assert_int(b.points.size()).is_equal(8)
	assert_vector(b.points[0]).is_equal_approx(Vector2(84, 18), Vector2.ONE * 0.01)
	assert_vector(b.points[2]).is_equal_approx(Vector2(116, 82), Vector2.ONE * 0.01)
	assert_vector(b.uvs[0]).is_equal_approx(Vector2(0.5, 0.0), Vector2.ONE * 0.001)
	assert_vector(b.uvs[2]).is_equal_approx(Vector2(0.75, 1.0), Vector2.ONE * 0.001)
	assert_vector(b.points[4]).is_equal_approx(Vector2(16, -8), Vector2.ONE * 0.01)  # 90° 돌림: (-8,-16) → (16,-8)
