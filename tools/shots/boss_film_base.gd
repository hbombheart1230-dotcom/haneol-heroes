extends "res://tools/sim/pilsal_accident.gd"
## boss_skills_film.gd의 바탕 (12-30): 판 열기 · 대장 붙잡기 · 60틀 찍기.

const TAIL := 84
const LONGEST := 60 * 40
const READY := EnemyAttack.State.READY

var _packed: PackedScene
var _out := ""
var _main: Node
var _e: Enemy
var _p: Player
var _sp: EnemySpawner
var _stg: BossStaging
var _mode := 0
var _own: Array = []  # 기술이 세우는 것 (군기 따위): 남겨 둘 졸병 자료
var _seen_chain := {}
var _chase: BossChaseDash
var _center := Vector2.ZERO
var _n := -1  # 찍는 중이면 틀 번호
var _dir := ""
var _winds: Array = []
var _hits: Array = []
var _strikes: Array = []
var _serial := 0
var _struck := 0
var _free_fight := false  # 광폭 들기·필살: 대장을 붙잡지 않는다
var _keep_hp := true
var _was_armed := false
var _tide_on := false
var _tide := 0.0  # 거인의 조류 세기 (px/초)


func _open(stage: StringName, hero: StringName, mode: int) -> void:
	_mode = mode
	_free_fight = false
	_keep_hp = true
	GameSettings.tips_enabled = false
	DifficultyList.get_default().all_open = true
	if _packed == null:
		_packed = load("res://scenes/main.tscn")
	var first := _packed.instantiate()  # 쥐고 있는 동안 판 설정은 한 벌: 난이도를 먼저 적는다 (shield_film과 같은 길)
	first.run_config.difficulty_level = mode
	first.free()
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	var pool: BossDrawPool = st.boss.boss_feel.draw_pool
	if pool and mode > 0:  # 뽑기 기술을 다 가진 대장으로 (배율은 게임 길 그대로)
		pool.draws_by_mode = PackedInt32Array([0, 9, 9])
		pool.max_control = 9
		pool.forbidden = PackedStringArray()
	seed(11)
	_main = await ShotStage.open(self, stage, hero, 11)
	for n in _main.find_children("*", "Node", true, false):
		if n is StageHazards:  # 장치는 살려 두고 (불이 번지고 꺼짐) 새 불씨·전장 사건만 안 온다
			(n as StageHazards).running_check = func() -> bool: return false
		if n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is AllyShow:
				(n as CanvasItem).visible = false
	RenderingServer.render_loop_enabled = false
	for i in 120:
		await process_frame
	_sp = _main.get_node("EnemySpawner") as EnemySpawner
	_p = _main.get_node("Player") as Player
	(_p.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for n in _main.find_children("*", "ZoneHop", true, false):
		n.call("jump_last")
	for x in _sp.get_children():
		if x is Enemy:
			x.free()
	_sp.waves.phase = WaveRunner.Phase.BOSS
	_sp.active = true
	for c in _sp.breather.get_connections():
		_sp.breather.disconnect(c["callable"])
	_e = _sp.spawn_boss()
	_stg = BossStaging.of(_e)
	_chase = _stg.chase
	_stg.chase = null
	_center = _e.global_position
	_p.health.damaged.connect(func(_a: Node, _t: int, _b: int, _i: int, _m: float, applied: int) -> void:
		if _n >= 0 and applied > 0:
			_hits.append("%d:%d" % [_n, applied]))
	_own.clear()
	for d in _all():
		for x in _chain(d):
			if x.spawn_on_strike:
				_own.append(x.spawn_on_strike)
	ShotStage.move_hero(_main, _center + Vector2(0, 240))
	for i in 1500:  # 등장 연출 (이름 띠·확대)이 다 걷힐 때까지
		await _step()
		if i > 420 and not paused and _e.phase_invuln <= 0.0 and Engine.time_scale > 0.99 and not TellUnderUi.banner_holding():
			break
	print("[boss] %s %s mode %d(대장 %d) hp %d 영웅 hp %d 자리 %s" % [_e.data.id, _e.data.display_name, mode, _e.difficulty_mode, _e.health.max, _p.health.max, _center])


## 한 틀: 대장·졸병을 다스리고, 찍는 중이면 그림을 남긴다.
func _step() -> void:
	if is_instance_valid(_p):
		_p.health.current = _p.health.max
	if is_instance_valid(_e):
		_hold_boss()
	for x in get_nodes_in_group(Enemy.GROUP):
		var o := x as Enemy
		if o != _e and not _own.has(o.data) and not _own.any(func(d: EnemyData) -> bool: return d.id == o.data.id) and not _is_target(o):
			o.queue_free()
	if _n < 0:
		await process_frame
		return
	if is_instance_valid(_e) and _e.attack.windup_serial != _serial:
		_serial = _e.attack.windup_serial
		_winds.append("%d:%s:%.2f" % [_n, _name(_e.attack.data), _e.attack._windup_total])
	if is_instance_valid(_e) and _e.attack.strikes != _struck:
		_struck = _e.attack.strikes
		_strikes.append(_n)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/f_%04d.jpg" % [_dir, _n], 0.92)
	_n += 1


func _is_target(o: Enemy) -> bool:
	return is_instance_valid(_e) and (_e.get_meta(BossPilsalAnswer.TARGETS, []) as Array).has(o)


func _hold_boss() -> void:
	if _keep_hp:
		_e.health.current = _e.health.max if not BossFrenzy.on(_e) else roundi(_e.health.max * 0.6)
	_stg._summon_left = INF
	_e.poise.gauge = 0.0
	var g := FixedGiant.of(_e)
	if g:  # 조류는 따로 찍고, 공격을 하나씩 찍을 때는 세운다 (영웅이 예고 밖으로 밀려나 맞는 자리가 안 보임)
		_tide = maxf(_tide, g.data.current_speed)
		g.data.current_speed = _tide if _tide_on else 0.0
	if _free_fight:
		return
	var bb := BossBigBeat.of(_e)
	if bb:
		bb.left = INF
		if bb.clock:
			bb.clock.pending = false
	var w := _e.get_meta(BossFarWind.META) as BossFarWind if _e.has_meta(BossFarWind.META) else null
	if w and w.state == BossFarWind.State.WAIT:
		w.cool = 9.0
	var fs := BossFrenzySkill.of(_e)
	if fs and fs.state == BossFrenzySkill.State.WAIT:
		fs.first = false
		fs.left = 99.0
	if BossFrenzy.on(_e):
		_e.set_meta(BossFrenzyShove.META, EnemyAttack.now_sec())
	if _e.attack.state == READY and not _e.attack.is_chaining():
		_e.attack.hold(0.3)


func _name(d: EnemyAttackData) -> String:
	return d.move_name if d.move_name != "" else (d.draw_name if d.draw_name != "" else d.resource_name)


func _chain(d: EnemyAttackData) -> Array:
	var out: Array = []
	var x := d
	while x and out.size() < 9:
		out.append(x)
		x = x.follow_up
	return out


## 지금 이 대장이 가진 공격의 첫 타 모두 (목록 + 뒤 단계 목록, 이름이 같으면 하나).
func _all() -> Array:
	var out: Array = []
	var names := {}
	var lists: Array = [_e.attack.patterns]
	for ph in _e.data.phases:
		if ph:
			lists.append(ph.patterns)
	for l in lists:
		for d in l:
			if d is EnemyAttackData and not names.has(_name(d)):
				names[_name(d)] = true
				out.append(d)
	return out


func _sig(d: EnemyAttackData) -> String:
	return ">".join(_chain(d).map(func(x: EnemyAttackData) -> String: return "%s/%d/%.2f%s%s" % [_name(x), x.kind, x.windup, "피하면" if x.follow_if_evaded else "", "맞으면" if x.follow_if_hit else ""]))


func _tell(tag: String, d: EnemyAttackData) -> void:
	print("[move] %d|%s|%s|%s|예고 %s|쿨 %.2f|피해 %s" % [_mode, tag, _name(d), _sig(d), "·".join(_chain(d).map(func(x: EnemyAttackData) -> String: return "%.2f" % x.windup)), d.cooldown, "·".join(_chain(d).map(func(x: EnemyAttackData) -> String: return "%d" % _dmg(x)))])


func _dmg(x: EnemyAttackData) -> int:
	return int(_e.attack.hit_damage.call(x, _p)) if _e.attack.hit_damage.is_valid() else x.damage


## 공격이 잘 보이는 거리.
func _reach(d: EnemyAttackData) -> float:
	var r := clampf(d.trigger_range * 0.62, 150.0, 340.0)
	if d.kind == EnemyAttackData.Kind.SHOCKWAVE and d.ring_inner <= 0.0:
		r = minf(r, d.radius * 0.8)
	return maxf(r, d.min_range + 50.0) if d.min_range > 0.0 else r


## 대장은 제자리, 영웅은 그 아래 dist px (걸을 수 없는 곳이면 다른 쪽).
func _place(dist: float) -> void:
	for x in get_nodes_in_group(Enemy.GROUP):
		if x != _e:
			x.queue_free()
	_e.global_position = _center
	_e.velocity = Vector2.ZERO
	for deg: float in [0.0, 25.0, -25.0, 60.0, -60.0, 180.0]:
		var at := _center + Vector2(0, dist).rotated(deg_to_rad(deg))
		if deg == 180.0 or WalkArea.contains(_p.walk_area, at):
			ShotStage.move_hero(_main, at)
			break
	_p.velocity = Vector2.ZERO
	_p.set_move_input(Vector2.ZERO)
	_p.facing = (_center - _p.global_position).normalized()


func _begin(id: String) -> void:
	RenderingServer.render_loop_enabled = true
	_dir = "%s/%s" % [_out, id]
	DirAccess.make_dir_recursive_absolute(_dir)
	_winds.clear()
	_hits.clear()
	_strikes.clear()
	_serial = _e.attack.windup_serial
	_struck = _e.attack.strikes
	_n = 0


func _end(id: String, tag: String) -> void:
	var n := _n
	_n = -1
	RenderingServer.render_loop_enabled = false
	var rc := OS.execute("ffmpeg", ["-v", "error", "-y", "-framerate", "60", "-i", _dir + "/f_%04d.jpg", "-c:v", "libx264", "-preset", "veryfast", "-crf", "16", "-pix_fmt", "yuv420p", "%s/%s.mp4" % [_out, id]])
	if rc == 0:
		for f in DirAccess.get_files_at(_dir):
			DirAccess.remove_absolute(_dir + "/" + f)
		DirAccess.remove_absolute(_dir)
	print("[film] %s|%d|%s|%d|예고 %s|침 %s|맞음 %s|rc %d" % [id, _mode, tag, n, " ".join(_winds), " ".join(_strikes), " ".join(_hits), rc])
