extends SceneTree
## 세종 4번(성좌진) 화려한 안 시안 캡처 (wip, 합치지 않음): 실제 main(경복궁, 세종)을 띄워 적을 세운 뒤, 안마다 기존 효과 호출만으로
## 모양을 흉내 내 0.15·0.45·0.8초에 찍는다. 판정·피해 없음 — 보이는 모양만.
## godot --path . --resolution 720x1280 -s res://tools/shots/sejong4_mock.gd -- <out 폴더>

const GOLD := Color(1.0, 0.85, 0.45, 1.0)
const JAMO := "ㄱㄴㄷㄹㅁㅂㅅㅇㅈㅊㅋㅌㅍㅎㅏㅑㅓㅕㅗㅛㅜㅠㅡㅣ"

var main: Node
var fx: FxLayer
var hero: Player
var out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	out = args[0] if args.size() > 0 else OS.get_user_data_dir() + "/sejong4"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"gyeongbokgung_1433"
	GameSettings.hero_id = &"sejong"
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.save_settings(GameSettings.settings_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 300:
		await process_frame
	hero = main.get_node("Player") as Player
	hero.grant_invulnerability(999.0)
	fx = (hero.get_node("SkillCaster") as SkillCaster).fx
	(main.get_node("EnemySpawner") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	for e in root.get_tree().get_nodes_in_group(Enemy.GROUP):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED  # 적은 제자리에 세워 둔다 (모양 비교용)
	await _option("NOW", _now)
	await _option("A", _stars)
	await _option("B", _glyphs)
	await _option("C", _armillary)
	quit()


func _option(name: String, play: Callable) -> void:
	for i in 40:
		await process_frame  # 앞 안의 흔적이 지워지게
	var t0 := Time.get_ticks_msec()
	var shots := [0.15, 0.45, 0.8]
	var k := 0
	play.call(0.0)
	while k < shots.size():
		await process_frame
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		play.call(t)
		if t >= shots[k]:
			_snap("%s_%d" % [name, k])
			k += 1


var _done := {}


func _once(key: String) -> bool:
	if _done.has(key):
		return false
	_done[key] = true
	return true


## 지금 성좌진: 다 모아 (charge 1) 실제로 한 번 쏜다.
func _now(_t: float) -> void:
	if _once("NOW_cast"):
		(hero.get_node("SkillCaster") as SkillCaster).cast(SkillCaster.Slot.CHARGE, 1.0)


## A 별자리 유성우: 하늘에 별 일곱이 선으로 이어지고 (0~0.3초), 별마다 유성이 차례로 떨어져 터진 뒤 가운데 큰 별.
func _stars(t: float) -> void:
	var c := hero.global_position + Vector2(0, -260)
	var meteor := load("res://data/heroes/sejong.tres").kit.dash as MeteorSkill
	var burst := load("res://data/vfx/skill/sejong_meteor.tres") as SkillVfxData
	var pts: Array[Vector2] = []
	for i in 7:
		pts.append(c + Vector2.from_angle(TAU * i / 7.0 - PI / 2) * (300.0 if i % 2 == 0 else 200.0))
	if _once("A_lines"):
		for i in 7:
			fx.add_slash(pts[i], pts[(i + 1) % 7], 5.0, 0.9, GOLD)
			fx.add_ring(pts[i], 22.0, 0.9, Color(1, 1, 1))
		fx.add_ring(c, 380.0, 0.9, Color(GOLD, 0.25))
	for i in 7:
		var at := 0.2 + i * 0.07
		if t >= at and _once("A_fall%d" % i):
			fx.add_fall(meteor.fall_art, pts[i] + Vector2(220, -420), pts[i], 0.12, 150.0, meteor.fall_angle_deg)
		if t >= at + 0.12 and _once("A_hit%d" % i):
			Feedback.vfx_burst(burst, pts[i], Vector2.DOWN, 3, 130.0, 110.0)
	if t >= 0.75 and _once("A_big"):
		fx.add_fall(meteor.fall_art, c + Vector2(320, -620), c, 0.05, 320.0, meteor.fall_angle_deg)
		Feedback.vfx_burst(burst, c, Vector2.DOWN, 4, 230.0, 200.0)


## B 훈민정음 퍼짐: 영웅 둘레로 글자가 고리처럼 퍼져 나가다 (0~0.45초, 반경 120 → 450) 금빛으로 터짐.
func _glyphs(t: float) -> void:
	var c := hero.global_position
	var r := lerpf(120.0, 450.0, clampf(t / 0.45, 0.0, 1.0))
	var n := 24
	if _once("B_ring%d" % int(t * 20)) and t < 0.5:
		fx.add_ring(c, r, 0.12, Color(GOLD, 0.35))
		for i in n:
			var p := c + Vector2.from_angle(TAU * i / n + t) * r
			fx.add_label(p, JAMO[(i + int(t * 20)) % JAMO.length()], GOLD)
	if t >= 0.5 and _once("B_burst"):
		var burst := load("res://data/vfx/skill/sejong_jeongeum.tres") as SkillVfxData
		for i in 12:
			Feedback.vfx_burst(burst, c + Vector2.from_angle(TAU * i / 12.0) * 430.0, Vector2.ZERO, 2, 90.0, 80.0)
		fx.add_ring(c, 450.0, 0.5, Color(1, 1, 1, 0.8))


## C 혼천의: 영웅 둘레에 금빛 고리 셋(기운 고리)이 돌며 (반경 320), 고리 끝 빛줄이 한 바퀴 반 쓸고 마지막에 안으로 모여 터짐.
func _armillary(t: float) -> void:
	var c := hero.global_position
	if _once("C_rings"):
		for k in 3:
			fx.add_ring(c, 320.0 - k * 36.0, 1.0, Color(GOLD, 0.55 - k * 0.12))
	var a := t * TAU * 1.5 / 0.8
	if _once("C_sweep%d" % int(t * 30)):
		for k in 3:
			var tilt := Vector2(1.0, 0.45 + k * 0.2)
			var p1 := c + Vector2.from_angle(a + k * 2.1) * 320.0 * tilt
			var p2 := c + Vector2.from_angle(a + k * 2.1 + 0.5) * 320.0 * tilt
			fx.add_slash(p1, p2, 14.0, 0.25, GOLD)
		fx.add_slash(c, c + Vector2.from_angle(a) * 340.0, 8.0, 0.15, Color(1, 1, 1, 0.8))
	if t >= 0.72 and _once("C_end"):
		var burst := load("res://data/vfx/skill/sejong_constellation.tres") as SkillVfxData
		Feedback.vfx_burst(burst, c, Vector2.ZERO, 4, 320.0, 300.0)


func _snap(name: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("SNAP ", name)
