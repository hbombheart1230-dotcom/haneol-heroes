extends SceneTree
## 기술 효과가 적을 덮는 시간 재기 (2026-12-03 사용자 OK "효과가 화면 덮는 시간 점검"): 실제 main, 영웅 둘레 적 8,
## 기술 넷 × 단계 1~4(vfx_level 1·3·6·9)를 차례로 쓰며 프레임마다 두 장 — 그대로 / 멈춰 효과 노드만 숨김 — 을 찍어
## 적 몸 칸에서 달라진 화소 비율(=덮임)을 낸다. 적 하나가 COVER_PX 넘게 덮이면 '가려짐'.
## 줄: "[cover] <영웅> <칸> <단계> half_s <적 반 이상 가려진 시간> any_s <하나라도 가려진 시간> peak <최대 가려진 비율> draws <평균>"
## + <출력 폴더>/<영웅>_<칸>_<단계>.csv (게임 ms, 가려진 적 비율).
## godot --path . --resolution 720x1280 -s res://tools/shots/cover_probe.gd -- <영웅 id> <출력 폴더> [칸 목록=tap,dash,charge,counter] [게임 초=1.6]

const STAGE := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433",
	"shin_saimdang": &"chochungdo"}
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE,
	"counter": SkillCaster.Slot.COUNTER}
const LEVELS := [1, 3, 6, 9]  ## 단계 1~4 (SkillGrowthData.stage_from)
const KEEP := ["Arena", "EnemySpawner", "Player", "Breakables"]  ## 숨기지 않는 main 자식 (바닥·적·영웅·덮개 돌)
const COVER_PX := 0.5  ## 적 몸 칸 화소 중 이만큼 넘게 달라지면 가려짐
const DIFF := 0.18  ## 화소 색 차 (rgb 합/3) 이상이면 달라짐
const SCALE := 0.25  ## 시간 배율 (프레임을 촘촘히)

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[0]
	var out := args[1]
	var slots := (args[2] if args.size() > 2 else "tap,dash,charge,counter").split(",")
	var seconds := float(args[3]) if args.size() > 3 else 1.6
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(STAGE.keys())
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = STAGE[hero]
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = false
	GameSettings.save_settings()
	SkillGrowthData.top_open = true
	if OS.get_environment("HH_DRAW_SPLIT") == "2":  # 범위 고리 예전 그림·퍼짐으로 (고리가 그리기 호출을 늘리는지 가름)
		var cf := load("res://data/feel/combat_feel.tres") as CombatFeelData
		cf.fx_ring_art = null
		cf.fx_ring_size = 2.3
		cf.fx_ring_grow = 0.0
	FightRng._rng.seed = 5  # 항아리 자리가 실행마다 같게
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
		var p := main.get_node_or_null("Player") as Player
		if p:
			p.grant_invulnerability(9999.0)
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	spawner.active = false
	for s in slots:
		for lv in LEVELS:
			await _case(hero, s, lv, seconds, out)
	quit()


func _case(hero: String, slot_name: String, level: int, seconds: float, out: String) -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	seed(7)
	VfxRng.seed_for_test(7)
	_ring(int(OS.get_environment("HH_COVER_N")) if OS.get_environment("HH_COVER_N") != "" else 8)  # 몰린 장면: HH_COVER_N=20
	for i in 30:
		await physics_frame
	for i in 60:  # 앞 기술의 남은 효과가 사라지게
		await process_frame
	var slot: SkillCaster.Slot = SLOTS[slot_name]
	var def := caster.def_of(slot)
	def.vfx_level = level
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(slot)
	player.grant_invulnerability(9999.0)
	Engine.time_scale = SCALE
	caster.cast(slot, 1.0)
	var t := 0.0
	var half_s := 0.0
	var any_s := 0.0
	var peak := 0.0
	var draws := 0.0
	var prims := 0.0
	var n := 0
	var csv: PackedStringArray = []
	while t < seconds:
		await RenderingServer.frame_post_draw
		draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var a := root.get_texture().get_image()
		var dt := root.get_process_delta_time()
		paused = true
		var hidden := _hide_fx()
		await RenderingServer.frame_post_draw
		var b := root.get_texture().get_image()
		spawner.visible = false  # 셋째 장: 적도 숨김 → 적 몸 화소 = b와 c가 다른 곳 (아래 깔린 기술 그림은 몸이 아님)
		await RenderingServer.frame_post_draw
		var cimg := root.get_texture().get_image()
		spawner.visible = true
		_show(hidden)
		paused = false
		var frac := _covered(a, b, cimg)
		if OS.get_environment("HH_DRAW_SPLIT") != "":
			await _split()
		if frac >= 0.5:
			half_s += dt
		if frac > 0.0:
			any_s += dt
		peak = maxf(peak, frac)
		csv.append("%d,%.3f" % [roundi(t * 1000.0), frac])
		n += 1
		await process_frame
		t += dt
	Engine.time_scale = 1.0
	if not _split_sum.is_empty():
		var keys := _split_sum.keys()
		keys.sort()
		for key in keys:
			print("[split] %s %s %d %s %.1f" % [hero, slot_name, LEVELS.find(level) + 1, key, float(_split_sum[key]) / maxf(n, 1.0)])
		_split_sum.clear()
	print("[cover] %s %s %d half_s %.2f any_s %.2f peak %.2f draws %.1f prims %.0f frames %d" % [hero, slot_name,
		LEVELS.find(level) + 1, half_s, any_s, peak, draws / maxf(n, 1.0), prims / maxf(n, 1.0), n])
	var f := FileAccess.open("%s/%s_%s_%d.csv" % [out, hero, slot_name, LEVELS.find(level) + 1], FileAccess.WRITE)
	f.store_string("\n".join(csv) + "\n")


## main의 효과 노드(바닥·적·영웅·덮개 돌·UI 층 밖)를 숨기고 숨긴 것을 돌려준다.
## HH_COVER_GROUP: impact = 맞음 충격 층만, fx = FxLayer(자식 층 모두)만, fxself = FxLayer 자체 그림(숫자·고리)만,
## art = 적 아래 기술 그림만, ink = 기술 먹 겹(고리·자국)만 숨겨 누가 덮는지 가른다.
func _hide_fx() -> Array[CanvasItem]:
	var out: Array[CanvasItem] = []
	var g := OS.get_environment("HH_COVER_GROUP")
	if g != "":
		var fb := Feedback.instance
		var one: CanvasItem = null
		match g:
			"impact":
				one = HitImpact._layer if is_instance_valid(HitImpact._layer) else null
			"fx":
				one = fb.fx if fb else null
			"ink":
				one = fb.decals.pieces.ink_node() if fb and fb.decals else null
			"fxself":  # FxLayer가 직접 그리는 것만 (피해 숫자·고리·베기·번개·글자), 자식 층은 그대로
				if fb and fb.fx:
					fb.fx.self_modulate.a = 0.0
					_self_hidden = fb.fx
				return out
			"art":  # 적 아래로 내린 기술 그림 (비치는 망령 몸 너머로 보이는 것)
				for n: CanvasItem in [fb.decals, fb.skill_vfx]:
					if n and n.visible:
						n.visible = false
						out.append(n)
				return out
		if one and one.visible:
			one.visible = false
			out.append(one)
		return out
	for c in main.get_children():
		if c is CanvasItem and (c as CanvasItem).visible and not KEEP.has(String(c.name)):
			(c as CanvasItem).visible = false
			out.append(c)
	return out


var _self_hidden: CanvasItem


func _show(items: Array[CanvasItem]) -> void:
	if is_instance_valid(_self_hidden):
		_self_hidden.self_modulate.a = 1.0
		_self_hidden = null
	for c in items:
		if is_instance_valid(c):
			c.visible = true


## 가려진 적 비율: 적 몸 화소(효과 없음 b ≠ 적도 없음 c) 중 효과 있음 a ≠ b 인 몫이 COVER_PX 넘는 적 / 살아 있는 적.
func _covered(a: Image, b: Image, c0: Image) -> float:
	var vk := a.get_width() / root.get_visible_rect().size.x
	var total := 0
	var hit := 0
	for c in spawner.get_children():
		var e := c as Enemy
		if e == null or e.health.is_dead():
			continue
		total += 1
		var r := e.body_radius * e.size_mult
		var oy := (e.data.sprite_offset.y if e.data else -24.0) * e.size_mult
		var xf := e.get_global_transform_with_canvas()
		var lo := xf * Vector2(-r * 1.2, oy - r * 1.4)
		var hi := xf * Vector2(r * 1.2, oy + r * 1.4)
		var x0 := clampi(int(minf(lo.x, hi.x) * vk), 0, a.get_width() - 1)
		var x1 := clampi(int(maxf(lo.x, hi.x) * vk), 0, a.get_width() - 1)
		var y0 := clampi(int(minf(lo.y, hi.y) * vk), 0, a.get_height() - 1)
		var y1 := clampi(int(maxf(lo.y, hi.y) * vk), 0, a.get_height() - 1)
		var cnt := 0
		var diff := 0
		for y in range(y0, y1 + 1, 2):
			for x in range(x0, x1 + 1, 2):
				var q := b.get_pixel(x, y)
				if _d(q, c0.get_pixel(x, y)) <= DIFF:
					continue  # 바닥 (몸이 아님)
				cnt += 1
				if _d(a.get_pixel(x, y), q) > DIFF:
					diff += 1
		if cnt > 0 and float(diff) / cnt > COVER_PX:
			hit += 1
	return float(hit) / maxf(total, 1.0)


func _ring(n: int) -> void:
	var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in n:
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / n) * 170.0)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999


static func _d(p: Color, q: Color) -> float:
	return (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) / 3.0


## HH_DRAW_SPLIT=1: 프레임마다 효과 층(FxLayer 자식 하나씩·FxLayer 자체·main의 그 밖 효과 노드)을 하나씩 숨겨 줄어든 그리기 호출을 더한다.
var _split_sum := {}


func _draw_now() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)


func _split() -> void:
	paused = true
	await RenderingServer.frame_post_draw
	var base := _draw_now()
	var items: Array = []
	var fb := Feedback.instance
	if fb and fb.fx:
		for c in fb.fx.get_children():
			if c is CanvasItem:
				items.append(c)
	for c in main.get_children():
		if c is CanvasItem and not KEEP.has(String(c.name)) and (fb == null or c != fb.fx):
			items.append(c)
	var kids := 0
	for it: CanvasItem in items:
		if not it.visible:
			continue
		it.visible = false
		await RenderingServer.frame_post_draw
		var d := base - _draw_now()
		it.visible = true
		var key := String(it.get_script().get_global_name()) if it.get_script() else String(it.name)
		if key == "":
			key = String(it.name)
		_split_sum[key] = int(_split_sum.get(key, 0)) + d
		if fb and it.get_parent() == fb.fx:
			kids += d
	if fb and fb.fx:
		fb.fx.visible = false
		await RenderingServer.frame_post_draw
		_split_sum["FxLayer(self)"] = int(_split_sum.get("FxLayer(self)", 0)) + (base - _draw_now()) - kids
		fb.fx.visible = true
	paused = false
