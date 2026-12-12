extends SceneTree
## 적장 공격 동작 점검 (12-13 사용자 '적장 칼질이 하나도 안 보임'): 정예·중장·우두머리의 공격마다
## 그림 경로를 EnemySprite.update / EnemySprite3D.sync와 같은 규칙으로 따라가 무엇이 보이는지 적는다 (게임은 돌리지 않음).
## godot --headless --path . -s res://tools/live3d/commander_anim_audit.gd -- [적 id ...]
## 결과 줄: AUD <적> <공격 이름> kind=.. anim=.. sheet=칸/fps/loop 3d=<키> path=<경로> wind=.. swing=..
##   path: strike_i (3D 치켜들기·휘두름) · times (3D 칸 시각) · loop (되풀이 동작 = 걷기 등) · FROZEN0 (3D 동작이 첫 칸에 멈춤)
##         · MISSING→idle (3D에 그 키가 없어 서 있기) · baked (구운 칸)

const ENEMY_DIR := "res://data/enemies/"


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	var ids: Array = []
	for f in DirAccess.get_files_at(ENEMY_DIR):
		if not f.ends_with(".tres"):
			continue
		var id := f.get_basename()
		if only.is_empty() or only.has(id):
			ids.append(id)
	ids.sort()
	for id in ids:
		var d := load(ENEMY_DIR + id + ".tres") as EnemyData
		if d == null or d.sprite_sheet == null:
			continue
		var tier := _tier(d)
		if tier == "" and only.is_empty():
			continue
		var live_path := "res://data/live3d/%s.tres" % d.id
		var live: Live3DHeroData = load(live_path) if ResourceLoader.exists(live_path) else null
		print("ENEMY %s tier=%s sheet=%s live=%s scale=%.2f" % [id, tier, d.sprite_sheet.resource_path.get_file(),
			"yes" if live else "no", d.sprite_scale])
		var seen := {}
		var list: Array = []
		if d.attack:
			list.append(d.attack)
		list.append_array(d.patterns)
		while not list.is_empty():
			var a := list.pop_front() as EnemyAttackData
			if a == null or seen.has(a):
				continue
			seen[a] = true
			print(_line(id, d, live, a))
			if a.follow_up:
				list.append(a.follow_up)
	quit()


func _tier(d: EnemyData) -> String:
	if d.is_boss:
		return "boss"
	if d.boss_feel != null:
		return "mid"
	if d.is_elite:
		return "elite"
	return ""


func _line(id: String, d: EnemyData, live: Live3DHeroData, a: EnemyAttackData) -> String:
	var sheet := d.sprite_sheet
	var anim := String(a.anim)
	if not sheet.has_anim(anim):
		anim = "attack" if sheet.has_anim("attack") else "idle"
	var loop := sheet.is_loop(anim)
	var info := "%d/%.1f/%s" % [sheet.frame_count(anim), sheet.fps[sheet.anim_names.find(anim)] if sheet.anim_names.has(anim) else 0.0,
		"loop" if loop else "once"]
	var key := anim
	var path := "baked"
	var swing := ""
	if live:
		if a.live_anim != &"" and not live.clip(String(a.live_anim)).is_empty():
			key = String(a.live_anim)
		var c := live.clip(key)
		if c.is_empty():
			path = "MISSING→idle"
		elif not loop and c.has("strike_i"):
			path = "strike_i"
			var t: Array = c["times"]
			var s := int(c["strike_i"])
			swing = "top→hit %.2fs" % (float(t[s]) - float(t[s - 1]))
		elif not loop and c.has("times"):
			path = "times"
			var t2: Array = c["times"]
			var s2 := clampi(sheet.strike_frame(anim), 0, t2.size() - 1)
			swing = "clip %.2f→%.2f (strike_frame %d of %d times)" % [float(t2[0]), float(t2[s2]), s2, t2.size()]
		elif loop or bool(c.get("loop", false)):
			path = "loop:" + String(c.get("file", "")).get_file().get_basename()
		else:
			path = "FROZEN0:" + String(c.get("file", "")).get_file().get_basename()
		if not path.begins_with("MISSING") and not path.begins_with("loop") and not path.begins_with("FROZEN"):
			path += ":" + String(c.get("file", "")).get_file().get_basename()
	return "AUD %s %s kind=%s anim=%s sheet=%s 3d=%s path=%s wind=%.2f late=%.2f rec=%.2f %s" % [id,
		a.resource_path.get_file().get_basename() if a.resource_path != "" and not a.resource_path.contains("::") else String(a.resource_name),
		EnemyAttackData.Kind.keys()[a.kind], a.anim, info, key, path, a.windup, a.late_hold, a.recovery, swing]
