extends SceneTree
## 순신 4단계 해일검기·반격의 그리기 호출 가르기: 낸 뒤 정해진 물리 프레임에서 장면을 완전히 얼리고(모든 노드 처리 끔),
## 노드 묶음(스크립트 이름)을 하나씩 숨겨 줄어드는 호출 수를 적는다. 느린 러너에서도 같은 순간이 찍힌다.
## godot --path . --resolution 720x1280 -s res://tools/perf/skill_draw_attr.gd [-- 적수=16]
## 줄: [attr] <슬롯> f=<물리 프레임> base=<안 쓸 때> full=<얼린 순간> again=<되돌린 뒤> | <묶음>(x<개수>)=<호출> ...

const AT_FRAMES := [10, 30, 60]
const ENEMIES := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_gunner.tres"]

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var count := int(args[0]) if args.size() > 0 else 16
	GameSettings.settings_path = OS.get_user_data_dir() + "/attr_settings.cfg"
	GameSettings.hero_stages = {}
	ShotStage.skip_menus(&"hansan_1592", &"yi_sun_sin")
	GameSettings.save_settings(GameSettings.settings_path)
	main = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	spawner.max_alive = 999
	spawner.waves.phase = WaveRunner.Phase.BOSS
	await _physics(180)
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	for slot in [SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]:
		for at in AT_FRAMES:
			_crowd(spot, count)
			await _physics(48)
			var base := _draws()
			caster.reset_cooldown(slot)
			if slot == SkillCaster.Slot.COUNTER:
				caster.on_evade()
			SkillGrowthData.top_open = true
			caster.def_of(slot).vfx_level = 9
			caster.cast(slot, 1.0)
			await _physics(at)
			await process_frame
			await _attribute(SkillCaster.Slot.keys()[slot], at, base)
			GameTime.reset()
			for c in spawner.get_children():
				if c is Enemy:
					c.queue_free()
			await _physics(120)
			ShotStage.move_hero(main, spot)
	quit()


func _attribute(tag: String, at: int, base: int) -> void:
	paused = true
	Engine.time_scale = 0.0
	var modes := {}
	for n in main.find_children("*", "Node", true, false):
		modes[n] = n.process_mode
		n.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(4)
	var full := _draws()
	var groups := {}
	for n in main.find_children("*", "", true, false):
		if (n is CanvasItem or n is CanvasLayer) and n.visible:
			var k := _key(n)
			if not groups.has(k):
				groups[k] = []
			groups[k].append(n)
	var gains: Array = []
	for k in groups:
		for n in groups[k]:
			n.visible = false
		await _frames(2)
		var gain := full - _draws()
		for n in groups[k]:
			n.visible = true
		if gain >= 3:
			gains.append([gain, "%s(x%d)" % [k, groups[k].size()]])
	await _frames(2)
	gains.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("[attr] %s f=%d base=%d full=%d again=%d | %s" % [tag, at, base, full, _draws(),
		" ".join(gains.map(func(g: Array) -> String: return "%s=%d" % [g[1], g[0]]))])
	for n in modes:
		if is_instance_valid(n):
			n.process_mode = modes[n]
	Engine.time_scale = 1.0
	paused = false


func _key(n: Node) -> String:
	var sc: Script = n.get_script()
	if sc:
		var g := String(sc.get_global_name())
		return g if g != "" else sc.resource_path.get_file()
	var p := n.get_parent()
	var ps: Script = p.get_script() if p else null
	return "%s<%s" % [n.get_class(), String(ps.get_global_name()) if ps else (String(p.name) if p else "-")]


func _crowd(spot: Vector2, count: int) -> void:
	for i in count:
		var d := load(ENEMIES[i % ENEMIES.size()]).duplicate() as EnemyData
		d.xp = 0  # 경지 오름 창이 끼지 않게
		var e := spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(TAU * i / float(count)) * (110.0 + (i % 4) * 55.0))
		e.target = null
		e.attack = null
		e.health.max = 999999
		e.health.current = 999999


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _physics(n: int) -> void:
	for i in n:
		await physics_frame
