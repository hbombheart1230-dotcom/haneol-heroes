extends SceneTree
## 적 예고가 순신 기술에 묻히는 순간 (telegraph-readable 12-14): 한산 무대에 순신, 대장 둘(와키자카 3연 베기·시마즈 어깨 돌진)과
## 무사 셋(내려찍기)이 같은 때 예고를 시작하고, 0.15초 뒤 순신이 기술 하나를 와키 쪽으로 쓴다. 정한 순간들을 png로, 예고 1초 동안
## 프레임마다 그리기 호출·도형 수를 잰다.
## godot --path . --fixed-fps 60 --resolution 540x960 -s res://tools/shots/tell_bury_shot.gd -- <출력 폴더> <tap|dash|charge|counter> <이름> [mode]
## mode: both(기본) = 예고+기술, tells = 예고만, hero = 기술만, none = 둘 다 없음 (가림 재기 바탕).
## 결과 줄: [bury] <이름> <칸> <mode> frames <n> draws_avg .. draws_max .. prims_avg .. prims_max ..

const WAKI := "res://data/enemies/waegun_commander.tres"
const SHIMAZU := "res://data/enemies/noryang_shimazu.tres"
const HEAVY := "res://data/enemies/waegun_heavy.tres"
const SHOTS := [15, 24, 33, 42]  # 예고 시작 뒤 프레임 (60fps): 0.25·0.40·0.55·0.70초
## HH_STRIP=1: 기술 쓴 뒤 시간표 (쓴 프레임 9 + 0·50·100·200·300·450·600·800·1000·1200ms)
const STRIP := [9, 12, 15, 21, 27, 36, 45, 57, 69, 81]


func _initialize() -> void:
	_run()


func _pick(e: Enemy, name: String, kind: int) -> EnemyAttackData:
	var all: Array = e.attack.patterns.duplicate()
	for ph in e.data.phases:
		if ph:
			all.append_array(ph.patterns)
	for p: EnemyAttackData in all:
		if p and (name == "" or p.move_name == name) and (kind < 0 or p.kind == kind):
			return p
	return null


## 선택지 시제품 (연구 가지에서만, 스위치는 사용자 고른 뒤):
## a = 가) 예고 채움도 늘 위 층 (가까운 예고만이던 tell_near_top_px를 화면 전체로)
## b = 나) 예고가 떠 있는 동안 영웅 기술 그림 층을 옅게
## c = 다) 순신 겹에서 먹 연기·바닥 자국 빼기 (붓 조각만)
## e = 마) 예고 중인 적은 맞음 번쩍임을 옅게 (몸 자세·치기 직전 번쩍임이 남게, EnemySprite.tell_first)
## d = 라) 예고 테에 종이 테 + 인주 띠 (이미 있는 '기술 위 또렷함' 값을 켬)
func _variant(tag: String) -> void:
	if tag == "now":
		return
	if tag.begins_with("S") or tag == "W":  # 단계적 5겹 시제품 (StagedFxProto); S2는 예고 쪽 마·라도
		StagedFxProto.apply(tag)
		if tag == "S2":
			_one_variant("d")
			_one_variant("e")
		return
	for ch in tag:  # 여러 글자 = 묶음 (예: bde)
		_one_variant(ch)


func _one_variant(ch: String) -> void:
	match ch:
		"a":
			Enemy.ai_data().tell_near_top_px = 99999.0
		"c":
			for f in DirAccess.get_files_at("res://data/vfx/skill/yi_layers/"):
				if not f.begins_with("stack_") or not f.ends_with(".tres"):
					continue
				var s := load("res://data/vfx/skill/yi_layers/" + f) as VfxStackData
				var keep: Array[SkillVfxData] = []
				var dl := PackedFloat32Array()
				var sz := PackedFloat32Array()
				for i in s.layers.size():
					var p := s.layers[i].resource_path if s.layers[i] else ""
					if p.ends_with("smoke.tres") or p.ends_with("ground.tres"):
						continue
					keep.append(s.layers[i])
					dl.append(s.delays[i] if i < s.delays.size() else 0.0)
					sz.append(s.sizes[i] if i < s.sizes.size() else 1.0)
				s.layers = keep
				s.delays = dl
				s.sizes = sz
		"e":
			EnemySprite.tell_first = true
		"d":
			var st := TelegraphStyleData.default()
			st.halo_alpha = 0.85
			st.halo_extra = 6.0
			st.seal_band_width = 7.0
			st.seal_band_alpha = 0.8


func _dim_hero_fx(list: Array) -> void:
	var on := false
	for r in list:
		var e: Enemy = r[0]
		if is_instance_valid(e) and e.attack and e.attack.state == EnemyAttack.State.WINDUP:
			on = true
	var fb := Feedback.instance
	var k := 0.4 if on else 1.0
	for n: CanvasItem in [fb.decals, fb.skill_vfx, fb.decals.pieces.ink_node()]:
		if n:
			n.modulate.a = k


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var slot_name: String = a[1] if a.size() > 1 else "charge"
	var tag: String = a[2] if a.size() > 2 else "now"
	var mode: String = a[3] if a.size() > 3 else "both"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 90:
		await process_frame
	for c in main.get_children():  # 구역 넘기(ZoneHop)가 판마다 바닥을 바꾸던 것 (전후 비교가 틀어짐)
		if c is ZoneHop:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var caster := player.get_node("SkillCaster") as SkillCaster
	var hero := player.global_position
	# 판 중반 순신 (강화 단계·모습 성장 단계, HH_LVL·HH_TIER로 바꿈): 레벨 0 그림은 작아서 묻힘이 안 생긴다.
	SkillGrowthData.top_open = true
	var lvl := int(OS.get_environment("HH_LVL")) if OS.get_environment("HH_LVL") != "" else 3
	for sl in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]:
		var def := caster.def_of(sl)
		if def:
			def.vfx_level = lvl
	var tag0 := OS.get_cmdline_user_args()[2] if OS.get_cmdline_user_args().size() > 2 else ""
	var roots: Array = [player.hero]
	for sl in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]:
		roots.append(caster.def_of(sl))
	StagedFxProto.apply_live(tag0, roots)
	if player.hero.look_growth:
		var tier := int(OS.get_environment("HH_TIER")) if OS.get_environment("HH_TIER") != "" else 4
		LookTier.force(player.hero.look_growth.ramp.row, tier, player.hero.look_growth)
	var list: Array = []  # [적, 자리, 기술]
	if true:  # 적은 늘 세움 (mode는 예고·기술만 가름)
		sp.boss_data = load(WAKI)
		sp.waves.phase = WaveRunner.Phase.BOSS
		var w := sp.spawn_boss()
		list.append([w, hero + Vector2(-150, -230), _pick(w, "3연 베기", -1)])
		var s := sp.spawn_at(load(SHIMAZU), hero + Vector2(200, -130))
		list.append([s, hero + Vector2(200, -130), _pick(s, "어깨 밀어 돌진", -1)])
		for off in [Vector2(-230, 110), Vector2(40, 230), Vector2(240, 150)]:
			var h := sp.spawn_at(load(HEAVY), hero + off)
			list.append([h, hero + off, _pick(h, "", EnemyAttackData.Kind.SLAM)])
	var pin := func() -> void:
		for r in list:
			var e: Enemy = r[0]
			if is_instance_valid(e):
				e.global_position = r[1]
				e.velocity = Vector2.ZERO
		player.global_position = hero
		player.velocity = Vector2.ZERO
	for i in 540:  # 우두머리 등장 그림(느린 시간 포함)이 끝날 때까지
		await process_frame
		pin.call()
		for r in list:
			if is_instance_valid(r[0]) and (r[0] as Enemy).attack:
				(r[0] as Enemy).attack.hold_left = 9.0
	ShotStage.move_hero(main, hero)
	for i in 5:
		await process_frame
	var bg := root.get_texture().get_image()
	var fc := bg.get_pixel(270, 520)
	print("[bury-floor] %s %s %s %.2f %.2f %.2f" % [tag, slot_name, mode, fc.r, fc.g, fc.b])
	bg.save_png("%s/%s_%s_%s_bg.png" % [out, tag, slot_name, mode])
	if mode == "both" or mode == "tells":
		for r in list:
			var e: Enemy = r[0]
			if not is_instance_valid(e) or r[2] == null:
				continue
			e.attack.hold_left = 0.0
			e.attack.data = r[2]
			e.attack.state = EnemyAttack.State.READY
			e.attack.begin_windup(e.global_position, player)
			EnemyActions.on_windup(e)
	_variant(tag)
	var slot := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE,
		"counter": SkillCaster.Slot.COUNTER}[slot_name] as SkillCaster.Slot
	var rows: Array = []
	var strip := OS.get_environment("HH_STRIP") == "1"
	var shots: Array = STRIP if strip else SHOTS
	var layer_log := PackedStringArray()
	var over3 := 0
	var over2 := 0
	for f in (82 if strip else 61):
		if f == 9 and (mode == "both" or mode == "hero"):
			caster.aim.active = true
			caster.aim.dir = Vector2(-0.45, -1.0).normalized()
			player.facing = caster.aim.dir
			caster.reset_cooldown(slot)
			caster.cast(slot, 1.0)
		await RenderingServer.frame_post_draw
		pin.call()
		if tag != "now" and "b" in tag:
			_dim_hero_fx(list)
		for r in list:  # 예고는 한 번만 (끝나면 다시 겨누지 않게)
			var e: Enemy = r[0]
			if is_instance_valid(e) and e.attack and e.attack.state == EnemyAttack.State.READY:
				e.attack.hold_left = 9.0
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		var lc := FxLayerCount.count()
		if f >= 9:
			layer_log.append("%d:%d/%d/%d" % [int((f - 9) * 1000 / 60.0), lc.x, lc.y, lc.z])
			over3 += 1 if lc.x > 3 else 0
			over2 += 1 if lc.y > 2 else 0
		if f in shots:
			if OS.get_environment("HH_LAYSRC") != "":
				print("[laysrc] %d %s" % [int((f - 9) * 1000 / 60.0), FxLayerCount.sources()])
			root.get_texture().get_image().save_png("%s/%s_%s_%s_%02d.png" % [out, tag, slot_name, mode, f])
	var d := 0.0
	var p := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var n := maxi(rows.size(), 1)
	print("[layers] %s %s %s over3 %d over2 %d | %s" % [tag, slot_name, mode, over3, over2, " ".join(layer_log)])
	print("[bury] %s %s %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d" % [tag, slot_name, mode, rows.size(), d / n, dm, p / n, pm])
	quit()
