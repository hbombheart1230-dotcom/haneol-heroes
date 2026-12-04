extends "res://tools/sim/game_autopilot.gd"
## 탐침 (종료코드 134 좁히기): mode()만 덮어 끝내는 모양을 바꾼다. 합치지 않는다.

func mode() -> String:
	return "none"


func _run() -> void:
	var m := mode()
	if m == "play":  # 짧은 판 하나 (HH_AP_LIMIT)
		var st := load("res://data/stages/hansan_1592.tres") as StageTheme
		await _one(st, StageSim.hero_of(st), 2000, 0.4)
	elif m != "none":
		if m == "load":
			load(MAIN)
		else:
			_settings("res://data/heroes/yi_sun_sin.tres")
			change_scene_to_file(MAIN)
			await _wait(120)
	print("[probe] mode %s ready scene %s" % [m, current_scene != null])
	if m in ["boot_free", "play", "boot_clear"] and current_scene:
		current_scene.queue_free()
		await _wait(5)
	if m == "boot_clear":
		EnemySprite3D._pre.clear()
		await _wait(5)
	BossSim.reset_globals()
	await _wait(5)
	quit(0)
