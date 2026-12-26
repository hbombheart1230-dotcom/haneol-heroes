extends SceneTree
## 적 효과의 잘린 가장자리 훑기 (12-26, fix/fx-cut-edges-32): 적마다 기술을 하나씩 한 바닥에서 쓰게 하고, 몸·글자를 숨긴 채
## 치기 전 한 장(_base)과 치는 순간부터 STEP칸마다 한 장. 곧은 가장자리 셈은 cut_edge_find.py (바탕과의 차이).
## godot --path . --resolution 1080x1198 --fixed-fps 60 -s res://tools/shots/cut_edge_sweep.gd -- <out> <바닥 전장 id> <영웅 id> <적:제 전장>…
## 기술 = 패턴·단계 패턴·뽑기·버릇·필살. 적:전장:0.3 = 그 번호 기술만. 줄: CUT <적> <번호> <이름> draws <최대> ok|NO-TELL. 몸을 보려면 HH_CUT_BODY=1.

const STEP := 4
const LAST := 60


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(5)
	VfxRng.seed_for_test(5)
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	current_scene = main
	for i in 200:
		await process_frame
	if main.call("is_choosing"):
		(main.get("seal_choice") as SealChoice).pick(0)
	paused = false
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var hero := main.get_node("Player") as Player
	for n in ["AutoAttack", "SkillCaster"]:
		var c := hero.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	for c in main.get_children():  # 전장 사건이 끼어들지 않게
		if c is Arena and (c as Arena).hazards:
			(c as Arena).hazards.setup([] as Array[StageHazardData])
	var spot := hero.global_position
	for s in a.slice(3):
		var id := s.split(":")
		if id[0] == "event":
			await _event(main, sp, hero, spot, id[1], a[0])
			continue
		var home := load("res://data/stages/%s.tres" % id[1]) as StageTheme
		EnemyFxSet.stage_now = home.element
		await _enemy(main, sp, hero, spot, id[0], a[0], id[2].split(".") if id.size() > 2 else PackedStringArray())
	if OS.get_environment("HH_CUT_RAW") != "1":
		var said: Array = []
		OS.execute("python3", [ProjectSettings.globalize_path("res://tools/shots/cut_edge_diff.py"), ProjectSettings.globalize_path(a[0])], said, true)
		print("".join(said))
	print("CUT done")
	quit()


func _enemy(main: Node, sp: EnemySpawner, hero: Player, spot: Vector2, id: String, out: String, only: PackedStringArray) -> void:
	var d := load("res://data/enemies/%s.tres" % id) as EnemyData
	var list := moves_of(d)
	for k in list.size():
		if not only.is_empty() and not only.has(str(k)):
			continue
		await _move(main, sp, hero, spot, d, list[k], "%s/%s_%02d" % [out, id, k], id, k)


## 전장 사건 하나 (event:<자료 이름>): 예고 처음부터 친 뒤 1.6초까지.
func _event(main: Node, sp: EnemySpawner, hero: Player, spot: Vector2, id: String, out: String) -> void:
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var d := load(("res://data/stages/setpieces/%s.tres" if ResourceLoader.exists("res://data/stages/setpieces/%s.tres" % id) else "res://data/stages/hazards/%s.tres") % id) as BattleEventData
	d.aim = BattleEventData.Aim.HERO
	var host := (main.get_node("Arena") as Arena).hazards
	host.setup([d] as Array[StageHazardData])
	FxVolumeMeter.freeze_view(main, spot)
	for i in 40:
		hero.global_position = spot
		_hide_hero(hero)
		await RenderingServer.frame_post_draw
	_shot("%s/event-%s_base.jpg" % [out, id])
	var ev := host.get_child(host.get_child_count() - 1) as BattleEvent
	ev.begin_warn()
	ev.clock.warn = d.warn_time
	var n := int(d.warn_time * 60.0) + 96
	for f in n:
		hero.global_position = spot
		_hide_hero(hero)
		await RenderingServer.frame_post_draw
		if f % 8 == 4:
			_shot("%s/event-%s_%02d.jpg" % [out, id, mini(f / 8, 99)])
	print("CUT event %s strikes %d ok" % [id, ev.strikes])
	host.setup([] as Array[StageHazardData])
	for i in 60:
		await process_frame


func _hide_hero(hero: Player) -> void:
	FxLayer.numbers_hidden = true
	FxVolumeMeter.hold_view()
	hero.grant_invulnerability(9999.0)
	FxVolumeMeter.hide_body(hero)


## 이 적이 쓰는 기술 모두 (같은 자료는 한 번).
static func moves_of(d: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var all: Array = d.patterns.duplicate() if not d.patterns.is_empty() else [d.attack]
	for p in d.phases:
		all.append_array(p.patterns)
	if d.boss_feel and d.boss_feel.draw_pool:
		all.append_array(d.boss_feel.draw_pool.skills)
	for t in d.traits:
		all.append_array([t.get("habit_near_attack"), t.get("habit_far_attack")])
	if d.boss_feel and d.boss_feel.big_beat:
		all.append(d.boss_feel.big_beat.attack)
	for x in all:
		if x is EnemyAttackData and not out.has(x):
			out.append(x)
	return out


func _move(main: Node, sp: EnemySpawner, hero: Player, spot: Vector2, d: EnemyData, atk: EnemyAttackData, path: String, id: String, k: int) -> void:
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var far := clampf(atk.trigger_range * 0.6, maxf(atk.min_range + 10.0, 95.0), 250.0)
	var e := sp.spawn_at(d, spot + Vector2(0, -far))
	if e == null:
		print("CUT %s %d no-spawn" % [id, k])
		return
	e.attack.hold(9999.0)
	for i in 50:
		_hold(e, hero, spot, far)
		await process_frame
	FxVolumeMeter.freeze_view(main, spot + Vector2(0, -far * 0.5))
	FxVolumeMeter.clear_leftovers(e)
	for i in 3:
		_hide(e, hero)
		await RenderingServer.frame_post_draw
	_shot("%s_base.jpg" % path)
	e.attack.set_patterns([atk])
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	e.attack.state = EnemyAttack.State.READY
	var told := false
	for n in 600:
		_hold(e, hero, spot, far)
		_hide(e, hero)
		if e.attack.state == EnemyAttack.State.WINDUP:
			told = true
		elif told:
			break
		else:
			e.attack.hold_left = 0.0
		await process_frame
	var most := 0
	for f in LAST + 1:
		_hide(e, hero)
		FxVolumeMeter.show_tell(e, false)
		hero.global_position = spot
		hero.health.current = 99999
		await RenderingServer.frame_post_draw
		most = maxi(most, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if f % STEP == 1:
			_shot("%s_%02d.jpg" % [path, f])
	var label := atk.move_name if atk.move_name != "" else (String(atk.resource_name) if atk.resource_name != "" else atk.get_scene_unique_id())
	print("CUT %s %d %s kind %d draws %d %s" % [id, k, label.replace(" ", "_"), atk.kind, most, "ok" if told else "NO-TELL"])
	e.free()
	for i in 40:
		await process_frame


func _shot(path: String) -> void:
	root.get_texture().get_image().save_jpg(path, 0.95)


func _hide(e: Enemy, hero: Player) -> void:
	FxLayer.numbers_hidden = true
	FxVolumeMeter.hide_others(self, e)
	FxVolumeMeter.hold_view()
	hero.grant_invulnerability(9999.0)
	if OS.get_environment("HH_CUT_BODY") != "1":
		FxVolumeMeter.hide_body(e)
		FxVolumeMeter.hide_body(hero)


func _hold(e: Enemy, hero: Player, spot: Vector2, far: float) -> void:
	hero.global_position = spot
	hero.health.max = 99999
	hero.health.current = 99999
	e.global_position = spot + Vector2(0, -far)
