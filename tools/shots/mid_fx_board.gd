extends SceneTree
## 중장 기술 효과 점수판 재료 (메인 12-24, fx/mid-30): 전장마다 중장 셋의 대표 기술 하나를 진짜 판에서 쓰게 하고, 맞는 순간부터 AT 틀마다 한 장.
## 영웅은 제자리에서 맞고 (무적·안 날아감), 중장은 영웅 위쪽 dist에 붙잡아 둔다. 출력: <out>/<중장 id>_<틀>.jpg + list.txt (id|이름|기술 번호·종류·이름|그리기 최대).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/mid_fx_board.gd -- <out> <전장+전장…>

const AT := [1, 4, 8, 13, 19, 27, 37, 50]
const SIDE := 460
## 전장 → [영웅, [중장, 기술 번호 (patterns 차례)] …]. 여럿이면 가장 자주 보는 것, 쏘는 중장은 바닥에 그림이 남는 것.
const PLAN := {
	"hansan_1592": ["yi_sun_sin", ["waegun_elite", 0], ["waegun_gunner_captain", 1], ["waegun_drummer", 0]],
	"myeongnyang_1597": ["yi_sun_sin", ["myeong_inferno", 0], ["myeong_shadow", 0], ["my_vice_admiral", 1]],
	"noryang_1598": ["yi_sun_sin", ["ny_flagship_captain", 0], ["noryang_ninja", 0], ["noryang_lantern", 0]],
	"manchuria_395": ["gwanggaeto", ["elite_warrior", 0], ["khitan_bow_captain", 1], ["khitan_shaman", 1]],
	"silla_relief_400": ["gwanggaeto", ["silla_spear", 1], ["silla_archer", 0], ["silla_shaman", 0]],
	"yodong_402": ["gwanggaeto", ["yodong_rider", 0], ["yodong_archer", 1], ["yodong_horn", 0]],
	"four_garrisons_1443": ["sejong", ["fg_rider", 0], ["fg_archer", 0], ["fg_clan_chief", 1], ["fg_driver", 0]],
	"gyeongbokgung_1433": ["sejong", ["jurchen_elite", 0], ["jurchen_bow_captain", 1], ["jurchen_horn", 0]],
	"tsushima_1419": ["sejong", ["tsushima_ronin", 0], ["tsushima_crossbow", 1], ["tsushima_sand", 1]],
	"chochungdo": ["shin_saimdang", ["cc_mantis", 0], ["cc_hopper_captain", 1], ["cc_beetle_drummer", 0]],
	"chochungdo2_garden": ["shin_saimdang", ["cc2_mantis", 0], ["cc2_old_frog", 1], ["cc2_toad", 1]],
	"mukpodo_garden": ["shin_saimdang", ["mk_beast", 0], ["mk_frog", 1], ["mk_mantis_chief", 1]],
}

## 어려움부터 뽑기로 나오는 비 (인자 둘째 칸이 draws): 전장 → [영웅, [적, 뽑기 자료, 그림 이름] …]
const DRAWS := {
	"silla_relief_400": ["gwanggaeto", ["silla_archer", "gwanggaeto_mid/arrow_rain", "d01_silla_arrow"], ["silla_shaman", "gwanggaeto_mid/gong_arrow_rain", "d02_silla_gong"]],
	"yodong_402": ["gwanggaeto", ["yodong_horn", "gwanggaeto_mid/horn_arrow_rain", "d03_yodong_horn"]],
	"gyeongbokgung_1433": ["sejong", ["jurchen_horn", "gyeongbok_mid/horn_rain", "d04_gyeongbok_horn"]],
	"manchuria_395": ["gwanggaeto", ["boss_general", "manchuria/arrow_rain", "d05_galohan_arrow"]],
	"four_garrisons_1443": ["sejong", ["fg_archer", "sejong_saimdang_mid/fg_rain", "d06_fg_arrow"]],
	"tsushima_1419": ["sejong", ["tsushima_crossbow", "sejong_saimdang_mid/ts_bolt_rain", "d07_ts_bolt"]],
	"chochungdo2_garden": ["shin_saimdang", ["cc2_old_frog", "sejong_saimdang_mid/c2_spear_rain", "d08_c2_spear"], ["cc2_toad", "sejong_saimdang_mid/c2_toad_rain", "d09_c2_spit"]],
	"mukpodo_garden": ["shin_saimdang", ["mk_frog", "sejong_saimdang_mid/mk_ink_rain", "d10_mk_ink"]],
}

## 뽑기로 나오는 한 바퀴 베기 (둘째 칸이 spins): 같은 꼴.
const SPINS := {
	"hansan_1592": ["yi_sun_sin", ["waegun_elite", "hansan_mid/elite_spin", "s1_katana"]],
	"tsushima_1419": ["sejong", ["tsushima_ronin", "sejong_saimdang_mid/ts_spin", "s2_rust"]],
	"chochungdo": ["shin_saimdang", ["cc_mantis", "chochung_mid/mantis_spin", "s3_sickle"]],
}

var _side := SIDE
var _out := ""
var _list := PackedStringArray()


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0] if a.size() > 0 else "user://mid_fx_board"
	DirAccess.make_dir_recursive_absolute(_out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var only := a[2].split("+") if a.size() > 2 else PackedStringArray()  # 중장 id만 (고친 것 다시 찍기)
	if a.size() > 1 and a[1] in ["draws", "spins"]:
		var book: Dictionary = DRAWS if a[1] == "draws" else SPINS
		_side = 700
		SkillGrowthData.mode = 1
		for id: String in book:
			await _stage(id, PackedStringArray(), book[id])
		FileAccess.open(_out + "/list.txt", FileAccess.WRITE).store_string("\n".join(_list))
		print("[mid-board] done %d" % _list.size())
		quit()
		return
	for id in (a[1].split("+") if a.size() > 1 else PLAN.keys()):
		await _stage(String(id), only)
	FileAccess.open(_out + "/list.txt", FileAccess.WRITE).store_string("\n".join(_list))
	print("[mid-board] done %d" % _list.size())
	quit()


func _stage(id: String, only: PackedStringArray, draws: Array = []) -> void:
	var plan: Array = draws if not draws.is_empty() else PLAN[id]
	var main: Node = await ShotStage.open(self, StringName(id), StringName(plan[0]))
	current_scene = main
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var hero := main.get_node("Player") as Player
	var aa := hero.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	hero.health.max = 99999
	hero.health.current = 99999
	var spot := hero.global_position
	for row: Array in plan.slice(1):
		if only.is_empty() or only.has(String(row[0])):
			await _mid(sp, hero, spot, String(row[0]), 0 if row[1] is String else int(row[1]), String(row[1]) if row[1] is String else "", String(row[2]) if row.size() > 2 else String(row[0]))
	main.free()
	for i in 5:
		await process_frame


func _mid(sp: EnemySpawner, hero: Player, spot: Vector2, id: String, which: int, draw: String, shot: String) -> void:
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var d := load("res://data/enemies/%s.tres" % id) as EnemyData
	var list: Array = d.patterns if not d.patterns.is_empty() else [d.attack]
	var atk := _calm(load("res://data/enemies/draw/%s.tres" % draw) as EnemyAttackData if draw != "" else list[mini(which, list.size() - 1)])
	var far := clampf(atk.trigger_range * 0.6, maxf(atk.min_range + 10.0, 95.0), 250.0)
	sp.difficulty_mode = 1 if draw != "" else sp.difficulty_mode
	var e := sp.spawn_at(d, spot + Vector2(0, -far))
	for i in 70:
		_hold(e, hero, spot, far)
		await process_frame
	e.attack.set_patterns([atk])
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	e.attack.state = EnemyAttack.State.READY
	var n := 0
	var told := false
	while n < 600:  # 예고가 시작되고 끝날 때까지
		n += 1
		_hold(e, hero, spot, far)
		if e.attack.state == EnemyAttack.State.WINDUP:
			told = true
		elif told:
			break
		else:
			e.attack.hold_left = 0.0
		await process_frame
	var most := 0
	for f in int(AT[-1]) + 1:
		hero.global_position = spot
		hero.health.current = 99999
		FxLayer.numbers_hidden = true
		await RenderingServer.frame_post_draw
		most = maxi(most, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if AT.has(f):
			_crop(hero, far).save_jpg("%s/%s_%02d.jpg" % [_out, shot, f], 0.9)
		await process_frame
	_list.append("%s|%s|%d kind %d %s|draws %d|%s" % [shot, d.display_name, which, atk.kind, atk.draw_name if atk.draw_name != "" else atk.move_name, most, "ok" if told else "NO-TELL"])
	print("[mid-board] ", _list[-1])
	e.free()
	for i in 40:
		await process_frame


func _hold(e: Enemy, hero: Player, spot: Vector2, far: float) -> void:
	hero.global_position = spot
	hero.health.current = 99999
	e.global_position = spot + Vector2(0, -far)


static func _calm(a: EnemyAttackData) -> EnemyAttackData:
	var c := a.duplicate() as EnemyAttackData
	c.hero_knock = 1
	if c.kind == EnemyAttackData.Kind.PULL:
		c.pull_distance = 0.0
	if a.follow_up:
		c.follow_up = _calm(a.follow_up)
	return c


## 영웅 조금 위를 가운데로 한 정사각.
func _crop(hero: Player, far: float) -> Image:
	var full := root.get_texture().get_image()
	var vis := root.get_visible_rect().size
	var z := hero.get_global_transform_with_canvas()
	var c := Vector2i((z.origin + Vector2(0, -far * 0.45) * z.get_scale().y) * Vector2(full.get_size()) / vis)
	var side := mini(_side, full.get_width())
	return full.get_region(Rect2i(clampi(c.x - side / 2, 0, full.get_width() - side), clampi(c.y - side / 2, 0, full.get_height() - side), side, side))
