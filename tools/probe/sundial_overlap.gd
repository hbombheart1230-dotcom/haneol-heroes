extends SceneTree
## 세종 해시계 멈춤 겹침 재기 (사용자 12-15 "해시계가 뭔가 겹치는데? 효과가 계속 나오나?"):
## 실제 main 장면에서 해시계(3번)를 쓰고 유성(2번)·정음진(1번)·성좌진(4번)을 잇달아 쓰며, 0.1초마다
## 해시계 그림(조각 묶음·바늘·눈금 빛·바닥 그림·SundialFx 노드)과 전체 노드 수를 센다.
## godot --headless --path . -s res://tools/probe/sundial_overlap.gd -- <시나리오: sundial|others|mixed|spam>
## 결과 줄: T <초> sd_sets <n> sd_decals <n> hands <n> glints <n> sd_fx <n> labels <n> nodes <n>

const ENEMY := preload("res://data/enemies/chaser.tres")

var m: Node
var caster: SkillCaster
var sd: SkillVfxData


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var mode: String = a[0] if a.size() > 0 else "mixed"
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"sejong"
	GameSettings.tutorial_enabled = false
	GameSettings.want_stage_list = false
	GameSettings.save_settings()
	m = load("res://scenes/main.tscn").instantiate()
	root.add_child(m)
	for i in 60:
		await process_frame
	m.player.health.damageable = false
	m.spawner.set_process(false)
	m.spawner.set_physics_process(false)
	caster = m.player.get_node_or_null("SkillCaster") as SkillCaster
	print("HERO ", m.player.hero.id if m.player.hero else "?", " caster ", caster != null)
	sd = caster.kit.counter.vfx_impact
	for i in 10:
		var e: Enemy = m.spawner.spawn_at(ENEMY, m.player.global_position + Vector2.from_angle(TAU * i / 10.0) * 180.0)
		if e:
			e.health.max = 999999
			e.health.current = 999999
	var plan: Array = []  # [시각, 칸]
	match mode:
		"sundial":
			plan = [[0.0, SkillCaster.Slot.COUNTER]]
		"others":
			plan = [[0.0, SkillCaster.Slot.DASH], [0.6, SkillCaster.Slot.TAP], [1.2, SkillCaster.Slot.CHARGE]]
		"spam":
			plan = [[0.0, SkillCaster.Slot.COUNTER], [0.5, SkillCaster.Slot.COUNTER], [1.0, SkillCaster.Slot.COUNTER],
				[1.5, SkillCaster.Slot.COUNTER]]
		_:
			plan = [[0.0, SkillCaster.Slot.COUNTER], [0.4, SkillCaster.Slot.DASH], [0.9, SkillCaster.Slot.TAP],
				[1.5, SkillCaster.Slot.DASH], [2.2, SkillCaster.Slot.TAP], [3.0, SkillCaster.Slot.CHARGE]]
	var t := 0.0
	var next := 0
	var dt := 1.0 / 60.0
	var sample := 0.0
	while t < 6.0:
		while next < plan.size() and t >= float(plan[next][0]):
			caster.reset_cooldown(plan[next][1])
			var r := caster.cast(plan[next][1], 1.0)
			print("CAST %.2f %s run %s" % [t, SkillCaster.Slot.keys()[plan[next][1]], r != null])
			next += 1
		await process_frame
		t += dt
		if t >= sample:
			sample += 0.1
			_sample(t)
	quit()


func _sample(t: float) -> void:
	var dec: VfxDecals = Feedback.instance.decals if Feedback.instance else null
	var sets := 0
	var decals := 0
	var hands := 0
	var glints := 0
	var ground := 0
	if dec:
		for s in dec.pieces._sets:
			if s["data"] == sd:
				sets += 1
		for it in dec._items:
			if it.get("data") == sd:
				decals += 1
		hands = dec.pieces.hand_count()
		glints = dec.pieces.glint_count()
		ground = dec.ground.count() if dec.ground else 0
	var fxn := 0
	var labels := 0
	for n in _all(m):
		if n is SundialFx:
			fxn += 1
	var fl: FxLayer = caster.fx
	if fl:
		labels = fl._fx.size()
	print("T %.1f sd_sets %d sd_decals %d hands %d glints %d ground %d sd_fx %d fx_items %d nodes %d time %.2f" % [t, sets,
		decals, hands, glints, ground, fxn, labels, get_node_count(), Engine.time_scale])


func _all(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
