extends SceneTree
## 기 모으기(4번 기술) 계단별 실측 (메인 12-08 연구 '3단계면 다 쓸어야'): 영웅마다 모은 정도 c × 강화 단계(vfx_level)로
## 한 번 쏘아 (가) 화면을 채운 졸병 격자 — 맞은 수·쓰러질 수(실제 체력 기준)·한 번 피해·닿은 거리, (나) 앞의 우두머리 하나 —
## 1초 안 피해와 끝까지 피해(실제 체력 대비 %)를 잰다. 적은 움직이지 않고 체력은 넉넉히 (피해만 센다).
## 줄: [ctier] <영웅> lv=<강화> c=<모음> st=<마디> grid n=.. hit=.. kill=.. dmg=.. maxhit=.. per=.. reach=.. | boss1s=..% bossall=..% bhit=..
## godot --headless --fixed-fps 60 --path . -s res://tools/probe/charge_tiers.gd
## HH_CT_HEROES=gwanggaeto_sejong (기본 넷), HH_CT_LEVELS=0_6_9 (기본), HH_CT_C=0.34_0.67_1.0 (기본, 순신은 0.2_0.6_1.0).

const STAGE := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433",
	"shin_saimdang": &"chochungdo"}
const RUN_FRAMES := 240  # 4초 (화폭 0.84초 뒤 조이기, 성좌진 머묾, 낙뢰 남은 울림까지)
const BOSS_AT := Vector2(0, -260)
const GRID_STEP := 80.0

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var _hits := {}  # 적 id → [합, 번수, 최대, 첫 프레임]
var _frame := 0


func _initialize() -> void:
	_run()


func _list(env: String, def: String) -> PackedStringArray:
	var v := OS.get_environment(env)
	return (v if v != "" else def).split("_")


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var heroes := OS.get_environment("HH_CT_HEROES").split("_") if OS.get_environment("HH_CT_HEROES") != "" else \
		PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	for hero in heroes:
		await _open(hero)
		var cs := _list("HH_CT_C", "0.2_0.6_1.0" if hero == "yi_sun_sin" else "0.34_0.67_1.0")
		for lv_s in _list("HH_CT_LEVELS", "0_6_9"):
			for c_s in cs:
				var lv := int(lv_s)
				var c := float(c_s)
				var g := await _shot(lv, c, false)
				var b := await _shot(lv, c, true)
				var def := caster.def_of(SkillCaster.Slot.CHARGE)
				var sc: ChargeScaling = def.get("charge_scaling") if "charge_scaling" in def else null
				print("[ctier] %s%s lv=%d c=%.2f st=%d grid n=%d hit=%d kill=%d dmg=%d maxhit=%d per=%.1f reach=%d | boss1s=%.1f%% bossall=%.1f%% bhit=%d bmax=%d bhp=%d" % [
					hero, "/" + OS.get_environment("HH_CHARGE_OPT") if OS.get_environment("HH_CHARGE_OPT") != "" else "", lv, c, sc.stage_of(c) if sc else -1, g.n, g.hit, g.kill, g.dmg, g.maxhit, g.per, g.reach,
					b.first * 100.0 / maxf(b.hp, 1.0), b.dmg * 100.0 / maxf(b.hp, 1.0), b.count, b.maxhit, b.hp])
		main.queue_free()
		for i in 10:
			await process_frame
	print("[ctier] done")
	quit()


func _open(hero: String) -> void:
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = STAGE[hero]
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	SkillGrowthData.top_open = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 120:
		await physics_frame
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	spawner.active = false
	player.grant_invulnerability(99999.0)
	ChargeOptions.apply(caster.def_of(SkillCaster.Slot.CHARGE), OS.get_environment("HH_CHARGE_OPT"))  # 방안 (비면 지금 그대로)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 평타가 섞이지 않게


## 한 번 쏘고 RUN_FRAMES 동안 센다. boss면 앞에 우두머리 하나, 아니면 화면 격자.
func _shot(lv: int, c: float, boss: bool) -> Dictionary:
	for ch in spawner.get_children():
		if ch is Enemy:
			ch.free()
	for i in 90:  # 앞 기술의 남은 판정·효과가 걷히게
		await physics_frame
	_hits.clear()
	var real := {}
	var placed: Array[Enemy] = []
	if boss:
		spawner.boss_spawned_once = false
		var e := spawner.spawn_boss()
		if e:
			placed.append(e)
			e.global_position = player.global_position + BOSS_AT
	else:
		var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
		var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
		var vr := _view_rect()
		var x := vr.position.x + GRID_STEP * 0.5
		while x < vr.end.x:
			var y := vr.position.y + GRID_STEP * 0.5
			while y < vr.end.y:
				var at := Vector2(x, y)
				if at.distance_to(player.global_position) > 70.0:
					var e := spawner.spawn_at(d, at)
					if e:
						placed.append(e)
				y += GRID_STEP
			x += GRID_STEP
	for e in placed:
		e.set_physics_process(false)
		e.speed_mult = 0.0
		e.phase_invuln = 0.0
		real[e.get_instance_id()] = e.health.max
		e.health.max = 9999999
		e.health.current = 9999999
		e.health.damageable = true
		var id := e.get_instance_id()
		e.health.damaged.connect(func(_en: Node, _t: int, _a: int, _i: int, _m: float, applied: int) -> void: _on_hit(id, applied))
	var def := caster.def_of(SkillCaster.Slot.CHARGE)
	def.vfx_level = lv
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(SkillCaster.Slot.CHARGE)
	for i in 3:
		await physics_frame
	_frame = 0
	caster.cast(SkillCaster.Slot.CHARGE, c)
	for i in RUN_FRAMES:
		await physics_frame
		_frame += 1
	var out := {"n": placed.size(), "hit": 0, "kill": 0, "dmg": 0, "maxhit": 0, "per": 0.0, "reach": 0, "first": 0, "count": 0, "hp": 0.0}
	var hits_total := 0
	for e in placed:
		if not is_instance_valid(e):
			continue
		var id := e.get_instance_id()
		out.hp = float(real.get(id, 1))
		if not _hits.has(id):
			continue
		var h: Array = _hits[id]
		out.hit += 1
		out.dmg += int(h[0])
		hits_total += int(h[1])
		out.maxhit = maxi(out.maxhit, int(h[2]))
		out.first += int(h[4])
		out.count += int(h[1])
		if int(h[0]) >= int(real.get(id, 1)):
			out.kill += 1
		out.reach = maxi(out.reach, roundi(e.global_position.distance_to(player.global_position)))
	out.per = float(hits_total) / maxf(out.hit, 1.0)
	return out


func _on_hit(id: int, applied: int) -> void:
	if applied <= 0:
		return
	var h: Array = _hits.get(id, [0, 0, 0, _frame, 0])
	h[0] += applied
	h[1] += 1
	h[2] = maxi(h[2], applied)
	if _frame - int(h[3]) <= 60:  # 첫 피해부터 1초 안
		h[4] += applied
	_hits[id] = h


## 지금 화면이 보는 세계 사각형.
func _view_rect() -> Rect2:
	var vp := player.get_viewport()
	var inv := vp.get_canvas_transform().affine_inverse()
	var size := vp.get_visible_rect().size
	var a := inv * Vector2.ZERO
	var b := inv * size
	return Rect2(a, b - a).abs()
