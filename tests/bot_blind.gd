class_name BotBlind
extends RefCounted
## 봇 관문 (12-26): 숨은 값을 읽나. HH_BOT_BLIND=trace|swap|slam|late|next|off|arrow|size|body|all — 봇이 판단하는 한 틱 동안만 화면에 안 드러난 값을 흔들고 곧바로 되돌린다.
## 봇이 드러난 것만 본다면 흔든 판과 안 흔든 판(trace)의 입력이 같은 씨앗에서 끝까지 같다. 견주기: tools/sim/ap/blind_gate.gd.
##  slam  안 보이는 내려치기의 떨어질 자리 (바닥·추·그림자가 없는 동안만)
##  late  늦게 칠지·얼마나 (고리가 다 차기 전, 그 난이도의 번쩍이 미리 알려 주지 않을 때만)
##  next  예고 중이 아닌 적의 다음 공격까지 남은 시간·겨눔
##  off   화면 밖 적의 자리(같은 쪽으로 더 멀리)·겨눔. 어느 쪽인지는 안 흔든다: 봇은 대략의 방향은 아는 것으로 둔다. 자리는 BotSight.at의 답에만 흔든다 (물체는 안 옮긴다)
##  arrow 화면 밖 화살의 자리(같은 길)·방향
##  size  화살의 판정 반지름·빠르기·방향, 적의 접촉 피해와 그 규칙, 적 충돌체의 크기 (화면에 보이는 것도): 봇은 그려진 크기와 보인 움직임만 쓴다 (BotGuess)
##  body  화면 밖 적·화살을 진짜로 더 멀리 옮겨 둔다: BotSight를 안 거치고 (게임의 도움 함수 등) 읽는 것까지 찾는다. 옮기기는 그 자체로 판을 갈라놓으므로 (12-26),
##        입력이 먼저 갈린 것만 샘이고 세계가 먼저 갈리면 거기까지만 본 것이다 (흠이 아니다)
##  swap  예고의 값을 모두 바꿨다 되돌리기만 (봇은 못 본다): 관문의 바꾸기가 판을 안 바꾸는지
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
	if MODE == "swap":
		swap_only(list)
	shake(bot, list, MODE)
	var done: bool = BotDecision.tick(bot, list, wave, tap, r)
	BotSight.shake = Callable()
	SimWorld.body_shake = 0.0
	BotSwap.back_to(n)
	_trace(bot, list, wave, tap, w)
	return done


## 예고의 값을 모두 바꿨다 되돌리기만 한다 (봇은 못 본다): 이 갈래의 세계가 trace와 끝까지 같으면 값 바꾸기는 판을 안 바꾼다.
static func swap_only(list: Array) -> void:
	var n := BotSwap.mark()
	for e: Enemy in list:
		var a := e.attack
		if a != null:
			for key: StringName in [&"target_point", &"aim_origin", &"aim_dir"]:
				_swap(a, key, (a.get(key) as Vector2).orthogonal() + Vector2(37, 11))
			for key: StringName in [&"late_hold", &"_cooldown", &"hold_left"]:
				_swap(a, key, float(a.get(key)) + 0.7)
	BotSwap.real(func() -> void: pass)  # 손이 게임을 건드릴 때 하는 되돌림·다시 바꿈도 한 번
	BotSwap.back_to(n)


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
		if mode == "body" and out and not BotSight.ring_seen(bot, e):
			BotSwap.move(e, outward(e.global_position, bot.player.global_position))  # 참자리: 관문이 흔드는 곳
			shaken += 1
	if has(mode, "size"):
		_sizes(bot, list)
	if has(mode, "off") or has(mode, "arrow"):
		BotSight.shake = _farther.bind(mode)
	if mode in ["arrow", "body", "all"] and bot.spawner != null:
		for n in bot.spawner.get_children():
			if n is EnemyArrow and FightSense.on_screen(bot.spawner, (n as Node2D).global_position) == 0:  # 참자리: 관문이 흔들 화살 고르기
				if mode == "body":
					BotSwap.move(n, outward((n as Node2D).global_position, bot.player.global_position))  # 참자리: 관문이 흔드는 곳
				_swap(n, &"direction", ((n as EnemyArrow).direction as Vector2).orthogonal())


static func _sizes(bot: StageSim, list: Array) -> void:
	var done := {}  # 적 자료는 여럿이 함께 쓴다: 두 번 뒤집으면 제자리다
	for e: Enemy in list:
		_swap(e, &"contact_damage", 0 if e.contact_damage > 0 else 10)
		if e.data != null and not done.has(e.data):
			done[e.data] = true
			_swap(e.data, &"contact_only_attacking", not e.data.contact_only_attacking)
	SimWorld.body_shake = 25.0
	for n in (bot.spawner.get_children() if bot.spawner != null else []):
		if n is EnemyArrow:
			_swap(n, &"radius", (n as EnemyArrow).radius + 30.0)
			_swap(n, &"player_radius", (n as EnemyArrow).player_radius + 10.0)
			_swap(n, &"speed", (n as EnemyArrow).speed * 1.6)
			_swap(n, &"direction", ((n as EnemyArrow).direction as Vector2).orthogonal())


## BotSight.at이 화면 밖 물체의 진짜 자리로 쓸 값을 더 바깥으로 (물체는 그대로).
static func _farther(n: Node2D, at: Vector2, me: Vector2, mode: String) -> Vector2:
	if not has(mode, "arrow" if n is EnemyArrow else "off"):
		return at
	shaken += 1
	return outward(at, me)


## 순수: 더 바깥으로 (여전히 화면 밖). 봇이 아는 방향(BotSight.TURN으로 뭉뚱그린 것)이 끝자리 때문에 넘어가면 조금 더 민다: 드러난 것은 같아야 한다.
static func outward(at: Vector2, from: Vector2) -> Vector2:
	var step := deg_to_rad(BotSight.TURN)
	for k in 8:
		var to := at + (at - from).normalized() * (160.0 + 7.0 * k)
		if snappedf((to - from).angle(), step) == snappedf((at - from).angle(), step):
			return to
	return at


## 늦게 칠 것이 아직 안 드러났나.
static func hidden_hold(a: EnemyAttack) -> bool:
	return a.state == EnemyAttack.State.WINDUP and not a._holding and not a._chain_hit and not a.is_shoot() and not TellShowData.get_default().no_floor(a.tell_level)


static func _swap(o: Object, key: StringName, v: Variant) -> void:
	BotSwap.put(o, key, v)
	shaken += 1


## 판단하기 앞의 세계 (적의 자리·체력·예고, 날아가는 화살, 영웅 자리·체력) 도장: 입력보다 이것이 먼저 갈리면 봇이 아니라 관문이 판을 바꾼 것이다.
static func world(bot: StageSim, list: Array) -> int:
	var s: Array = [bot.player.health.current, bot.player.global_position]
	for e: Enemy in list:
		s.append_array([e.global_position, e.health.current])  # 참자리: 관문의 세계 도장
		var a := e.attack
		if a != null:
			s.append_array([a.state, a._timer, a._cooldown, a.hold_left, a.late_hold, a.aim_origin, a.aim_dir, a.target_point])
	for n in (bot.spawner.get_children() if bot.spawner != null else []):
		if n is EnemyArrow:
			s.append_array([(n as Node2D).global_position, (n as EnemyArrow).direction])  # 참자리: 관문의 세계 도장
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
			what.append("고리[대장 %.0fpx %s, 선 %s]" % [e.global_position.distance_to(p.global_position), "화면 안" if SimHuman.visible(bot, e) else "화면 밖", "보임" if BotSight.ring_seen(bot, e) else "안 보임"])  # 참자리: 관문의 기록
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
