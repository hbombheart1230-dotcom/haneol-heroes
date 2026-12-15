extends SceneTree
## 화면 키 재기 (12-15 크기 비교표): 한 전장에 적들을 제자리(move_speed 0)로 세우고 영웅은 멀리 둔 채,
## 쉬는 자세를 여러 번 찍어 불투명 높이(무기 포함) × 세계 배율의 가운데값을 잰다. 영웅 = 100.
## godot --path . -s res://tools/shots/size_probe.gd -- <출력 폴더> <전장> <영웅> <id+id+...>
## 나오는 것: [h] 줄 (godot.log), <id>.png (가운데값 자세의 그림, 텍스처 px 그대로 잘라서) + 배율은 [h] 줄에.

const SAMPLES := 7


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/size_probe_%s.cfg" % a[1]
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(StringName(a[1]), StringName(a[2]))
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	stages.append(load("res://data/stages/%s.tres" % a[1]) as StageTheme)
	main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(3.0)
	var base := player.global_position
	player.global_position += Vector2(0, 4000)  # 적이 영웅을 노리지 않게 멀리
	var ids := a[3].split("+", false)
	var list: Array[Enemy] = []
	for i in ids.size():
		var path := "res://data/enemies/%s.tres" % ids[i]
		if not ResourceLoader.exists(path):
			continue
		var d := (load(path) as EnemyData).duplicate() as EnemyData
		d.move_speed = 0.0
		var e := spawner.spawn_at(d, base + Vector2((i % 5) * 300.0 - 600.0, int(i / 5) * 420.0 - 600.0))
		if e:
			list.append(e)
	await _wait(2.5)
	var hs: AnimatedSprite2D = null
	for n in player.find_children("*", "AnimatedSprite2D", true, false):
		if (n as AnimatedSprite2D).visible and (n as AnimatedSprite2D).sprite_frames:
			hs = n
			break
	var hero := await _sample(hs, "hero_" + a[2], out)
	print("[h] hero_%s tier=-1 rel=100 h=%.1f anim=%s" % [a[2], hero["h"], hero["anim"]])
	for e in list:
		if not is_instance_valid(e) or e.sprite == null:
			continue
		var r := await _sample(e.sprite, String(e.data.id), out)
		var d := e.data
		var tier := 3 if d.is_boss else (2 if d.boss_feel != null else (1 if d.is_elite else 0))
		print("[h] %s tier=%d rel=%.0f h=%.1f max=%.1f live=%s anim=%s scale=%.3f" % [d.id, tier,
			float(r["h"]) / maxf(float(hero["h"]), 1.0) * 100.0, r["h"], r["max"], e.has_meta(&"live3d_rig"), r["anim"], r["scale"]])
	main.queue_free()
	await _wait(0.3)
	quit()


## SAMPLES번 (0.25초 간격) 불투명 높이 × 세계 배율. 가운데값과 그때 그림을 남긴다.
func _sample(s: AnimatedSprite2D, id: String, out: String) -> Dictionary:
	var hs: Array = []
	if s == null:
		return {"h": 0.0, "max": 0.0, "anim": "-", "scale": 0.0}
	for k in SAMPLES:
		await RenderingServer.frame_post_draw
		var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame)
		var img := tex.get_image() if tex else null
		if img:
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			var top := -1
			var bottom := -1
			for y in img.get_height():
				for x in range(0, img.get_width(), 2):
					if img.get_pixel(x, y).a > 0.5:
						if top < 0:
							top = y
						bottom = y
						break
			var sc := absf(s.global_transform.get_scale().y)
			hs.append([float(bottom - top + 1) * sc if top >= 0 else 0.0, img, String(s.animation), sc])
		await _wait(0.25)
	hs.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var mid: Array = hs[hs.size() / 2]
	var im: Image = mid[1]
	var used := im.get_used_rect()
	if used.size.x > 0:
		im.get_region(used).save_png("%s/%s.png" % [out, id])
	return {"h": mid[0], "max": hs[-1][0], "anim": mid[2], "scale": mid[3]}


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
