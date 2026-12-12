extends SceneTree
## 적장 공격 동작 따라가기 (12-13 '칼질이 안 보임'): 적 하나를 실제 노드로 세우고 가짜 대상(앞뒤로 오가는 점)을 쫓게 해
## 물리 틱마다 공격 상태 · 고른 스프라이트 동작 · 3D 리그가 실제로 튼 동작·시각 · 이동 속도를 적는다 (판정·피해는 보지 않음).
## 공격(데이터)마다 첫 예고에서 예고 0 · 0.5 · 0.9 · 친 순간 · 회복 0.5 그림을 찍어 띠로 쌓는다 (창 모드일 때).
## 창 모드: godot --path . --resolution 720x1280 -s res://tools/live3d/commander_anim_trace.gd -- <적 id> <출력 폴더> [초=40]
## 헤드리스면 그림 없이 TRACE 줄만.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CELL := Vector2i(360, 360)
const MARKS := [0.0, 0.5, 0.9]

var _e: Enemy
var _target: Node2D
var _t := 0.0
var _secs := 40.0
var _out := ""
var _id := ""
var _shoot := true
## 공격 이름 → {n, frames, on_clip, frozen, moving, dist, windup_secs, keys{}}
var _stats := {}
var _prev_state := -1
var _prev_seek := -1.0
var _cur := ""
var _wind_t := 0.0
## 공격 이름 → [Image...] (첫 예고 하나만), 그리고 찍을 차례
var _shots := {}
var _want: Array = []


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_id = a[0]
	_out = a[1] if a.size() > 1 else "user://trace"
	_secs = float(a[2]) if a.size() > 2 else 40.0
	_shoot = DisplayServer.get_name() != "headless"
	var bg := ColorRect.new()
	bg.color = Color(0.2, 0.21, 0.22)
	bg.size = Vector2(6000, 6000)
	bg.position = Vector2(-3000, -3000)
	root.add_child(bg)
	var pl := Player.new()  # 공격 시작은 Player를 본다 (EnemyAttack.tick). 물리·피해 없이 자리만 (SimBuild처럼)
	var hp := Health.new()
	hp.name = "Health"
	pl.add_child(hp)
	pl.hero = load("res://data/heroes/yi_sun_sin.tres")
	root.add_child(pl)
	pl.set_physics_process(false)
	pl.set_process(false)
	pl.position = Vector2(0, 160)
	pl.visible = false
	_target = pl
	_e = ENEMY_SCENE.instantiate()
	_e.data = load("res://data/enemies/%s.tres" % _id)
	_e.position = Vector2.ZERO
	root.add_child(_e)
	_e.target = _target
	var cam := Camera2D.new()
	_e.add_child(cam)
	cam.position = Vector2(0, -40)


func _physics_process(delta: float) -> bool:
	_t += delta
	if _e == null or not is_instance_valid(_e):
		return true
	# 대상: 6초마다 가까이(90) ↔ 멀리(300) 오가며 천천히 돈다 (가까운 수·먼 수 다 나오게)
	var r := 90.0 if int(_t / 6.0) % 2 == 0 else 300.0
	var ang := _t * 0.35
	_target.global_position = _e.global_position + Vector2(cos(ang), sin(ang) + 0.6).normalized() * r
	_record(delta)
	if OS.has_environment("HH_TRACE_DEBUG") and int(_t * 60) % 120 == 0:
		print("DBG t=%.1f pos=%s state=%s anim=%s vel=%.0f" % [_t, _e.global_position, _e.attack.state if _e.attack else -1,
			_e.sprite_anim, _e.velocity.length()])
	if _t >= _secs:
		_finish()
		return true
	return false


func _record(delta: float) -> void:
	var a := _e.attack
	if a == null or a.data == null:
		return
	var rig: Node = EnemySprite3D.rig_of(_e)
	var st := int(a.state)
	var name := _name(a.data)
	if st == EnemyAttack.State.WINDUP and _prev_state != EnemyAttack.State.WINDUP:
		_cur = name
		_wind_t = 0.0
		var s: Dictionary = _stats.get(name, {"n": 0, "frames": 0, "on_clip": 0, "frozen": 0, "moving": 0, "dist": 0.0,
			"windup_secs": 0.0, "keys": {}, "anim": String(a.data.anim), "live": String(a.data.live_anim)})
		s["n"] += 1
		_stats[name] = s
		if _shoot and not _shots.has(name):
			_shots[name] = []
			_want = [0.0, 0.5, 0.9, -1.0, -2.0]  # -1 = 친 순간, -2 = 회복 반
	if st == EnemyAttack.State.WINDUP and _stats.has(_cur):
		var s2: Dictionary = _stats[_cur]
		_wind_t += delta
		s2["frames"] += 1
		s2["windup_secs"] += delta
		var key := String(rig.body_anim()) if rig else _e.sprite_anim
		var keys: Dictionary = s2["keys"]
		keys[key] = int(keys.get(key, 0)) + 1
		var want_key := EnemySprite3D.live_key(_e, _e.sprite_anim, rig.data) if rig else _e.sprite_anim
		if key == want_key and key != "run" and key != "idle":
			s2["on_clip"] += 1
		if rig and is_equal_approx(rig.last_seek(), _prev_seek) and rig.body_speed() == 0.0:
			s2["frozen"] += 1
		if _e.velocity.length() > 10.0:
			s2["moving"] += 1
		s2["dist"] += _e.velocity.length() * delta
		if not _want.is_empty() and float(_want[0]) >= 0.0 and a.strike_progress() >= float(_want[0]):
			_want.pop_front()
			_shot(name)
	elif st == EnemyAttack.State.RECOVER and not _want.is_empty() and _shots.has(name):
		if float(_want[0]) == -1.0 or (float(_want[0]) == 0.9 and _prev_state == EnemyAttack.State.WINDUP):
			while not _want.is_empty() and float(_want[0]) != -1.0:
				_want.pop_front()
			_want.pop_front()
			_shot(name)
		elif float(_want[0]) == -2.0 and a.recover_ratio() >= 0.5:
			_want.pop_front()
			_shot(name)
	_prev_state = st
	_prev_seek = rig.last_seek() if rig else -1.0


func _name(d: EnemyAttackData) -> String:
	var p := d.resource_path
	if p != "" and not p.contains("::"):
		return p.get_file().get_basename()
	return "%s_%s_%d" % [EnemyAttackData.Kind.keys()[d.kind], d.anim, roundi(d.windup * 100)]


func _shot(name: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	var c := Vector2i(img.get_width() / 2, img.get_height() / 2)
	(_shots[name] as Array).append(img.get_region(Rect2i(c.x - CELL.x / 2, c.y - CELL.y / 2 - 20, CELL.x, CELL.y)))


func _finish() -> void:
	for name in _stats:
		var s: Dictionary = _stats[name]
		var f := maxi(int(s["frames"]), 1)
		print("TRACE %s %s anim=%s live=%s n=%d windup=%.2fs onclip=%d%% frozen=%d%% moving=%d%% move_px=%.0f keys=%s" % [_id, name,
			s["anim"], s["live"], s["n"], float(s["windup_secs"]) / maxi(int(s["n"]), 1), 100 * int(s["on_clip"]) / f,
			100 * int(s["frozen"]) / f, 100 * int(s["moving"]) / f, float(s["dist"]) / maxi(int(s["n"]), 1), s["keys"]])
	if _shoot and not _shots.is_empty():
		DirAccess.make_dir_recursive_absolute(_out)
		var names: Array = _shots.keys()
		names.sort()
		var rows := names.size()
		var strip := Image.create(CELL.x * 5, CELL.y * rows, false, Image.FORMAT_RGBA8)
		strip.fill(Color(0.1, 0.1, 0.1))
		for i in rows:
			var imgs: Array = _shots[names[i]]
			for j in imgs.size():
				var im: Image = imgs[j]
				im.convert(Image.FORMAT_RGBA8)
				strip.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(CELL.x * j, CELL.y * i))
		var path := _out.path_join("%s_trace.png" % _id)
		print("TRACE-PNG ", path, " rows=", names, " err=", strip.save_png(path))
