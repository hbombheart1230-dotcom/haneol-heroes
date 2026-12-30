extends "res://tools/shots/boss_film_base.gd"
## 대장 기술 보관 영상 (12-30, 버릴 가지 probe/enemy-film-38): 자료를 읽어 그 대장의 공격을 하나씩 시키고 예고부터 흔적이 사라질 때까지 60틀로 찍는다.
## … --resolution 720x1680 --fixed-fps 60 -s res://tools/shots/boss_skills_film.gd -- <출력> <전장> <영웅> <몫-몫…>
## 몫: m0·m1·m2 = 그 난이도의 공격 (앞 몫에서 찍은 것과 사슬이 같으면 안 찍음), f0·f1·f2 = 광폭 들기 + 광폭 때 것, p0·p1·p2 = 필살 (못 품·품·작은 필살)
## 낸다: <출력>/<이름>.mp4 (60틀), 줄 [move] 자료 목록 · [film] 이름|난이도|꼬리표|틀 수|예고 시작들|친 때들|맞은 때들

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	process_frame.connect(func() -> void:
		GameTime.film_ms = 100000 + roundi(Engine.get_process_frames() * 1000.0 / 60.0)
		HeroHitFlash.fake_ms = GameTime.film_ms)
	GameSettings.settings_path = OS.get_user_data_dir() + "/boss_film_%d.cfg" % OS.get_process_id()
	for part in a[3].split("-", false):
		await _open(StringName(a[1]), StringName(a[2]), int(part.substr(1)))
		match part[0]:
			"m": await _moves()
			"f": await _frenzy()
			"p": await _pilsal()
			"w":  # 바닥 방해가 걸음을 바꾸나: 마른 데서 한 번, 깔린 뒤 몇 번 걷다 손을 뗀다
				_walk = 0
				physics_frame.connect(_walk_tick)
				await _frenzy()
				physics_frame.disconnect(_walk_tick)
				_walk = -1
		RenderingServer.render_loop_enabled = true
		await _close(_main)
	print("[film] done")
	quit()


## 이 난이도의 공격: 칼질 → 목록 → 떨쳐 내기 → 따라붙는 내닫기 → 끌어당기는 바람.
func _moves() -> void:
	var list: Array = []
	if _e.attack.basic:
		for s in _e.attack.basic._swings:
			list.append(["기본", s])
	for d in _all():
		list.append(["뽑기" if d.draw_name != "" else "기술", d])
	var f := BossFrame.of(_e)
	if f and f.brace and f.brace.attack:
		list.append(["떨쳐내기", f.brace.attack])
	var i := 0
	for m in list:
		i += 1
		_tell(m[0], m[1])
		var key := "%s %s" % [m[0], _name(m[1])]
		if _seen_chain.get(key, "") == _sig(m[1]):
			continue
		_seen_chain[key] = _sig(m[1])
		await _one_move("m%d_%02d" % [_mode, i], "%s|%s" % [m[0], _name(m[1])], m[1], false)
		if _chain(m[1]).any(func(x: EnemyAttackData) -> bool: return x.follow_if_evaded):
			await _one_move("m%d_%02d_dodge" % [_mode, i], "%s 피하면|%s" % [m[0], _name(m[1])], m[1], true)
	if _mode == 0 and _chase:
		await _chase_clip()
	if _mode == 0 and _tide > 0.0:
		await _tide_clip()
	if _mode == 0 and BossFarWind.data_of(_e):
		await _wind_clip()


func _one_move(id: String, tag: String, d: EnemyAttackData, dodge: bool) -> void:
	if not (_name(d) in ["올가미 던지기", "긴 혀 끌기", "꼬리 휘두르기"]):  # 39: 이 셋만
		return
	var a := _e.attack
	for i in 200:  # 앞 공격의 회복·붙잡힘이 끝날 때까지
		if a.state == READY and not a.is_chaining() and not _e.is_stunned() and not _e.has_meta(BossFrenzySkill.DEBUFF):
			break
		await _step()
	_place(_reach(d))
	for i in 40:
		await _step()
	_place(_reach(d))
	_begin(id)
	for i in 20:
		await _step()
	a.last_kind = -1
	a.first_use.clear()
	a._chained = false
	var ok := false
	for i in 90:
		a.last_kind = -1
		var put := AttackSwap.basic(a, d) if CommanderBasic.is_basic(d) else AttackSwap.to(a, d)
		if put and a.begin_windup(_e.global_position, _p):
			EnemyActions.on_windup(_e)
			ok = true
			break
		await _step()
	var dashed := false
	for i in LONGEST:
		if not ok or (a.state == READY and not a.is_chaining() and not _e.has_meta(BossFrenzySkill.DEBUFF)):
			break
		var out := (_p.global_position - _e.global_position).normalized()
		var band := d.kind in [EnemyAttackData.Kind.SLAM, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.CHARGE] and d.width <= d.length  # 띠는 옆으로, 부채·원은 뒤로 물러나 피한다
		if dodge and not dashed and a.state == EnemyAttack.State.WINDUP and a.strike_left() < 0.24:
			dashed = _p.request_dash(out.orthogonal() if band else out)
		await _step()
	for i in TAIL:
		await _step()
	_end(id, tag + ("" if ok else "|못 시작"))


func _chase_clip() -> void:
	_place(620.0)
	_stg.chase = _chase
	_e.attack.hold_left = 0.0
	_begin("m0_chase")
	for i in 20:
		await _step()
	_free_fight = true
	_e.attack.hold_left = 0.0
	_e.attack._cooldown = 9.0
	var ok := false
	for i in 60:
		_e.attack._cooldown = 9.0
		ok = _chase.go_now()
		if ok:
			break
		await _step()
	for i in 5:
		_e.attack._cooldown = 9.0
		await _step()
	while _chase.busy() and _n < 600:
		_e.attack._cooldown = 9.0
		await _step()
	_free_fight = false
	for i in 50:
		await _step()
	_stg.chase = null
	_end("m0_chase", "움직임|따라붙는 내닫기" + ("" if ok else "|못 시작"))


func _wind_clip() -> void:
	_place(BossFarWind.data_of(_e).far_px + 40.0)
	_begin("m0_wind")
	for i in 20:
		await _step()
	_free_fight = true
	var w := _e.get_meta(BossFarWind.META) as BossFarWind
	w.cool = 0.0
	w.far = 99.0
	for i in 600:
		_e.attack._cooldown = 9.0
		if i < 60 and w.state == BossFarWind.State.WAIT:
			_e.attack.hold_left = 0.0
			w.cool = 0.0
			w.far = 99.0
		elif w.state == BossFarWind.State.WAIT:
			break
		await _step()
	_free_fight = false
	for i in TAIL:
		await _step()
	_end("m0_wind", "움직임|끌어당기는 바람")


func _tide_clip() -> void:
	_place(260.0)
	_begin("m0_tide")
	for i in 20:
		await _step()
	_tide_on = true
	for i in 150:
		await _step()
	_tide_on = false
	for i in 20:
		await _step()
	_end("m0_tide", "움직임|조류")


var _walk := -1  ## 바닥이 깔린 뒤 지난 틱 (-1 = 안 씀)


func _walk_tick() -> void:
	if _n < 0 or not is_instance_valid(_p):
		return
	var wet := _p.hinder.slipping()
	if wet or _walk > 0:
		_walk += 1
	var k := (_walk - 1) % 60 if _walk > 0 else _n
	_p.set_move_input(Vector2(1.0 if (_walk / 60) % 2 == 0 else -1.0, 0) if k < 15 else Vector2.ZERO)
	print("[walk] %d t%d k%d x%.1f y%.1f 젖음%d" % [_n, _walk, k, _p.global_position.x, _p.global_position.y, int(wet)])


## 광폭: 문턱 아래로 깎는 순간부터 포효·첫 기술이 끝날 때까지, 그 뒤 광폭 목록에 새로 든 것·밀고 당기기, 견주기로 첫 기술 하나.
func _frenzy() -> void:
	var before := {}
	for d in _all():
		before[_name(d)] = _sig(d)
		_tell("광폭 전", d)
	_place(260.0)
	for i in 40:
		await _step()
	_begin("f%d_enter" % _mode)
	for i in 20:
		await _step()
	_keep_hp = false
	_free_fight = true
	_e.attack.hold_left = 0.0
	_e.health.current = maxi(roundi(_e.health.max * 0.08), 1)
	BossPhases.on_damaged(_e)
	var bb := BossBigBeat.of(_e)
	for i in 60 * 25:
		if bb and bb.clock:  # 체력을 한 번에 깎아 걸린 필살이 첫 기술을 가로막지 않게 (필살은 따로 찍는다)
			bb.clock.pending = false
			bb.clock.owed = 0
		var fs := BossFrenzySkill.of(_e)
		if BossFrenzy.on(_e) and not _e.has_meta(BossFrenzy.PENDING) and not BossFrenzyRoar.roaring(_e) and (BossFrenzySkill.data_of(_e) == null or (fs and not fs.first)):
			break
		await _step()
	_free_fight = false
	_keep_hp = true
	for i in 420:  # 지옥: 디버프 뒤에 따라오는 것까지
		if not _e.has_meta(BossFrenzySkill.DEBUFF) and _e.attack.state == READY and not _e.attack.is_chaining():
			break
		await _step()
	for i in TAIL:
		await _step()
	_end("f%d_enter" % _mode, "광폭|광폭 들기와 첫 기술")
	if _walk >= 0:
		return
	var i := 0
	var list: Array = []
	for d in _all():
		_tell("광폭 뒤", d)
		if before.get(_name(d), "") != _sig(d) or list.is_empty():
			list.append(d)
	var feel := _e.data.boss_feel
	for d in [feel.frenzy_push, feel.frenzy_pull]:
		if d:
			list.append(BossFrenzySwap.live(_e, d))
			_tell("밀고 당기기", list[-1])
	for d in list:
		i += 1
		var key := "광폭 " + _name(d)
		if _seen_chain.get(key, "") == _sig(d):  # 앞 난이도에서 찍은 것과 같다
			continue
		_seen_chain[key] = _sig(d)
		await _one_move("f%d_%02d" % [_mode, i], "광폭|%s" % _name(d), d, false)


## 필살: 못 푼 것(치지 않고 서성임) → 푼 것(답을 아는 손) → 답 없는 작은 필살.
func _pilsal() -> void:
	var c := _p.get_node("SkillCaster") as SkillCaster
	_free_fight = true
	_tide_on = true
	var ad := BossPilsalAnswer.data_of(_e)
	print("[pilsal] %s 답 %s 큰 것 %d번" % [BossBigBeat.of(_e).data.label if BossBigBeat.of(_e) else "없음", ad.resource_path if ad else "없음", ad.big_count if ad else 0])
	var late := ad != null and not ad.big_first  # 소다: 광폭 전 필살은 모두 작은 것, 큰 것은 광폭에서만
	for take in [["small", "stroll", 0], ["fail", "stroll", 0], ["solve", "know", 0]] if late else [["fail", "stroll", 0], ["solve", "know", 0], ["small", "stroll", 1]]:
		if take[0] != "fail" and ad == null:
			continue
		if late and take[0] == "fail":
			await _into_frenzy(_main, _e, _p)
		_nth = ad.big_count if int(take[2]) == 1 else 0
		var id := "p%d_%s" % [_mode, take[0]]
		var auto := _p.get_node("AutoAttack") as Node
		auto.process_mode = Node.PROCESS_MODE_INHERIT if take[1] == "know" else Node.PROCESS_MODE_DISABLED
		_place(220.0)
		_was_armed = false
		_dir = id
		var r: Dictionary = await _one(_main, _e, _p, c, take[1])
		if _n < 0:
			print("[film] %s|못 찍음" % id)
			continue
		_p.set_move_input(Vector2.ZERO)
		for i in 130:
			_e.attack.hold(0.3)
			await _step()
		_end(id, "필살 %s|%s|%s" % [take[0], BossBigBeat.of(_e).data.label, r])


func _frame(armed: bool) -> void:
	if armed and not _was_armed:
		if _n >= 0:  # 접혔다 다시 걸린 것: 앞 그림은 버린다
			for f in DirAccess.get_files_at(_dir):
				DirAccess.remove_absolute(_dir + "/" + f)
			_begin(_dir.get_file())
		else:
			_begin(_dir)
	_was_armed = armed
	await _step()


func _play(e: Enemy, p: Player, c: SkillCaster, hand: String, f: int) -> void:
	_tide_on = _n >= 0
	if _n < 0 and f % 60 == 59 and p.global_position.distance_to(e.global_position) > 420.0:  # 기다리는 동안 멀어지면 필살이 시작 못 한다
		_place(220.0)
	if hand == "know":
		super(e, p, c, hand, f)
	else:
		p.set_move_input(Vector2.ZERO if e.has_meta(PilsalRange.LOCKED) else Vector2(1.0 if f % 60 < 30 else -1.0, 0))
