extends SceneTree
## 몹이 많을 때 기술 한 번에 그리기 호출이 왜 뛰는지 가르기 (2026-12-02): 기술을 내고 그리기 호출이 기준보다 크게 뛴 프레임에서 트리를 멈추고,
## 노드 묶음(위쪽 자식·클래스)을 하나씩 숨기며 두 프레임 뒤 그리기 호출이 얼마나 줄어드는지 적는다 = 그 묶음이 낸 호출 수.
## godot --path . --resolution 720x1280 -s res://tools/perf/skill_draw_attr.gd -- [영웅 id들] [적 수=28] [슬롯들 TAP,DASH,CHARGE,COUNTER]
## 줄: [drawattr] <영웅> <슬롯> <기술> now=<호출> base=<호출> full=<멈춘 뒤> <묶음>=<줄어든 호출> ...

const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433", "shin_saimdang": &"chochungdo"}
const ENEMIES := ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/jurchen_soldier.tres", "res://data/enemies/waegun_gunner.tres"]
const CLASSES := ["CPUParticles2D", "GPUParticles2D", "Line2D", "Polygon2D", "Label", "Sprite2D", "AnimatedSprite2D", "MeshInstance2D", "TextureRect", "Control"]


func _initialize() -> void:
	_run()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var heroes := (a[0] if a.size() > 0 else "yi_sun_sin,gwanggaeto,sejong,shin_saimdang").split(",")
	var n := int(a[1]) if a.size() > 1 else 28
	var slots := (a[2] if a.size() > 2 else "CHARGE,COUNTER,DASH,TAP").split(",")
	for hero in heroes:
		GameSettings.settings_path = OS.get_user_data_dir() + "/attr_settings_%d.cfg" % OS.get_process_id()
		ShotStage.skip_menus(STAGES[hero], StringName(hero))
		GameSettings.save_settings()
		var main: Node = await ShotStage.open(self, STAGES[hero], StringName(hero))
		await _frames(200)
		var player := main.get_node("Player") as Player
		if player.hero.id != StringName(hero):  # 시작 흐름이 저장된 영웅 적용을 막는다 — 직접 바꾼다
			player.change_hero(main.hero_by_id(StringName(hero)))
			await _wait(0.5)
		print("[drawattr] hero 요청=%s 실제=%s settings.hero_id=%s playable=%s" % [hero, player.hero.id, GameSettings.hero_id, main.heroes.map(func(h): return "%s:%s" % [h.id, h.playable])])
		player.grant_invulnerability(99999.0)
		var caster := player.get_node("SkillCaster") as SkillCaster
		var spawner := main.get_node("EnemySpawner") as EnemySpawner
		spawner.max_alive = 999
		var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
		ShotStage.move_hero(main, spot)
		for sname in slots:
			var slot: int = SkillCaster.Slot[sname]
			_crowd(spawner, spot, n)
			await _wait(0.8)
			var base := _draws()
			caster.reset_cooldown(slot)
			if slot == SkillCaster.Slot.COUNTER:
				caster.on_evade()
			caster.cast(slot, 1.0)
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 1500:
				await process_frame
				if _draws() >= base + 120:
					break
			var now := _draws()
			paused = true
			await _frames(2)
			var full := _draws()
			var line := "[drawattr] %s %s %s now=%d base=%d full=%d |" % [hero, sname, caster.display_name(slot), now, base, full]
			for c in main.get_children():
				line += await _probe(c, "top:" + c.name, full)
				for cc in c.get_children():
					if cc.get_child_count() > 8:
						line += await _probe(cc, "sub:" + c.name + "/" + cc.name, full)
			var fxl := main.get_node_or_null("FxLayer")
			if fxl:
				for c in fxl.get_children():  # 효과 층 바로 아래: 하나씩, 그리고 그 아래를 종류·이름 묶음으로
					line += await _probe(c, "fx:" + c.name + "(" + str(c.get_child_count()) + ")", full)
					line += await _probe_groups(c, full)
			for cls in CLASSES:
				line += await _probe_class(main, cls, full)
			paused = false
			print(line)
			GameTime.reset()
			for c in spawner.get_children():
				if c is Enemy:
					c.queue_free()
			await _wait(0.5)
		main.queue_free()
		await _wait(0.5)
	quit()


func _probe(node: Node, label: String, full: int) -> String:
	if not (node is CanvasItem):
		return ""
	var ci := node as CanvasItem
	var was := ci.visible
	ci.visible = false
	await _frames(2)
	var d := _draws()
	ci.visible = was
	var gain := full - d
	return "" if gain < 4 else " %s=%d" % [label, gain]


func _group_key(n: Node) -> String:
	var sc: Script = n.get_script()
	var tag: String = String(sc.get_global_name()) if sc else ""
	return tag if tag != "" else n.get_class()


func _probe_groups(parent: Node, full: int) -> String:
	var groups := {}
	for n in parent.get_children():
		if n is CanvasItem and (n as CanvasItem).visible:
			var k := _group_key(n)
			if not groups.has(k):
				groups[k] = []
			groups[k].append(n)
	var out := ""
	for k in groups:
		var arr: Array = groups[k]
		if arr.size() < 3:
			continue
		for n in arr:
			(n as CanvasItem).visible = false
		await _frames(2)
		var d := _draws()
		for n in arr:
			(n as CanvasItem).visible = true
		var gain := full - d
		if gain >= 4:
			out += " grp:%s/%s(%d)=%d" % [parent.name, k, arr.size(), gain]
	return out


func _probe_class(main: Node, cls: String, full: int) -> String:
	var hidden: Array[CanvasItem] = []
	for nd in main.find_children("*", cls, true, false):
		var ci := nd as CanvasItem
		if ci and ci.visible:
			ci.visible = false
			hidden.append(ci)
	if hidden.is_empty():
		return ""
	await _frames(2)
	var d := _draws()
	for ci in hidden:
		ci.visible = true
	var gain := full - d
	return "" if gain < 4 else " class:%s(%d)=%d" % [cls, hidden.size(), gain]


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _crowd(spawner: EnemySpawner, spot: Vector2, n: int) -> void:
	for i in n:
		var r := 110.0 + float(i % 4) * 55.0
		var e := spawner.spawn_at(load(ENEMIES[i % ENEMIES.size()]), spot + Vector2.RIGHT.rotated(TAU * float(i) / float(n) + float(i % 3) * 0.2) * r)
		if e == null:
			continue
		e.target = null
		e.attack = null
		e.health.max = 999999
		e.health.current = 999999


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
