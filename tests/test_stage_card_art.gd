extends GdUnitTestSuite
## 전장 패 그림 (StageTheme.card_art) 지킴이 (18.1, 사용자 "다 거북선이야. 세종인데"):
## 네 영웅 길의 12전장이 저마다 자기 그림을 갖는다 — 없으면 먹 동그라미로 조용히 떨어지고,
## 다른 전장 그림을 빌리면 (0.5 뼈대가 한산 거북선을 빌렸던 것처럼) 같은 그림이 여러 패에 나온다.
## 전장 파일을 load 하지 않고 글로 읽는다 (전장마다 큰 그림이 딸려 와 메모리가 큼 — test_v05_campaign_link 참고).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _campaign_stage_ids() -> Array[String]:
	var ids: Array[String] = []
	for h in HEROES:
		var hero := load("res://data/heroes/%s.tres" % h) as HeroData
		for s in hero.campaign.slots:
			ids.append(String(s.id))
	return ids


## 전장 파일 글에서 card_art가 가리키는 그림 경로. 없으면 "".
static func card_art_path(stage_id: String) -> String:
	var text := FileAccess.get_file_as_string("res://data/stages/%s.tres" % stage_id)
	var m := RegEx.create_from_string("\\ncard_art = ExtResource\\(\"([^\"]+)\"\\)").search(text)
	if m == null:
		return ""
	var ext := RegEx.create_from_string("\\[ext_resource [^\\n]*path=\"([^\"]+)\"[^\\n]* id=\"%s\"\\]" % m.get_string(1)).search(text)
	return ext.get_string(1) if ext else ""


func test_every_campaign_stage_has_its_own_card_art() -> void:
	var ids := _campaign_stage_ids()
	assert_int(ids.size()).is_equal(12)
	var owner_of := {}
	for id in ids:
		var path := card_art_path(id)
		assert_str(path).override_failure_message("전장 패 그림 없음: " + id).is_not_empty()
		assert_bool(ResourceLoader.exists(path)).override_failure_message("전장 패 그림 파일 없음: %s → %s" % [id, path]).is_true()
		assert_bool(owner_of.has(path)).override_failure_message(
			"전장 패 그림을 빌려 씀: %s 와 %s 가 %s" % [owner_of.get(path, ""), id, path]).is_false()
		owner_of[path] = id


func test_turtle_ship_card_is_hansan_only() -> void:
	for id in _campaign_stage_ids():
		if id != "hansan_1592":
			assert_str(card_art_path(id)).override_failure_message("거북선 패가 한산 밖에: " + id).not_contains("geobukseon")
