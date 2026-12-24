extends GdUnitTestSuite
## 지옥에서 큰 필살 답 창이 열린 동안, 또 답을 못 해 '반드시 맞는 칼'이 걸린 뒤에 대장이 쓰러지면 (12-24 훑기가 다섯 대장에서 못 만난 때):
## 답 물체·범위·묶임이 남지 않고, 쓰러진 대장이 영웅을 다치게 하지 않는다. 열두 대장 모두.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
	"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]
const DT := 1.0 / 60.0

var now := 100.0
var opened := 0


func before_test() -> void:
	BossSim.reset_globals()
	now = 100.0
	opened = 0
	EnemyAttack.clock = func() -> float: return now
	GameTime.clock = func() -> int: return int(now * 1000.0)


func after_test() -> void:
	BossSim.reset_globals()


func _tick(sp: EnemySpawner, p: Player, secs: float) -> void:
	for i in roundi(secs / DT):
		now += DT
		for n in get_tree().get_nodes_in_group(TickDelay.GROUP):
			(n as TickDelay).tick(DT)
		for c in sp.get_children():
			if c is BossStaging and not c.is_queued_for_deletion():
				c._physics_process(DT)
		p.hinder.tick(DT)


## 판을 꾸려 필살을 걸고, late면 답 창이 끝날 때까지 둔 뒤 쓰러뜨린다. 남은 것들 (없으면 빈 목록).
func _leftovers(id: String, late: bool) -> PackedStringArray:
	var bad := PackedStringArray()
	var st := load("res://data/stages/%s.tres" % id) as StageTheme
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = YI
	add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 160)
	var sp := EnemySpawner.new()
	sp.enemy_scene = ENEMY_SCENE
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	sp.target = p
	sp.difficulty_mode = 2
	sp.difficulty_level = 2
	sp.elite_data = st.elite
	sp.set_waves(st.waves)
	sp.boss_data = BossLevels.apply(BossModePick.apply(st.boss), 2)  # 게임과 같은 틀 (시마즈 돌진 반격 등)
	sp.boss_point = Vector2(0, -160)
	var b := sp.spawn_boss()
	b.set_physics_process(false)
	b.phase_invuln = 0.0
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	b.set_meta(BossFrenzy.META, true)  # 광폭 몫의 큰 필살 (작은 필살만 하는 대장도 큰 것이 나오게)
	var bb := BossBigBeat.of(b)
	var flag := BossFlag.plant_attack(b)
	if flag and BossFrame.of(b).flag_powers_pilsal:  # 와키: 군기가 필살의 힘 — 먼저 꽂아야 답 창이 선다
		b.attack.target_point = p.global_position
		EnemyActions.plant(b, flag)
	bb._arm(b.attack)
	if BossPilsalAnswer.unjudged(b):
		opened += 1
	else:
		bad.append("큰 필살이 안 열림 (상태 %d, 작은 %s)" % [bb.state, b.has_meta(BossPilsalAnswer.SMALL)])
	_tick(sp, p, 0.5)
	if late:
		for i in 60:  # 답 창이 끝나 반드시 맞는 칼이 걸릴 때까지
			if b.has_meta(BossPilsalAnswer.MUST_HIT):
				break
			_tick(sp, p, 0.5)
	p.health.current = p.health.max
	b.health.killable = true
	b.phase_invuln = 0.0
	EnemyDamage.update_mult(b)
	for i in 200:
		if b.health.is_dead():
			break
		b.health.current = 1
		b.health.damage(999999)
	if not b.health.is_dead():
		bad.append("안 쓰러짐")
	p.health.current = p.health.max
	BossStaging.finish(b, Callable())  # 처치 연출 (게임: RunOffers.on_enemy_killed) — 남은 탄·부하 정리
	_tick(sp, p, 0.2)
	for n in get_tree().get_nodes_in_group(BossPilsalAnswer.GROUP):
		if not n.is_queued_for_deletion():
			bad.append("답 물체 %s" % n)
	if is_instance_valid(b):
		for k: StringName in [BossPilsalAnswer.UNTIL, BossPilsalAnswer.MUST_HIT, BossPilsalAnswer.SURE, BossDebuff.META]:
			if b.has_meta(k):
				bad.append("표시 " + k)
		if PilsalRange.active(b):
			bad.append("필살 범위")
	_tick(sp, p, 6.0)
	if p.health.current < p.health.max:
		bad.append("쓰러진 뒤 영웅 피해 %d" % (p.health.max - p.health.current))
	if p.hinder.locked() or p.hinder.walk_blocked() or p.has_meta(BossDebuff.HELD) or p.cc_guard.rooted():
		bad.append("영웅 묶임")
	if EnemyAttack.active_windups != 0:
		bad.append("예고 수 %d" % EnemyAttack.active_windups)
	sp.free()
	p.free()
	return bad


func _all(late: bool) -> void:
	var bad := PackedStringArray()
	for id: String in STAGES:
		var got := _leftovers(id, late)
		if not got.is_empty():
			bad.append("%s: %s" % [id, ", ".join(got)])
	print("[pilsal-death] late %s: 큰 필살 열림 %d/%d" % [late, opened, STAGES.size()])
	assert_str("\n".join(bad)).is_empty()


func test_boss_dies_while_the_answer_window_is_open() -> void:
	_all(false)


func test_boss_dies_after_the_answer_was_missed() -> void:
	_all(true)
