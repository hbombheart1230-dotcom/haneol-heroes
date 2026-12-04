extends GdUnitTestSuite
## 물결 적 나타나는 모습 (SpawnEntry, 2026-12-02 사용자 안 '다'): 첫 무리는 먹 번짐에서 솟아오르고(그동안 움직이지도 치지도 맞지도 않음),
## 이어 나오는 잡몹은 화면 밖에서 걸어 들어온다.

const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const DT := 1.0 / 60.0

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	add_child(sp)
	sp.set_process(false)
	sp.set_physics_process(false)


func test_defaults_on_every_wave() -> void:
	var w := WaveData.new()
	assert_bool(w.first_rise and w.rest_walk_in).is_true()
	assert_float(w.rise_time).is_between(0.3, 0.8)


func test_rising_enemy_does_not_move_attack_or_take_damage() -> void:
	var e := sp.spawn_at(SOLDIER, Vector2(200, 0))
	e.set_physics_process(false)
	player.global_position = Vector2(-300, 0)
	SpawnEntry.begin_rise(e, 0.45)
	assert_bool(SpawnEntry.rising(e)).is_true()
	var at := e.global_position
	var hp := e.health.current
	for i in int(0.4 / DT):
		e._physics_process(DT)
	assert_that(e.global_position).is_equal(at)  # 솟는 동안 안 움직임
	assert_float(e.phase_invuln).is_greater(0.0)  # 맞지 않음 (피해 배율 0)
	assert_int(e.health.current).is_equal(hp)
	if e.attack:
		assert_bool(e.attack.state == EnemyAttack.State.READY).is_true()  # 공격 예고 시작 안 함
	for i in int(0.3 / DT):
		e._physics_process(DT)
	assert_bool(SpawnEntry.rising(e)).is_false()  # 그림 틱 없이 물리만 돌아도 풀림 (시뮬)
	for i in 30:
		e._physics_process(DT)
	assert_float(e.global_position.x).is_less(at.x)  # 이제 영웅 쪽으로 움직임


func test_walk_in_starts_far_outside_without_camera() -> void:
	var w := WaveData.new()
	var ws := WaveSetData.new()
	var p := SpawnEntry.walk_in_point(sp, Vector2.ZERO, w, ws)
	assert_float(p.length()).is_greater(ws.spawn_max)  # 화면 안 등장 거리(260~420)보다 멀리


func test_first_group_counts_per_wave() -> void:
	var set := WaveSetData.new()
	var w := WaveData.new()
	w.enemies = [SOLDIER, SOLDIER, SOLDIER, SOLDIER, SOLDIER, SOLDIER]
	w.first_count = 2
	set.waves = [w]
	set.spawn_stagger = 0.0
	set.next_when_left = 99
	var r := WaveRunner.new(set, 0.0)
	r.tick(0.01, 0, false)
	var firsts := []
	for i in 6:
		r.tick(0.01, 0, false)
		if r.next_spawn(0, 99).is_empty():
			continue
		firsts.append(r.in_first_group())
	assert_array(firsts.slice(0, 2)).is_equal([true, true])
	assert_bool(firsts.slice(2).has(true)).is_false()


func test_wired_into_wave_spawns() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/combat/spawn_waves.gd")
	assert_bool(src.contains("SpawnEntry.rise(") and src.contains("SpawnEntry.walk_in_point(")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/enemy.gd").contains("SpawnEntry.tick_rise(self, delta)")).is_true()


## 솟는 동안 실제로 때려도 피해 0 (배율이 솟기 시작에 바로 0), 솟고 나면 무적도 곧 풀린다 (검토: 배율이 안 고쳐지고 무적이 0.5초 더 남던 것).
func test_damage_is_zero_while_rising_and_invuln_ends_with_rise() -> void:
	var e := sp.spawn_at(SOLDIER, Vector2(200, 0))
	e.set_physics_process(false)
	player.global_position = Vector2(-300, 0)
	SpawnEntry.begin_rise(e, 0.45)
	var hp := e.health.current
	e.health.damage(5)  # 첫 틱 전에 맞음
	assert_int(e.health.current).is_equal(hp)
	for i in int(0.3 / DT):
		e._physics_process(DT)
	e.health.damage(5)
	assert_int(e.health.current).is_equal(hp)
	for i in int(0.3 / DT):
		e._physics_process(DT)
	assert_bool(SpawnEntry.rising(e)).is_false()
	for i in 6:
		e._physics_process(DT)
	assert_float(e.phase_invuln).is_equal(0.0)
	e.health.damage(5)
	assert_int(e.health.current).is_less(hp)


## 중간 우두머리 무리의 늦은 솟아오름은 물리 틱으로 센다 (SceneTree 타이머는 판 시각을 손으로 굴리는 시뮬에서 안 돌아
## 3물결 뒤 물결이 안 끝났다 — test_stage_sim 420초, 12-03): 기다리는 동안 화면 최대에 세고, 물리 틱만으로 솟는다.
func test_rise_later_counts_and_rises_on_physics_ticks() -> void:
	var w := WaveData.new()
	sp.active = true
	var before := sp.alive_count()
	var warns := sp._warnings
	var old_waits := sp.get_children().filter(func(c: Node) -> bool: return c is SpawnEntry.RiseDelay)
	SpawnEntry.rise_later(sp, SOLDIER, Vector2(150, 0), false, w, 0.3)
	assert_int(sp._warnings).is_equal(warns + 1)  # 기다리는 동안 화면 최대에 센다
	var waits := sp.get_children().filter(func(c: Node) -> bool: return c is SpawnEntry.RiseDelay and not old_waits.has(c))
	assert_int(waits.size()).is_equal(1)
	for i in int(0.35 / DT):  # 물리 틱만 (SceneTree 타이머 없이)
		if is_instance_valid(waits[0]):
			(waits[0] as SpawnEntry.RiseDelay)._physics_process(DT)
	assert_int(sp._warnings).is_equal(warns)
	assert_int(sp.alive_count()).is_equal(before + 1)


## 솟는 자리 밝은 테 (시험판 13 "경복궁에서 솟아오르는 게 안 보였다"): 무대 값이 먹 번짐에 닿고, 기본은 없음. 경복궁만 켬.
func test_rise_rim_from_stage_data() -> void:
	var set := WaveSetData.new()
	var w := WaveData.new()
	w.enemies = [SOLDIER]
	set.waves = [w]
	assert_float(set.rise_rim.a).is_equal(0.0)  # 기본: 다른 전장은 그대로
	set.rise_rim = Color(0.96, 0.86, 0.6, 0.85)
	sp.waves = WaveRunner.new(set, 0.0)
	SpawnEntry.rise(sp, SOLDIER, Vector2(150, 0), false, w)
	var blooms := sp.get_children().filter(func(n: Node) -> bool: return n is SpawnEntry.RiseBloom)
	assert_int(blooms.size()).is_equal(1)
	assert_that((blooms[0] as SpawnEntry.RiseBloom).rim).is_equal(set.rise_rim)
	var gb := load("res://data/stages/gyeongbokgung_1433.tres") as StageTheme
	assert_float(gb.waves.rise_rim.a).is_greater(0.5)
	for id in ["hansan_1592", "manchuria_395", "chochungdo"]:
		assert_float((load("res://data/stages/%s.tres" % id) as StageTheme).waves.rise_rim.a).is_equal(0.0)


## 세종 별빛 글자 표식은 성좌진 금빛·경복궁 갈색과 다른 푸른빛 흰색 (시험판 13 "짝패가 안 보였다").
func test_starlit_mark_is_cool_white() -> void:
	var m := (load("res://data/upgrades/synergies/sejong_starlit.tres") as SynergyDef).effect as SynergyMark
	for c in [m.color, m.drip_color, m.splash_color, m.glow_color]:
		assert_float((c as Color).b).is_greater_equal((c as Color).r)  # 노란빛(빨강>파랑)이 아님
