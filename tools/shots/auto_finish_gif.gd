extends SceneTree
## 4타 자동 그림 (사용자 12-08 안 가, 메인 확인 3): 1·2물결 졸병 화면에서 자동 마무리가 계속 터지며 적 예고를 덮는지.
## 영웅은 다치지 않게 두고 천천히 원을 그리며 끌고 다닌다 (봇처럼). 마무리·예고 수는 times.txt에.
## godot --path . --resolution 720x1280 -s res://tools/shots/auto_finish_gif.gd -- <out 폴더> [영웅 id=yi_sun_sin] [초=6]

const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "shin_saimdang": &"chochungdo", "sejong": &"gyeongbokgung_1433"}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var hero := String(a[1]) if a.size() > 1 else "yi_sun_sin"
	var secs := float(a[2]) if a.size() > 2 else 6.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(7)
	AutoFinishData.get_default().on = true
	var main: Node = await ShotStage.open(self, STAGES[hero], StringName(hero))
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var caster := player.get_node("SkillCaster") as SkillCaster
	var fin := [0]
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void:
		if s == SkillCaster.Slot.TAP:
			fin[0] += 1)
	await create_timer(7.0, true, false, true).timeout  # 물결 알림 띠가 지나고 졸병이 붙을 때까지
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var k := 0
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_msec() - t0
		player.set_move_input(Vector2.RIGHT.rotated(now / 1000.0 * 0.9) * 0.45)  # 천천히 원
		k += 1
		if k % 2 == 0:
			var img := root.get_texture().get_image()
			img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
			shots.append(img)
			lines.append("%d finishers %d windups %d" % [now, fin[0], EnemyAttack.active_windups])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[auto-finish-gif] %s frames %d finishers %d" % [hero, shots.size(), fin[0]])
	quit()
