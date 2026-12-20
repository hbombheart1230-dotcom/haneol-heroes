extends SceneTree
## 낮은 체력 알림 (12-21 안 ①) 전후 판·영상·그리기 호출: 같은 싸움 장면에서 체력 100% → 20%로 떨어뜨려
## 왼쪽 위 띠 빨강·가장자리 붓 먹 번짐·진동 한 번을 본다. 영웅은 다치지 않게 제자리, 둘레에 움직이지 않는 적 무리 (같은 장면).
## godot --path . --resolution 720x1280 -s res://tools/shots/low_hp_shot.gd -- <out 폴더> [영웅 id=yi_sun_sin]
## 결과: before.png·after.png (720x1280), frames/f_###.png (360x640) + frames/times.txt (칸마다 실제 ms — frames_to_gif.py·mp4 실속도),
## draws.txt, 줄 LOWHP <구간> draws_avg <n> draws_max <n>

const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "shin_saimdang": &"chochungdo", "sejong": &"gyeongbokgung_1433"}
const WINDOW := 2.5  # 재는 구간 (실제 초)

var _t_start := -1
var _times := PackedStringArray()


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var hero := String(a[1]) if a.size() > 1 else "yi_sun_sin"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(7)
	GameSettings.tips_enabled = false  # 처음 알림 띠가 장면을 가리지 않게
	var main: Node = await ShotStage.open(self, STAGES[hero], StringName(hero))
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	player.health.current = player.health.max
	await create_timer(4.0, true, false, true).timeout  # 물결 알림 띠가 지날 때까지
	_crowd(main, player.global_position, 12)
	await create_timer(1.0, true, false, true).timeout
	var frames: Array[Image] = []
	var lines := PackedStringArray()
	var full := await _window(player, frames, "full")
	lines.append(full[0])
	(full[1] as Image).save_png(out + "/before.png")
	player.health.current = int(player.health.max * 0.2)  # 한 방에 20%로
	Haptics.last = []
	var low := await _window(player, frames, "low20")
	lines.append(low[0])
	lines.append("buzz %s haptics_on %s" % [str(Haptics.last), str(GameSettings.haptics_enabled)])
	(low[1] as Image).save_png(out + "/after.png")
	DirAccess.make_dir_recursive_absolute(out + "/frames")
	for i in frames.size():
		frames[i].save_png("%s/frames/f_%03d.png" % [out, i])
	var tf := FileAccess.open(out + "/frames/times.txt", FileAccess.WRITE)
	tf.store_string("\n".join(_times) + "\n")
	tf.close()
	var fl := FileAccess.open(out + "/draws.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines) + "\n")
	fl.close()
	for l in lines:
		print("LOWHP " + l)
	quit()


## WINDOW 초 동안 매 프레임 그리기 호출을 재고 영상 프레임(반 크기)을 모은다. [결과 줄, 1.6초쯤의 큰 그림].
func _window(player: Player, frames: Array[Image], tag: String) -> Array:
	var t0 := Time.get_ticks_msec()
	var n := 0
	var sum := 0
	var mx := 0
	var shot: Image = null
	while Time.get_ticks_msec() - t0 < int(WINDOW * 1000.0):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_msec() - t0
		var d := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		n += 1
		sum += d
		mx = maxi(mx, d)
		var img := root.get_texture().get_image()
		if shot == null and now >= 1600:
			shot = img.duplicate()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		frames.append(img)
		if _t_start < 0:
			_t_start = Time.get_ticks_msec()
		_times.append(str(Time.get_ticks_msec() - _t_start))
	return ["%s frames %d draws_avg %.1f draws_max %d" % [tag, n, float(sum) / maxi(n, 1), mx], shot]


## 영웅 둘레에 공격·추적 없는 적 무리 (reward_draw_cost와 같은 방식).
func _crowd(main: Node, at: Vector2, count: int) -> void:
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var kinds := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_gunner.tres"]
	for i in count:
		var d := load(kinds[i % kinds.size()]).duplicate() as EnemyData
		d.xp = 0
		var e := spawner.spawn_at(d, at + Vector2.RIGHT.rotated(TAU * i / float(count)) * (150.0 + (i % 3) * 70.0))
		e.target = null
		e.attack = null
		e.health.max = 999999
		e.health.current = 999999
