extends SceneTree
## 기술 하나를 느리게(시간 배율) 프레임마다 찍는다 → <폴더>/f_000.png… + times.txt (게임 시각 ms) → frames_to_gif.py.
## 장면은 growth_shot과 같다 (실제 main, 영웅 둘레 잡몹 8, 무적). 효과 겹 비교: HH_VFX_LAYERED=1 = 그림 셰이더 겹 켬 (시험),
## HH_GIF_WIDE=1 = 화면 넓게 자름. HH_GIF_NO_CAST=1 = 기술 없이 평타만 (칸 인자는 그대로 둠). HH_GIF_SPREAD=1 = 적을 앞쪽에 흩어 멈춰 세움. HH_GIF_FACE_DOWN=1 = 영웅이 아래를 봄 (내닫기 뒤 기술 길이 위쪽 적에게). HH_GRUNT_INK=1|2 = 졸병 먹 윤곽 견본. HH_SKILL_ART_OVER=1 = 예전 모습 (기술 그림이 적 위·충격 그림 붐빔 기준 8·심 그대로·입자와 빛 번짐 코드 도형; 전후 비교). 찍는 동안 그리기 호출 평균·최대를
## "SKILL draws <평균> max <최대> frames <n>"으로 낸다.
## HH_LOOK_TIER=0~4 = 기술 모습 성장 단계 덮어쓰기 (LookTier.force). HH_LOOK_AB=0-4 = 같은 판에서 단계만 바꿔 차례로 (<폴더>/t0·t4).
## HH_GIF_MARKS=1 = 영웅 둘레에 우두머리 예고(BossMark)를 60%에서 멈춰 깔아 둠 (반격이 예고를 가리는지, ShotMarks).
## HH_HAEIL_AB=now-a-b-c = 해일검기 연출 방안 (tools/probe/haeil_cut_options.gd), 같은 방식.
## HH_FIN_AB=now-a-b-c = 4타 마무리·반격 손맛 방안을 같은 장면에서 차례로 (tools/probe/finisher_options.gd, <폴더>/<방안>; tap 칸은 넷째 탭 마무리처럼 칼 박힘까지).
## HH_REWARD=<패 id> = 그 영웅 갈래 변형 패(BranchDef.reward)나 큰 변형(형 포함)을 켜고 찍음 (예: reward_path, sign_storm). HH_GIF_THEN=dash = 0.35초 뒤 그 칸도 씀 (물길 → 파도격).
## HH_BRANCH_RULE=<규칙 id 끝> (tide·cut·crack·bolt …) = 그 갈래 고유 규칙(BranchDef.rule, 12-14 '다')을 켜고 찍음 (물살·칼자국). HH_GIF_ROWS=1 = SPREAD 자리지만 멈추지 않음 (미끄러지게).
## HH_GIF_RECAST=<초> = 같은 칸을 그 초마다 다시 씀. HH_GIF_HP=<n> = 둘레 적 체력 (기본 99999).
## HH_GIF_EVADE=right|left|down = 기술을 바로 쓰지 않고 그쪽으로 내닫기만 (내닫기 뒤 자동 둘째 기술이 스스로 나가는지, 사임당 발묵 12-08).
## HH_VFX_RAMP=1 = 순신 기술 그림(YI_ART)에 색 띠 (data/vfx/ramp/<영웅>.tres; 클라우드 입력은 / 를 막아 목록은 코드에).
## godot --path . --resolution 720x1280 -s res://tools/shots/skill_gif.gd -- <영웅 id> <칸 tap|dash|charge|counter> <vfx_level> <게임 초> <출력 폴더> [시간 배율=0.25]

const CROP := Rect2i(60, 300, 600, 640)
const YI_ART := ["res://data/vfx/skill/yi_sun_sin_haeryong.tres", "res://data/vfx/skill/yi_sun_sin_counter.tres",
	"res://data/vfx/skill/yi_sun_sin_pado.tres", "res://data/vfx/skill/yi_sun_sin_pado_burst.tres",
	"res://data/vfx/stage_look/yi_water_pillar.tres", "res://data/vfx/stage_look/yi_sea_dragon.tres"]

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
	var scale := float(args[5]) if args.size() > 5 else 0.25
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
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
	if OS.get_environment("HH_SKILL_ART_OVER") == "1":
		(load("res://data/feel/combat_feel.tres") as CombatFeelData).skill_art_under = false
		var hi := load("res://data/feel/hit_impact.tres") as HitImpactData
		hi.crowd_full = 8
		hi.crowd_scale = 1.0
		VfxTextures._parts = VfxBrushParts.new()  # 붓 그림 칸 비움 = 예전 코드 도형
	if OS.get_environment("HH_OLD_RING") == "1":  # 범위 고리 예전 그림·퍼짐 (CombatFeelData.fx_ring_* 비움, 그리기 호출 가르기)
		var cf := load("res://data/feel/combat_feel.tres") as CombatFeelData
		cf.fx_ring_art = null
		cf.fx_ring_size = 2.3
		cf.fx_ring_grow = 0.0
	var gi := {"0": Vector2(0.0, 0.0), "1": Vector2(1.5, 0.75), "2": Vector2(2.0, 0.9)}.get(OS.get_environment("HH_GRUNT_INK"), Vector2(-1, -1)) as Vector2
	if gi.x >= 0.0:  # 졸병 먹 윤곽 견본 1 = 1.5px·0.75, 2 = 2px·0.9 (BossInkData.grunt_outline_* 덮어씀, 0 = 끔; 클라우드 입력은 숫자만)
		BossInk.data().grunt_outline_px = gi.x
		BossInk.data().grunt_outline_alpha = gi.y
	FightRng.seed_run(7)  # 항아리는 장면이 열릴 때 놓인다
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
	if OS.get_environment("HH_VFX_RAMP") != "":  # 안 나 시험: 그 영웅 그림들에 색 띠를 단다 (데이터 파일은 그대로)
		var rp := load("res://data/vfx/ramp/%s.tres" % hero) as VfxRamp
		for path in YI_ART:
			(load(path) as SkillVfxData).ramp = rp
	var lt := OS.get_environment("HH_LOOK_TIER")
	if lt != "" and player.hero.look_growth:  # 기술 모습 성장 단계 덮어쓰기 0~4 (LookTier, 0단계·4단계 나란히 숏폼·비용 비교)
		LookTier.force(player.hero.look_growth.ramp.row, int(lt), player.hero.look_growth)
	if OS.get_environment("HH_VFX_LAYERED") == "1" and Feedback.instance and Feedback.instance.decals:
		(Feedback.instance.decals.material as ShaderMaterial).set_shader_parameter("layered", true)
	spawner.active = false  # 판마다 같은 장면: 물결이 세운 적을 치우고 난수를 고정한 뒤 둘레에 8마리
	for c in spawner.get_children():
		if c is Enemy:
			c.free()
	FightRng.seed_run(7)
	VfxRng.seed_for_test(7)
	_ring(8)
	for i in 30:
		await physics_frame
	if OS.get_environment("HH_GIF_MARKS") == "1":
		ShotMarks.place(spawner, player)
	var def := caster.def_of(slot)
	def.vfx_level = level
	_reward(StringName(OS.get_environment("HH_REWARD")))
	_branch_rule(OS.get_environment("HH_BRANCH_RULE"))
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	if OS.get_environment("HH_GIF_FACE_DOWN") == "1":  # 내닫기 뒤 기술의 길(영웅 뒤쪽)이 앞에 흩어 세운 적 쪽으로 (발묵 영상)
		player.facing = Vector2.DOWN
	if OS.get_environment("HH_FXVOL") == "1":  # 효과 볼륨 단계마다 (tools/fx_volume, docs/fx_volume.md) — 그림 파일 없이 FXVOL 줄만
		GameTime.set_base(1.0)
		await FxVolumeHero.run(self, slot, seconds, out)
		quit()
		return
	var ab := OS.get_environment("HH_LOOK_AB").replace("-", ",")  # 예: 0-4 (클라우드 입력은 쉼표로 변수를 나눠 - 로) — 같은 판에서 단계만 바꿔 차례로 (진짜 0→4 비교: <폴더>/t0, <폴더>/t4)
	if ab != "" and player.hero.look_growth:
		for tier_s in ab.split(","):  # 단계마다 같은 장면에서 (첫 판도 되돌린 뒤라 둘이 똑같이 시작)
			LookTier.force(player.hero.look_growth.ramp.row, int(tier_s), player.hero.look_growth)
			await _reset_scene(slot)
			var sub := "%s/t%s" % [out, tier_s]
			DirAccess.make_dir_recursive_absolute(sub)
			await _shoot(slot, sub, seconds, scale)
		quit()
		return
	var fin := OS.get_environment("HH_FIN_AB").replace("-", ",")  # 예: now-a-b-c — 4타·반격 손맛 방안 (FinisherOptions), 같은 장면에서 차례로 <폴더>/<방안>
	var hc := OS.get_environment("HH_HAEIL_AB").replace("-", ",")  # 해일검기 '칼로 해일을 벤다' 방안 (HaeilCutOptions)
	if fin != "" or hc != "":
		for opt in (fin if fin != "" else hc).split(","):
			if fin != "":
				FinisherOptions.apply(player.hero, opt)
			else:
				HaeilCutOptions.apply(player.hero, opt)
			await _reset_scene(slot)
			var sub := "%s/%s" % [out, opt]
			DirAccess.make_dir_recursive_absolute(sub)
			print("FIN opt %s" % opt)
			await _shoot(slot, sub, seconds, scale)
		quit()
		return
	caster.reset_cooldown(slot)
	await _shoot(slot, out, seconds, scale)
	quit()


## 같은 장면으로 되돌린다 (A/B): 효과가 걷힐 때까지 기다리고, 적을 치우고 같은 씨앗으로 다시 둘레에 세운다.
func _reset_scene(slot: SkillCaster.Slot) -> void:
	GameTime.set_base(1.0)
	for i in 120:
		await process_frame
	for c in spawner.get_children():
		if c is Enemy:
			c.free()
	FightRng.seed_run(7)
	VfxRng.seed_for_test(7)
	_ring(8)
	for i in 30:
		await physics_frame
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(slot)


## 기술 하나를 쓰고 seconds 동안 칸마다 찍는다 (out/f_000.png… + times.txt).
func _shoot(slot: SkillCaster.Slot, out: String, seconds: float, scale: float) -> void:
	GameTime.set_base(scale)  # 느린 시간 (Engine.time_scale은 GameTime이 1로 되돌려 촘촘히 안 찍혔다)
	var fin := OS.get_environment("HH_FIN_AB") != ""
	var evade := {"right": Vector2.RIGHT, "left": Vector2.LEFT, "down": Vector2.DOWN}.get(OS.get_environment("HH_GIF_EVADE"), Vector2.ZERO) as Vector2
	var plant := OS.get_environment("HH_GIF_PLANT")  # 1 = 걷다 모으기·떼기 (스틱 계속), 2 = 누를 때 스틱 뗌: 미끄러짐 px 찍음
	if plant != "":
		_plant_probe(plant == "1")
	elif evade != Vector2.ZERO:
		player.request_dash(evade)
	elif OS.get_environment("HH_GIF_NO_CAST") != "1":  # 1 = 기술 없이 평타만 (세종 문자탄 갈래)
		if fin and slot == SkillCaster.Slot.TAP:  # 넷째 탭 마무리처럼 (칼 박힘·누르는 순간 멈칫, TapChain과 같은 순서)
			caster.finisher_bite = FinisherBite.for_hero(player.hero)
			FinisherBite.on_cast(player, caster.finisher_bite, caster.hit_stop_enabled)
			caster.cast(slot, 1.0)
			caster.finisher_bite = null
		else:
			caster.cast(slot, 1.0)
	var t := 0.0
	var then := {"dash": SkillCaster.Slot.DASH, "tap": SkillCaster.Slot.TAP}.get(OS.get_environment("HH_GIF_THEN"), -1) as int
	var lines: PackedStringArray = []
	var i := 0
	var draws := 0.0
	var peak := 0
	var live_peak := 0
	var recast := float(OS.get_environment("HH_GIF_RECAST")) if OS.get_environment("HH_GIF_RECAST") != "" else 0.0
	var next_cast := recast
	while t < seconds:
		if recast > 0.0 and t >= next_cast:  # 같은 칸을 recast초마다 다시 (별 잇기처럼 여러 번 써야 보이는 규칙)
			caster.reset_cooldown(slot)
			caster.cast(slot, 1.0)
			next_cast += recast
		if then >= 0 and t >= 0.35:
			caster.reset_cooldown(then)
			caster.cast(then, 1.0)
			then = -1
		await RenderingServer.frame_post_draw
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		draws += dc
		peak = maxi(peak, dc)
		live_peak = maxi(live_peak, _rule_live())
		var img := root.get_texture().get_image()
		var vk := img.get_width() / 720.0
		var crop := CROP if OS.get_environment("HH_GIF_WIDE") != "1" else Rect2i(0, 160, 720, 900)  # 넓게: 멀리 떨어지는 그림까지
		img.get_region(Rect2i(Vector2i(Vector2(crop.position) * vk), Vector2i(Vector2(crop.size) * vk))).save_png(
			"%s/f_%03d.png" % [out, i])
		lines.append("%d" % roundi(t * 1000.0))
		i += 1
		await process_frame
		t += root.get_process_delta_time()
	GameTime.set_base(1.0)
	print("SKILL draws %.1f max %d frames %d" % [draws / maxf(i, 1.0), peak, i])
	print("RULE live max %d" % live_peak)  # 갈래 규칙이 한꺼번에 남긴 것 (별·금·알·웅덩이·울림·번개 획)
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")


## 갈래 변형 패 하나를 켠다 (판 안 강화처럼 그 칸 기술 값에 mods를 더함). 빈 id면 그대로.
func _reward(id: StringName) -> void:
	if id == &"" or player.hero.upgrade_pool == null:
		return
	var slots := {&"tap": SkillCaster.Slot.TAP, &"dash": SkillCaster.Slot.DASH, &"charge": SkillCaster.Slot.CHARGE,
		&"counter": SkillCaster.Slot.COUNTER}
	var cards: Array[UpgradeDef] = []
	for br in player.hero.upgrade_pool.branches:
		if br.reward:
			cards.append(br.reward)
	if player.hero.major_pool:  # 큰 변형·형도 id로 (12-13 형 그리기 호출 전후)
		cards.append_array(player.hero.major_pool.upgrades)
	for card in cards:
		if card and card.id == id:
			for m in card.mods:
				var d := caster.def_of(slots[m.target])
				d.set(m.property, m.apply_to(d.get(m.property)))
			print("REWARD %s on" % id)


## 갈래 고유 규칙 하나를 켠다 (tide = 물살, cut = 칼자국). 빈 글이면 그대로.
func _branch_rule(id: String) -> void:
	if id == "" or player.hero.upgrade_pool == null:
		return
	var pool := player.hero.upgrade_pool
	for br in pool.branches:
		if br.rule and String(br.rule.id).ends_with("_rule_" + id):  # 예: tide·cut (순신), crack·bolt (광개토)
			var stacks := {}  # 그 갈래 일반 패를 다 가진 판 (잠김 + 패 꼬임 모두, 12-14 '추천')
			for u in pool.upgrades:
				if u and u.branch == br.id and u != br.reward:
					stacks[u.id] = 1
			BranchRules.refresh(pool, stacks)
			print("RULE %s on, cards %s" % [id, ", ".join(PackedStringArray(stacks.keys()))])


## 영웅 둘레 n마리 (살아 있는 적이 n보다 적으면 채운다, 체력 넉넉히).
func _ring(n: int) -> void:
	var alive := 0
	for c in spawner.get_children():
		if c is Enemy and not (c as Enemy).health.is_dead():
			alive += 1
	var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in maxi(n - alive, 0):
		var at := player.global_position + Vector2.from_angle(TAU * i / n) * 170.0
		if OS.get_environment("HH_GIF_SPREAD") == "1" or OS.get_environment("HH_GIF_ROWS") == "1":  # 앞쪽에 90px 간격으로 흩어 세움 (평타 갈래가 옆 적으로 튀는 게 보이게), 멈춰 둠
			at = player.global_position + Vector2((i % 4 - 1.5) * 95.0, -210.0 - (i / 4) * 95.0)
		if OS.get_environment("HH_GIF_NEAR") == "1":  # 평타 사거리 안 앞줄 (검기·칼 높이 맞춤 보기, 12-09)
			at = player.global_position + Vector2((i % 4 - 1.5) * 70.0, -95.0 - (i / 4) * 80.0)
		var e := spawner.spawn_at(d, at)
		if e and (OS.get_environment("HH_GIF_SPREAD") == "1" or OS.get_environment("HH_GIF_NEAR") == "1"):
			e.set_physics_process(false)
		if e:
			e.speed_mult = 0.0
			var hp := int(OS.get_environment("HH_GIF_HP")) if OS.get_environment("HH_GIF_HP") != "" else 99999
			e.health.max = hp  # HH_GIF_HP = 적 체력 (쓰러뜨려야 보이는 규칙: 알 낳기·먹 웅덩이)
			e.health.current = hp


## 걷다 모으기·떼기 (사용자 12-09 '이동하다가 딱 박히지 않는다'): 0.5초 오른쪽으로 걷고 누름, 1.4초 모은 뒤 뗌.
## 미끄러짐 = 누른 뒤 0.4초 동안 간 거리, 뗀 뒤 = 뗀 뒤 0.3초 동안 간 거리 (스틱을 계속 쥐면 걷기가 섞인다). PLANT 줄로 찍는다.
func _plant_probe(hold_stick: bool) -> void:
	var t0 := Time.get_ticks_usec() / 1_000_000.0
	var marks := {}
	var phase := 0
	while true:
		var now := Time.get_ticks_usec() / 1_000_000.0 - t0
		var stick := now < 0.5 or (hold_stick and now < 2.6)
		player.move_input = Vector2.RIGHT if stick else Vector2.ZERO
		if phase == 0 and now >= 0.5:
			marks["press"] = player.global_position.x
			caster.on_press(0, Time.get_ticks_usec() / 1_000_000.0)
			phase = 1
		elif phase == 1 and now >= 0.9:
			marks["press_end"] = player.global_position.x
			phase = 2
		elif phase == 2 and now >= 1.9:
			marks["release"] = player.global_position.x
			caster.on_release(0, Time.get_ticks_usec() / 1_000_000.0)
			phase = 3
		elif phase == 3 and now >= 2.2:
			marks["release_end"] = player.global_position.x
			print("PLANT %s stick=%s press_slide=%.1f release_drift=%.1f" % [player.hero.id, hold_stick,
				float(marks["press_end"]) - float(marks["press"]), float(marks["release_end"]) - float(marks["release"])])
			return
		await physics_frame


## 갈래 규칙이 지금 화면에 남긴 것의 수 (별 5개일 때 그리기 수 재기 등, 메인 12-14).
func _rule_live() -> int:
	return BranchRuleStars.stars.size() + BranchRuleCrack.live.size() + BranchRuleEgg.eggs.size() + BranchRulePool.pools.size() \
		+ BranchRuleEcho.rings.size() + BranchRuleBolt.strokes.size() + get_nodes_in_group(BranchRuleEgg.GROUP).size()
