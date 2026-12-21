class_name FxVolumeHero
extends RefCounted
## 영웅 기술 볼륨을 단계마다 잰다 (skill_gif.gd HH_FXVOL=1에서 부름): 단계마다 같은 장면을 두 번 —
## 먼저 기술 없이(바탕), 다음 기술을 써서 — 칸마다 견준다. 2칸(33ms)마다 하나.
## 그림만 재려고: 적 없음·평타 끔·화면 고정(카메라 따라감·흔들림 없음, FxVolumeMeter.freeze_view)·같은 씨앗·칸 시계(ShotFixed).
## 줄: FXVOL hero <영웅> <칸> t<단계> <FxVolumeMeter.line> draws_avg <n> draws_max <n>
## 단계 = vfx_level (SkillGrowthData.stage_from 0,1,3,6,9) + 모습 단계(LookTier) 함께. HH_FXVOL_TIERS = 예: 1-2-3-4 (기본).

const LEVEL_OF := [0, 1, 3, 6, 9]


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
	for ts in (tiers if tiers != "" else "1-2-3-4").split("-"):
		var t := clampi(int(ts), 0, 4)
		caster.def_of(slot).vfx_level = LEVEL_OF[t]
		if player.hero.look_growth:
			LookTier.force(player.hero.look_growth.ramp.row, t, player.hero.look_growth)
		await _reset(shot, spawner, player, caster, slot, at)
		var base: Array[Image] = await _pass(shot, null, seconds, false)
		await _reset(shot, spawner, player, caster, slot, at)
		caster.cast(slot, 1.0)
		var m := FxVolumeMeter.new()
		var draws: Vector2 = await _pass(shot, m, seconds, true, base)
		if out != "":
			DirAccess.make_dir_recursive_absolute(out)
			m.save_peak("%s/peak_t%d.png" % [out, t])
		print("FXVOL hero %s %s t%d %s draws_avg %.1f draws_max %d" % [player.hero.id, SkillCaster.Slot.keys()[slot].to_lower(),
			t, FxVolumeMeter.line(m.summary()), draws.x, int(draws.y)])
	ShotFixed.unpin()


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
static func _pass(shot: SceneTree, m: FxVolumeMeter, seconds: float, cast: bool, base: Array[Image] = []) -> Variant:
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
		await shot.process_frame
	if not cast:
		return imgs
	return Vector2(sum / maxf(n, 1.0), mx)
