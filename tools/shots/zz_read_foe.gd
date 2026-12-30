extends SceneTree
const EnemyFilmPlan := preload("res://tools/shots/enemy_film_plan.gd")
const Meter := preload("res://tools/shots/zz_read_meter.gd")
var _m = null
var _level := 0
var _id := ""
## 적 공격 모음 영상 (12-30): 한 전장에 나오는 중장·정예·졸병의 공격을 하나씩. 자료를 훑어 목록을 스스로 만든다 (빠짐 없이).
## --resolution 720x1680 --fixed-fps 60 -s res://tools/shots/enemy_film.gd -- <out> <무대> <영웅> <k/n | list>
##   → <out>/clip/f_00000.jpg, items.tsv (처음 끝 친칸 꼴 이름 공격 난이도), 줄 [plan] [link] [item]

const LEVELS := ["보통부터", "어려움부터", "지옥만"]
const AWAY := Vector2(0.24, -0.97)

var dir := ""
var main: Node
var sp: EnemySpawner
var p: Player
var home := Vector2.ZERO
var ladder: SmartsLadder
var plan: Array[Dictionary] = []
var rows := PackedStringArray()
var n := 0
var rec := false
var struck := -1
var pin: Enemy
var pin_at := Vector2.ZERO


func _initialize() -> void:
	GameTime.film_ms = 0
	process_frame.connect(func() -> void:
		GameTime.film_ms = 100000 + int(Engine.get_process_frames() * 1000 / 60)
		HeroHitFlash.fake_ms = GameTime.film_ms)
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	RenderingServer.render_loop_enabled = false
	DirAccess.make_dir_recursive_absolute(dir)
	Engine.max_physics_steps_per_frame = 1
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(7)
	VfxRng.seed_for_test(7)
	main = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	current_scene = main
	for i in 260:
		await process_frame
	EnemyAttack.clock = func() -> float: return GameTime.film_ms / 1000.0
	sp = main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	p.health.max = 999999
	p.health.current = 999999
	home = p.global_position
	for k in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(k)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var none: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):
		(h as StageHazards).setup(none)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = false
	ladder = SmartsLadder.get_default()
	var maker := EnemyFilmPlan.new(self, load("res://data/stages/%s.tres" % a[1]) as StageTheme)
	if a[3] == "aim":
		await _aim()
		a[3] = "none/1/1"
	elif a[3] == "traits":
		maker.traits()
		a[3] = "all/1/1"
	else:
		maker.build()
	for i in plan.size():
		var q := plan[i]
		print("[plan] %d|%s|%s|%s|%s|%s" % [i, q.tier, q.id, q.name, q.move, LEVELS[q.mode]])
	if a[3] != "list":
		var part := a[3].split("/")  # mid+elite/k/n
		var names := {"mid": "중장", "elite": "정예", "grunt": "졸병", "brave": "무사"}
		for lv in a[4].split("-"):
			_level = int(lv)
			var pick := range(plan.size()).filter(func(i: int) -> bool: return Array(part[0].split("+")).any(func(t: String) -> bool: return String(plan[i].tier).ends_with(names[t])) and String(plan[i].how) in ["attack", "twice"] and int(plan[i].mode) <= _level)
			for j in range(pick.size() * (int(part[1]) - 1) / int(part[2]), pick.size() * int(part[1]) / int(part[2])):
				if _level == 1 and "0" in a[4].split("-") and Time.get_ticks_msec() > 1200000:
					print("[read] 시간 모자라 못 찍음 %d" % pick[j])
					continue
				await _item(pick[j], plan[pick[j]])
	var f := FileAccess.open(dir.path_join("items.tsv"), FileAccess.WRITE)
	f.store_string("\n".join(rows))
	f.close()
	print("[done] frames %d items %d" % [n, rows.size()])
	Meter.count_here(dir)
	quit()


func set_mode(m: int) -> void:
	sp.difficulty_mode = m
	sp.difficulty_level = ladder.smarts(m, RunPick.map_step(main))
	sp.boss_level = ladder.boss_smarts(m, RunPick.map_step(main))


func _item(i: int, q: Dictionary) -> void:
	await _clear()
	set_mode(_level)
	var first := n
	_m = null
	_id = "e%d_%03d" % [_level, i]
	struck = -1
	var t0 := Time.get_ticks_msec()
	match String(q.how):
		"attack":
			await _attack(q)
		"twice":
			await _attack(q)
		"trait":
			await _trait(q)
		_:
			await _scene(q)
	rec = false
	if _m:
		_m.end("%d|%s|%s|%s" % [_level, q.tier, q.move, LEVELS[q.mode]])
		_m = null
	rows.append("%d\t%d\t%d\t%s\t%s\t%s\t%s\t%s" % [first, n - 1, struck, "both" if q.how == "attack" or q.get("both", false) else "real", q.tier, q.name, q.move, LEVELS[q.mode]])
	print("[item] %d %s %s frames %d struck %s real %.1fs" % [i, q.id, q.move, n - first, struck >= 0, (Time.get_ticks_msec() - t0) / 1000.0])


func _clear() -> void:
	rec = false
	pin = null
	sp.active = false
	sp.formations.clear()
	for c in sp.get_children():
		if c is Enemy or c is SpawnWarning or c is BossStaging:
			c.queue_free()
	for i in 50:
		await _tick()
	ShotStage.move_hero(main, home)
	for i in 10:
		await _tick()


func body(d: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(d, at)
	e.health.max = 999999
	e.health.current = 999999
	return e


static func reach(q: EnemyAttackData) -> float:
	var r := 170.0
	match q.kind:
		EnemyAttackData.Kind.SHOOT:
			r = 270.0
		EnemyAttackData.Kind.CHARGE:
			r = clampf(q.length * 0.75, 180.0, 340.0)
		EnemyAttackData.Kind.THRUST:
			r = clampf(q.length * 0.6, 95.0, 280.0)
		EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.SHOCKWAVE:
			r = clampf(maxf(q.radius, q.length if q.radius <= 0.0 else 0.0) * 0.65, 100.0, 260.0)
		EnemyAttackData.Kind.PULL:
			r = 280.0
	if q.leap or q.marks != null or q.spawn_on_strike != null:
		r = 300.0
	return maxf(r, q.min_range + 30.0)


## 피하면 이어지는 줄 공격 (돌진·찌르기)은 비스듬히 두고 옆으로, 나머지는 뒤로 피한다 (적이 화면에 남게).
static func sideways(d: EnemyAttackData) -> bool:
	return d.kind == EnemyAttackData.Kind.CHARGE or d.kind == EnemyAttackData.Kind.THRUST


func _attack(q: Dictionary) -> void:
	var e := body(q.data, home + (q.get("away", AWAY) as Vector2) * 300.0)
	if e.attack:  # 자리 잡는 동안 제 공격을 먼저 시작하지 않게
		e.attack.hold(99.0)
	await _tick()
	var d := EnemyFilmPlan.find(e, q.key)
	if d == null:
		print("[fail] %s %s not on the body" % [q.id, q.move])
		return
	if d.follow_if_evaded and sideways(d):
		q["away"] = Vector2(-0.6, -0.8)
	pin = e
	pin_at = home + (q.get("away", AWAY) as Vector2) * (reach(d) + e.body_radius * 0.5)
	e.attack.hold(99.0)
	for i in 45:
		await _tick()
	var base := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	rec = true
	for i in 14:
		await _tick()
	e.attack.hold_left = 0.0
	e.attack._rest_hold = 0.0
	e.attack.set_patterns([d])
	e.attack.data = d
	e.attack.root_data = d
	e.attack.state = EnemyAttack.State.READY
	var tries := 0
	while not e.attack.begin_windup(e.global_position, p) and tries < 240:
		tries += 1
		rec = false
		await _tick()
	rec = true
	if tries >= 240:
		print("[fail] %s %s never began" % [q.id, q.move])
		return
	EnemyActions.on_windup(e)
	pin = null
	var serial := -1
	var hits := e.attack.strikes
	var dodged := {}
	for i in 900:
		var k := e.attack
		if k.windup_serial != serial:
			serial = k.windup_serial
			print("[link] %s|%s|%s kind %d windup %.2f evade %s" % [q.id, q.move, EnemyFilmPlan.label(k.data), k.data.kind, k.data.windup, k.data.follow_if_evaded])
		if k.strikes != hits:
			hits = k.strikes
			if struck < 0:
				struck = n
		if k.state == EnemyAttack.State.WINDUP and k.data.follow_up and k.data.follow_if_evaded and not dodged.has(serial) and k.strike_left() < 0.2:
			dodged[serial] = true
			p.request_dash((p.global_position - e.global_position).normalized().rotated(PI * 0.5 if sideways(k.data) else 0.0))
		if k.state == EnemyAttack.State.READY and not k.is_chaining() and i > 5:
			break
		await _tick()
	e.attack.hold(99.0)
	pin = e
	pin_at = e.global_position
	var left := 0
	var same := 0
	for i in 600:  # 흔적이 사라질 때까지 (노드 수가 처음으로 돌아오거나 0.6초 그대로, 길어도 5.5초. 바닥 장판은 걷힐 때까지)
		await _tick()
		var now := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - base)
		same = same + 1 if now == left else 0
		left = now
		if get_node_count_in_group(GroundPatch.GROUP) > 0:
			continue
		if i > 45 and (left <= 0 or same > 36 and i > 80 or i > 330):
			break
	print("[tail] %s %s left %d strikes %d" % [q.id, q.move, left, e.attack.strikes])


## 쏘는 적마다 (동작마다): 여덟 방향에서 가만히 선 영웅에게 (맞는가), 그리고 붉은 띠 밖에 선 영웅에게 (맞는가).
## 띠 = 몸 가운데에서 aim_dir, 반폭 탄 + 22 (RangedTelegraph). 탄 길이 띠에서 옆으로 벗어난 만큼 o → 띠 밖 |o|px까지 맞는다.
func _aim() -> void:
	set_mode(0)
	for f in DirAccess.get_files_at("res://data/enemies"):
		var g := f.trim_suffix(".remap")
		var d := load("res://data/enemies/" + g) as EnemyData if g.ends_with(".tres") else null
		if d == null:
			continue
		var kinds := {}
		var e0 := body(d, home + Vector2(0, -400))
		if e0.attack:
			for x: EnemyAttackData in EnemyFilmPlan.moves_of(e0):
				var y := x
				for i in 6:
					if y and y.kind == EnemyAttackData.Kind.SHOOT and y.lob == null and not kinds.has(y.anim):
						kinds[y.anim] = y
					y = y.follow_up if y else null
		e0.free()
		for k in kinds:
			await _aim_one(d, kinds[k])


func _aim_one(d: EnemyData, src: EnemyAttackData) -> void:
	var one := src.duplicate() as EnemyAttackData
	one.follow_up = null
	one.bypass_cap = true
	var tag := ("대장" if d.is_boss else EnemyFilmPlan.tier(d)) + ("·부채" if one.shot_count > 1 else "") + ("·꽂힘" if one.stick_on_miss else "") + ("·일제" if one.volley else "")
	var band := one.projectile_radius + 22.0
	var still := PackedStringArray()
	var out := PackedStringArray()
	var hits := [0, 0, 0, 0]  # 가만히 맞음·쏨, 띠 밖 맞음·쏨
	var worst := 0.0
	for way in 16:
		var side := way >= 8  # 띠 밖에 서 보기
		var at := home + Vector2.from_angle(TAU * way / 8.0) * minf(270.0, one.trigger_range * 0.8)
		var e := body(d, at)
		e.attack.hold(0.0)
		var l: Array[EnemyAttackData] = [one]
		e.attack.set_patterns(l)
		e.attack.data = one
		e.attack.root_data = one
		e.attack.state = EnemyAttack.State.READY
		pin = e
		pin_at = at
		var go := false
		for i in 120:
			await _tick()
			if e.attack.state == EnemyAttack.State.WINDUP or e.attack.begin_windup(e.global_position, p):
				go = true
				break
		if not go:
			still.append("?")
		else:
			EnemyActions.on_windup(e)
		var seen: Node = null
		var off := 0.0
		var hit := false
		var since := -1
		for i in 260:
			if not go:
				break
			await _tick()
			hit = hit or p.health.current < p.health.max
			if seen == null and since < 0:
				var best := INF
				for c in sp.get_children():
					if c is EnemyArrow and absf((c as EnemyArrow).direction.angle_to(e.attack.aim_dir)) < best:
						best = absf((c as EnemyArrow).direction.angle_to(e.attack.aim_dir))
						seen = c
				if seen:
					since = i
					var dir := (seen as EnemyArrow).direction
					off = dir.cross((seen as EnemyArrow).global_position - at)
					if side and absf(off) > 6.0:
						p.global_position = home + dir.orthogonal() * -signf(off) * (band + absf(off) * 0.5)
			if hit or since >= 0 and i - since > 35:
				break
		if go and since >= 0:
			worst = maxf(worst, absf(off))
			if side:
				if absf(off) > 6.0:
					hits[3] += 1
					hits[2] += int(hit)
					out.append(("O" if hit else "X") + "%.0f" % (absf(off) * 0.5))
			else:
				hits[1] += 1
				hits[0] += int(hit)
				still.append(("O" if hit else "X") + "%.0f" % off)
		pin = null
		for c in sp.get_children():
			if c is Enemy or c is EnemyArrow or c is SpawnWarning:
				c.queue_free()
		p.global_position = home
		for i in 45:
			await _tick()
	print("[aim] %s|%s|%s|%s|띠 반폭 %.0f|가만히 %d/%d|띠 밖 %d/%d|최대 어긋남 %.0f|%s|밖 %s" % [tag, d.id, d.display_name, one.anim, band, hits[0], hits[1], hits[2], hits[3], worst, " ".join(still), " ".join(out)])


static func _shows(a: EnemyAttackData, t: MidBossTraitData) -> bool:
	if t == null:
		return false
	var x := a
	for i in 6:
		if x == null:
			return false
		if t.follow_up and TraitLink.is_link(x) or t.hit_slow < 1.0 and x.hit_slow == t.hit_slow:
			return true
		x = x.follow_up
	return false


## 중장에게 붙는 버릇 하나: 게임이 낳는 길(spawn_elite)로 그 버릇만 붙여 제 뜻대로 싸우게 둔다.
func _trait(q: Dictionary) -> void:
	var t: MidBossTraitData = q.has
	var d: EnemyData = q.many[0]
	MidBossTraitPool.get_default().link_chance = 1.0  # 고리는 뽑기(0.34)라 영상에서는 늘
	TraitLink.reset()
	sp.mid_traits = null
	if t:
		var one: Array[MidBossTraitData] = [t]
		sp.mid_traits = MidBossTraits.new(MidBossTraitPool.get_default(), 1, 1)
		sp.mid_traits._picked[d.id] = one
	sp.active = true
	var e := sp.spawn_elite(home + Vector2(20, -300), d)
	e.health.max = 999999
	e.health.current = 999999
	e.attack.hold(3.4)
	for i in 200:  # 소개 카드가 지나갈 때까지
		await _tick()
	var own := EnemyFilmPlan.moves_of(e).filter(func(x: EnemyAttackData) -> bool: return _shows(x, t))
	if t and (t.follow_up or t.hit_slow < 1.0):  # 그 버릇이 붙은 공격만 되풀이
		if own.is_empty():
			print("[fail] %s on no move" % q.name)
		else:
			var l: Array[EnemyAttackData] = []
			l.assign(own)
			e.attack.set_patterns(l)
			e.attack.root_data = l[0]
	for i in range(1, q.many.size()):
		body(q.many[i], home + Vector2.from_angle(-PI * 0.5 + (i - q.many.size() * 0.5) * 0.55) * (260.0 + 50.0 * (i % 2)))
	var hero := p.get_node("AutoAttack")
	if q.get("hit", false):
		hero.process_mode = Node.PROCESS_MODE_INHERIT
	rec = true
	var hurt := -999
	var linked := -1
	var calls := sp.get_child_count()
	for i in int(float(q.secs) * 60.0):
		p.set_move_input(Vector2(1.0 if (hurt / 60) % 2 == 0 else -1.0, 0.0) if q.get("walk", false) and i - hurt < 75 else Vector2.ZERO)
		await _tick()
		if not is_instance_valid(e):
			print("[fail] %s gone" % q.move)
			break
		if p.health.current < p.health.max and i - hurt > 80:
			hurt = i
			if struck < 0:
				struck = n - 1
			print("[hurt] %s at %.2f speed %.0f" % [q.move, i / 60.0, p.velocity.length()])
		if q.get("walk", false) and i - hurt in [5, 20, 40, 60]:
			print("[walk] %d after hit: slowed %s" % [i - hurt, p.slowed_below(0.9)])
		if sp.get_child_count() > calls + 1:
			print("[call] %s at %.2f nodes %d" % [q.move, i / 60.0, sp.get_child_count()])
		calls = sp.get_child_count()
		if i % 60 == 0 and e.poise and q.get("hit", false):
			print("[poise] %s %.1f gauge %.1f of %.1f armor %.1f of %.1f" % [q.name, i / 60.0, e.poise.gauge, e.poise.gauge_max, e.poise.armor, e.poise.armor_max])
		if e.attack.data and TraitLink.is_link(e.attack.data) and linked < 0:
			linked = i
			struck = -1
			print("[link] %s %s at %.2f" % [q.move, EnemyFilmPlan.film_kind(e.attack.data), i / 60.0])
		if linked >= 0 and i - linked > 170:
			break
	if t and t.follow_up and linked < 0:
		print("[fail] %s never followed" % q.move)
	rec = false
	if is_instance_valid(e):
		e.queue_free()
	for i in 60:  # 칼자국이 다 사라진 뒤에 끈다
		await _tick()
	hero.process_mode = Node.PROCESS_MODE_DISABLED
	p.set_move_input(Vector2.ZERO)
	sp.mid_traits = null


## 여럿이 함께: how = group(중장 무리) · mob(물결 졸병) · form(대형) · trick(북·함성·분신처럼 제 재주가 있는 적 + 졸병)
func _scene(q: Dictionary) -> void:
	p.set_move_input(Vector2.ZERO)
	sp.active = true
	var many: Array = q.many
	var secs := float(q.secs)
	if q.how == "form":
		rec = true
		var b := FormationSpawn.spawn(sp, q.form)
		print("[scene] form %s %s" % [q.id, b != null])
	else:
		for i in many.size():
			var ang := -PI * 0.5 + (i - (many.size() - 1) * 0.5) * (0.75 if q.how == "group" else TAU * 0.6 / maxf(many.size(), 1.0))
			var e: Enemy
			var far := 300.0 if q.how == "group" or i == 0 else 230.0 + 60.0 * (i % 3)
			if q.how == "group":
				e = sp.spawn_elite(home + Vector2.from_angle(ang) * far, many[i])
				e.health.max = 999999
				e.health.current = 999999
			else:
				e = body(many[i], home + Vector2.from_angle(ang) * far)
		for i in 70 if q.how == "group" else 10:
			await _tick()
		rec = true
	var pairs := FoePairs.of(sp)
	if pairs:
		pairs.calm = false
	var was := false
	var live_from := -1
	for i in int(secs * 60.0):
		if q.how == "trick" and i % 150 == 100:
			p.request_dash(Vector2.LEFT if i % 300 < 150 else Vector2.RIGHT)
		if pairs and pairs.live() != was:
			was = pairs.live()
			print("[pair] %s at %d" % [was, n])
			if was and live_from < 0:
				live_from = n
			elif not was and live_from >= 0 and q.how == "group" and i > 600:
				break
		if struck < 0 and i == int(secs * 25.0):
			struck = n
		await _tick()
	if live_from >= 0:
		struck = live_from + 60


func _tick() -> void:
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	p.health.max = 100
	p.health.current = 100
	if rec and _m == null and pin and is_instance_valid(pin):
		_m = Meter.new(self, main, pin, p, dir)
		_m.begin(_id)
	if pin and is_instance_valid(pin):
		pin.global_position = pin_at
		pin.velocity = Vector2.ZERO
	await process_frame
	if rec:
		if _m and is_instance_valid(_m.e):
			_m.shoot()
		n += 1
