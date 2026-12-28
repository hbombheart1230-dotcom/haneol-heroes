extends SceneTree
## 대장 디버프 기술 영상 (12-23): 그 전장 대장이 디버프 공격(EnemyAttackData.debuff)을 정한 거리에서 쓰는 장면을 이어서 찍는다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/boss_debuff_clip.gd -- <out 폴더> <전장 id> <영웅 id> <난이도 0~2> <손 이름들 - 로> [공격 차례]
## read = 게임 그대로의 글까지 · mute = 글 없이 가만히 · wade = 꿀 위를 거닒 · cut = 연기를 가로질러 내달음 · break = 방패를 쳐서 깨고 그 자리로 (방패 우리) · 손: stand = 가만히 끌려감 · near = 붙어 있다 맞고 가만히 · walk = 반대로 걸음 · free = 0.35초 뒤 빠져나옴 (내닫기·두드리기) · miss = 예고를 보고 옆으로 비킴 · skate = 젖은 바닥 위를 걷다 서고 돌아서고, 끝에 내닫아 나감
## f_000.png + times.txt. 줄: DCLIP

var _out := ""
var _n := 0
var _times: FileAccess


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_times = FileAccess.open(_out + "/times.txt", FileAccess.WRITE)
	root.size = Vector2i(720, 1280)
	var mode := int(a[3])
	SkillGrowthData.mode = mode
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(7)
	for tip in TipList.get_default().tips:  # 다른 처음 안내가 디버프 글을 가리지 않게
		GameSettings.mark_tip_seen(tip.id)
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	for x in sp.get_children():
		if x is Enemy:
			x.free()
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.difficulty_mode = mode
	for i in 240:
		p.health.current = p.health.max
		await process_frame
	if OS.get_environment("HH_CLIP_OPEN") == "1":  # 소품·불에서 가장 먼 빈 데로 옮겨 찍는다
		var best := e.global_position
		var most := -1.0
		var box := Rect2(p.global_position - Vector2(1100, 1100), Vector2(2200, 2200))
		for i in 23:
			for j in 23:
				var at := box.position + Vector2(i, j) * 100.0
				if p.walk_area.size() >= 3 and not (WalkArea.contains(p.walk_area, at) and WalkArea.contains(p.walk_area, at + Vector2(0, 420))):
					continue
				var near := INF
				for c in sp.pockets.obstacles.circles if is_instance_valid(sp.pockets.obstacles) else []:
					near = minf(near, Vector2(c.x, c.y).distance_to(at + Vector2(0, 330)) - c.z)
				if near > most and near < INF:
					most = near
					best = at
		print("DCLIP 빈 데 %s 소품까지 %.0f" % [best, most])
		e.global_position = best
		p.global_position = best + Vector2(0, 330)
		for i in 60:
			p.health.current = p.health.max
			await process_frame
	var hit: EnemyAttackData = null
	for d in e.attack.patterns:
		if d.debuff:
			hit = d
	if hit == null:  # 광폭 새 기술에 든 디버프 (29)
		hit = BossFrenzySkill.built(BossFrenzySkill.data_of(e), e)
	if a.size() > 5 and a[5] == "trade":  # 광폭 목록에 바꿔 넣은 디버프 (29)
		for x: EnemyAttackData in BossFrenzySkill.swapped(e.attack.patterns, e.data, mode):
			if x.has_meta(BossFrenzySkill.TRADE):
				hit = x
	elif a.size() > 5 and a[5] == "skill":  # 목록에도 디버프가 있는 대장(오이당)의 광폭 쪽 것
		hit = BossFrenzySkill.built(BossFrenzySkill.data_of(e), e)
	elif a.size() > 5:  # 여섯째 인자: 그 차례의 공격 (다른 대장과 견줄 때, 예: 시마즈 1 = 어깨 밀어 돌진)
		hit = e.attack.patterns[int(a[5])]
	var named := OS.get_environment("HH_CLIP_KIND")  # 종류 번호나 자료 안 이름(Gu_chop)으로 고른 공격 (이어치기·변신 뒤 것까지)
	if named != "":
		hit = _find(e.data, named, {})
		print("DCLIP 고름 %s → %s" % [named, hit.move_name if hit else "없음"])
	for hand in a[4].split("-", false):
		var landed := int(e.get_meta(BossDebuff.LANDED, 0))
		var broken := int(e.get_meta(BossDebuff.BROKEN, 0))
		await _show(main, e, p, hit, hand)
		var most := 0
		var sum := 0
		for n in _draws:
			most = maxi(most, n)
			sum += n
		print("DCLIP 그리기 %s 평균 %.1f 최대 %d (%d칸)" % [hand, float(sum) / maxi(_draws.size(), 1), most, _draws.size()])
		var tri := 0
		for n in _prims:
			tri += n
		print("DCLIP 세모 %s 평균 %d 최대 %d 틀마다 %s" % [hand, tri / maxi(_prims.size(), 1), Array(_prims).max(), Array(_prims).slice(0, 140)])
		_prims.clear()
		_draws.clear()
		print("DCLIP %s mode %d hand %s landed %d broken %d frames %d" % [a[1], mode, hand, int(e.get_meta(BossDebuff.LANDED, 0)) - landed, int(e.get_meta(BossDebuff.BROKEN, 0)) - broken, _n])
	_times.close()
	quit()


func _find(r: Resource, named: String, seen: Dictionary) -> EnemyAttackData:
	if r == null or seen.has(r):
		return null
	seen[r] = true
	if r is EnemyAttackData and (str(int((r as EnemyAttackData).kind)) == named or r.resource_scene_unique_id == named):
		return r
	for q in r.get_property_list():
		if not (int(q["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		var v: Variant = r.get(q["name"])
		for x: Variant in (v if v is Array else [v]):
			if x is Resource:
				var got := _find(x, named, seen)
				if got:
					return got
	return null


func _show(main: Node, e: Enemy, p: Player, d: EnemyAttackData, hand: String) -> void:
	var c := p.get_node("SkillCaster") as SkillCaster
	BossDebuff.clear(e)
	p.cc_guard = CcGuard.new()
	if hand == "mute":  # 글을 가리고 가만히 (12-24 읽히는지 판): 벗어나는 법 한마디를 안 띄운다
		if d.debuff:
			d.debuff.word = ""
	if hand == "read":  # mute와 같되 글은 게임 그대로 (보통은 늘 뜬다)
		hand = "mute"
	for sk in EnemySprite3D.rig_of(e).find_children("*", "Skeleton3D", true, false) if EnemySprite3D.rig_of(e) else []:
		print("DCLIP 척추 뼈 Hips·Spine02·Spine01·Spine = ", [&"Hips", &"Spine02", &"Spine01", &"Spine"].map(func(b: StringName) -> int: return (sk as Skeleton3D).find_bone(b)))
	var began := -1
	for f in 1500:
		if main.call("is_choosing"):
			(main.get("seal_choice") as SealChoice).pick(0)
		for x in e.get_parent().get_children():  # 대장만 남긴다 (사슬이 잘 보이게)
			if x is Enemy and x != e:
				x.queue_free()
		e.health.current = e.health.max
		p.health.current = p.health.max
		var a := e.attack
		if began < 0:
			var want := 110.0 if hand == "near" else 330.0 if d.debuff and d.kind == EnemyAttackData.Kind.SLAM else d.radius * 0.7 if d.debuff and d.kind == EnemyAttackData.Kind.CONE else minf(d.length * 0.8, 380.0) if d.debuff else clampf(d.min_range + 40.0, 200.0, 380.0)
			var off := p.global_position - e.global_position
			p.set_move_input(off.normalized() * signf(want - off.length()) if absf(off.length() - want) > 24.0 else Vector2.ZERO)
			if hand == "mute" and a.state == EnemyAttack.State.WINDUP and a.data == d and off.length() < want - 100.0:  # 스스로 코앞에서 시작한 것은 버린다
				a.cancel()
			if hand == "mute" and a.state == EnemyAttack.State.READY and off.length() < want - 40.0:  # 대장이 먼저 붙어 버리면 (와키) 거는 거리로 되돌린다
				p.global_position = e.global_position + (off.normalized() if off.length() > 1.0 else Vector2.DOWN) * want
				off = p.global_position - e.global_position
			if a.state == EnemyAttack.State.READY and not a.is_chaining() and not e.is_stunned() and (absf(off.length() - want) < 60.0 or (f > 200 and off.length() > d.min_range and off.length() < d.trigger_range)):
				a.last_kind = -1
				AttackSwap.to(a, d)
				a.hold_left = 0.0
				a._cooldown = 0.0
			if a.state == EnemyAttack.State.WINDUP and a.data == d:
				began = f
				_from = p.global_position
				if hand == "mute":  # 대장과 맞서 있다가 맞는다 (거리 맞추느라 등진 채로 찍히지 않게)
					p.facing = -off.normalized()
			elif f % 200 == 199:
				print("DCLIP 기다림 f %d 거리 %d 상태 %d 지금 %s 화면안 %s 미룸 %s 멈춤 %.1f" % [f, off.length(), a.state, a.data.move_name, not a.start_check.is_valid() or bool(a.start_check.call(e.global_position)), a.big_defer.is_valid() and bool(a.big_defer.call()), a.hold_left])
			await process_frame
			continue
		var t := (f - began) / 60.0
		var run := BossDebuff.of(e)
		var away := (p.global_position - e.global_position).normalized()
		p.set_move_input(away if hand == "walk" and run else (away.orthogonal() if hand == "miss" and t > 0.35 and t < 1.1 else Vector2.ZERO))
		if hand == "skate":
			_skate(e, p, d)
		var fl := BossDebuff.floor_of(e)
		if fl and (hand == "wade" or hand == "cut"):  # 꿀 위를 거닐기 · 연기를 가로질러 내닫기 (29)
			_held += 1
			if hand == "wade":
				p.set_move_input(Vector2.from_angle(_held / 26.0) if _held > 20 else Vector2.ZERO)
			elif _held == 48 or _held == 100:
				p.request_dash(away.orthogonal() * (1.0 if _held == 48 else -1.0))
		elif fl and hand == "free":  # 화면에 깔리는 것 (눈보라·연기): 0.35초 뒤 화살표 쪽(바람이 부는 쪽, 없으면 대장 반대)으로 내닫고, 걷어 낸 뒤 계속 걷는다
			_held += 1
			var to := fl.dir if fl is Whiteout and fl.dir != Vector2.ZERO else away
			if _held >= 22 and _held < 90 and (_held - 22) % 24 == 0:
				p.request_dash(to)
			p.set_move_input(to if _held >= 22 and _held < 90 else Vector2.ZERO)
		elif hand == "break" and run is BossCage:
			var c2 := run as BossCage
			var i := c2.angles.size() / 2
			_held += 1
			if c2.standing(i):
				p.facing = Vector2.from_angle(c2.angles[i])
				if _held % 24 == 0:
					c2.strike(p.facing)
			else:
				p.set_move_input(Vector2.from_angle(c2.angles[i]))
		elif hand == "free" and run:
			_held += 1
			if _held > 21 and not p.is_dashing():
				if _held == 22 or (_held > 40 and run is BossFuse and (run as BossFuse).loops == 1):
					p.request_dash((run as BossCage).way_out() if run is BossCage else (run as BossGrab).aim if run is BossGrab else -away if run is BossFling else away)  # 화살표가 가리키는 쪽으로
				elif _held % 6 == 0:
					c.combo_tap()
		else:
			_held = 0
		await _shot()
		if a.state == EnemyAttack.State.RECOVER and _from != Vector2.INF:
			print("DCLIP 친 칸 %d" % _n)
			print("DCLIP 자리: 대장 %s 과녁 %s 영웅 %s 카메라 %s 배율 %s" % [e.global_position, a.target_point, p.global_position, root.get_camera_2d().get_screen_center_position(), root.get_camera_2d().zoom])
			for h in root.find_children("*", "", true, false):
				if h is BossHitFx and not (h as BossHitFx)._puffs.is_empty():
					print("DCLIP 먼지 자리 %s z %d 보임 %s 부모 %s" % [h._puffs[-1], h.z_index, h.is_visible_in_tree(), h.get_parent().name])
			print("DCLIP 친 순간: 예고 뒤 %.0fpx 옮김, 과녁까지 %.0f (반지름 %.0f), %.2f초" % [p.global_position.distance_to(_from), p.global_position.distance_to(a.target_point), a.data.radius, t])
			_from = Vector2.INF
		var line := "상태 %d %s kind %d 예고 %.2f 잇기 %s 디버프 %s" % [a.state, a.data.move_name, a.data.kind, a.data.windup, a.is_chaining() or a.is_chain_hit(), run != null]
		if line != _line:
			_line = line
			print("DCLIP [%d] %.2f초 %s" % [_n, t, line])
		if t > 4.2:
			return


## 젖은 바닥 위: 띠를 따라 걷기 0.6 → 손 뗌 0.6 → 되돌아 걷기 0.6 → 손 뗌 0.6 → 옆으로 내닫기.
func _skate(e: Enemy, p: Player, _d: EnemyAttackData) -> void:
	var f := MetaRef.live(e, BossDebuff.FIELD) as SlipField
	if f == null:
		p.set_move_input(Vector2.ZERO)
		_wet = 0.0
		return
	_wet += 1.0 / 60.0
	var step := int(_wet / 0.6)
	p.set_move_input([f.dir, Vector2.ZERO, -f.dir, Vector2.ZERO][step] if step < 4 else Vector2.ZERO)
	if step == 4 and not p.is_dashing() and _wet < 2.45:
		p.request_dash(f.dir.orthogonal())


var _wet := 0.0
var _held := 0
var _from := Vector2.INF
var _line := ""


var _draws := PackedInt32Array()
var _prims := PackedInt32Array()


func _shot() -> void:
	await RenderingServer.frame_post_draw
	_draws.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_prims.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	root.get_texture().get_image().save_png("%s/f_%03d.png" % [_out, _n])
	_times.store_line("%d f" % roundi(_n * 1000.0 / 60.0))
	_n += 1
