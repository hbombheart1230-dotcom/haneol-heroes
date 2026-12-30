extends "res://tools/shots/boss_skills_film.gd"
## 38 점검: 대장 공격을 하나씩 (boss_skills_film 그대로) 재거나, r<난이도>=진짜 판 그대로 60초 재기.

const Meter := preload("res://tools/shots/zz_read_meter.gd")
var _m
var _real := false
var _k := 1
var _of := 1
var _turn := 0


## 여러 몫으로 나눠 찍기: k/n 가운데 제 차례만.
func _one_move(id: String, tag: String, d: EnemyAttackData, dodge: bool) -> void:
	_turn += 1
	if _turn % _of == _k % _of:
		await super(id, tag, d, dodge)




func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	Engine.max_physics_steps_per_frame = 1
	process_frame.connect(func() -> void:
		GameTime.film_ms = 100000 + roundi(Engine.get_process_frames() * 1000.0 / 60.0)
		HeroHitFlash.fake_ms = GameTime.film_ms)
	GameSettings.settings_path = OS.get_user_data_dir() + "/boss_film_%d.cfg" % OS.get_process_id()
	var pick := a[4].split("/") if a.size() > 4 else PackedStringArray(["1", "1"])
	_k = int(pick[0])
	_of = int(pick[1])
	for part in a[3].split("-", false):
		_real = false
		await _open(StringName(a[1]), StringName(a[2]), int(part.substr(1)))
		_m = Meter.new(self, _main, _e, _p, _out)
		match part[0]:
			"m": await _moves()
			"f": await _frenzy()
			"p": await _pilsal()
			"t": await _thrice()
			"r": await _fight(int(part.substr(1)))
		print("[class] %s %s" % [part, ", ".join(_m.classes.keys())])
		await _close(_main)
	print("[read] done")
	Meter.count_here(_out)
	quit()


func _begin(id: String) -> void:
	_dir = id
	_winds.clear()
	_hits.clear()
	_strikes.clear()
	_serial = _e.attack.windup_serial
	_struck = _e.attack.strikes
	_n = 0
	_m.begin(id.get_file())


func _end(id: String, tag: String) -> void:
	print("[film] %s|%d|%s|%d|예고 %s|침 %s|맞음 %s" % [id, _mode, tag, _n, " ".join(_winds), " ".join(_strikes), " ".join(_hits)])
	_n = -1
	_m.end("%d|%s" % [_mode, tag])


func _step() -> void:
	if is_instance_valid(_p):
		_p.health.current = _p.health.max
	if is_instance_valid(_e) and not _real:
		_hold_boss()
	if not _real:
		for x in get_nodes_in_group(Enemy.GROUP):
			var o := x as Enemy
			if o != _e and not _own.has(o.data) and not _own.any(func(d: EnemyData) -> bool: return d.id == o.data.id) and not _is_target(o):
				o.queue_free()
	if _n >= 0 and is_instance_valid(_e):
		if _e.attack.windup_serial != _serial:
			_serial = _e.attack.windup_serial
			_winds.append("%d:%s:%.2f" % [_n, _name(_e.attack.data), _e.attack._windup_total])
		if _e.attack.strikes != _struck:
			_struck = _e.attack.strikes
			_strikes.append(_n)
	await process_frame
	if _n >= 0:
		_m.shoot()
		_n += 1


func _chase_clip() -> void:
	pass  # 피해 없음


func _wind_clip() -> void:
	pass


func _tide_clip() -> void:
	pass


## 답을 아는 손(푼 것)은 재지 않는다.
func _pilsal() -> void:
	_free_fight = true
	_tide_on = true
	var ad := BossPilsalAnswer.data_of(_e)
	var c := _p.get_node("SkillCaster") as SkillCaster
	if ad and not ad.big_first:
		await _into_frenzy(_main, _e, _p)
	for take in [["fail", 0], ["small", 1]]:
		if take[0] != "fail" and ad == null:
			continue
		_nth = ad.big_count if int(take[1]) == 1 else 0
		var id := "p%d_%s" % [_mode, take[0]]
		_place(220.0)
		_was_armed = false
		_dir = id
		_n = -1
		var r: Dictionary = await _one(_main, _e, _p, c, "stroll")
		if _n < 0:
			print("[film] %s|못 찍음" % id)
			continue
		_p.set_move_input(Vector2.ZERO)
		for i in 70:
			_e.attack.hold(0.3)
			await _step()
		_end(id, "필살 %s|%s|%s" % [take[0], BossBigBeat.of(_e).data.label, r])


func _frame(armed: bool) -> void:
	if armed and not _was_armed:
		_begin(_dir)
	_was_armed = armed
	await _step()


## 진짜 판: 대장을 게임 길 그대로 두고 (붙잡지 않음, 자료 손대지 않음), 영웅은 때리지 않고 서성인다. 졸병·호위도 그대로.
func _fight(_mode_now: int) -> void:
	_real = true
	_stg.chase = _chase
	_place(200.0)
	_begin("r%d_real" % _mode)
	for i in 60 * 40:
		_p.set_move_input(Vector2(1.0 if i % 240 < 30 else (-1.0 if i % 240 in range(120, 150) else 0.0), 0.0))
		if paused and _main.call("is_choosing"):
			(_main.get("seal_choice") as SealChoice).pick(0)
		await _step()
	_p.set_move_input(Vector2.ZERO)
	_end("r%d_real" % _mode, "진짜 판")


## 도구 확인: 꼴이 다른 기술 몇 가지를 한 장면에서 세 번 이어 쓴다 (다시 쓰는 그림을 빼먹는지).
func _thrice() -> void:
	var kinds := {}
	var a := _e.attack
	for d: EnemyAttackData in _all():
		var again := int(kinds.get(d.kind, 0))
		if again >= (2 if d.kind == EnemyAttackData.Kind.SLAM else 1) or kinds.size() > 4:
			continue
		kinds[d.kind] = again + 1
		var id := "t%d_%d%d" % [_mode, d.kind, again]
		for i in 200:
			if a.state == READY and not a.is_chaining() and not _e.is_stunned():
				break
			await _step()
		_place(_reach(d))
		for i in 40:
			await _step()
		_begin(id)
		var done := 0
		for turn in 3:
			_place(_reach(d))
			for i in 30:
				await _step()
			a.first_use.clear()
			a._chained = false
			var ok := false
			for i in 90:
				a.last_kind = -1
				if AttackSwap.to(a, d) and a.begin_windup(_e.global_position, _p):
					EnemyActions.on_windup(_e)
					ok = true
					break
				await _step()
			for i in LONGEST:
				if not ok or (a.state == READY and not a.is_chaining()):
					break
				await _step()
			done += int(ok)
		for i in TAIL:
			await _step()
		_end(id, "세 번|%s %d" % [_name(d), done])
