extends SceneTree
## 같이 싸우는 영웅(AllyHero) ↔ 고른 영웅(Player) 설정 비교 (사용자 12-10 '불려 온 영웅이 옛날 판'): 같은 영웅을
## 한 번은 고른 영웅으로, 한 번은 불려 온 영웅으로 세우고 몸·기술·평타·그림 노드의 값을 줄마다 찍는다 (다른 줄만).
## godot --path . --resolution 330x587 -s res://tools/shots/ally_compare.gd -- <영웅 id> <주인 전장> <손님 영웅 id>

const SKIP := ["global_position", "position", "velocity", "transform", "global_transform", "rotation", "_age", "name",
	"owner", "scene_file_path", "unique_name_in_owner"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero_id := StringName(args[0]) if args.size() > 0 else &"sejong"
	var stage := StringName(args[1]) if args.size() > 1 else &"gyeongbokgung_1433"
	var guest := StringName(args[2]) if args.size() > 2 else &"yi_sun_sin"
	var main: Node = await ShotStage.open(self, stage, hero_id)
	await _wait(0.8)
	var me := main.get_node("Player") as Player
	if me.hero.id != hero_id:  # 저장된 마지막 영웅이 이긴다: Main이 하는 길로 바꾼다 (change_hero → 판 사본)
		me.change_hero(load("res://data/heroes/%s.tres" % hero_id) as HeroData)
		main._begin_build()
		await _wait(0.3)
	var mine := _dump(me)
	main.queue_free()
	await process_frame
	await process_frame
	main = await ShotStage.open(self, stage, guest)
	await _wait(0.8)
	var btn: HomeSummonButton = main.hud.summon_button if main.hud else null
	if btn and not btn._begun:
		btn.begin()
	if btn.rules.home == null:  # 새 기록이면 주인 영웅이 아직 안 열려 있을 수 있다: 비교용으로 바로 넣는다
		btn.rules.home = load("res://data/heroes/%s.tres" % hero_id) as HeroData
		btn.rules.entry = btn.rules.data.entry_for(hero_id)
		btn.offered = true
	btn.rules.charges = maxi(btn.rules.charges, 1)
	var ok := btn.summon()
	await _wait(0.5)
	var ally := btn.ally
	print("[ally-compare] summoned=%s home=%s" % [ok, btn.rules.home.id if btn.rules.home else &""])
	var theirs := _dump(ally.body) if ally and is_instance_valid(ally.body) else {}
	var keys := mine.keys()
	for k in theirs.keys():
		if not keys.has(k):
			keys.append(k)
	keys.sort()
	var n := 0
	for k in keys:
		var a: String = mine.get(k, "<없음>")
		var b: String = theirs.get(k, "<없음>")
		if a != b:
			print("DIFF %s | player=%s | ally=%s" % [k, a.left(90), b.left(90)])
			n += 1
	print("[ally-compare] %d diffs of %d keys" % [n, keys.size()])
	quit()


func _dump(p: Player) -> Dictionary:
	print("[ally-compare] dump %s %s" % [p.name, p.hero.id if p.hero else &""])
	var out := {}
	_props(out, "Player", p)
	_props(out, "Hero", p.hero)
	if p.hero and p.hero.kit:
		for slot: StringName in [&"tap", &"dash", &"charge", &"counter"]:
			_props(out, "Kit.%s" % slot, p.hero.kit.get(slot))
	if p.hero:
		_props(out, "Attack", p.hero.attack)
	for c in p.get_children():
		_props(out, "Node.%s" % c.name, c)
		for g in c.get_children():
			var gs: Script = g.get_script()
			out["Tree.%s/%s" % [c.name, gs.get_global_name() if gs and gs.get_global_name() != &"" else g.get_class()]] = g.get_class()
	return out


func _props(out: Dictionary, prefix: String, o: Object) -> void:
	if o == null:
		out[prefix] = "null"
		return
	for pr in o.get_property_list():
		if not (int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var n := String(pr["name"])
		if SKIP.has(n):
			continue
		var v: Variant = o.get(n)
		var s := ""
		if v is Resource:
			s = (v as Resource).resource_path if (v as Resource).resource_path != "" else "<%s>" % (v as Resource).get_class()
		elif v is Node:
			var sc: Script = (v as Node).get_script()
			s = "<node %s>" % (sc.get_global_name() if sc and sc.get_global_name() != &"" else (v as Node).get_class())
		elif v is Object:
			s = "<%s>" % (v as Object).get_class()
		else:
			s = var_to_str(v)
		out["%s.%s" % [prefix, n]] = s


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
