extends GdUnitTestSuite
## 지옥 전용 성질 초안 4개 (build/plan/hard_hell_plan.md 1장 ○, 전장마다 하나): 데이터만, 아직 어느 적에도 안 붙음 (꺼 둠).
## 켜는 법: 대상 적 .tres의 traits 끝에 더한다 (한산 waegun_soldier · 경복궁 jurchen_soldier · 만주 chaser · 초충도 cc_mouse).

const DRAFTS := {
	"hansan_hell_flank": ["waegun_soldier", EnemyTraitData.Kind.FLANK],
	"gyeongbok_hell_scatter": ["jurchen_soldier", EnemyTraitData.Kind.SCATTER],
	"manchuria_hell_scatter": ["chaser", EnemyTraitData.Kind.SCATTER],
	"chochungdo_hell_scatter": ["cc_mouse", EnemyTraitData.Kind.SCATTER],
}


func _trait(id: String) -> EnemyTraitData:
	return load("res://data/enemies/traits/%s.tres" % id) as EnemyTraitData


func test_drafts_are_hell_only_and_never_normal() -> void:
	for id: String in DRAFTS:
		var t := _trait(id)
		assert_object(t).is_not_null()
		assert_str(String(t.id)).is_equal(id)
		assert_int(t.kind).is_equal(DRAFTS[id][1])
		assert_bool(t.hell_only).is_true()
		assert_int(t.normal_from_wave).is_equal(0)  # 보통 물결에서 켜지지 않음


func test_hell_only_skips_below_hell() -> void:
	var e := EnemyData.new()
	var list: Array[EnemyTraitData] = [_trait("manchuria_hell_scatter")]
	e.traits = list
	assert_int(e.active_traits(6, 6, 1).size()).is_equal(0)  # 어려움: 똑똑함이 높아도 안 켬
	assert_int(e.active_traits(3, 1, 2).size()).is_equal(1)  # 지옥


func test_drafts_are_not_attached_yet() -> void:
	for id: String in DRAFTS:
		var e := load("res://data/enemies/%s.tres" % DRAFTS[id][0]) as EnemyData
		for t in e.traits:
			assert_str(String(t.id)).is_not_equal(id)
