extends SceneTree
## 같은 싸움 장면에서 같은 기술을 세 번 (지금 · 안 나 물빛 띠 · 안 다 띠+모양 빛+번쩍) 느리게 찍는다.
## 변형마다 잡몹을 같은 자리에 새로 두고 같은 씨앗으로 쏜다 → 게임 시각으로 칸을 맞춰 나란히 gif (tools/shots/variants_gif.py).
## godot --path . --resolution 720x1280 -s res://tools/shots/vfx_variants.gd -- <영웅 id> <칸 tap|dash|charge|counter> <vfx_level> <게임 초> <출력 폴더> [시간 배율=0.04]

const CROP := Rect2i(60, 300, 600, 640)
const YI_ART := ["res://data/vfx/skill/yi_sun_sin_haeryong.tres", "res://data/vfx/skill/yi_sun_sin_counter.tres",
	"res://data/vfx/skill/yi_sun_sin_pado.tres", "res://data/vfx/skill/yi_sun_sin_pado_burst.tres",
	"res://data/vfx/stage_look/yi_water_pillar.tres", "res://data/vfx/stage_look/yi_sea_dragon.tres",
	"res://data/vfx/stage_look/yi_ring_reverse.tres", "res://data/vfx/stage_look/yi_tidal_crest.tres"]
const VARIANTS := ["now", "b", "c"]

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
	for v in VARIANTS:
		DirAccess.make_dir_recursive_absolute("%s/%s" % [out, v])
		for path in YI_ART:
			(load(path) as SkillVfxData).ramp = null if v == "now" else rp
		rp.shape_glow = 0.7 if v == "c" else 0.0
		mat.set_shader_parameter("ramp_flash", 0.55 if v == "c" else 0.0)
		for c in spawner.get_children():
			if c is Enemy:
				c.queue_free()
		player.global_position = home
		await physics_frame
		_ring(8)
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
		while t < seconds:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var vk := img.get_width() / 720.0
			img.get_region(Rect2i(Vector2i(Vector2(CROP.position) * vk), Vector2i(Vector2(CROP.size) * vk))).save_png(
				"%s/%s/f_%03d.png" % [out, v, i])
			lines.append("%d" % roundi(t * 1000.0))
			i += 1
			await process_frame
			t += root.get_process_delta_time()
		Engine.time_scale = 1.0
		FileAccess.open("%s/%s/times.txt" % [out, v], FileAccess.WRITE).store_string("
".join(lines) + "
")
		for k in 120:  # 효과가 다 사라지게
			await process_frame
	quit()


## 영웅 둘레 n마리 (살아 있는 적이 n보다 적으면 채운다, 체력 넉넉히).
func _ring(n: int) -> void:
	var alive := 0
	for c in spawner.get_children():
		if c is Enemy and not (c as Enemy).health.is_dead():
			alive += 1
	var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in maxi(n - alive, 0):
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / n) * 170.0)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
