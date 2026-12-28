extends SceneTree
## 순신 칼바람 초승달 전/후 영상 틀 (12-25): 다 모은 칼바람 한 번을 60틀/초로, 막타 뒤 1초까지. 숫자 끔·적 공격 끔, 같은 씨·같은 자리라 앞 판과 나란히 놓는다.
## 틀마다 그리기 호출 수와 살아 있는 칼줄의 나이(ms)를 godot.log에 적는다 (획 하나가 몇 틀에 그어지는지).
## godot --path . --resolution 756x840 --fixed-fps 60 -s res://tools/shots/kalbaram_crescent_clip.gd -- <출력> <none|wide|many|full>:<crowd|적 id>[:각도(0 = 오른쪽, -90 = 위)[:모음 0~1]] …

const AFTER := 1.0  ## 막타 뒤 더 찍는 초


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/kalbaram_clip_%d.cfg" % OS.get_process_id()
	GameSettings.hero_stages = {}
	for i in range(1, a.size()):
		await _one(a[0], a[i])
	quit()


func _one(out: String, spec: String) -> void:
	var p := spec.split(":")
	var key := spec.replace(":", "_").replace(".", "")
	DirAccess.make_dir_recursive_absolute(out + "/" + key)
	seed(4)
	var main: Node = await ShotStage.open(self)
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is AllyShow:
				(n as CanvasItem).visible = false
	FxLayer.numbers_hidden = true
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 999
	sp.waves.phase = WaveRunner.Phase.BOSS
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 220)
	ShotStage.move_hero(main, spot)
	var build := main.get("build") as RunBuild
	if p[0].begins_with("w"):  # wN = 패 N장 (큰 바람 석 장까지, 그 위는 많이), 33
		var cards := int(p[0].substr(1))
		for u: UpgradeDef in build.hero.upgrade_pool.upgrades:
			if u.id == &"haeil_big":
				for i in mini(cards, 3):
					build.apply(u)
			if u.id == &"haeil_more":
				for i in maxi(cards - 3, 0):
					build.apply(u)
	if p[0] == "lance":  # 옛 변형 외줄기 (12-13~29), 33 확정 모양 참고용
		for u: UpgradeDef in build.hero.major_pool.upgrades:
			if u.id == &"major_lance":
				build.apply(u)
	for u: UpgradeDef in build.hero.upgrade_pool.upgrades:
		if (u.id == &"haeil_big" and p[0] in ["wide", "full"]) or (u.id == &"haeil_more" and p[0] in ["many", "full"]):
			for i in 3:
				build.apply(u)
	var ang := deg_to_rad(float(p[2]) if p.size() > 2 else 0.0)
	player.facing = Vector2.from_angle(ang)
	_foes(sp, p[1], spot, ang)
	for i in 40:
		await process_frame
	player.facing = Vector2.from_angle(ang)
	VfxRng.seed_for_test(21)
	seed(21)
	var clock := [Time.get_ticks_msec() + 100.0]
	GameTime.clock = func() -> int: return int(clock[0])
	var skill := caster.def_of(SkillCaster.Slot.CHARGE) as BladeStormSkill
	if p[0].length() == 2 and p[0][0] == "m" and p[0][1].is_valid_int():  # mN = 많이 N장 (잔칼 3N개, 4장까지)
		skill.extra_cuts = 3 * int(p[0][1])
	var charge := float(p[3]) if p.size() > 3 else 1.0
	var total := skill.cut_total(charge)
	print("[kal] %s radius=%.0f cone=%.0f cuts=%d total=%.3f at=%s" % [key, skill.radius, skill.cone_deg, skill.cut_count(charge), total,
		skill.cut_times(skill.cut_count(charge), total)])
	var ct_ := root.get_canvas_transform()
	print("[kal-view] %s hero_screen=%s scale=%.3f world_reach=%.0f" % [key, ct_ * player.global_position, ct_.get_scale().x, skill.radius])
	var sum := 0
	var most := 0
	var frames := ceili((total + AFTER) * 60.0) + 4
	for f in frames:
		clock[0] += 1000.0 / 60.0
		if f == 4:
			caster.cast(SkillCaster.Slot.CHARGE, charge, 1.0, 0.0)
		if p.size() > 4 and f == 4 + roundi(float(p[4]) * 60.0):  # 5째 값 = 이 초에 순신이 내달아 떠난다 (그림자가 이어 벤다)
			var away := Vector2.from_angle(ang).orthogonal()  # 겨눈 쪽 옆으로 떠난다 (그림자 앞이 화면에 남게)
			player.global_position += away * 260.0
			player.dash_started.emit(away)
		await RenderingServer.frame_post_draw
		var draws := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		most = maxi(most, draws)
		sum += draws
		print("[kal-f] %s %d draws=%d live=%s" % [key, f - 4, draws, _live(main, skill)])
		_angle(key, f - 4, player)
		root.get_texture().get_image().save_jpg("%s/%s/k_%03d.jpg" % [out, key, f], 0.8)
	print("[kal-d] %s draws_max=%d draws_mean=%.1f" % [key, most, float(sum) / frames])
	GameTime.clock = Callable()
	main.free()
	await process_frame


## crowd = 졸병 열둘이 영웅 둘레에, 아니면 그 적(대장) 하나를 앞에.
func _foes(sp: EnemySpawner, who: String, spot: Vector2, ang: float) -> void:
	if who == "empty":  # 적 없는 빈 바닥 (33)
		return
	var one := who != "crowd"
	for i in (1 if one else 12):
		var d := load("res://data/enemies/%s.tres" % (who if one else "waegun_soldier")).duplicate() as EnemyData
		d.xp = 0
		var off := Vector2.from_angle(ang) * 125.0 if one else Vector2.from_angle(TAU * i / 12.0 + 0.3) * (95.0 + 32.0 * (i % 5))
		var e := sp.spawn_at(d, spot + off)
		e.target = null
		e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999


## 막타 획이 보이는 틀마다: 화면 속 손 → 칼끝 각, 획의 각, 그 차(도), 손과 획 뿌리의 거리(px).
func _angle(key: String, f: int, player: Player) -> void:
	var trail := BladeTrailFx.of(player)
	if trail == null or not trail._boned():
		return
	var h := trail._skel.global_transform * trail._skel.get_bone_global_pose(trail._bone)
	var hand := trail._to_world(h.origin)
	var blade := (trail._to_world(h * trail._tip) - hand).angle()
	for n in root.find_children("*", "Node2D", true, false):
		if n is YiSweepStroke and n.side > 0.0:
			var a: float = n.dir.angle() + float(n.pose(n.t)["ang"])
			print("[kal-ang] %s %d t=%.3f blade=%.0f stroke=%.0f diff=%.0f root=%.0f" % [key, f, n.t, rad_to_deg(blade), rad_to_deg(wrapf(a, -PI, PI)),
				rad_to_deg(angle_difference(a, blade)), hand.distance_to(n.center + Vector2.from_angle(a) * n.r0)])


## 지금 살아 있는 칼줄마다 나온 뒤 ms.
func _live(main: Node, skill: BladeStormSkill) -> Array:
	var out := []
	for s: Dictionary in Feedback.instance.decals._strips:
		if s["tex"] == skill.look.streak_tex:
			out.append(roundi(float(s["t"]) * 1000.0))
	for n in main.find_children("*", "Node2D", true, false):
		if n is BladeCutFx:
			out.append(roundi((n as BladeCutFx)._t * 1000.0))
	return out
