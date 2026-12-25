extends GdUnitTestSuite
## 물결의 둘째 적장 (WavePartner, 메인 12-25): 어려움·지옥만, 그 전장에 이미 나오는 적장만, 앞의 적장 뒤 2~3초, 졸병 수 그대로,
## 새로 읽는 그림 없음, 새 물결의 첫 협공은 덜 나온 종류.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597", "yodong_402",
	"tsushima_1419", "chochungdo2_garden", "noryang_1598", "silla_relief_400", "four_garrisons_1443", "mukpodo_garden"]

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func _st(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


func _partnered(id: String) -> Array:
	return _st(id).waves.waves.filter(func(w: WaveData) -> bool: return w.partner != null)


func test_each_stage_has_one_partner_from_its_own_foes() -> void:
	for id: String in STAGES:
		var ws := _partnered(id)
		assert_int(ws.size()).override_failure_message(id).is_equal(1)
		var w: WaveData = ws[0]
		assert_int(w.partner_from).override_failure_message("%s 보통은 그대로" % id).is_equal(1)
		assert_float(w.partner_after).is_between(2.0, 3.0)
		assert_bool(w.elite_last or not w.elite_group.is_empty()).override_failure_message("%s 중장 물결에는 안 세운다" % id).is_false()
		var own := w.enemies.filter(func(d: EnemyData) -> bool: return FoePairs.fits(d))
		assert_int(own.size()).override_failure_message("%s 적장 하나뿐인 물결" % id).is_equal(1)
		assert_bool(FoePairs.fits(WavePartner.kit(w))).is_true()
		assert_str(String(w.partner.id)).is_not_equal(String(own[0].id))
		assert_bool(w.partner.preferred_range > 0.0 and own[0].preferred_range > 0.0).override_failure_message("%s 둘 다 쏘면 가위가 없다" % id).is_false()
		var seen: Array = []
		for o: WaveData in _st(id).waves.waves:
			seen.append_array(o.enemies)
			seen.append_array(o.elite_group)
		assert_bool(seen.has(w.partner)).override_failure_message("%s 그 전장에 이미 나오는 적장" % id).is_true()


func test_no_new_sheets() -> void:
	for id: String in STAGES:
		var st := _st(id)
		var w: WaveData = _partnered(id)[0]
		var with := SheetPreload.collect(st, true).size()
		var keep := w.partner
		w.partner = null
		var without := SheetPreload.collect(st, true).size()
		w.partner = keep
		assert_int(with).override_failure_message("%s 시트 %d → %d" % [id, without, with]).is_equal(without)


func test_a_light_copy_of_a_mid_boss() -> void:
	var w: WaveData = _partnered("four_garrisons_1443")[0]
	var k := WavePartner.kit(w)
	assert_int(k.max_hp).is_equal(w.partner_hp)
	assert_object(k.boss_feel).is_null()
	assert_object(k.intro).is_null()
	assert_int(k.phases.size()).is_equal(0)
	assert_str(k.display_name).is_empty()
	assert_bool(k.is_elite).is_true()
	assert_object(k.sprite_sheet).is_same(w.partner.sprite_sheet)
	assert_object(w.partner.boss_feel).override_failure_message("원래 자료는 그대로").is_not_null()
	w = _partnered("noryang_1598")[0]
	assert_object(WavePartner.kit(w)).is_same(w.partner)


func _foes(id: StringName) -> int:
	return sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == id).size()


func _pass(secs: float) -> void:
	for i in roundi(secs / DT):
		for c in sp.get_children():
			if c is SpawnEntry.RiseDelay:
				c._physics_process(DT)


func test_the_partner_walks_in_after_the_first_and_holds_the_wave() -> void:
	sp.set_waves(_st("manchuria_395").waves)
	var w: WaveData = _partnered("manchuria_395")[0]
	var first: EnemyData = w.enemies.filter(func(d: EnemyData) -> bool: return FoePairs.fits(d))[0]
	sp.difficulty_mode = 0
	WavePartner.follow(sp, w, first)
	assert_int(sp._warnings).override_failure_message("보통은 없음").is_equal(0)
	sp.difficulty_mode = 1
	WavePartner.follow(sp, w, w.enemies[0])
	assert_int(sp._warnings).override_failure_message("졸병 뒤에는 없음").is_equal(0)
	WavePartner.follow(sp, w, first)
	assert_int(sp._warnings).override_failure_message("기다리는 동안 물결이 안 끝난다").is_equal(1)
	_pass(w.partner_after - 0.2)
	assert_int(_foes(w.partner.id)).is_equal(0)
	_pass(0.4)
	assert_int(sp._warnings).is_equal(0)
	assert_int(_foes(w.partner.id)).is_equal(1)


func test_the_hunt_does_not_get_the_partner() -> void:
	assert_object(FoeHuntPlan.bare(_partnered("manchuria_395")[0], 4).partner).is_null()


## 3물결에서 가위·몰이를 봤으면, 방패가 있는 짝의 새 물결은 방패와 활부터. 물결 안에서는 차례대로.
func test_a_new_wave_opens_with_the_least_seen_kind() -> void:
	sp.set_waves(_st("silla_relief_400").waves)
	sp.waves.index = 2
	var pairs := FoePairs.attach(sp)
	pairs.set_physics_process(false)
	var guard := sp.spawn_at(load("res://data/enemies/silla_elite_captain.tres"), Vector2(0, -260))
	var bow := sp.spawn_at(load("res://data/enemies/silla_archer.tres"), Vector2(0, -560))
	for e: Enemy in [guard, bow]:
		e.set_physics_process(false)
	pairs.pair(guard, bow)
	var n := pairs.data.moves.size()
	pairs.pick_wave = 2
	pairs.last = n
	pairs.calls = {0: 1, n: 1}
	assert_int(FoePairMoves.pick(pairs)[2]).override_failure_message("같은 물결: 지난번 다음 차례").is_equal(0)
	sp.waves.index = 3
	assert_int(FoePairMoves.pick(pairs)[2]).override_failure_message("새 물결: 아직 안 본 방패와 활").is_equal(1)
	pairs.last = 1
	assert_int(FoePairMoves.pick(pairs)[2]).is_equal(n)
