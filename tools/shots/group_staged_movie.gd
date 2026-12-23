extends SceneTree
## 함께 싸우는 규칙 1·2 연출 영상 (12-23): 실제 main, 대장 + 졸병 TRASH마리를 세워 두고 영웅은 서 있다 (체력은 틱마다 채움, 졸병도 채움).
## 광폭 전 PRE_S초 → 대장 체력을 깎아 광폭 → 외침 뒤 FRZ_S초. 대장이 큰 한 방을 겨누는 동안 졸병이 비켜서는지 / 광폭엔 덤비는지.
## [staged] 줄: 구간마다 큰 예고 틱 수, 그동안 졸병의 영웅까지 평균 거리, 그동안 새로 시작한 졸병 예고 수, 같이 떠 있던 졸병 예고 최대.
## 새 클래스 이름을 쓰지 않는다 ('전' 커밋에서도 돈다).
## godot --path . --resolution 405x720 --write-movie <out.avi> --fixed-fps 60 -s res://tools/shots/group_staged_movie.gd -- <무대> <영웅>

const INTRO := 330
const PRE_S := 16.0
const FRZ_S := 16.0
const TRASH := 10

var main: Node
var sp: EnemySpawner
var player: Player
var boss: Enemy
var _f := 0
var _telling := {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0]) if a.size() > 0 else &"noryang_1598"
	var hero := StringName(a[1]) if a.size() > 1 else &"yi_sun_sin"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	main = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	sp = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	boss = sp.spawn_boss()
	player.health.max = 99999
	player.health.current = 99999
	var trash_data: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	for i in INTRO:
		await process_frame
		_f += 1
	for i in TRASH:
		sp.spawn_at(trash_data, player.global_position + Vector2.RIGHT.rotated(TAU * i / TRASH) * 260.0)
	await _segment("pre", PRE_S, 0.62)
	var guard := 0
	while not boss.has_meta(&"frenzy") and guard < 1800:  # 체력을 깎아 광폭으로
		guard += 1
		if guard % 30 == 0:
			boss.health.current = maxi(boss.health.current - int(boss.health.max * 0.05), 1)
			boss.health.damage(1)
		await _step(0.0)
	guard = 0
	while (BossFrenzyRoar.roaring(boss) or boss.has_meta(&"frenzy_pending")) and guard < 900:
		guard += 1
		await _step(0.12)
	await _segment("frz", FRZ_S, 0.12)
	quit()


func _step(floor_k: float) -> void:
	await process_frame
	_f += 1
	player.health.current = player.health.max
	player.set_move_input(Vector2.ZERO)
	if floor_k > 0.0:
		boss.health.current = maxi(boss.health.current, int(boss.health.max * floor_k))
	for o in get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e and e != boss and e.health and not e.health.is_dead():
			e.health.current = e.health.max


func _segment(name: String, secs: float, floor_k: float) -> void:
	print("[staged] %s starts at %.2fs boss %s frenzy %s" % [name, _f / 60.0, boss.data.id, str(boss.has_meta(&"frenzy"))])
	var big_ticks := 0
	var dist_sum := 0.0
	var dist_n := 0
	var starts := 0
	var peak := 0
	var near_sum := 0  # 큰 예고 동안 영웅 110px 안 졸병 수 (틱마다 더함)
	var nearest_sum := 0.0
	for i in int(secs * 60.0):
		await _step(floor_k)
		var big := BossHush.big_tell(boss)
		var now_tells := 0
		var nearest := 999.0
		for o in get_nodes_in_group(Enemy.GROUP):
			var e := o as Enemy
			if e == null or e == boss or e.attack == null or e.data == null or e.data.is_boss or e.data.is_elite or e.data.boss_feel:
				continue
			var w := e.attack.state == EnemyAttack.State.WINDUP
			var id := e.get_instance_id()
			if w and not _telling.has(id) and big:
				starts += 1
			if w:
				_telling[id] = true
				now_tells += 1
			else:
				_telling.erase(id)
			if big:
				var dd := e.global_position.distance_to(player.global_position)
				dist_sum += dd
				dist_n += 1
				near_sum += int(dd < 110.0)
				nearest = minf(nearest, dd)
		if big:
			big_ticks += 1
			peak = maxi(peak, now_tells)
			nearest_sum += nearest
	print("[staged] %s ends at %.2fs: big_tell %.1fs trash_dist_avg %.0f nearest_avg %.0f within110_avg %.2f trash_tell_starts %d trash_tells_peak %d boss_strikes %d" % [name, _f / 60.0,
		big_ticks / 60.0, dist_sum / maxf(dist_n, 1), nearest_sum / maxf(big_ticks, 1), float(near_sum) / maxf(big_ticks, 1), starts, peak,
		boss.attack.strikes if boss.attack else -1])
