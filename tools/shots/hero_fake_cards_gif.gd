extends SceneTree
## 헛패 다섯 고침 미리보기 (12-23, 두 번째 판): 왼쪽 = 패 없음, 오른쪽 = 패 있음 — 같은 장면에서 기술 한 번씩, 한 영상에 나란히.
## 어두운 바닥의 전장, 적은 공격·움직임 없음 (허수아비), 큰 적(정예) 하나 + 졸병 둘을 떨어뜨려 놓는다. 두 판 사이 6.5초 쉬며 쿨타임·표를 비운다.
## 프레임 → <출력 폴더>/f_000.png…(960x480), times.txt. 표시: s = 기술 시작.
## godot --path . --resolution 720x1280 -s res://tools/shots/hero_fake_cards_gif.gd -- <출력 폴더> <pado|quake|sundial|sundial_long|critter> [secs=2.8]

const CROP := Vector2i(480, 480)
const CASES := {
	"pado": {"hero": &"yi_sun_sin", "card": &"pado_long", "n": 2, "look": Vector2(300, 0),
		"foes": [[Vector2(140, 0), false], [Vector2(330, 0), true], [Vector2(520, 6), false]]},
	"quake": {"hero": &"gwanggaeto", "card": &"quake_daze", "n": 2, "look": Vector2(120, 0),
		"foes": [[Vector2(150, 0), true], [Vector2(70, -190), false], [Vector2(190, 180), false]]},
	"sundial": {"hero": &"sejong", "card": &"sundial_dmg", "n": 3, "look": Vector2(40, 0),
		"foes": [[Vector2(150, 0), true], [Vector2(-140, 170), false], [Vector2(190, -200), false]]},
	"sundial_long": {"hero": &"sejong", "card": &"sundial_long", "n": 2, "look": Vector2(40, 0),
		"foes": [[Vector2(150, 0), true], [Vector2(-140, 170), false], [Vector2(190, -200), false]]},
	"critter": {"hero": &"shin_saimdang", "card": &"critter_dmg", "n": 3, "look": Vector2(160, 0),
		"foes": [[Vector2(200, 0), true], [Vector2(150, -190), false], [Vector2(240, 190), false]]},
}


func _initialize() -> void:
	_run()


func _run() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var which: String = a[1]
	var secs := float(a[2]) if a.size() > 2 else 2.8
	var cfg: Dictionary = CASES[which]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = "user://fake_cards_gif_none.cfg"
	var main: Node = await ShotStage.open(self, &"noryang_1598", cfg["hero"])
	await _wait(3.2)
	var hud := main.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	var atk := player.get_node("AutoAttack") as AutoAttack
	atk.hold_auto(9999.0)
	var spot := ShotStage.dark_spot(main, 700.0)
	var left := await _pass(main, cfg, which, spot, secs, false)
	await _wait(6.5)
	var build: RunBuild = main.build
	var u := BossRush.find(player.hero, cfg["card"] as StringName)
	for i in int(cfg["n"]):
		build.apply(u)
	var right := await _pass(main, cfg, which, spot, secs, true)
	var lines: PackedStringArray = []
	var n := mini(left.size(), right.size())
	for k in n:
		var img := Image.create(CROP.x * 2 + 8, CROP.y, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 1))
		img.blit_rect(left[k], Rect2i(Vector2i.ZERO, CROP), Vector2i.ZERO)
		img.blit_rect(right[k], Rect2i(Vector2i.ZERO, CROP), Vector2i(CROP.x + 8, 0))
		img.save_png("%s/f_%03d.png" % [out, k])
		lines.append("%d %s" % [int(1000.0 * float(k) / 60.0), "s" if k == 18 else ""])
	var f := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("FAKECARDS %s frames=%d" % [which, n])
	quit()


## 한 판: 적 셋을 새로 세우고 영웅을 제자리에 두고, 0.3초 뒤 기술 한 번, secs초 동안 한 칸씩 (60칸/초 고정).
func _pass(main: Node, cfg: Dictionary, which: String, spot: Vector2, secs: float, _cards: bool) -> Array[Image]:
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for e: Enemy in get_nodes_in_group("enemies"):
		e.queue_free()
	await process_frame
	ShotStage.move_hero(main, spot)
	player.facing = Vector2.RIGHT
	for foe: Array in cfg["foes"]:
		var path := "res://data/enemies/waegun_elite.tres" if foe[1] else "res://data/enemies/waegun_soldier.tres"
		var e := sp.spawn_at(load(path), spot + (foe[0] as Vector2))
		e.health.max = 9999999
		e.health.current = 9999999
		e.data = e.data.duplicate()
		e.data.move_speed = 0.0
		e.data.attack = null
		e.set_physics_process(false)  # 허수아비: 걷지도 공격하지도 예고도 없음
	await _wait(0.4)
	var shots: Array[Image] = []
	var frames := int(secs * 60.0)
	for k in frames:
		if k == 18:
			_cast(which, caster, player)
		if which.begins_with("sundial") and k in [40, 56, 72, 88]:  # 덤이 걸린 채 평타 넷 (금빛 숫자가 보이는지)
			caster.cast(SkillCaster.Slot.TAP, 0.0, 1.0, caster.kit.tap.cooldown)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var center := Vector2i(player.get_global_transform_with_canvas().origin + (cfg["look"] as Vector2))
		var r := Rect2i(center - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		var crop := Image.create(CROP.x, CROP.y, false, Image.FORMAT_RGBA8)
		crop.blit_rect(img, r, Vector2i.ZERO)
		shots.append(crop)
	return shots


func _cast(which: String, caster: SkillCaster, player: Player) -> void:
	match which:
		"pado":
			player.request_dash(Vector2.RIGHT)
		"sundial", "sundial_long":
			caster.on_evade()
			caster.cast(SkillCaster.Slot.COUNTER)
		_:
			caster.cast(SkillCaster.Slot.TAP, 0.0, caster.kit.combo_finisher_mult, caster.kit.tap.cooldown)


func _wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sec * 1000.0):
		await process_frame
