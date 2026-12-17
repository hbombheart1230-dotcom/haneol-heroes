extends SceneTree
func _dump(path: String) -> void:
	var d := load(path) as EnemyData
	if d == null:
		print("[cmp] MISSING ", path); return
	var atks: Array = []
	if d.attack: atks.append(d.attack)
	for p in d.patterns: atks.append(p)
	for a: EnemyAttackData in atks:
		if a == null: continue
		print("[cmp] %s kind=%d windup=%.3f trig=%.1f cd=%.2f rec=%.2f r=%.1f len=%.1f dmg=%d" % [path.get_file(), a.kind, a.windup, a.trigger_range, a.cooldown, a.recovery, a.radius, a.length, a.damage])
func _init() -> void:
	for p in ["res://data/enemies/waegun_soldier.tres", "res://data/enemies/waegun_heavy.tres", "res://data/enemies/waegun_volley.tres", "res://data/enemies/waegun_commander.tres", "res://data/enemies/waegun_elite.tres"]:
		_dump(p)
	var ts := TellShowData.get_default()
	print("[cmp] tell_show ", ts.resource_path, " ", inst_to_dict(ts) if false else "")
	for prop in ts.get_property_list():
		if prop.usage & PROPERTY_USAGE_STORAGE and prop.name != "script":
			print("[cmp] ts.", prop.name, "=", ts.get(prop.name))
	var ai := Enemy.ai_data()
	for prop in ai.get_property_list():
		if prop.usage & PROPERTY_USAGE_STORAGE and prop.name != "script" and (prop.type == TYPE_FLOAT or prop.type == TYPE_INT or prop.type == TYPE_BOOL):
			print("[cmp] ai.", prop.name, "=", ai.get(prop.name))
	quit()
