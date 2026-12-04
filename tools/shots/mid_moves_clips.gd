extends SceneTree
## 중간 우두머리 '한 수' 전·후 클립 (2·3장 24수, 메인 2026-12-04): 그 전장 main 장면에 중간 하나(+도우미 졸병)를 세우고
## 영웅이 그 수를 부르는 짧은 동작을 하게 둔 채 칸을 찍는다. 전 = 같은 적에서 새 칸을 지운 사본(한산·초충도 본), 후 = 그대로.
## godot --path . --resolution 720x1280 -s res://tools/shots/mid_moves_clips.gd -- <전장 id> <영웅 id> <적 id+적 id+…> <출력 폴더> [초=8]
## 출력: <출력>/<적>_<before|after>/f_000.png … (절반 크기, 두 틀에 한 장). 이어 붙이기·mp4는 tools/shots/mid_moves_compose.py.

const CROP := Vector2i(720, 1280)
const SCALE := 0.5

var main: Node
var player: Player
var spawner: EnemySpawner
var caster: SkillCaster
var spot: Vector2


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[3]
	var seconds := float(a[4]) if a.size() > 4 else 8.0
	main = await ShotStage.open(self, StringName(a[0]), StringName(a[1]))
	await _wait(6.0)  # 물결 알림 띠가 지나간 뒤
	player = main.get_node("Player") as Player
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	caster = player.get_node("SkillCaster") as SkillCaster
	spot = ShotStage.brazier_spot(main)
	if main.progress and main.progress.config:  # 강화 고르기 창이 끼지 않게
		var cfg := main.progress.config.duplicate() as RunConfig
		cfg.levels = null
		cfg.xp_base = 1000000000
		main.progress.config = cfg
	for id in String(a[2]).split("+"):
		for mode in ["before", "after"]:
			await _clip(id, mode, "%s/%s_%s" % [out, id, mode], seconds)
	print("MID_CLIPS done")
	quit()


func _clip(id: String, mode: String, dir: String, seconds: float) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	_clear()
	ShotStage.move_hero(main, spot)
	player.health.max = 999999
	player.health.current = 999999
	var d := load("res://data/enemies/%s.tres" % id) as EnemyData
	d = strip(d) if mode == "before" else d.duplicate()
	if id.ends_with("_shieldman") and mode == "before":  # 방패병 전 = 그 자리에 있던 왜군 망령 무사
		d = (load("res://data/enemies/waegun_heavy.tres") as EnemyData).duplicate()
	d.xp = 0  # 강화 고르기 창이 끼지 않게
	if d.defeat_retreat or id == "noryang_shimazu":  # 물러남 클립: 전 = 쓰러짐(물러남 끔), 후 = 물러나 흩어짐
		d.defeat_retreat = mode == "after"
		d.is_boss = false  # 승리 흐름이 클립을 덮지 않게 (물러남은 우두머리 여부와 상관없음)
	var e := spawner.spawn_at(d, spot + Vector2(40, -260))
	e.target = player
	e.health.max = 999999  # 정예를 잡아 강화 고르기 창이 뜨지 않게
	e.health.current = 999999
	var helpers := _helpers(id, e.global_position)
	if e.data.is_boss:
		e.data = e.data  # (우두머리도 같은 길)
	var t0 := Time.get_ticks_msec()
	var n := 0
	var k := 0
	var next_act := 0.6
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		player.health.current = player.health.max
		if t >= next_act:
			next_act = t + _act(id, e, helpers, t)
		if t > 2.5 and is_instance_valid(e) and not e.health.is_dead():
			e.health.kill()  # 쓰러뜨림 → 물러남/쓰러짐
		_react(id, e)
		_finish_swirls()  # 넋 일으키기 (생성기가 꺼진 촬영 장면이라 끝만 대신)
		_frame_camera(e)
		await RenderingServer.frame_post_draw
		if k % 2 == 0:
			_grab().save_png("%s/f_%03d.png" % [dir, n])
			n += 1
		k += 1
		await process_frame
	print("MID_CLIP %s %s frames=%d" % [id, mode, n])


## 전 사본: 새 칸을 지운다 (행동 답·오라 수·칼 꽂기·장막·방패 세우기·되돌아오기 등).
static func strip(src: EnemyData) -> EnemyData:
	var d := src.duplicate(true) as EnemyData
	if d.behaviour:
		var b := d.behaviour.duplicate() as EnemyBehaviourData
		for f in ["line_answer", "zone_stomp", "pulled_answer", "ally_answer", "big_answer", "attached_answer", "camp_answer",
				"miss_answer", "unslow_answer", "finisher_answer", "wall_answer"]:
			b.set(f, null)
		b.keep_outside_reach = 0.0
		b.guard_ally = false
		d.behaviour = b
	if d.aura:
		var au := d.aura.duplicate() as EnemyAuraData
		au.push_return = false
		au.dry_marks = false
		au.wake_attack = null
		au.revive = false
		au.veil_beyond = 0.0
		au.eat_summons_min = 0
		au.spread_px = 0.0
		au.dodge_counter = false
		d.aura = au
	for p in d.patterns:
		var a := p as EnemyAttackData
		while a:
			a.stick_on_miss = false
			a.curtain_px = 0.0
			if a.spawn_on_strike and a.spawn_on_strike.id == &"hansan_bamboo_shield":
				a.spawn_on_strike = null
			if a.spawn_on_strike and a.spawn_on_strike.id == &"silla_wood_shield":  # 방패 다시 보기: 전 = 예전 빌린 대나무 방패
				a.spawn_on_strike = load("res://data/enemies/hansan_bamboo_shield.tres")
			a = a.follow_up
	return d


## 도우미 (그 수가 보이게): 졸병·지킬 아군.
func _helpers(id: String, at: Vector2) -> Array:
	var out: Array = []
	var soldier := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).duplicate() as EnemyData
	soldier.xp = 0
	match id:
		"myeong_ronin", "noryang_lantern", "yodong_horn", "silla_shaman", "fg_driver", "mk_squirrel":
			for i in 3:
				var h := spawner.spawn_at(soldier, at + Vector2(-110 + 110 * i, 130))  # 오라 안
				if h:
					h.health.max = 999999  # 영웅 평타에 바로 쓰러지지 않게 (무당 판은 도구가 쓰러뜨림)
					h.health.current = 999999
				out.append(h)
		"mk_beast":
			out.append(spawner.spawn_at(load("res://data/enemies/mk_frog.tres") as EnemyData, at + Vector2(-240, -200)))
		"yodong_archer":
			var ally := Node2D.new()
			ally.add_to_group(AllyHero.GROUP)
			main.add_child(ally)
			out.append(ally)
	return out


## 영웅의 짧은 동작 (그 수의 계기). 반환: 다음 동작까지 초.
func _act(id: String, e: Enemy, helpers: Array, _t: float) -> float:
	if not is_instance_valid(e):
		return 99.0
	var to := (e.global_position - player.global_position).normalized()
	player.facing = to
	match id:
		"cc2_mantis":
			caster.combo_tap()
			return 0.25
		"myeong_inferno":  # 영웅은 서 있는다 (평타가 다가가면 거리가 안 보임)
			return 99.0
		"myeong_ronin":
			caster.cast(SkillCaster.Slot.TAP)
			return 2.0
		"noryang_ironclad":
			var tap := caster.def_of(SkillCaster.Slot.TAP)
			if tap and "whirl_time" in tap and float(tap.get("whirl_time")) <= 0.0:
				tap.set("whirl_time", 2.5)
			ShotStage.move_hero(main, e.global_position + Vector2(0, 60))
			caster.cast(SkillCaster.Slot.TAP)
			return 3.0
		"noryang_ninja", "yodong_rider":
			caster.cast(SkillCaster.Slot.DASH)
			return 2.5
		"noryang_lantern":
			var wet := load("res://data/upgrades/synergies/yi_sun_sin_wet.tres") as SynergyDef
			for h in helpers:
				if is_instance_valid(h) and wet and wet.effect and wet.effect.has_method("mark"):
					wet.effect.mark(caster._context(), h)
			return 1.2
		"yodong_horn":
			for h in helpers:
				if is_instance_valid(h):
					(h as Enemy).stun(2.5)
			return 4.0
		"silla_spear":
			caster.cast(SkillCaster.Slot.COUNTER)
			return 3.5
		"silla_shaman":
			for h in helpers:
				if is_instance_valid(h) and not (h as Enemy).health.is_dead():
					(h as Enemy).health.damage((h as Enemy).health.max)
					return 2.0
			return 99.0
		"tsushima_ronin":
			caster.cast(SkillCaster.Slot.TAP)
			return 3.0
		"tsushima_sand", "mk_frog":
			caster.combo_tap()
			return 0.4
		"fg_archer":
			e.slow(0.5, 1.5)
			return 3.0
		"cc2_toad":
			caster.cast(SkillCaster.Slot.TAP)
			return 3.0
		"cc2_frog":
			var edge := MidCues.nearest_edge(player.walk_area, player.global_position)
			if edge != Vector2.INF:
				ShotStage.move_hero(main, player.global_position.lerp(edge, 0.85))
			return 99.0
		"silla_shieldman", "fg_shieldman", "yodong_shieldman":  # 앞에서 연타 → 정면으로 내닫기(막힘) → 옆으로 돌아 치기
			if _t < 3.5:
				caster.combo_tap()
				return 0.35
			if _t < 4.5:
				player.request_dash(to)
				return 1.0
			var side := (player.global_position - e.global_position).normalized().orthogonal()
			ShotStage.move_hero(main, e.global_position + side * 90.0)
			player.facing = (e.global_position - player.global_position).normalized()
			caster.combo_tap()
			return 0.4
		"silla_archer":  # 앞에서 몇 번 친 뒤 방패 뒤로 돌아가 친다 (ShieldBlock: 앞 = 막힘·되쏘기, 뒤 = 쓰러짐·멈칫)
			var sh := _shield_near()
			if sh and _t > 4.0:
				var back := (e.global_position - sh.global_position).normalized()
				ShotStage.move_hero(main, sh.global_position + back * 70.0)
				player.facing = -back
				caster.combo_tap()
				return 1.5
			caster.combo_tap()
			return 0.5
		"mk_squirrel":
			player.register_evade()
			caster.cast(SkillCaster.Slot.COUNTER)
			return 3.5
	return 99.0


## 매 틀 반응 (예고를 보고 옆으로 피하기 — 쌍칼·기마).
func _react(id: String, e: Enemy) -> void:
	if not is_instance_valid(e) or e.attack == null:
		return
	if (id == "myeong_shadow" or id == "fg_rider") and e.attack.state == EnemyAttack.State.WINDUP and e.attack.windup_left() < 0.2 \
			and not player.is_dashing():
		player.request_dash((e.global_position - player.global_position).normalized().orthogonal())


## 카메라를 영웅과 적 사이로 (둘 다 보이게).
func _frame_camera(e: Enemy) -> void:
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam and is_instance_valid(e):
		cam.offset = (e.global_position - player.global_position) * 0.5
		cam.zoom = Vector2(0.8, 0.8)  # 조금 넓게 (물러나며 쏘는 적도 보이게)


## 생성기가 꺼진 장면: 다 돈 넋 소용돌이 자리에 같은 졸병을 세운다 (ReviveSwirl과 같은 결과).
func _finish_swirls() -> void:
	for n in get_nodes_in_group(ReviveSwirl.GROUP):
		var s := n as ReviveSwirl
		if s and not s.is_queued_for_deletion() and s._t >= s.time - 0.05:
			var r := spawner.spawn_at(s.data, s.global_position)
			if r:
				r.set_meta(ReviveSwirl.REVIVED, true)
			s.queue_free()


func _shield_near() -> Enemy:
	for c in spawner.get_children():
		var o := c as Enemy
		if o and not o.health.is_dead() and (o.data.id == &"silla_wood_shield" or o.data.id == &"hansan_bamboo_shield"):
			return o
	return null


func _clear() -> void:
	for c in spawner.get_children():
		if c is Enemy or c is BossMark or c is StuckBlade or c is RainCurtain or c is ReviveSwirl:
			c.queue_free()
	for n in get_nodes_in_group(AllyHero.GROUP):
		n.queue_free()


func _grab() -> Image:
	var img := root.get_texture().get_image()
	var c := (img.get_size() / 2 - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.resize(int(CROP.x * SCALE), int(CROP.y * SCALE), Image.INTERPOLATE_BILINEAR)
	r.convert(Image.FORMAT_RGBA8)
	return r


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
