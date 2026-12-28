extends SceneTree
## 칼이 손을 따라가나 (12-29): 적 하나를 영웅의 왼·오른·위·아래 네 자리에 세워 걷기 → 공격 → 맞음 → 쓰러짐을 진짜 전장에서 찍는다.
## 고치기 전·뒤 커밋에서 같은 인자로 돌려 나란히 붙인다. 틀 이름 = <적>_<장면>_<번호>.jpg.
## godot --path . --resolution 756x840 --fixed-fps 60 -s res://tools/shots/blade_hand_shot.gd -- <출력 폴더> <전장> <적 id>[:<공격 차례>] ...
## 공격 차례를 주면 넷 다 그 공격만 친다 (전후를 같은 공격으로).

const SIDES: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
const FAR := 190.0

var _p: Player
var _sp: EnemySpawner
var _home := Vector2.ZERO
var _out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	Engine.max_physics_steps_per_frame = 1
	seed(5)
	var main: Node = await ShotStage.open(self, StringName(a[1]), &"yi_sun_sin")
	_p = main.get_node("Player") as Player
	_sp = main.get_node("EnemySpawner") as EnemySpawner
	_p.grant_invulnerability(9999.0)
	for i in 240:
		await physics_frame
	_p.process_mode = Node.PROCESS_MODE_DISABLED
	_sp.active = false
	_home = _p.global_position
	for i in range(2, a.size()):
		await _one(a[i])
	quit()


func _one(spec: String) -> void:
	var id := spec.get_slice(":", 0)
	var pick := int(spec.get_slice(":", 1)) if spec.contains(":") else -1
	for e in _sp.get_children():
		if e is Enemy:
			e.queue_free()
	await physics_frame
	var d := (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate() as EnemyData
	d.xp = 0
	var foes: Array[Enemy] = []
	for s in SIDES:
		var e := _sp.spawn_at(d, _home + s * (FAR + 130.0), Callable(), true)
		e.health.max = 999999
		e.health.current = 999999
		foes.append(e)
	for f in 60:  # 걷기: 제 걸음으로 영웅에게
		await _step(foes, true, false)
		if f >= 12 and f % 8 == 0:
			await _save(id, "walk", f, foes)
	for f in 20:
		await _step(foes, true, true)
	for e in foes:
		e.attack.hold_left = 0.0
		e.attack.state = EnemyAttack.State.READY
		if pick >= 0 and pick < e.attack.patterns.size():
			e.attack.data = e.attack.patterns[pick]
		e.attack.begin_windup(e.global_position, _p)
		EnemyActions.on_windup(e)
	print("[blade] %s 공격 %s" % [spec, foes[0].attack.data.move_name])
	id = spec.replace(":", "-")
	var after := 0
	for f in 150:
		await _step(foes, false, true)
		if f % 3 == 0:
			await _save(id, "hit%d" % after if after else "wind", f, foes)
		if foes[0].attack.state != EnemyAttack.State.WINDUP:
			after += 1
		if after > 24:
			break
	for e in foes:
		e.attack.cancel()
	for f in 40:
		await _step(foes, true, true)
	for e in foes:
		e.health.damage(5000)
	for f in 16:
		await _step(foes, true, true)
		if f % 4 == 1:
			await _save(id, "hurt", f, foes)
	for e in foes:
		e.health.max = 10
		e.health.damage(99999999)
	for f in 80:
		await physics_frame
		if f % 10 == 5:
			await _save(id, "dead", f, foes)


func _step(foes: Array[Enemy], hold: bool, pin: bool) -> void:
	for i in foes.size():
		var e := foes[i]
		if hold:
			e.attack.hold(0.3)
		if pin:
			e.global_position = _home + SIDES[i] * FAR
			e.velocity = Vector2.ZERO
	await physics_frame


func _save(id: String, what: String, f: int, foes: Array[Enemy]) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%s_%03d.jpg" % [_out, id, what, f], 0.92)
	var e := foes[0]
	if is_instance_valid(e):
		var rig := EnemySprite3D.rig_of(e)
		print("[blade] %s %s %d left=%.3f %s %s" % [id, what, f, minf(e.attack.strike_left(), 9.0) if e.attack else -1.0, e.sprite_anim,
			"%s %.2f" % [rig.body_anim(), rig.last_seek()] if rig else "2D"])
