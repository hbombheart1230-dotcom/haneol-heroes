extends SceneTree
## [probe/color-dull — 합치지 않음] 색 살리기 방안 미리보기 (12-08): read_audit_shot과 같은 자리·순간에서 반 크기로
## a 지금 / pa 방안 가(바닥 채도 0.85 이상·물들임 반·조금 어둡고 대비 +10%) / pak 가 + 모든 적 먹 테두리 2px /
## pc 방안 다(전장 주조색: 밝은 곳 물들임을 전장 한 색으로, 채도 0.9 이상) + 먹 테두리. _bg는 적 없는 같은 화면.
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
var _stage: StringName
## 방안 다: 전장 주조색 (밝은 곳에 입힐 색, 붉은 띠 h18~50 밖)
const KEY := {
	&"hansan_1592": Color(0.55, 0.85, 0.85), &"manchuria_395": Color(0.6, 0.75, 1.0),
	&"gyeongbokgung_1433": Color(0.65, 0.6, 1.0), &"chochungdo": Color(0.75, 1.0, 0.6),
	&"myeongnyang_1597": Color(0.5, 0.9, 0.9), &"noryang_1598": Color(0.5, 0.6, 1.0),
	&"silla_relief_400": Color(0.6, 1.0, 0.75), &"yodong_402": Color(0.7, 0.9, 1.0),
	&"tsushima_1419": Color(1.0, 0.92, 0.55), &"four_garrisons_1443": Color(0.6, 0.95, 0.6),
	&"chochungdo2_garden": Color(0.85, 1.0, 0.55), &"mukpodo_garden": Color(0.8, 0.65, 1.0),
}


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
	_stage = stage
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


const FLOOR_KEYS := ["saturation", "tint_mix", "value_mult", "contrast", "light_tint"]


func _floor_mat() -> ShaderMaterial:
	var arena := _main.get_node_or_null("Arena")
	return arena.map.material as ShaderMaterial if arena and arena.map else null


func _floor(mode: String) -> void:
	var m := _floor_mat()
	if m == null:
		return
	if not m.has_meta("was"):
		m.set_meta("was", FLOOR_KEYS.map(func(k: String) -> Variant: return m.get_shader_parameter(k)))
	var w: Array = m.get_meta("was")
	for i in FLOOR_KEYS.size():
		m.set_shader_parameter(FLOOR_KEYS[i], w[i])
	if mode == "a":
		return
	m.set_shader_parameter("saturation", maxf(float(w[0]), 0.85 if mode == "pa" else 0.9))
	if mode == "pa":
		m.set_shader_parameter("tint_mix", float(w[1]) * 0.5)
		m.set_shader_parameter("value_mult", float(w[2]) * 0.92)
		m.set_shader_parameter("contrast", float(w[3]) * 1.1)
	else:  # 다: 바탕은 조금 어둡게, 빛 웅덩이를 전장 주조색으로 진하게 (어두운 바탕 + 진한 빛 무더기)
		m.set_shader_parameter("tint_mix", float(w[1]) * 0.5)
		m.set_shader_parameter("value_mult", float(w[2]) * 0.85)
		m.set_shader_parameter("contrast", float(w[3]) * 1.1)
	_pools(mode == "pc")


func _pools(on: bool) -> void:
	for n in _main.find_children("*", "LightPools", true, false):
		var lp := n as LightPools
		if not lp.has_meta("was"):
			lp.set_meta("was", lp.pools.map(func(e: Array) -> Color: return e[2]))
		var w: Array = lp.get_meta("was")
		var key: Color = KEY.get(_stage, Color.WHITE)
		for i in lp.pools.size():
			lp.pools[i][2] = Color(key, 0.8) if on and i < w.size() and float(lp.pools[i][3]) != 0.7 else w[i]
		lp.queue_redraw()


func _ink(on: bool) -> void:
	for m: ShaderMaterial in EnemyLook._cache.values():
		if not m.has_meta("ink"):
			m.set_meta("ink", [m.get_shader_parameter("ink_outline_px"), m.get_shader_parameter("ink_outline_alpha")])
		var w: Array = m.get_meta("ink")
		var has := float(w[0]) > 0.0 and float(w[1]) > 0.0
		m.set_shader_parameter("ink_outline_px", 2.0 if on and not has else w[0])
		m.set_shader_parameter("ink_outline_alpha", 0.9 if on and not has else w[1])


func _save(name: String) -> void:
	var was := paused
	paused = true
	await _snap(name + "_a")
	_floor("pa")
	await _snap(name + "_pa")
	_ink(true)
	await _snap(name + "_pak")
	_floor("pc")
	await _snap(name + "_pc")
	_ink(false)
	var hidden: Array[CanvasItem] = []
	for n in get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e and e.visible:
			e.visible = false
			hidden.append(e)
	await _snap(name + "_pc_bg")
	_floor("pa")
	await _snap(name + "_pa_bg")
	_floor("a")
	await _snap(name + "_a_bg")
	for c in hidden:
		c.visible = true
	paused = was
	print("[read] %s done" % name)
