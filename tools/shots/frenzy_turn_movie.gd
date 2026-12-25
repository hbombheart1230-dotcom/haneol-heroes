extends "res://tools/shots/boss_fight_movie.gd"
## 광폭 전 → 외침 → 광폭 뒤를 끊지 않고 담는 싸움 영상 (12-23 광폭 기운 시안). 봇이 싸우고, 2.5초 뒤 대장 체력을 문턱 아래로 내린다.
## HH_TURN_STAGE·HH_TURN_HERO, HH_AURA=none (기운 끔), HH_TURN_BOSS=<적 id> (전장은 그대로 두고 대장만 바꿈: 밝은 전장 보기), HH_AURA_THIN=1 (가벼운 길), HH_AP_RUSH=1, HH_TURN_W=<영상 너비, 비면 360>.
## → <출력>/turn/f_*.png + times.txt, [turn-movie] 줄에 광폭 시작·외침 끝 낱장 번호.

const PRE := 150
const AFTER := 330
const LIMIT := 1300

var _sets: Array = []
var _stage_res: Resource
var _lit := -1
var _calm := -1


func plan() -> Dictionary:
	var d: Dictionary = super()
	d["stage"] = OS.get_environment("HH_TURN_STAGE")
	d["hero"] = OS.get_environment("HH_TURN_HERO")
	return d


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_cmdline_user_args()[0] + "/turn")
	var who := OS.get_environment("HH_TURN_BOSS")
	if who != "":
		_stage_res = load("res://data/stages/%s.tres" % OS.get_environment("HH_TURN_STAGE"))
		_stage_res.set("boss", load("res://data/enemies/%s.tres" % who))
	var how := OS.get_environment("HH_AURA")
	for f in ["waki_wind", "soda_powder"]:
		var s: Resource = load("res://data/vfx/element/%s.tres" % f)
		_sets.append(s)
		if how == "none":
			s.set("frenzy", null)
	if OS.get_environment("HH_AURA_THIN") == "1":
		ProjectSettings.set_setting(FrenzyAuraFx.SWITCH, 1)
	super()


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	if _boss == null or not is_instance_valid(_boss):
		return
	if _mode == "pre":
		_start("turn")
	if _mode != "turn":
		return
	var hp := _boss.health
	if _lit < 0:
		hp.current = maxi(hp.current, int(hp.max * 0.62))
		if _n >= PRE and not BossBigBeat.active(_boss):
			hp.current = int(hp.max * 0.1)
			hp.damage(1)
			_lit = _n if BossFrenzy.on(_boss) else -1
	else:
		hp.current = maxi(hp.current, int(hp.max * 0.3))
		if _calm < 0 and _n > _lit + 60 and not BossFrenzyRoar.roaring(_boss) and not _boss.has_meta(BossFrenzy.PENDING):
			_calm = _n


func _grab() -> void:
	if _mode != "turn" or (_lit < 0 and _n >= PRE):  # 필살이 끝나길 기다리는 동안은 안 담는다 (죽림공)
		return
	var n := _n
	_n += 1
	var img := root.get_texture().get_image()
	if n % 60 == 30:
		img.save_png("%s/z_turn_%04d.png" % [_out, n])
	var w := int(OS.get_environment("HH_TURN_W")) if OS.get_environment("HH_TURN_W") != "" else 360
	img.resize(w, w * 16 / 9, Image.INTERPOLATE_BILINEAR)
	img.save_png("%s/turn/f_%04d.png" % [_out, n])
	var at := _boss.get_global_transform_with_canvas().origin if is_instance_valid(_boss) else Vector2(-1, -1)
	_lines.append("%d %d %d %d %d %d %d" % [n * 1000 / 60, _boss.attack.state if is_instance_valid(_boss) and _boss.attack else -1,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), at.x, at.y, int(is_instance_valid(_boss) and FrenzyAuraFx.guarded(_boss))])
	if (_calm < 0 or _n < _calm + AFTER) and _n < LIMIT:
		return
	var f := FileAccess.open("%s/turn/times.txt" % _out, FileAccess.WRITE)
	f.store_string("\n".join(_lines))
	f.close()
	print("[turn-movie] %s aura %s frames %d frenzy %d calm %d" % [_boss.data.id if is_instance_valid(_boss) else &"-", OS.get_environment("HH_AURA"), _n, _lit, _calm])
	_mode = "done"
	BossSim.reset_globals()
	quit()
