extends GdUnitTestSuite
## 맞은 순간 몸 색 비교안 (HitReactionData.hit_flash_style): 3 = 흰 번쩍임 + 인주 테두리 (깜빡임),
## 4 = 한지색 실루엣 + 먹 테두리 (한 칸). 기본은 4 (사용자 선택).


func test_default_is_hanji_ink() -> void:
	var d := HitReactionData.new()
	assert_int(d.hit_flash_style).is_equal(4)
	assert_int(Feedback.feel_data().reaction_data().hit_flash_style).is_equal(4)  # 실제 쓰는 데이터도 (tres가 덮지 않음)


func test_white_style_has_no_rim() -> void:
	var d := HitReactionData.new()
	d.hit_flash_style = 0
	assert_bool(d.blinks()).is_true()
	assert_bool(d.flash_body() == Color.WHITE).is_true()
	assert_float(d.flash_rim().a).is_equal(0.0)


func test_white_seal_blinks_with_seal_rim() -> void:
	var d := HitReactionData.new()
	d.hit_flash_style = 3
	assert_bool(d.blinks()).is_true()
	assert_bool(d.flash_body() == Color.WHITE).is_true()
	assert_bool(d.flash_rim() == d.seal_rim).is_true()


func test_hanji_ink_is_one_frame_silhouette() -> void:
	var d := HitReactionData.new()
	d.hit_flash_style = 4
	assert_bool(d.blinks()).is_false()
	assert_bool(d.flash_body() == d.hanji_silhouette).is_true()
	assert_bool(d.flash_rim() == d.ink_rim).is_true()


## 12-16 '회색 X': 한지 실루엣은 silhouette_mix만큼만 (기본 0.5 — 몸 그림이 비친다, 1 = 예전 꽉 참).
func test_hanji_silhouette_mix_from_data() -> void:
	var d := HitReactionData.new()
	d.hit_flash_style = 4
	d.silhouette_mix = 0.5
	var r := HitReaction.new(d)
	assert_float(r.flash_amount(0.1, 0.1, 0.03)).is_equal_approx(0.5, 0.0001)
	d.silhouette_mix = 1.0
	assert_float(r.flash_amount(0.1, 0.1, 0.03)).is_equal_approx(1.0, 0.0001)
	var cf := load("res://data/feel/combat_feel.tres") as CombatFeelData
	assert_float(cf.reaction_data().silhouette_mix).is_equal_approx(0.0, 0.0001)  # 12-17 사용자 '회색 X 없애기': 기본 번쩍 없음
