extends SceneTree
## [probe/color-dull — 합치지 않음] 색감 원인 나누기 (12-08): read_audit_shot과 같은 자리·순간에서
## a(지금)·f(바닥 채도 살림)·e(적 채도 살림)·fe(둘 다)와 적 없는 바닥(_bg), 영웅·효과까지 뺀 바닥(n_bg)을 반 크기로 찍는다.
## 바닥 살림: 바닥 보정 saturation을 1 이상으로, 물들임(tint_mix)을 0.35배. 적 살림: body_sat 1.5배, 망령 비침(ghost_body_alpha) 1.
## 원래 설명 — 적 '읽힘' 점검: 전장마다 실제 main에서 둘째 구역의 물결(무리 싸움)과 셋째 구역의 우두머리를 돌려 몇 장씩 찍는다.
## 같은 순간의 적 없는 화면(<이름>_bg.png)도 같이 찍어 적과 바닥의 대비를 잴 수 있게 한다.
## godot --path . --resolution 720x1280 -s res://tools/shots/read_audit_shot.gd -- <출력 폴더> <전장:영웅> ...

const CROWD_WAVE := 3  # 둘째 구역의 둘째 물결 (0부터)
const CROWD_ZONE := 1
const BOSS_ZONE := 2
const CROWD_AT := [6.0, 10.5]

var _out := ""
var _main: Node
var _spawner: EnemySpawner
var _player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	for i in range(1, args.size()):
		var pair := args[i].split(":")
		await _crowd(StringName(pair[0]), StringName(pair[1]))
		await _boss(StringName(pair[0]), StringName(pair[1]))
	quit()


func _open(stage: StringName, hero: StringName, zone: int) -> void:
	ShotStage.skip_menus(stage, hero)
	GameSettings.hero_stages = {hero: stage}
	GameSettings.save_settings()
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []  # 2·3장은 아직 main 장면의 전장 목록에 없다: 붙이기 전에 넣는다
	stages.assign(_main.get("stages"))
	if HeroRoute.index_of(stages, stage) < 0:
		stages.append(load("res://data/stages/%s.tres" % stage) as StageTheme)
		_main.set("stages", stages)
	root.add_child(_main)
	for i in 10:
		await process_frame
	_spawner = _main.get_node("EnemySpawner") as EnemySpawner
	_spawner.active = false
	_player = _main.get_node("Player") as Player
	_player.grant_invulnerability(999.0)
	await _wait(1.0)
	var hop := _main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	var shown := String(_main.call("run_stage_id"))
	if hop and hop.plan.active():
		hop.plan.current = zone
		hop._apply(hop.plan.zone(), true)
		_player.global_position = hop.plan.zone().entry.lerp(_centre(hop.plan.zone()), 0.65)
		var cam := _player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.reset_smoothing()
	print("[read] stage=%s hero=%s zone=%d" % [shown, hero, zone])
	await _wait(0.5)


func _centre(z: ZoneData) -> Vector2:
	var sum := Vector2.ZERO
	for p in z.walk_area:
		sum += p
	return sum / z.walk_area.size() if z.walk_area.size() >= 3 else z.entry


func _crowd(stage: StringName, hero: StringName) -> void:
	await _open(stage, hero, CROWD_ZONE)
	_spawner.waves._start(CROWD_WAVE)
	_spawner._announced = CROWD_WAVE
	_spawner.active = true
	var t := 0.0
	for k in CROWD_AT.size():
		await _play(CROWD_AT[k] - t)
		t = CROWD_AT[k]
		await _save("%s_crowd%d" % [stage, k])
	await _close()


func _boss(stage: StringName, hero: StringName) -> void:
	await _open(stage, hero, BOSS_ZONE)
	_spawner.waves.index = _spawner.waves.data.waves.size() - 1
	_spawner.waves._start(_spawner.waves.data.waves.size())  # 우두머리 대기
	_spawner.active = true
	var boss: Enemy = null
	for i in 600:
		await process_frame
		for e in get_nodes_in_group(Enemy.GROUP):
			if (e as Enemy).data and (e as Enemy).data.is_boss:
				boss = e
		if boss:
			break
	if boss == null:
		push_error("[read] 우두머리가 안 나옴 %s" % stage)
		await _close()
		return
	await _play(3.5)  # 등장 연출·알림이 지나간 뒤
	for k in 2:
		var t := 0.0
		while t < 8.0 and is_instance_valid(boss) and boss.attack and boss.attack.state != EnemyAttack.State.WINDUP:
			await process_frame
			_close_picks()
			t += 1.0 / 30.0
		await _play(0.35)
		await _save("%s_boss%d" % [stage, k])
		await _play(2.0)
	await _close()


func _close() -> void:
	_main.queue_free()
	paused = false
	await _wait(0.6)


func _play(sec: float) -> void:
	var left := sec
	while left > 0.0:
		var step := minf(left, 0.25)
		await _wait(step)
		left -= step
		_close_picks()


func _close_picks() -> void:
	var sc := _main.get("seal_choice") as SealChoice
	if sc and sc.is_open():
		sc.pick(0)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout


func _snap(name: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	img.save_png("%s/%s.png" % [_out, name])


func _floor_alive(on: bool) -> void:
	var arena := _main.get_node_or_null("Arena")
	var m: ShaderMaterial = arena.map.material as ShaderMaterial if arena and arena.map else null
	if m == null:
		return
	if on:
		m.set_meta("was", [m.get_shader_parameter("saturation"), m.get_shader_parameter("tint_mix")])
		m.set_shader_parameter("saturation", maxf(float(m.get_shader_parameter("saturation")), 1.0))
		m.set_shader_parameter("tint_mix", float(m.get_shader_parameter("tint_mix")) * 0.35)
	elif m.has_meta("was"):
		var w: Array = m.get_meta("was")
		m.set_shader_parameter("saturation", w[0])
		m.set_shader_parameter("tint_mix", w[1])


func _enemy_alive(on: bool) -> void:
	for m: ShaderMaterial in EnemyLook._cache.values():
		if on:
			m.set_meta("was", [m.get_shader_parameter("body_sat"), m.get_shader_parameter("ghost_body_alpha")])
			m.set_shader_parameter("body_sat", float(m.get_shader_parameter("body_sat")) * 1.5)
			m.set_shader_parameter("ghost_body_alpha", 1.0)
		elif m.has_meta("was"):
			var w: Array = m.get_meta("was")
			m.set_shader_parameter("body_sat", w[0])
			m.set_shader_parameter("ghost_body_alpha", w[1])


func _save(name: String) -> void:
	var was := paused
	paused = true
	await _snap(name + "_a")
	_enemy_alive(true)
	await _snap(name + "_e")
	_floor_alive(true)
	await _snap(name + "_fe")
	_enemy_alive(false)
	await _snap(name + "_f")
	print("[read] %s draws=%d" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	var hidden: Array[CanvasItem] = []
	var kinds := {}
	for n in get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or not e.visible:
			continue
		var key := String(e.data.id) if e.data else "?"
		kinds[key] = int(kinds.get(key, 0)) + 1
		e.visible = false
		hidden.append(e)
	await _snap(name + "_f_bg")
	_floor_alive(false)
	await _snap(name + "_a_bg")
	for path in ["Player", "FxLayer", "SwingTrail", "RewardFx", "GhostFire", "EnemyBars", "HeroHpBar"]:
		var c := _main.get_node_or_null(path) as CanvasItem
		if c and c.visible:
			c.visible = false
			hidden.append(c)
	await _snap(name + "_n_bg")
	for c in hidden:
		c.visible = true
	paused = was
	print("[read] %s enemies=%s" % [name, str(kinds)])
