extends GdUnitTestSuite
## 색 규칙 A (사용자 2026-11-24): 붉은 인주(Ink.SEAL 계열)는 적의 위험 전용. 영웅 쪽 데이터(기술 단추·효과 색, 검기,
## 기술 그림 색, 반격 글자·큰 피해 숫자·마무리 연타 글자)에 순적색(r≥0.6, g≤0.35, b≤0.3)이 다시 들어오면 잡는다.
## 적 예고 테두리는 기술 효과 위 층 (B, TelegraphRim).
## 예외 (사용자 12-16): 광개토 정복자 '王' 도장 그림(gw_seal.png, gwanggaeto_conqueror_stamp.tres)은 금테·붉은 속 그대로.
## 예외 (사용자 12-16 "정음진 색상은 이전이 나아"): 세종 정음진 글자·고리·맞음 불꽃·맞은 표시·3·4단계 자모는 12-15 전 금빛으로
## (금은 무력화 몫이라는 규칙의 사용자 지정 예외, 정복자 도장처럼). 모양(얇은 고리·원판 없음)은 12-15 그대로 — test_jeongeum_look.
## 이 검사는 색 값(Color)만 보고 그림 픽셀은 보지 않으니, 그 도장 그림은 여기서 걸리지 않는다 (test_gw_line_stamp가 경로를 지킨다).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


static func is_seal_red(c: Color) -> bool:
	return c.r >= 0.6 and c.g <= 0.35 and c.b <= 0.3


func _colors_in(res: Resource, out: Array, path: String, seen: Dictionary) -> void:
	if res == null or seen.has(res.get_instance_id()):
		return
	seen[res.get_instance_id()] = true
	for p in res.get_property_list():
		if not (p.usage & PROPERTY_USAGE_STORAGE):
			continue
		var v: Variant = res.get(p.name)
		if v is Color:
			out.append([path + "." + p.name, v])
		elif v is Resource and not (v is Texture2D) and not (v is Script):
			_colors_in(v, out, path + "." + p.name, seen)
		elif v is Array:
			for i in (v as Array).size():
				if (v as Array)[i] is Resource:
					_colors_in((v as Array)[i], out, "%s.%s[%d]" % [path, p.name, i], seen)


func test_hero_side_has_no_seal_red() -> void:
	var bad: Array = []
	for id in HEROES:
		var cols: Array = []
		var h: HeroData = load("res://data/heroes/%s.tres" % id)
		for part in [h.attack, h.kit]:
			_colors_in(part, cols, id, {})
		for c in cols:
			if is_seal_red(c[1]):
				bad.append(c[0])
	var feel := Feedback.feel_data()
	var im := feel.impact_data()
	for c in [["counter_color", im.counter_color], ["number_color_big", im.number_color_big],
			["combo finish_color", ComboTextData.new().finish_color]]:
		if is_seal_red(c[1]):
			bad.append(c[0])
	assert_array(bad).is_empty()


## 정음진 금빛은 사용자 예외 (12-16): 정음진 밖의 세종 붓 연출 새 색(먹 튀김·별 부스러기·붓 글씨 먹)은 금빛이 아니다.
func test_jeongeum_gold_is_the_only_new_gold() -> void:
	var j := (load("res://data/heroes/sejong.tres") as HeroData).kit.tap as JeongeumSkill
	assert_object(j.glyph_color).is_equal(UiStyle.GOLD)  # 예외: 사용자 지정
	var h: Dictionary = ImpactExtras.data().heroes["sejong"]
	for c: Color in [h["color"], h["fleck_color"], j.stroke_write.ink]:
		assert_bool(c.r > c.b + 0.25 and c.r > 0.5).override_failure_message(str(c)).is_false()


## 적 예고 색은 그대로 인주 빨강 (규칙의 반대쪽).
func test_enemy_warning_stays_seal_red() -> void:
	assert_bool(is_seal_red(Ink.SEAL)).is_true()


## B: 적마다 예고 테두리 층이 있고, 기술 효과 층(검기 4·효과 5·타격 섬광·탄 21)보다 위에 그린다. 채움은 적 노드(바닥).
func test_telegraph_rim_draws_above_skill_effects() -> void:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = preload("res://data/enemies/waegun_soldier.tres")
	add_child(auto_free(e))
	var rim := e.get_node_or_null(^"TelegraphRim") as TelegraphRim
	assert_object(rim).is_not_null()
	assert_bool(rim.z_as_relative).is_false()
	assert_int(rim.z_index).is_greater(21)
	assert_int(rim.z_index).is_greater(HitImpact.data().draw_z)


## 포격 줄(LaneStrike)도 같은 규칙: 위아래 경계 붓 획·화면 밖 화살표는 LaneRim 층(적 예고 테두리와 같은 절대 z), 번짐은 바닥.
func test_lane_strike_rim_draws_above_skill_effects() -> void:
	var lane: Node2D = auto_free((load("res://data/stages/hazards/hansan_cannon.tres") as LaneStrikeData).make())
	var rim := lane.get_node_or_null(^"LaneRim") as Node2D
	assert_object(rim).is_not_null()
	assert_bool(rim.z_as_relative).is_false()
	assert_int(rim.z_index).is_equal(Enemy.ai_data().telegraph_rim_z)
