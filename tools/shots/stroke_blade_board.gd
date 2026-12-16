extends SceneTree
## 안 가(붓 획 그어짐, A)·나(칼끝 먹 띠, B)·다(넘김 그림, C)·라(입자·일렁임, D) 비교 (시험 12-16): 한산, 순신 둘레 적(멈춤), 기술 하나를 쓰고
## 쓴 순간부터 STEP 프레임마다 영웅 둘레를 잘라 찍는다 (움짤용). 안마다 따로 실행 (나는 판 시작에 붙으므로).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/stroke_blade_board.gd -- <out> <haeryong|kalbaram> <now|A|B|C|D|ABCD…(글자 조합)> [vfx_level=6] [적 수=4, 앞 부채] [거리=200]
## 결과: <out>/<기술>_<안>_<nnn>.png, 줄: SBDRAW <기술> <안> draws_avg <n> draws_max <n> frames <n> trail_pts_max <n>

const SKILLS := {
	"haeryong": {"slot": SkillCaster.Slot.TAP, "ahead": 120.0, "secs": 0.9},
	"kalbaram": {"slot": SkillCaster.Slot.CHARGE, "ahead": 60.0, "secs": 1.6},
}
const STEP := 2
const CROP := 760

var main: Node
var player: Player
var caster: SkillCaster


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var skill: String = a[1]
	var tag: String = a[2]
	var level := int(a[3]) if a.size() > 3 else 6
	var n := int(a[4]) if a.size() > 4 else 4
	var dist := float(a[5]) if a.size() > 5 else 200.0
	StrokeReveal.data().on = tag.contains("A")
	var bt := BladeTrailFx.load_data()
	bt.on = tag.contains("B")
	var ie := ImpactExtras.data()
	ie.flip_on = tag.contains("C")
	ie.part_on = tag.contains("D")
	ie.shock_on = tag.contains("D")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	SkillGrowthData.top_open = true
	main = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 200:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	spawner.active = false
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var st: StageTheme = load("res://data/stages/hansan_1592.tres")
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
	var cfg: Dictionary = SKILLS[skill]
	var slot: SkillCaster.Slot = cfg["slot"]
	var def := caster.def_of(slot)
	def.vfx_level = level
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(slot)
	var world_at := player.global_position + Vector2.UP * float(cfg["ahead"])
	caster.cast(slot, 1.0)
	var trail := player.find_child("BladeTrailFx", true, false)
	var frames := int(float(cfg["secs"]) * 60.0)
	var draws := 0.0
	var mx := 0
	var pts := 0
	for f in frames:
		await RenderingServer.frame_post_draw
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		draws += dc
		mx = maxi(mx, dc)
		if trail:
			pts = maxi(pts, trail.call("point_count"))
		if f % STEP == 0:
			var img := root.get_texture().get_image()
			var k := img.get_width() / root.get_visible_rect().size.x
			var at := root.get_canvas_transform() * world_at
			var r := Rect2i(Vector2i((at - Vector2.ONE * CROP * 0.5) * k), Vector2i.ONE * int(CROP * k))
			r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			img.get_region(r).save_png("%s/%s_%s_%03d.png" % [out, skill, tag, f])
	print("SBDRAW %s %s draws_avg %.1f draws_max %d frames %d trail_pts_max %d" % [skill, tag, draws / frames, mx, frames, pts])
	quit()
