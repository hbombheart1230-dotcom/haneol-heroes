extends SceneTree
## 맞음·죽음 연결 장면 (16.1 안 '다')의 그리기 비용과 확인 gif: 만주 벌판 광개토, 체력 25%에서 2초 동안 불길처럼 0.5초마다 가벼운 피해
## (PlayerHurt.light가 있으면 그것, 없으면 예전처럼 health.damage — 고치기 전 가지에서도 같은 장면), 그다음 남은 체력을 한 번에 깎아 쓰러뜨리고
## 1.4초(실제)를 본다. 단계마다 그리기 호출 평균·최대를 낸다. 출력 폴더를 주면 3프레임마다 f_NNN.png + times.txt (capture.yml gif_dir).
## godot --path . --resolution 720x1280 -s res://tools/perf/death_cost.gd -- [출력 폴더] [무대] [영웅]  (쓰러진 뒤는 매 프레임)
## 결과 줄: DEATHCOST burn draws_avg <n> draws_max <n> | death draws_avg <n> draws_max <n> | ended_after_s <초>

var _out := ""
var _n := 0
var _times := PackedStringArray()
var _t0 := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0] if a.size() > 0 else ""
	var stage := StringName(a[1] if a.size() > 1 else "manchuria_395")
	var hero := StringName(a[2] if a.size() > 2 else "gwanggaeto")
	if _out != "":
		DirAccess.make_dir_recursive_absolute(_out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 90:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false  # 장면을 비워 맞음·죽음 표시만 견준다
	var player := main.get_node("Player") as Player
	player.health.current = int(player.health.max * 0.25)
	var hurt_script := load("res://scripts/player/player_hurt.gd") as Script
	var light := hurt_script.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "light")
	_t0 = Time.get_ticks_msec()
	var burn := [0.0, 0]
	var wait := 0.0
	for i in 120:  # 약 2초
		wait -= 1.0 / 60.0
		if wait <= 0.0:
			wait = 0.5
			if light:
				hurt_script.call(&"light", player, 2, &"fire")
			else:
				player.health.damage(2)
		await process_frame
		_note(burn)
		_frame(i)
	player.health.damage(player.health.current)  # 쓰러짐
	var died_ms := Time.get_ticks_msec()
	var state: GameState = main.get(&"state")
	var ended_ms := -1
	var death := [0.0, 0]
	var k := 0
	while Time.get_ticks_msec() - died_ms < 1400:
		await process_frame
		if ended_ms < 0 and state and not state.is_playing():
			ended_ms = Time.get_ticks_msec()
		_note(death)
		_frame(120 + k, true)
		k += 1
	if _out != "":
		FileAccess.open(_out + "/times.txt", FileAccess.WRITE).store_string("\n".join(_times))
	var fb := float(maxi(120, 1))
	print("DEATHCOST burn draws_avg %d draws_max %d | death draws_avg %d draws_max %d | ended_after_s %.2f | light %s" % [
		roundi(burn[0] / fb), burn[1], roundi(death[0] / maxf(k, 1)), death[1], (ended_ms - died_ms) / 1000.0 if ended_ms > 0 else -1.0, str(light)])
	quit()


func _note(acc: Array) -> void:
	var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	acc[0] += d
	acc[1] = maxi(acc[1], d)


func _frame(i: int, every: bool = false) -> void:
	if _out == "" or (not every and i % 3 != 0):
		return
	root.get_texture().get_image().save_png("%s/f_%03d.png" % [_out, _n])
	_times.append(str(Time.get_ticks_msec() - _t0))  # ms (capture.yml encode_frames: 정수)
	_n += 1
