extends SceneTree
## 아군 부르기 단추 처음부터 찬 채 (사용자 12-21): 판 시작 몇 초를 찍는다 — 단추가 찬 채 보이고, 싸움이 흐르기 시작하면 번쩍임·안내 줄.
## godot --path . --resolution 720x1280 -s res://tools/shots/ally_call_full_gif.gd -- <out 폴더> [영웅 id=yi_sun_sin] [초=7]

const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "shin_saimdang": &"chochungdo", "sejong": &"gyeongbokgung_1433"}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var hero := String(a[1]) if a.size() > 1 else "yi_sun_sin"
	var secs := float(a[2]) if a.size() > 2 else 7.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(7)
	var main: Node = await ShotStage.open(self, STAGES[hero], StringName(hero))
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var b: AllyCallButton = null
	for n in main.hud.get_children():
		if n is AllyCallButton:
			b = n
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_msec() - t0
		k += 1
		if k % 2 == 0:
			var img := root.get_texture().get_image()
			img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
			shots.append(img)
			lines.append("%d ready %s shown %s flash %.2f hint %.2f" % [now, b.rules.ready() if b else false, b.shown() if b else false,
				b._flash if b else 0.0, b._hint_left if b else 0.0])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()
