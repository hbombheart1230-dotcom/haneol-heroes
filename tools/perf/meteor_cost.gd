extends SceneTree
## 세종 유성만 되풀이하는 짧은 장면 (사용자 12-23 '유성이 좀 끊긴다'): 틀마다 그리기 호출·삼각형·스크립트 시간을 재서
## 까닭을 가른다. 패 없음 / 유성 패 전부(큰 별·거듭 별·유성우·떠도는 별) × 적 0 / 12, 그리고 칠함(BossBrush.fan)을 끈 견줌.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/perf/meteor_cost.gd -- <출력 이름> [clip|attr]
##   attr: 패 전부·적 12에서 별이 터지는 가운데(24·30틀)를 얼리고, 스크립트마다 다시 그리게만 해서 _draw 값을 가른다 ([meteor-attr]).
##   clip: 재지 않고 같은 씨로 패 없음 한 번·패 전부 한 번을 <출력 이름>/f_000.png …로 찍는다 (앞뒤 나란히 놓기).
## 줄: [meteor] <장면> <때> draws=평균/최대 prims=평균/최대 script=평균/최대ms phys=평균/최대ms (때: idle, fall, burst, after)
##   [meteor-first] 판에서 첫 유성과 그 뒤 · [meteor-stop] 멈춤 기록

const ENEMIES := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_gunner.tres"]
const CARDS := {&"meteor_dmg": 3, &"meteor_wide": 2, &"orbit_stars": 1, &"major_shower": 1}
const CASTS := 6
## 낸 뒤 틀 수로 가른 때: 떨어지는 동안(0.25초) → 별마다 터지는 동안(0.07초 × 4 + 칠함 0.24초) → 남은 여진.
const FALL := 15
const BURST := 48
const SPAN := 100
const CLIP := 80

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var spot: Vector2
var _t_phys := 0
var _t_proc := 0
var _t_draw := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://meteor"
	var clip := args.has("clip")
	GameSettings.settings_path = OS.get_user_data_dir() + "/meteor_settings_%d.cfg" % OS.get_process_id()
	GameSettings.hero_stages = {}
	seed(7)
	main = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	physics_frame.connect(func() -> void: _t_phys = Time.get_ticks_usec())
	process_frame.connect(func() -> void: _t_proc = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _t_draw = Time.get_ticks_usec())
	await _frames(200)
	spot = ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	await _frames(20)
	if clip:
		DirAccess.make_dir_recursive_absolute(out)
		await _clip(out, 0)
		_take_cards()
		await _clip(out, CLIP)
		var times := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
		for i in CLIP * 2:
			times.store_line("%d f" % roundi(i * 1000.0 / 60.0))
		times.close()
		quit()
		return
	if args.has("attr"):
		_take_cards()
		for at: int in [18, 24, 30]:
			await _attr(at)
		quit()
		return
	GameTime.tracing = true
	await _scene("패없음_적0", 0)
	await _scene("패없음_적12", 12)
	_take_cards()
	await _scene("패전부_적0", 0)
	await _scene("패전부_적12", 12)
	StrokeReveal.data().paint.erase(SejongBrush.KEY)  # 칠함 끔: 그림이 통째로 뜬다 (견줌만)
	await _scene("패전부_적12_칠함끔", 12)
	quit()


func _take_cards() -> void:
	var b := main.get("build") as RunBuild
	var pool: Array = []
	pool.append_array(b.hero.upgrade_pool.upgrades)
	pool.append_array(b.hero.major_pool.upgrades)
	pool.append(_orbit_card(b))
	for u: UpgradeDef in pool:
		if u and CARDS.has(u.id):
			for i in int(CARDS[u.id]):
				b.apply(u)
	var d := caster.def_of(SkillCaster.Slot.DASH) as MeteorSkill
	print("[meteor-cards] beats=%d radius=%.0f extra=%d orbit=%d level=%d" % [d.beats, d.radius, d.extra_stars, d.orbit_stars, d.vfx_level])


## 별 갈래 여섯 장째 간판 (떠도는 별)은 갈래 보상이라 일반 목록에 없다.
func _orbit_card(b: RunBuild) -> UpgradeDef:
	for br in b.hero.upgrade_pool.branches:
		if br.reward and br.reward.id == &"orbit_stars":
			return br.reward
	return null


func _cast() -> void:
	caster.reset_cooldown(SkillCaster.Slot.DASH)
	caster.cast(SkillCaster.Slot.DASH)


func _scene(label: String, count: int) -> void:
	_crowd(count)
	await _frames(60)
	var idle: Array = []
	for i in 30:
		idle.append(await _sample())
	_say(label, "idle", idle)
	var fall: Array = []
	var burst: Array = []
	var after: Array = []
	var tops := PackedStringArray()
	for c in CASTS:
		GameTime.trace.clear()
		_cast()
		var top := 0.0
		var line := PackedStringArray()
		for f in SPAN:
			var s: Array = await _sample()
			(fall if f < FALL else (burst if f < BURST else after)).append(s)
			top = maxf(top, s[2])
			line.append("%d/%d/%.1f/%.1f" % [s[0], s[1], s[2], s[3]])
		tops.append("%.1f" % top)
		if c == 1:  # 틀마다 (호출/삼각형/스크립트/물리)
			print("[meteor-frames] %s %s" % [label, " ".join(line)])
			print("[meteor-stop] %s %s" % [label, GameTime.trace])
		await _frames(20)
	_say(label, "fall", fall)
	_say(label, "burst", burst)
	_say(label, "after", after)
	print("[meteor-first] %s script_max_by_cast=%s" % [label, " ".join(tops)])
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	await _frames(120)
	ShotStage.move_hero(main, spot)


## 한 틀: [그리기 호출, 삼각형, 스크립트(처리 + _draw) ms, 물리 ms].
func _sample() -> Array:
	await RenderingServer.frame_post_draw
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		(_t_draw - _t_proc) / 1000.0, maxf((_t_proc - _t_phys) / 1000.0, 0.0)]


func _say(label: String, when: String, rows: Array) -> void:
	var sum := [0.0, 0.0, 0.0, 0.0]
	var top := [0.0, 0.0, 0.0, 0.0]
	for r: Array in rows:
		for i in 4:
			sum[i] += float(r[i]) / rows.size()
			top[i] = maxf(top[i], float(r[i]))
	print("[meteor] %s %s draws=%.0f/%.0f prims=%.0f/%.0f script=%.2f/%.2fms phys=%.2f/%.2fms" % [label, when,
		sum[0], top[0], sum[1], top[1], sum[2], top[2], sum[3], top[3]])


## at틀에 처리를 다 멈추고, 묶음(그리는 노드의 스크립트, 없으면 부모 스크립트)마다 8틀씩 다시 그리게 해 늘어난 스크립트 ms.
func _attr(at: int) -> void:
	_crowd(12)
	await _frames(60)
	for c in 2:
		_cast()
		await _frames(at if c == 1 else SPAN)
	var modes := {}
	for n in main.find_children("*", "Node", true, false):
		modes[n] = n.process_mode
		n.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(4)
	var groups := {}
	for n in main.find_children("*", "CanvasItem", true, false):
		if (n as CanvasItem).is_visible_in_tree():
			var k := _key(n)
			if not groups.has(k):
				groups[k] = []
			groups[k].append(n)
	var still := await _redraw_ms([])
	var gains: Array = []
	for k: String in groups:
		gains.append([await _redraw_ms(groups[k]) - still, "%s(x%d)" % [k, groups[k].size()]])
	gains.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("[meteor-attr] f=%d still=%.2f | %s" % [at, still, " ".join(gains.slice(0, 14).map(func(g: Array) -> String: return "%s=%.2f" % [g[1], g[0]]))])
	for n in modes:
		if is_instance_valid(n):
			n.process_mode = modes[n]
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	await _frames(120)
	ShotStage.move_hero(main, spot)


func _redraw_ms(list: Array) -> float:
	var sum := 0.0
	for i in 8:
		for n in list:
			(n as CanvasItem).queue_redraw()
		sum += float((await _sample())[2]) / 8.0
	return sum


func _key(n: Node) -> String:
	var sc: Script = n.get_script()
	if sc == null and n.get_parent():
		sc = n.get_parent().get_script()
		return "%s의 자식" % (sc.get_global_name() if sc else n.get_parent().name)
	return String(sc.get_global_name()) if sc and sc.get_global_name() != &"" else String(n.name)


func _clip(out: String, from: int) -> void:
	_crowd(8)
	await _frames(60)
	VfxRng.seed_for_test(11)
	seed(11)
	_cast()
	for f in CLIP:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, from + f])
	for e in spawner.get_children():
		if e is Enemy:
			e.queue_free()
	await _frames(60)
	ShotStage.move_hero(main, spot)


func _crowd(count: int) -> void:
	for i in count:
		var d := load(ENEMIES[i % ENEMIES.size()]).duplicate() as EnemyData
		d.xp = 0  # 경지 오름 창이 끼지 않게
		var e := spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(TAU * i / float(count)) * (70.0 + (i % 4) * 45.0))
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999


func _frames(n: int) -> void:
	for i in n:
		await process_frame
