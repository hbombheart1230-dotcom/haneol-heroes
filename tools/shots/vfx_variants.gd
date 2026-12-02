extends SceneTree
## 같은 싸움 장면에서 같은 기술을 세 번 (지금 · 안 나 물빛 띠 · 안 다 띠+모양 빛+번쩍) 느리게 찍는다.
## 변형마다 잡몹을 같은 자리에 새로 두고 같은 씨앗으로 쏜다 → 게임 시각으로 칸을 맞춰 나란히 gif (tools/shots/variants_gif.py).
## godot --path . --resolution 720x1280 -s res://tools/shots/vfx_variants.gd -- <영웅 id> <칸 tap|dash|charge|counter> <vfx_level> <게임 초> <출력 폴더> [시간 배율=0.04] [날 프레임 폴더]
## 날 프레임 폴더를 주면 변형별 프레임은 거기에, 출력 폴더에는 나란히 한 장(a_sheet.png, 네 순간 × 세 변형)만 남기고
## 나란히 프레임(<출력>/cmp, gif용)을 만든다 — 클라우드 그림 검사가 이 둘만 보게.

const CROP := Rect2i(0, 0, 720, 1280)  # 화면 전체 (그림 검사: 장면 없는 효과 정지 그림 걸림)
## 영웅마다 기술 그림 파일 이름 앞머리 (data/vfx/skill/<긴>*.tres, data/vfx/stage_look/<짧은>_*.tres).
const PREFIX := {"yi_sun_sin": ["yi_sun_sin_", "yi_"], "gwanggaeto": ["gwanggaeto_", "gw_"], "sejong": ["sejong_", "sj_"],
	"shin_saimdang": ["shin_saimdang_", "sa_"]}
const TILE := Vector2i(270, 480)
const ZOOM := 440
## now = 띠 없음, b = 띠만, c = 띠+모양 빛+번쩍 (안 다), d = c + 모양 빛 아래 먹 번짐 (밝은 바닥), e = d를 더 진하고 넓게.
## 환경 HH_VV=c-d 처럼 고른다 (기본 now-b-c). 변형마다 가장 많은 그리기 호출을 VVDRAW 줄로 적는다.
var VARIANTS: PackedStringArray = ["now", "b", "c"]

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[0]
	var slot := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE,
		"counter": SkillCaster.Slot.COUNTER}[args[1]] as SkillCaster.Slot
	var level := int(args[2])
	var seconds := float(args[3])
	var out := args[4]
	var scale := float(args[5]) if args.size() > 5 else 0.04
	var raw := args[6] if args.size() > 6 else out  # 예: user://vv (클라우드 그림 검사가 날 프레임을 안 보게)
	var pair := OS.get_environment("HH_VV") == "pair"  # 한 싸움, 프레임마다 먹 번짐 층 숨김(c)·보임(d) 두 장 — 같은 순간 전후
	if pair:
		VARIANTS = ["c", "d"]
	elif OS.get_environment("HH_VV") != "":
		VARIANTS = OS.get_environment("HH_VV").split("-")
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433",
		"shin_saimdang": &"chochungdo"}[hero]
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = false
	GameSettings.save_settings()
	SkillGrowthData.top_open = true  # 9 = 4단계 (판에서는 많이 깬 영웅만 열림)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
		var p := main.get_node_or_null("Player") as Player
		if p:
			p.grant_invulnerability(9999.0)  # 느린 클라우드 러너: 기다리는 동안 죽지 않게
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	player.grant_invulnerability(9999.0)
	SkillGrowthData.top_open = true
	var rp := load("res://data/vfx/ramp/%s.tres" % hero) as VfxRamp
	var mat := Feedback.instance.decals.material as ShaderMaterial
	var home := player.global_position
	var art := _hero_art(hero)
	var times := {}
	var rim := rp.shape_rim
	var rim_scale := rp.shape_rim_scale
	var rims: Array[Node2D] = [Feedback.instance.decals._rim, Feedback.instance.decals.pieces._rim]
	for v in (["d"] if pair else VARIANTS):
		DirAccess.make_dir_recursive_absolute("%s/%s" % [raw, v])
		DirAccess.make_dir_recursive_absolute("%s/c" % raw)
		for d in art:
			d.ramp = null if v == "now" else rp
		rp.shape_glow = 0.7 if v in ["c", "d", "e"] else 0.0
		rp.shape_rim = rim if v == "d" else (0.9 if v == "e" else 0.0)  # e = 더 진하고 넓은 먹 번짐 (비교용)
		rp.shape_rim_scale = 1.3 if v == "e" else rim_scale
		mat.set_shader_parameter("ramp_flash", 0.55 if v in ["c", "d", "e"] else 0.0)
		for c in spawner.get_children():
			if c is Enemy:
				c.queue_free()
		player.global_position = home
		await physics_frame
		_ring(8)
		_ring(20, 320.0)  # 바깥 둘레 (4단계 효과가 안쪽 적을 덮어도 싸움 장면이 보이게)
		for i in 40:
			await physics_frame
		var def := caster.def_of(slot)
		def.vfx_level = level
		player.facing = Vector2.UP
		caster.aim.active = true
		caster.aim.dir = Vector2.UP
		caster.reset_cooldown(slot)
		VfxRng.seed_for_test(7)
		Engine.time_scale = scale
		caster.cast(slot, 1.0)
		var t := 0.0
		var lines: PackedStringArray = []
		var i := 0
		var peak := 0
		var peak_off := 0
		while t < seconds:
			await RenderingServer.frame_post_draw
			peak = maxi(peak, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			_save(root.get_texture().get_image(), "%s/%s/f_%03d.png" % [raw, v, i])
			if pair:  # 같은 순간을 먹 번짐 층만 숨기고 한 번 더 그린다 (게임 시각 그대로)
				for r in rims:
					r.visible = false
				RenderingServer.force_draw(true, 0.0)
				peak_off = maxi(peak_off, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
				_save(root.get_texture().get_image(), "%s/c/f_%03d.png" % [raw, i])
				for r in rims:
					r.visible = true
			lines.append("%d" % roundi(t * 1000.0))
			i += 1
			await process_frame
			t += root.get_process_delta_time()
		Engine.time_scale = 1.0
		print("VVDRAW %s %s peak=%d" % [hero, v, peak])
		FileAccess.open("%s/%s/times.txt" % [raw, v], FileAccess.WRITE).store_string("
".join(lines) + "
")
		times[v] = lines
		if pair:
			print("VVDRAW %s c peak=%d (같은 프레임, 먹 번짐 숨김)" % [hero, peak_off])
			times["c"] = lines
		for k in 120:  # 효과가 다 사라지게
			await process_frame
	if raw != out:
		_compose(raw, out, times)
	quit()


func _save(img: Image, path: String) -> void:
	var vk := img.get_width() / 720.0
	img.get_region(Rect2i(Vector2i(Vector2(CROP.position) * vk), Vector2i(Vector2(CROP.size) * vk))).save_png(path)


## 이 영웅 기술 그림 (앞머리로 모음).
func _hero_art(hero: String) -> Array[SkillVfxData]:
	var outl: Array[SkillVfxData] = []
	for pair in [["res://data/vfx/skill/", PREFIX[hero][0]], ["res://data/vfx/stage_look/", PREFIX[hero][1]]]:
		for f in DirAccess.get_files_at(pair[0]):
			var fname := f.trim_suffix(".remap")
			if fname.begins_with(pair[1]) and fname.ends_with(".tres"):
				var d := load(pair[0] + fname) as SkillVfxData
				if d:
					outl.append(d)
	return outl


## 세 변형을 게임 시각으로 맞춰 나란히: <out>/cmp/f_###.png (+times.txt, gif용) 과 <out>/a_sheet.png (네 순간).
func _compose(raw: String, out: String, times: Dictionary) -> void:
	var end := 1 << 30
	for v in VARIANTS:
		end = mini(end, int((times[v] as PackedStringArray)[-1]))
	DirAccess.make_dir_recursive_absolute(out + "/cmp")
	var lines: PackedStringArray = []
	var rows: Array[Image] = []
	var zoom: Array[Image] = []  # 영웅 둘레 원래 크기 (a_zoom.png: 세 순간 × 변형, 작은 칸에서 안 보이는 테두리 확인용)
	var i := 0
	for t in range(0, end + 1, 40):
		var img := Image.create(TILE.x * VARIANTS.size() + 8 * (VARIANTS.size() - 1), TILE.y, false, Image.FORMAT_RGB8)
		img.fill(Color(0.08, 0.08, 0.1))
		for j in VARIANTS.size():
			var v: String = VARIANTS[j]
			var ts: PackedStringArray = times[v]
			var best := 0
			for k in ts.size():
				if absi(int(ts[k]) - t) < absi(int(ts[best]) - t):
					best = k
			var f := Image.load_from_file("%s/%s/f_%03d.png" % [raw, v, best])
			if f:
				f.convert(Image.FORMAT_RGB8)
				f.resize(TILE.x, TILE.y)
				img.blit_rect(f, Rect2i(Vector2i.ZERO, TILE), Vector2i(j * (TILE.x + 8), 0))
		img.save_png("%s/cmp/f_%03d.png" % [out, i])
		if i % 4 == 2 and zoom.size() < 3:
			zoom.append(_zoom_row(raw, times, t))
		lines.append("%d" % t)
		if i % 3 == 1 and rows.size() < 4:
			rows.append(img)
		i += 1
	FileAccess.open(out + "/cmp/times.txt", FileAccess.WRITE).store_string("
".join(lines) + "
")
	if rows.is_empty():
		return
	var sheet := Image.create(rows[0].get_width(), (TILE.y + 6) * rows.size(), false, Image.FORMAT_RGB8)
	sheet.fill(Color.WHITE)
	for r in rows.size():
		sheet.blit_rect(rows[r], Rect2i(Vector2i.ZERO, rows[r].get_size()), Vector2i(0, r * (TILE.y + 6)))
	sheet.save_png(out + "/a_sheet.png")
	var zs := Image.create(zoom[0].get_width(), (ZOOM + 6) * zoom.size(), false, Image.FORMAT_RGB8)
	zs.fill(Color.WHITE)
	for r in zoom.size():
		zs.blit_rect(zoom[r], Rect2i(Vector2i.ZERO, zoom[r].get_size()), Vector2i(0, r * (ZOOM + 6)))
	zs.save_png(out + "/a_zoom.png")


## 게임 시각 t에 가장 가까운 날 프레임에서 화면 가운데 ZOOM 칸을 원래 크기로, 변형마다 나란히.
func _zoom_row(raw: String, times: Dictionary, t: int) -> Image:
	var img := Image.create(ZOOM * VARIANTS.size() + 8 * (VARIANTS.size() - 1), ZOOM, false, Image.FORMAT_RGB8)
	img.fill(Color(0.08, 0.08, 0.1))
	for j in VARIANTS.size():
		var ts: PackedStringArray = times[VARIANTS[j]]
		var best := 0
		for k in ts.size():
			if absi(int(ts[k]) - t) < absi(int(ts[best]) - t):
				best = k
		var f := Image.load_from_file("%s/%s/f_%03d.png" % [raw, VARIANTS[j], best])
		if f:
			f.convert(Image.FORMAT_RGB8)
			f.resize(720, 1280)
			img.blit_rect(f, Rect2i(Vector2i(360 - ZOOM / 2, 600 - ZOOM / 2), Vector2i(ZOOM, ZOOM)), Vector2i(j * (ZOOM + 8), 0))
	return img


## 영웅 둘레 n마리 (살아 있는 적이 n보다 적으면 채운다, 체력 넉넉히).
func _ring(n: int, radius: float = 170.0) -> void:
	var alive := 0
	for c in spawner.get_children():
		if c is Enemy and not (c as Enemy).health.is_dead():
			alive += 1
	var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in maxi(n - alive, 0):
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / n) * radius)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
