extends GdUnitTestSuite
## 0.5 뼈대 8곳이 영웅 길(campaigns)로 이어서 열린다: 길의 칸 id가 새 전장 id와 맞고, 앞 칸을 이기면 다음 칸이 열리며,
## 이기기 전에는 잠겨 있다 (뼈대를 main 장면에 붙이면 이대로 보인다).

const NEW_IDS := ["myeongnyang_1597", "noryang_1598", "yodong_402", "silla_relief_400", "tsushima_1419",
	"four_garrisons_1443", "chochungdo2_garden", "mukpodo_garden"]
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const FIRST := {"yi_sun_sin": "hansan_1592", "gwanggaeto": "manchuria_395", "sejong": "gyeongbokgung_1433", "shin_saimdang": "chochungdo"}


## 한 번만 읽는다 (전장마다 큰 지도 그림이 딸려 와서, 여러 번 새로 읽으면 메모리가 크게 는다: 클라우드에서 러너가 죽었음).
static var _cache: Array[StageTheme] = []


func _stages() -> Array[StageTheme]:
	if _cache.is_empty():
		for id in NEW_IDS + FIRST.values():
			_cache.append(load("res://data/stages/%s.tres" % id) as StageTheme)
	return _cache


func test_every_campaign_slot_has_a_stage_and_every_new_stage_is_in_a_campaign() -> void:
	var slot_ids: Array = []
	for h in HEROES:
		var hero := load("res://data/heroes/%s.tres" % h) as HeroData
		assert_int(hero.campaign.slots.size()).is_equal(3)
		for s in hero.campaign.slots:
			slot_ids.append(String(s.id))
	var have: Array = []
	for st in _stages():
		have.append(String(st.id))
	for id in slot_ids:
		assert_bool(have.has(id)).override_failure_message("길의 칸 id에 전장이 없음: " + id).is_true()
	for id in NEW_IDS:
		assert_bool(slot_ids.has(id)).override_failure_message("전장이 길에 없음: " + id).is_true()


func test_clearing_a_stage_opens_the_next_one_for_each_hero() -> void:
	for h in HEROES:
		var hero := load("res://data/heroes/%s.tres" % h) as HeroData
		var slots := hero.campaign.slots
		var none := CampaignProgress.new(_stages(), {})
		assert_int(none.state(hero, 0)).is_equal(CampaignProgress.State.OPEN)
		assert_int(none.state(hero, 1)).override_failure_message("%s: 이기기 전에 둘째가 열림" % h).is_equal(CampaignProgress.State.LOCKED)
		assert_int(none.state(hero, 2)).is_equal(CampaignProgress.State.LOCKED)
		var one := CampaignProgress.new(_stages(), {h: PackedStringArray([String(slots[0].id)])})
		assert_int(one.state(hero, 0)).is_equal(CampaignProgress.State.CLEARED)
		assert_int(one.state(hero, 1)).override_failure_message("%s: 첫째를 이겨도 둘째가 안 열림" % h).is_equal(CampaignProgress.State.OPEN)
		assert_int(one.state(hero, 2)).is_equal(CampaignProgress.State.LOCKED)
		var two := CampaignProgress.new(_stages(), {h: PackedStringArray([String(slots[0].id), String(slots[1].id)])})
		assert_int(two.state(hero, 2)).override_failure_message("%s: 둘째를 이겨도 셋째가 안 열림" % h).is_equal(CampaignProgress.State.OPEN)
