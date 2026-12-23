extends SceneTree
## 대장 평타 칼붓 gif (12-23): 시마즈·오시와케 앞에 순신이 무적으로 서 있고 적장이 기술과 평타를 쓴다 (싸움 크기).
## 프레임 <출력>/f_000.png… + times.txt ("<ms> <공격 이름>" — 그 칸에 새로 시작한 적장 공격, 평타는 앞에 *).
## godot --path . --resolution 330x587 --fixed-fps 60 -s res://tools/shots/commander_basic_gif.gd -- <출력 폴더> [shimazu|oshiwake] [초] [난이도 0~2]

const BOSSES := {
	"shimazu": ["noryang_1598", "res://data/enemies/noryang_shimazu.tres"],
	"oshiwake": ["silla_relief_400", "res://data/enemies/silla_relief_chief.tres"],
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://commander_basic_gif"
	var who: String = a[1] if a.size() > 1 else "shimazu"
	var secs := float(a[2]) if a.size() > 2 else 8.0
	var mode := int(a[3]) if a.size() > 3 else 0
	var cfg: Array = BOSSES[who]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var main: Node = await ShotStage.open(self, StringName(cfg[0]), &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	player.get_node("AutoAttack").set_physics_process(false)  # 영웅은 치지 않고 서 있는다 (순신 획과 안 섞이게, 12-23)
	player.get_node("SkillCaster").set_physics_process(false)
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load(String(cfg[1])) as EnemyData, player.global_position + Vector2(0, -170))
	e.difficulty_mode = mode
	for i in 60:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
		await process_frame
	var t0 := Time.get_ticks_msec()
	var shots: Array[Image] = []
	var lines: Array[String] = []
	var last := ""
	var n := 0
	while true:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
			await process_frame
			continue
		var now := Time.get_ticks_msec() - t0
		if now > secs * 1000.0 or not is_instance_valid(e) or e.health.is_dead():
			break
		player.grant_invulnerability(99999.0)
		e.health.current = e.health.max  # 끝까지 보이게
		var to_b := e.global_position - player.global_position
		player.set_move_input(Vector2.ZERO)
		player.facing = to_b.normalized()
		var name := ""
		if e.attack and e.attack.data and e.attack.state == EnemyAttack.State.WINDUP:
			name = ("*" if CommanderBasic.is_basic(e.attack.data) else "") + (e.attack.data.move_name if e.attack.data.move_name != "" else String(e.attack.data.resource_name))
		var tag := name if name != last else ""
		last = name
		FxLayer.numbers_hidden = false
		await RenderingServer.frame_post_draw
		if true:  # 매 칸 (--fixed-fps 60이면 영상이 60fps)
			shots.append(root.get_texture().get_image())
			lines.append("%d %s" % [now, tag])
		n += 1
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("COMMANDERBASICGIF frames %d boss %s" % [shots.size(), who])
	quit()
