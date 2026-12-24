extends GdUnitTestSuite
## 대장이 부르는 중장의 차례 (12-24): 차례 번호는 '정예를 뺀 중장 무리'(BossFrenzyRoar.mid_pool)에서 센다.
## 만주·노량·대마도·오죽 숲 자료는 정예를 넣은 무리(elite_group)에서 세어 적혀 있어, 번호 2가 나머지로 되돌아
## 만주·오죽 숲은 앞뒤가 바뀌고 노량은 닌자만 두 번, 대마도는 쇠뇌수가 뒤에 왔다.

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
	"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]
## 전장 → [체력 문턱에 오는 중장, 광폭에 오는 중장] (각 대장 커밋 글·boss_mid_elite_design_12-13.md에 적힌 뜻, "" = 문턱에 안 부름).
const WANT := {
	"manchuria_395": ["khitan_bow_captain", "khitan_shaman"],
	"noryang_1598": ["noryang_ninja", "noryang_lantern"],
	"tsushima_1419": ["tsushima_crossbow", "tsushima_sand"],
	"chochungdo2_garden": ["cc2_toad", "cc2_old_frog"],
	"silla_relief_400": ["", "silla_archer"],
	"four_garrisons_1443": ["fg_rider", "fg_archer"],
	"gyeongbokgung_1433": ["jurchen_elite", "jurchen_bow_captain"],
	"yodong_402": ["yodong_rider", "yodong_archer"],
	"chochungdo": ["cc_mantis", "cc_hopper_captain"],
	"mukpodo_garden": ["", "mk_frog"],
	"hansan_1592": ["waegun_gunner_captain", "waegun_drummer"],
	"myeongnyang_1597": ["my_vice_admiral", "myeong_shadow"],
}


## [문턱 중장 id (없으면 ""), 광폭 첫 중장 id, 무리 크기, 자료]: 게임의 고르는 함수 그대로.
func _picks(id: String) -> Array:
	var st := load("res://data/stages/%s.tres" % id) as StageTheme
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.elite_data = st.elite
	sp.set_waves(st.waves)
	var c := BossModePick.apply(st.boss).boss_feel.frame.calls  # 게임이 쓰는 틀
	var pool := BossFrenzyRoar.mid_pool(sp)
	var at_hp := String(BossFrameCalls.entrance_mid(sp, c).id) if c.entrance_hp > 0.0 else ""
	return [at_hp, String(pool[c.frenzy_mid_slot % pool.size()].id), pool.size(), c]


func test_each_boss_calls_the_mids_it_was_written_for() -> void:
	assert_int(WANT.size()).is_equal(STAGES.size())  # 열두 전장 모두
	var bad := PackedStringArray()
	for id: String in WANT:
		var got := _picks(id)
		if got.slice(0, 2) != WANT[id]:
			bad.append("%s: 온 것 %s, 와야 할 것 %s" % [id, str(got.slice(0, 2)), str(WANT[id])])
	assert_str("\n".join(bad)).is_empty()


## 번호가 무리 크기를 넘으면 뜻과 다른 중장이 온다. 문턱과 광폭은 서로 다른 중장.
func test_slots_stay_inside_the_group_on_every_stage() -> void:
	var bad := PackedStringArray()
	for id in STAGES:
		var got := _picks(id)
		var c: BossFrameCallsData = got[3]
		if c.frenzy_mid_slot >= int(got[2]) or (c.entrance_hp > 0.0 and c.entrance_mid_slot >= int(got[2])):
			bad.append("%s: 번호 %d·%d, 무리 %d" % [id, c.entrance_mid_slot, c.frenzy_mid_slot, got[2]])
		if got[0] == got[1]:
			bad.append("%s: 같은 중장이 두 번 (%s)" % [id, got[0]])
	assert_str("\n".join(bad)).is_empty()
