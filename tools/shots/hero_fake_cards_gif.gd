extends SceneTree
## 헛패 다섯 고침 미리보기 (12-23): 카드를 쌓은 영웅이 그 기술을 한 번 쓰는 동안의 프레임 → <출력 폴더>/f_000.png…, times.txt.
## 졸병 여럿 + 정예 하나 (움직이지 않음, 거의 안 죽음). 표시: s = 기술 시작, h = 적이 피해를 입음.
## godot --path . --resolution 720x1280 -s res://tools/shots/hero_fake_cards_gif.gd -- <출력 폴더> <pado|quake|sundial|sundial_long|critter> [slow=0.3]

const CROP := Vector2i(720, 720)
const SECONDS := 3.4
const CASES := {
	"pado": {"hero": &"yi_sun_sin", "card": &"pado_long", "n": 2},
	"quake": {"hero": &"gwanggaeto", "card": &"quake_daze", "n": 2},
	"sundial": {"hero": &"sejong", "card": &"sundial_dmg", "n": 3},
	"sundial_long": {"hero": &"sejong", "card": &"sundial_long", "n": 2},
	"critter": {"hero": &"shin_saimdang", "card": &"critter_dmg", "n": 3},
}


func _initialize() -> void:
	_run()


func _run() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var which: String = a[1]
	var slow := float(a[2]) if a.size() > 2 else 0.3
	var cfg: Dictionary = CASES[which]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = "user://fake_cards_gif_none.cfg"
	var main: Node = await ShotStage.open(self, &"manchuria_395", cfg["hero"])
	await _wait(3.2)
	var hud := main.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := player.get_node("AutoAttack") as AutoAttack
	var build: RunBuild = main.build
	var u := BossRush.find(player.hero, cfg["card"] as StringName)
	for i in int(cfg["n"]):
		build.apply(u)
	atk.hold_auto(999.0)
	var spot := ShotStage.brazier_spot(main) + Vector2(-80, 160)
	ShotStage.move_hero(main, spot)
	player.grant_invulnerability(999.0)
	player.facing = Vector2.RIGHT
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var hurt := [0]
	var spots := [Vector2(120, 0), Vector2(170, 70), Vector2(190, -70), Vector2(260, 10), Vector2(330, 60), Vector2(380, -50), Vector2(300, 0)]
	if which == "pado":
		spots = [Vector2(110, 0), Vector2(200, 10), Vector2(290, -10), Vector2(380, 5), Vector2(470, 0), Vector2(560, 8), Vector2(160, 60)]
	for i in spots.size():
		var path := "res://data/enemies/waegun_elite.tres" if i == spots.size() - 1 else "res://data/enemies/waegun_soldier.tres"
		var e := sp.spawn_at(load(path), spot + (spots[i] as Vector2))
		e.health.max = 999999
		e.health.current = 999999
		e.data = e.data.duplicate()
		e.data.move_speed = 0.0
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void:
			if applied > 0:
				hurt[0] += 1)
	await _wait(0.3)
	var lines: PackedStringArray = []
	var shots: Array[Image] = []
	Engine.time_scale = slow
	var clock := [0.0]
	physics_frame.connect(func() -> void: clock[0] += 1.0 / Engine.physics_ticks_per_second * Engine.time_scale)
	var started := false
	var last_hurt := 0
	var second := 0
	while clock[0] < SECONDS:
		if is_equal_approx(Engine.time_scale, 1.0):
			Engine.time_scale = slow
		var tag := ""
		if not started and clock[0] >= 0.3:
			started = true
			_cast(which, caster, player)
			tag = "s"
		if which == "critter" and started and second < 3 and clock[0] >= 0.3 + 0.9 * float(second + 1):
			second += 1
			_cast(which, caster, player)
		await RenderingServer.frame_post_draw
		if hurt[0] > last_hurt:
			tag += "h"
			last_hurt = hurt[0]
		var img := root.get_texture().get_image()
		var center := Vector2i(player.get_global_transform_with_canvas().origin + Vector2(190, -60))
		var r := Rect2i(center - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		shots.append(img.get_region(r))
		lines.append("%d %s" % [int(clock[0] * 1000.0), tag])
	Engine.time_scale = 1.0
	for k in shots.size():
		shots[k].save_png("%s/f_%03d.png" % [out, k])
	var f := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("FAKECARDS %s frames=%d hurt=%d" % [which, shots.size(), hurt[0]])
	quit()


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
