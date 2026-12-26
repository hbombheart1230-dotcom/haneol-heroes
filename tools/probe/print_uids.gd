extends SceneTree
func _init() -> void:
	for p: String in ["scripts/data/yi_braid_data", "scripts/heroes/yi_sun_sin/yi_dragon_braid", "tests/test_dragon_braid", "tools/shots/braid_clip", "tools/probe/braid_cost", "scripts/heroes/yi_sun_sin/yi_bite_crest"]:
		print("[uid] %s.gd.uid %s" % [p, FileAccess.get_file_as_string("res://%s.gd.uid" % p).strip_edges()])
	quit(0)
