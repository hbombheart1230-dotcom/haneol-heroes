class_name FxVolumeHero
extends RefCounted
## 영웅 기술 볼륨을 단계마다 잰다 (skill_gif.gd HH_FXVOL=1에서 부름): 단계마다 같은 장면을 두 번 —
## 먼저 기술 없이(바탕), 다음 기술을 써서 — 칸마다 견준다. 2칸(33ms)마다 하나.
## 그림만 재려고: 적 없음·평타 끔·화면 고정(카메라 따라감·흔들림 없음, FxVolumeMeter.freeze_view)·같은 씨앗·칸 시계(ShotFixed).
## 줄: FXVOL hero <영웅> <칸> t<단계> <FxVolumeMeter.line> draws_avg <n> draws_max <n>
## 단계 = 32의 두 줄 패를 진짜로 고른 판 (RunBuild.apply, 판정·개수 mods까지). HH_FXVOL_TIERS (기본 1-2-3-4):
##   0~2 = 보통에서 넓게 n + 많이 n · 3 = 보통 다 채움 3+3 · 4 = 어려움 다 채움 4+4 (셋 다 저절로 붙는 완성·변형 없이)
##   3f·4f = 다 채움 + 저절로 붙는 완성 · wN = 어려움, 넓게 N장만 (크기 확인용).
## HH_FXVOL_LOOK = 첫 깸 모습 단계(LookTier, 패와 따로인 판 밖 겉모습) 0~4, 기본 0. HH_FXVOL_FAR=1 = 그려진 닿는 끝 px도 (FXFAR).

## shot = skill_gif 장면 (player·caster·_reset_scene).
static func run(shot: SceneTree, slot: SkillCaster.Slot, seconds: float, out: String = "") -> void:
	var player: Player = shot.get("player")
	var caster: SkillCaster = shot.get("caster")
	var at := player.global_position
	var main: Node = shot.get("main")
	var spawner: EnemySpawner = shot.get("spawner")
	spawner.active = false
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	FxVolumeMeter.freeze_view(main)
	await _reset(shot, spawner, player, caster, slot, at)  # 길들이기: 기술 한 번 + 6초 (무대 첫 사건 — 진형 예고 띠·벌레 — 이 1단계 판에 섞였다)
	caster.cast(slot, 1.0)
	await _pass(shot, null, 6.0, false)
	var tiers := OS.get_environment("HH_FXVOL_TIERS")
	var look := int(OS.get_environment("HH_FXVOL_LOOK"))  # 빈 글 = 0
	for spec: String in (tiers if tiers != "" else "1-2-3-4").split("-"):
		var cards := _build(main, player, caster, slot, spec)
		player = shot.get("player")
		if player.hero.look_growth:
			LookTier.force(player.hero.look_growth.ramp.row, look, player.hero.look_growth)
		await _reset(shot, spawner, player, caster, slot, at)
		var base: Array[Image] = await _pass(shot, null, seconds, false)
		await _reset(shot, spawner, player, caster, slot, at)
		caster.cast(slot, 1.0)
		var m := FxVolumeMeter.new()
		var far := [0.0]
		var draws: Vector2 = await _pass(shot, m, seconds, true, base, far)
		if out != "":
			DirAccess.make_dir_recursive_absolute(out)
			m.save_peak("%s/peak_t%s.png" % [out, spec])
		var who := "%s %s t%s" % [player.hero.id, SkillCaster.Slot.keys()[slot].to_lower(), spec]
		print("FXVOL hero %s %s draws_avg %.1f draws_max %d" % [who, FxVolumeMeter.line(m.summary()), draws.x, int(draws.y)])
		print("FXCARDS %s %s" % [who, cards])
		if OS.get_environment("HH_FXVOL_FAR") == "1":
			print("FXFAR %s drawn %.1f" % [who, far[0]])
	ShotFixed.unpin()


## 0장 판을 새로 열고 spec만큼 두 줄 패를 고른다 (RunBuild = 게임의 패 적용 길). 고른 것과 모습 값·판정 끝을 글로.
static func _build(main: Node, player: Player, caster: SkillCaster, slot: SkillCaster.Slot, spec: String) -> String:
	var finish := spec.ends_with("f")
	var mode := 0
	var wide := 0
	var many := 0
	if spec.begins_with("w"):
		mode = 1
		wide = int(spec.substr(1))
	else:
		var n := int(spec)
		mode = 1 if n >= 4 else 0
		wide = n
		many = n
	SkillGrowthData.mode = mode
	player.hero = player.get_meta(RunBuild.META_BASE_HERO) as HeroData
	var build := main.get("build") as RunBuild
	build.begin(player, caster, player.get_node_or_null("AutoAttack") as AutoAttack)
	BranchRules.refresh(build.hero.upgrade_pool, {})
	var pool := build.hero.upgrade_pool
	if not finish:
		build.hero.major_pool = null  # 저절로 붙는 완성·변형 없이
	var target := StringName(SkillCaster.Slot.keys()[slot].to_lower())
	var by := {}
	for u in pool.upgrades:
		if u and u.row != &"" and not u.mods.is_empty() and u.mods[0].target == target:
			by[u.row] = u
	var picked := PackedStringArray()
	for i in maxi(wide, many):
		for row: StringName in [&"wide", &"many"]:
			if i < (wide if row == &"wide" else many):
				if not by.has(row):
					push_error("FXVOL: %s 줄 패 없음 (%s)" % [row, target])
					continue
				build.apply(by[row])
				picked.append(String(by[row].id))
	var d := caster.def_of(slot)
	var v := d.vfx_level
	var g := SkillGrowthData.get_default()
	var sc := g.scaled_def(d)
	var reach := float(sc.call(&"fan_reach")) if sc.has_method(&"fan_reach") else -1.0
	return "mode %d flair %d wide %d many %d judge_k %.3f fan_reach %.1f cards %s" % [mode, SkillRows.flair_of(v), SkillRows.wide_of(v),
		SkillRows.many_of(v), g.judge_size(d), reach, ",".join(picked)]


## 같은 출발: 효과가 걷히게 기다리고, 적을 치우고, 같은 자리·방향·씨앗·시계.
static func _reset(shot: SceneTree, spawner: EnemySpawner, player: Player, caster: SkillCaster, slot: SkillCaster.Slot, at: Vector2) -> void:
	for i in 150:
		await shot.process_frame
	for c in spawner.get_children():
		if c is Enemy:
			c.free()
	player.global_position = at
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(slot)
	ShotFixed.pin(shot, 7)
	seed(7)
	await shot.process_frame


## 한 판: seconds 동안 2칸마다 화면. 바탕이면 그림 목록을, 아니면 그리기 호출 (평균, 최대)를 돌려준다.
static func _pass(shot: SceneTree, m: FxVolumeMeter, seconds: float, cast: bool, base: Array[Image] = [], far: Array = []) -> Variant:
	var imgs: Array[Image] = []
	var n := roundi(seconds * 60.0)
	var sum := 0.0
	var mx := 0
	var spawner: EnemySpawner = shot.get("spawner")
	for f in n:
		for c in spawner.get_children():  # 재는 동안 적 없음 (늦게 나온 진형·물결도)
			if c is Enemy:
				c.queue_free()
		await RenderingServer.frame_post_draw
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		sum += dc
		mx = maxi(mx, dc)
		if f % 2 == 0:
			var img := shot.root.get_texture().get_image()
			if not cast:
				imgs.append(img)
			elif f / 2 < base.size():
				m.add(img, base[f / 2])
				if OS.get_environment("HH_FXVOL_FAR") == "1" and not far.is_empty():
					var player := shot.get("player") as Player
					var to_img := float(img.get_width()) / shot.root.get_visible_rect().size.x
					var xf := player.get_global_transform_with_canvas()
					var px := FxVolumeMeter.far(img, base[f / 2], xf.origin * to_img)
					far[0] = maxf(far[0], px / (xf.get_scale().x * to_img))
		await shot.process_frame
	if not cast:
		return imgs
	return Vector2(sum / maxf(n, 1.0), mx)
