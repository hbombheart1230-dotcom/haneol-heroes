extends SceneTree
## 붓 획 그어짐(가)·칼끝 먹 띠(나)·먹 튀김+일렁임(라) 전/후 비교 (12-16): 영웅 둘레 앞쪽에 멈춘 적, 기술 하나를 쓰고
## 쓴 순간부터 STEP 프레임마다 영웅 둘레를 잘라 찍는다 (움짤용). 전/후는 따로 실행 (나는 판 시작에 붙으므로).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/stroke_blade_board.gd -- <out> <hero> <TAP|DASH|CHARGE|COUNTER|BASIC> <now|after|A|B|D 조합, O = 세종 20.10 글자> [vfx_level=6] [적 수=4] [거리=200]
## 무대 바꾸기: 환경 변수 HH_SB_STAGE=<stage id> (정음진 어두운 바닥 판, 12-17).
## 결과: <out>/<hero>_<slot>_<안>_<nnn>.png, 줄: SBDRAW <hero> <slot> <안> draws_avg <n> draws_max <n> frames <n> trail_pts_max <n> width_max_px <띠 폭 최대, 세계 px>

## 영웅마다 무대, 기술마다 잘라 볼 앞쪽 거리·찍는 초.
const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433",
	"shin_saimdang": &"chochungdo"}
const SKILLS := {"TAP": {"ahead": 120.0, "secs": 0.9}, "DASH": {"ahead": 120.0, "secs": 0.9},
	"CHARGE": {"ahead": 60.0, "secs": 1.6}, "COUNTER": {"ahead": 100.0, "secs": 1.2},
	"BASIC": {"ahead": 100.0, "secs": 1.4}}  # 기술 없이 평타만 (사임당 붓끝 띠, 12-16)
## 세종 (12-16 붓 연출): 기술마다 찍는 초. 정음진은 스물여덟 자(갈래 간판)를 켜고 고리를 1.5초로 줄여 끝마무리까지 담는다.
const SEJONG := {"TAP": {"ahead": 200.0, "secs": 2.8}, "DASH": {"ahead": 200.0, "secs": 1.4},
	"CHARGE": {"ahead": 200.0, "secs": 2.2}, "COUNTER": {"ahead": 120.0, "secs": 1.8}}
const STEP := 2
const CROP := 760

var main: Node
var player: Player
var caster: SkillCaster


var yi_gate: FxLookGate


func _initialize() -> void:
	if OS.has_environment("HH_YI_FRESH"):  # 스위치 '순신 효과' (12-17 칼끝 물마루 전/후): 1 = 새로, 0 = 지금
		yi_gate = load("res://data/feel/yi_fx_gate.tres") as FxLookGate  # 붙잡아 둔다 (안 붙잡으면 풀렸다가 다시 읽혀 기본값)
		yi_gate.fresh = OS.get_environment("HH_YI_FRESH") == "1"
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var hero := StringName(a[1])
	var skill: String = a[2]
	var tag: String = a[3]
	var level := int(a[4]) if a.size() > 4 else 6
	var n := int(a[5]) if a.size() > 5 else 4
	var dist := float(a[6]) if a.size() > 6 else 200.0
	var all := tag == "after"
	StrokeReveal.enabled = all or tag.contains("A")
	BladeTrailFx.enabled = all or tag.contains("B")
	ImpactExtras.enabled = all or tag.contains("D")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	SkillGrowthData.top_open = true
	var stage_id: StringName = StringName(OS.get_environment("HH_SB_STAGE")) if OS.has_environment("HH_SB_STAGE") else STAGES.get(String(hero), &"hansan_1592")
	main = await ShotStage.open(self, stage_id, hero)
	for i in 200:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	if player.hero == null or player.hero.id != hero:  # 같은 user:// 설정을 다른 세션의 판이 동시에 쓰면 다른 영웅이 뜬다 (12-16) — 다시 돌릴 것
		print("SBWRONG want %s got %s" % [hero, player.hero.id if player.hero else &"-"])
		quit(3)
		return
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	spawner.active = false
	var aa := player.get_node_or_null("AutoAttack")
	if aa and skill != "BASIC":
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var st: StageTheme = load("res://data/stages/%s.tres" % stage_id)
	var ed: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	seed(7)
	VfxRng.seed_for_test(7)
	for i in n:
		var e := spawner.spawn_at(ed, player.global_position + Vector2.from_angle(lerpf(-2.3, -0.84, (i + 0.5) / n)) * dist)
		if e:  # 앞쪽 부채에만, 멈춘 채 (예고·밀려남 없이 그림만 비교)
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
			e.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 60:
		await process_frame
	var cfg: Dictionary = SEJONG[skill] if hero == &"sejong" and SEJONG.has(skill) else SKILLS[skill]
	player.facing = Vector2.UP
	var world_at := player.global_position + Vector2.UP * float(cfg["ahead"])
	if skill != "BASIC":  # BASIC = 기술 없이 평타만 (사임당)
		var slot: SkillCaster.Slot = SkillCaster.Slot[skill]
		var def := caster.def_of(slot)
		def.vfx_level = level
		if def is JeongeumSkill:
			(def as JeongeumSkill).burst_glyphs = 28
			(def as JeongeumSkill).duration = 1.5
			var sw := (def as JeongeumSkill).stroke_write
			if tag.contains("O") and sw:  # 20.10 글자 모습 (한지 물칠 없음, 획 0.12) — 정음진 읽힘 전/후 (12-17)
				sw.wash.a = 0.0
				sw.thick = 0.12
			if tag.contains("T"):  # 20.9 모습: 12-15 청록 (d69d6036·3e9a3217·3b4c86b9 값 그대로, 모양은 같다)
				_teal(def as JeongeumSkill)
		caster.aim.active = true
		caster.aim.dir = Vector2.UP
		caster.reset_cooldown(slot)
		caster.cast(slot, 1.0)
	var trail := player.find_child("BladeTrailFx", true, false)
	if OS.get_environment("HH_YI_CREST") == "0" and trail is BladeTrailFx and (trail as BladeTrailFx).crest:
		var bt := trail as BladeTrailFx  # 칼끝 물마루만 끈 판 (나머지 '순신 효과 새로' 그대로 — 물마루 전/후만 비교, 12-17)
		bt.crest.queue_free()
		bt.crest = null
	var frames := int(float(cfg["secs"]) * 60.0)
	var draws := 0.0
	var mx := 0
	var pts := 0
	var wmax := 0.0
	for f in frames:
		await RenderingServer.frame_post_draw
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		draws += dc
		mx = maxi(mx, dc)
		if trail:
			pts = maxi(pts, trail.call("point_count"))
			for p in trail.get("_pts"):
				wmax = maxf(wmax, (p["tip"] as Vector2).distance_to(p["base"]))
		if f % STEP == 0:
			var img := root.get_texture().get_image()
			var k := img.get_width() / root.get_visible_rect().size.x
			var at := root.get_canvas_transform() * world_at
			var r := Rect2i(Vector2i((at - Vector2.ONE * CROP * 0.5) * k), Vector2i.ONE * int(CROP * k))
			r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			img.get_region(r).save_png("%s/%s_%s_%s_%03d.png" % [out, hero, skill, tag, f])
	print("SBDRAW %s %s %s draws_avg %.1f draws_max %d frames %d trail_pts_max %d width_max_px %.1f" % [hero, skill, tag, draws / frames, mx, frames, pts, wmax])
	quit()


## 정음진 12-15 청록 값 (전/후 판 '전'용, 사용자 12-16 금빛으로 되돌림).
func _teal(j: JeongeumSkill) -> void:
	j.glyph_color = Color(0.8, 1, 0.95, 1)
	j.ring_color = Color(0.36, 0.86, 0.8, 0.4)
	for v: SkillVfxData in [j.vfx_cast, j.vfx_impact, j.vfx_hit]:
		if v:
			v.color = Color(0.45, 0.95, 0.88, 1)
			v.color_end = Color(0.9, 1, 1, 0)
	if j.vfx_cast:
		j.vfx_cast.glow_color = Color(0.55, 1, 0.92, 1)
	if j.vfx_hit:
		j.vfx_hit.hit_mark_color = Color(0.6, 1, 0.94, 0.95)
