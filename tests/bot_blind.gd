class_name BotBlind
extends RefCounted
## 봇 관문 (12-26): 숨은 값을 읽나. HH_BOT_BLIND=trace|slam|late|next|off|arrow|all — 봇이 판단하는 한 틱 동안만 화면에 안 드러난 값을 흔들고 곧바로 되돌린다.
## 봇이 드러난 것만 본다면 흔든 판과 안 흔든 판(trace)의 입력이 같은 씨앗에서 끝까지 같다. 견주기: tools/sim/ap/blind_gate.gd.
##  slam  안 보이는 내려치기의 떨어질 자리 (바닥·추·그림자가 없는 동안만)
##  late  늦게 칠지·얼마나 (고리가 다 차기 전, 그 난이도의 번쩍이 미리 알려 주지 않을 때만)
##  next  예고 중이 아닌 적의 다음 공격까지 남은 시간·겨눔
##  off   화면 밖 적의 자리(같은 쪽으로 더 멀리)·겨눔. 어느 쪽인지는 안 흔든다: 봇은 대략의 방향은 아는 것으로 둔다 (BotSight.veil)
##  arrow 화면 밖 화살의 자리·방향
## 판단하는 도중에 손이 게임을 건드리는 순간 (내닫기·톡·반격·모으기 = BotSwap.real)은 진짜 값이다: 게임이 흔든 값으로 회피와 타격을 셈하면 봇이 안 새도 판이 갈린다 (12-26 첫 관문의 흠).
## 봇이 쓰는 값만 본다. 고리가 차는 시간·대장 체력처럼 화면에 있는 것은 안 흔든다. 난수를 안 쓴다.

static var MODE: String = OS.get_environment("HH_BOT_BLIND")
static var FILE: String = OS.get_environment("HH_BOT_BLIND_FILE")  ## 틱마다의 입력을 적을 파일
static var shaken := 0
static var _out: FileAccess = null
static var _n := 0


static func tick(bot: StageSim, list: Array, wave: String, tap: Array, r: Dictionary) -> bool:
	if MODE == "":
		return BotDecision.tick(bot, list, wave, tap, r)
	var w := world(bot, list)
	var n := BotSwap.mark()
	shake(bot, list, MODE)
	var done: bool = BotDecision.tick(bot, list, wave, tap, r)
	BotSwap.back_to(n)
	_trace(bot, list, wave, tap, w)
	return done


static func has(mode: String, what: String) -> bool:
	return mode == what or mode == "all"


static func shake(bot: StageSim, list: Array, mode: String) -> void:
	for e: Enemy in list:
		var a := e.attack
		var out := not SimHuman.visible(bot, e)
		if a != null:
			if has(mode, "slam") and BotSight.unseen_spot(a):
				_swap(a, &"target_point", a.target_point + Vector2(70, 0).rotated(a.windup_serial))
			if has(mode, "late") and hidden_hold(a):
				_swap(a, &"late_hold", a.late_hold + 0.25)
			if has(mode, "next") and a.state != EnemyAttack.State.WINDUP:
				_swap(a, &"_cooldown", a._cooldown + 0.7)
				_swap(a, &"hold_left", a.hold_left + 0.7)
				_swap(a, &"aim_dir", a.aim_dir.orthogonal())
				_swap(a, &"target_point", a.target_point + Vector2(70, 0))
			if has(mode, "off") and out:
				_swap(a, &"aim_dir", a.aim_dir.orthogonal())
				_swap(a, &"target_point", a.target_point + Vector2(0, 90))
		if has(mode, "off") and out and not ringed(bot, e):
			BotSwap.move(e, outward(e.global_position, bot.player.global_position))
			shaken += 1
	if has(mode, "arrow") and bot.spawner != null:
		for n in bot.spawner.get_children():
			if n is EnemyArrow and FightSense.on_screen(bot.spawner, (n as Node2D).global_position) == 0:
				BotSwap.move(n, outward((n as Node2D).global_position, bot.player.global_position))
				shaken += 1
				_swap(n, &"direction", ((n as EnemyArrow).direction as Vector2).orthogonal())


## 순수: 더 바깥으로 (여전히 화면 밖). 봇이 아는 방향(BotSight.TURN으로 뭉뚱그린 것)이 끝자리 때문에 넘어가면 조금 더 민다: 드러난 것은 같아야 한다.
static func outward(at: Vector2, from: Vector2) -> Vector2:
	var step := deg_to_rad(BotSight.TURN)
	for k in 8:
		var to := at + (at - from).normalized() * (160.0 + 7.0 * k)
		if snappedf((to - from).angle(), step) == snappedf((at - from).angle(), step):
			return to
	return at


## 광폭 고리의 선이 지금 화면 안에 그려져 있는 대장: 휜 선이 가운데를 알려 주므로 대장이 화면 밖이라도 숨은 자리가 아니다. 선도 화면 밖이면 숨은 자리다. (고리와 고리 사이 0.06초 빈 틈은 보던 것으로 친다)
static func ringed(bot: StageSim, e: Enemy) -> bool:
	var m: Variant = e.get_meta(FrenzyRing.META) if e.has_meta(FrenzyRing.META) else null
	var ring: FrenzyRing = m as FrenzyRing if is_instance_valid(m) else null
	var half: Vector2 = bot.spawner.view_half() if bot.spawner and bot.spawner.is_inside_tree() else Vector2.INF
	var cam := bot.spawner.get_viewport().get_camera_2d() if half != Vector2.INF else null
	if ring == null or cam == null:
		return false
	var view := Rect2(CameraView.center(cam) - half, half * 2.0)
	return ring.pulses.any(func(q: Dictionary) -> bool:
		return float(q["t"]) < maxf(ring.data.art_time(), ring.data.every) and line_in(view, q["c"], FrenzyRing.radius_at(float(q["r"]), float(q["t"]), ring.data)))


## 순수: 가운데 c, 반지름 r인 원의 선이 이 네모 안을 지나나 (가장 가까운 점은 선 안쪽, 가장 먼 모서리는 바깥쪽).
static func line_in(view: Rect2, c: Vector2, r: float) -> bool:
	var near := c.clamp(view.position, view.end)
	var far := Vector2(maxf(absf(view.position.x - c.x), absf(view.end.x - c.x)), maxf(absf(view.position.y - c.y), absf(view.end.y - c.y)))
	return c.distance_to(near) <= r and far.length() >= r


## 늦게 칠 것이 아직 안 드러났나.
static func hidden_hold(a: EnemyAttack) -> bool:
	return a.state == EnemyAttack.State.WINDUP and not a._holding and not a._chain_hit and not a.is_shoot() and not TellShowData.get_default().no_floor(a.tell_level)


static func _swap(o: Object, key: StringName, v: Variant) -> void:
	BotSwap.put(o, key, v)
	shaken += 1


## 판단하기 앞의 세계 (적의 자리·체력, 영웅 체력) 도장: 입력보다 이것이 먼저 갈리면 봇이 아니라 관문이 판을 바꾼 것이다.
static func world(bot: StageSim, list: Array) -> int:
	var s: Array = [bot.player.health.current, bot.player.global_position]
	for e: Enemy in list:
		s.append_array([e.global_position, e.health.current])
	return s.hash()


## 틱 하나의 입력 한 줄: 앞은 견주는 값 (자리·걷기·바라봄·내닫기·탭·4번), "|" 뒤는 어디서 갈렸는지 읽을 글.
static func _trace(bot: StageSim, list: Array, wave: String, tap: Array, w: int) -> void:
	if FILE == "":
		return
	if _out == null:
		_out = FileAccess.open(FILE, FileAccess.WRITE)
	var p := bot.player
	var what := PackedStringArray()
	for a: EnemyAttack in BotEyes._info:
		var inf: Dictionary = BotEyes._info[a]
		what.append("%s:%s%s" % [inf["name"], inf["plan"], "(화면 밖)" if not SimHuman.visible(bot, inf["e"]) else ""])
		if inf.has("me") and BotSight.HIDE:
			var see := inf.merged({"a": a})  # 아직 못 알아챈 예고에는 "a"가 없다. 베낀 것이라 봇의 기억은 안 바뀐다
			what.append("%s@%s" % ["앎" if BotEyes.floor_known(see, EnemyAttack.now_sec()) else "모름", (BotSight.view(see, EnemyAttack.now_sec())[2] as Vector2).round()])
	for e: Enemy in list:
		if e.has_meta(FrenzyRing.META):
			what.append("고리[대장 %.0fpx %s, 선 %s]" % [e.global_position.distance_to(p.global_position), "화면 안" if SimHuman.visible(bot, e) else "화면 밖", "보임" if ringed(bot, e) else "안 보임"])
	_n += 1
	_out.store_line("%d %.3f %.3f %.3f %.3f %.2f %.2f %s %s %d %.3f %s | %d %s 적 %d %s" % [_n, p.global_position.x, p.global_position.y, p.move_input.x, p.move_input.y,
		p.facing.x, p.facing.y, p.is_dashing(), bot.charge.holding(), bot.charge.casts, float(tap[0]), bot.caster.is_counter_open(), w, wave, list.size(), " ".join(what) + " " + BotDecision.said])
	if _n % 60 == 0:
		_out.flush()


## 순수: 처음 갈린 줄 번호 (-1 = 끝까지 같음). 견주는 것은 "|" 앞만.
static func first_split(one: PackedStringArray, two: PackedStringArray) -> int:
	for i in mini(one.size(), two.size()):
		if one[i].get_slice("|", 0) != two[i].get_slice("|", 0):
			return i
	return -1 if one.size() == two.size() else mini(one.size(), two.size())


## 순수: 세계가 처음 갈린 줄 번호 (-1 = 없음). 입력이 갈린 줄보다 뒤면 봇이 샌 것, 같거나 앞이면 관문의 흠.
static func first_world(one: PackedStringArray, two: PackedStringArray) -> int:
	for i in mini(one.size(), two.size()):
		if one[i].get_slice("|", 1).strip_edges().get_slice(" ", 0) != two[i].get_slice("|", 1).strip_edges().get_slice(" ", 0):
			return i
	return -1
