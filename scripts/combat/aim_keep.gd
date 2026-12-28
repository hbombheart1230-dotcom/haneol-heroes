class_name AimKeep
extends RefCounted
## 겨눈 적 붙잡기 (AimKeepData, AutoAttack.keep). 친 적을 죽거나 숨거나 화면을 벗어날 때까지 겨눈다.
## 일부러 다른 적에게 걸어가면(intent_deg 안으로 intent_sec초) 옮기고, 서 있거나 물러나는 동안은 그대로.
## 필살 답 물체·세운 군기는 붙잡지 않고, 예전 규칙(RangedAim.nearest_rule)이 고를 때만 겨눈다 — 저절로 풀리지 않게.
## 끝까지 붙잡는 영웅(FULL = 세종·사임당, 27.1): 붙잡는 것은 정예부터. 졸병은 매번 앞쪽 가까운 적이고 (비슷하면 방금 치던 last),
## 졸병을 치다가 큰 적 쪽으로 손을 밀면 그 큰 적. 내닫기 뒤 첫 한 발은 내달은 쪽.
## 고르기(choose)는 상태를 바꾸지 않는다. 바꾸는 것은 친 순간(commit)과 걷기(tick)뿐.

enum Mode { OFF, MELEE_REACH, FULL }

var target: Enemy
## 마지막으로 친 것 (답 물체일 수도 있음): 발밑 표시가 따라간다.
var struck: Enemy
## 방금 친 졸병 (FULL).
var last: Enemy
## 내닫기 뒤 첫 한 발이 갈 쪽 (ZERO = 없음)과 남은 초.
var _dash := Vector2.ZERO
var _dash_left := 0.0
## 방금 걸어서 떠난 큰 적과 남은 초 (저절로 다시 고르지 않음).
var _left_big: Enemy
var _left_sec := 0.0
## 손가락으로 찍어 고른 졸병 (TapTarget): 쓰러지거나 안 보일 때까지. 큰 적은 target에 그대로 붙잡는다.
var picked: Enemy
var _walk := 0.0
var _since_look := 0.0


static func of(p: Player) -> AimKeep:
	var a := p.get_node_or_null(^"AutoAttack") as AutoAttack if p else null
	return a.keep if a else null


static func mode(d: BasicAttackData) -> Mode:
	return (d.aim_keep as Mode) if d and AimKeepData.get_default().on else Mode.OFF


static func rank(e: Enemy) -> int:
	if e == null or e.data == null:
		return 0
	if e.data.is_boss:
		return 3
	return 2 if MidBossArt.is_mid(e.data) else (1 if e.data.is_elite else 0)


## 적이 아니라 답 물체·세운 것 (사슬·도장·군기·방패벽): 붙잡지 않는다.
static func is_thing(e: Enemy) -> bool:
	return e.is_in_group(BossPilsalAnswer.GROUP) or e.has_meta(PilsalChainGauge.LEFT) or e.has_meta(BossFlag.NO_SLOW) \
		or (e.data != null and e.data.lifetime > 0.0)


## 겨눌 수 있는 화면. 끝까지 붙잡는 영웅은 정말 보이는 것만 (여백 0 — 27.1 재기: 여백 40px 안의 안 보이는 적에게 판마다 열 번 남짓 던졌다),
## remember면 화면을 살짝 벗어난 큰 적을 잊지 않을 여백까지.
static func view_of(p: Player, d: BasicAttackData, remember := false) -> Rect2:
	if mode(d) == Mode.FULL and not remember:
		return AimView.rect(p, 0.0)
	return AimView.rect(p, d.aim_on_screen_margin if d.aim_on_screen_margin >= 0.0 else AimKeepData.get_default().view_margin)


## 지금 칠 수 있게 보이는 산 적인가.
static func seen(e: Enemy, from: Vector2, view: Rect2) -> bool:
	return e.health != null and not e.health.is_dead() and not e.is_queued_for_deletion() and not EnemyLeap.is_hidden(e) \
		and not AuraTricks.hides(e, from) and on_screen(e, view)


## 발이나 몸 가운데가 화면 안.
static func on_screen(e: Enemy, view: Rect2) -> bool:
	return AimView.allows(view, e.global_position) \
		or (e.data != null and AimView.allows(view, e.global_position + e.data.sprite_offset * EnemySprite.look(e)))


func drop() -> void:
	target = null
	picked = null
	_walk = 0.0


## 이 적을 찍었다: 이 탭부터 이 적 (내닫기 뒤 첫 발·걸어 떠난 큰 적보다 먼저).
func pick(e: Enemy) -> void:
	_dash = Vector2.ZERO
	_left_sec = 0.0
	_walk = 0.0
	struck = e
	target = e if rank(e) > 0 else null
	picked = null if rank(e) > 0 else e
	HeadMark.put(e, HeadMark.Kind.PICK, AimKeepData.get_default().tap_mark_sec)


## 붙잡은 적이 아직 쓸 만하면 그 적, 아니면 null.
func held(p: Player, d: BasicAttackData, remember := false) -> Enemy:
	if is_instance_valid(picked) and p != null and mode(d) == Mode.FULL:
		if seen(picked, p.global_position, view_of(p, d, remember)):
			return picked
	if not is_instance_valid(target) or p == null:
		return null
	var m := mode(d)
	if m == Mode.OFF:
		return null
	var from := p.global_position
	var far := AimKeepData.get_default().keep_px if m == Mode.FULL else d.melee_range
	if target.global_position.distance_squared_to(from) > far * far or not seen(target, from, view_of(p, d, remember)):
		return null
	return target


## 이번 평타의 대상. far = 손 탭이 사거리 밖까지 보는 거리 (RangedAim.target과 같음).
func choose(a: AutoAttack, nodes: Array, far: float) -> Node2D:
	if nodes.is_empty():
		return null
	var d := a.stats()
	var old := RangedAim.nearest_rule(a, nodes, far)
	if old is Enemy and is_thing(old as Enemy):
		return old
	var h := held(a.player, d, d.aim_reach > 0.0)  # 멀리 치는 영웅은 화면 끝을 살짝 넘나드는 적을 놓지 않는다
	if _left_sec > 0.0:
		nodes = nodes.filter(func(n: Variant) -> bool: return not is_same(n, _left_big))
	if mode(d) == Mode.MELEE_REACH:
		if h == null or a.player.move_input.length() < 0.1:
			return h if h else old
		var other := walked_to(a.player, d, h, nodes)  # 끌어서 이동 = 플레이어 우선 (ComboLock과 같게): 다른 적에게 걸으면 바로 예전 규칙
		return h if other == null else (other if old == h else old)
	var from := a.player.global_position
	if _dash != Vector2.ZERO:
		var ahead := _best(nodes, from, d.ranged_range if d.use_ranged else d.melee_range, _dash, 0.0, view_of(a.player, d),
			cos(deg_to_rad(AimKeepData.get_default().dash_deg)))
		if ahead:
			return ahead
	if h and d.aim_reach > 0.0 and not on_screen(h, view_of(a.player, d)):  # 살짝 나간 적: 코앞의 보이는 적이 먼저, 못 치는 틈이면 놓는다
		var close := _best(nodes, from, AimKeepData.get_default().close_px, Vector2.ZERO, 0.0, view_of(a.player, d), -2.0)
		if close or not AimView.fights(h):
			h = null
	if h and (d.use_ranged or h.global_position.distance_to(from) <= d.melee_range):
		return h
	var n: Enemy = null
	if not d.use_ranged:  # 칼 영웅: 닿는 적이 먼저 (붙잡은 적이 멀면 그동안만)
		n = first(a, nodes, d.melee_range, true)
		if n == null and h:
			return h
	if n == null:
		n = first(a, nodes, d.ranged_range, true)
	far = maxf(far, seen_reach(a.player, d))
	if n == null and far > d.ranged_range:
		n = first(a, nodes, far, false)  # 사거리 밖은 가장 가까운 적 (사용자 12-23)
	n = _same(a, n)
	var big_seen := _left_sec > 0.0 and is_instance_valid(_left_big) and seen(_left_big, from, view_of(a.player, d))
	if n == null and d.aim_reach > 0.0 and not big_seen:  # 막 떠난 큰 적이라도 보이면 화면 밖은 안 친다
		n = unseen(from, nodes, d.aim_reach)
	return n if n or old is Enemy else old  # Enemy가 아닌 것(시험용 마디)은 예전 규칙


## 보이는 적을 겨누는 끝 (BasicAttackData.aim_reach_seen). 화면을 모르면(시험·시뮬) 화면 밖과 같은 거리까지만.
static func seen_reach(p: Player, d: BasicAttackData) -> float:
	return d.aim_reach_seen if d.aim_reach_seen <= d.aim_reach or view_of(p, d).has_area() else d.aim_reach


## 보이는 적이 없을 때: 화면 밖의 가장 가까운 적. 방금 치던 적이 비슷하게 가까우면 그대로 (두 적 사이를 오가지 않게).
func unseen(from: Vector2, nodes: Array, reach: float) -> Enemy:
	var near := nodes.filter(func(x: Variant) -> bool: return is_instance_valid(x) and x is Enemy and AimView.fights(x as Enemy))
	var best := _best(near, from, reach, Vector2.ZERO, 0.0, Rect2(), -2.0)
	if best and is_instance_valid(struck) and struck != best and near.has(struck) and seen(struck, from, Rect2()):
		var gap := struck.global_position.distance_to(from)
		if gap <= minf(reach, best.global_position.distance_to(from) * AimKeepData.get_default().same_mult):
			return struck
	return best


## 첫 대상: 앞쪽 우선 점수 × 등급 값이 가장 낮은 보이는 적 (답 물체 빼고).
func first(a: AutoAttack, nodes: Array, reach: float, front: bool) -> Enemy:
	var d := a.stats()
	var k := AimKeepData.get_default()
	var pen := (d.aim_back_penalty if d.aim_back_penalty > 0.0 else k.back_penalty) if front else 0.0
	return _best(nodes, a.player.global_position, reach, RangedAim.ref_dir(a.player), pen, view_of(a.player, d), -2.0)


## 방금 치던 졸병이 n과 비슷하게 좋으면 그 졸병. 고른 게 없으면 (사거리 밖) 치던 졸병을 이어 친다.
func _same(a: AutoAttack, n: Enemy) -> Enemy:
	if n == last or not is_instance_valid(last) or (n and rank(n) > 0):
		return n
	var d := a.stats()
	var from := a.player.global_position
	if not seen(last, from, view_of(a.player, d, d.aim_reach > 0.0)):
		return n
	var to := last.global_position - from
	if n == null:
		return last if to.length() <= AimKeepData.get_default().keep_px else null
	var pen := d.aim_back_penalty if d.aim_back_penalty > 0.0 else AimKeepData.get_default().back_penalty
	var ref := RangedAim.ref_dir(a.player)
	if not d.use_ranged and to.length() > d.melee_range:
		return n
	if d.aim_reach > 0.0 and n.global_position.distance_to(from) > d.ranged_range:  # 둘 다 멀다: 거리로만
		return last if to.length() <= n.global_position.distance_to(from) * AimKeepData.get_default().same_mult else n
	return last if to.length() <= d.ranged_range \
		and _score(to, ref, pen) <= _score(n.global_position - from, ref, pen) * AimKeepData.get_default().same_mult else n


## 앞쪽 우선 점수. 코앞(close_px)은 등 뒤여도 거리 그대로.
static func _score(to: Vector2, ref: Vector2, pen: float) -> float:
	return RangedAim.score(to, ref, pen if to.length() > AimKeepData.get_default().close_px else 0.0)


## cos_min보다 앞쪽(ref 기준)인 적만 보고 점수가 가장 낮은 것.
static func _best(nodes: Array, from: Vector2, reach: float, ref: Vector2, pen: float, view: Rect2, cos_min: float,
		min_rank := 0) -> Enemy:
	var k := AimKeepData.get_default()
	var best: Enemy = null
	var best_s := INF
	for n in nodes:
		if not is_instance_valid(n) or not n is Enemy:
			continue
		var e := n as Enemy
		var to := e.global_position - from
		if to.length_squared() > reach * reach or (min_rank > 0 and rank(e) < min_rank):
			continue
		if cos_min > -1.0 and ref.dot(to.normalized()) < cos_min:
			continue
		var s := _score(to, ref, pen) * k.rank_mults[clampi(rank(e), 0, k.rank_mults.size() - 1)]
		if s < best_s and not is_thing(e) and seen(e, from, view):
			best_s = s
			best = e
	return best


## 친 순간 (던지기·휘두르기 시작, 손을 떠날 때): 이 적을 붙잡는다.
func commit(p: Player, d: BasicAttackData, n: Node2D) -> void:
	var e := n as Enemy
	if e == null or mode(d) == Mode.OFF:
		return
	struck = e
	if e == target or is_thing(e):
		return
	if mode(d) == Mode.FULL and not d.use_ranged:
		_dash = Vector2.ZERO  # 칼·붓은 휘두르기 시작이 한 발 (던지는 영웅은 손을 떠날 때 fired)
	if mode(d) == Mode.FULL and rank(e) == 0:  # 졸병은 붙잡지 않는다 (큰 적을 잊지도 않는다)
		last = e
		return
	var h := held(p, d)
	if h and mode(d) == Mode.FULL and rank(e) < rank(h):
		return  # 닿지 않는 대장 대신 잠깐 친 졸병: 대장을 잊지 않는다
	target = e
	_walk = 0.0


## 탄이 손을 떠났다: 내닫기 뒤 첫 한 발은 끝.
func fired() -> void:
	_dash = Vector2.ZERO


func _tick_dash(p: Player, delta: float) -> void:
	if p.is_dashing():
		_dash = p.get_dash_direction() if p.dash_kind != DashDirection.Kind.BACK else Vector2.ZERO
		_dash_left = AimKeepData.get_default().dash_sec
	elif _dash != Vector2.ZERO:
		_dash_left -= delta
		if _dash_left <= 0.0:
			_dash = Vector2.ZERO


## 매 틱: 놓을 때와 걸어서 옮기기.
func tick(a: AutoAttack, delta: float, nodes: Array) -> void:
	var d := a.stats()
	if mode(d) == Mode.FULL:
		_tick_dash(a.player, delta)
		_left_sec -= delta
	if target == null and struck == null:
		return
	if mode(d) == Mode.OFF:
		drop()
		return
	if not is_instance_valid(last) or last.health.is_dead():
		last = null
	if not is_instance_valid(struck) or struck.health.is_dead():
		struck = null
	var h := held(a.player, d, true)  # 화면 끝을 살짝 넘나드는 큰 적은 잊지 않는다
	var p := a.player
	if not is_instance_valid(picked) or h != picked:
		picked = null
	if h == null:
		target = null
		if mode(d) == Mode.FULL and last and seen(last, p.global_position, view_of(p, d)):
			h = last
	if h == null:
		_walk = 0.0
		return
	if mode(d) == Mode.MELEE_REACH or p.move_input.length() < 0.1 or p.is_dashing():  # 칼 영웅은 choose가 바로 옮긴다
		_walk = 0.0
		return
	_since_look += delta
	var k := AimKeepData.get_default()
	if _since_look < k.intent_every:
		return
	var passed := _since_look
	_since_look = 0.0
	var other := walked_to(p, d, h, nodes)
	_walk = _walk + passed if other else 0.0
	if other and _walk >= k.intent_sec - 0.001:
		if mode(d) == Mode.FULL and rank(other) == 0:
			_left_big = target
			_left_sec = k.let_go_sec
			target = null
			last = other
		else:
			target = other
			_left_sec = 0.0
		struck = other
		picked = null  # 큰 적 쪽으로 밀면 찍은 졸병을 놓는다
		_walk = 0.0


## 걷는 쪽에 있는 다른 적 (지금 대상도 그쪽이면 null. 끝까지 붙잡는 영웅이 물러나는 중이면 더 높은 적만).
static func walked_to(p: Player, d: BasicAttackData, now: Enemy, nodes: Array) -> Enemy:
	var k := AimKeepData.get_default()
	var dir := p.move_input.normalized()
	var from := p.global_position
	if mode(d) == Mode.FULL and rank(now) == 0:  # 졸병을 치는 중: 미는 쪽의 큰 적 (졸병끼리는 매번 고르니 옮길 것이 없다)
		return _best(nodes, from, k.keep_px, dir, 0.0, view_of(p, d), cos(deg_to_rad(k.intent_deg)), 1)
	var off := absf(rad_to_deg(dir.angle_to(now.global_position - from)))
	if off <= k.intent_deg:
		return null
	var reach := d.melee_range if mode(d) == Mode.MELEE_REACH else d.ranged_range
	var e := _best(nodes, from, reach, dir, 0.0, view_of(p, d), cos(deg_to_rad(k.intent_deg)))
	if e == null or e == now or (mode(d) == Mode.FULL and off >= k.retreat_deg and rank(e) <= rank(now)):
		return null
	return e


## 기술이 떨어질 적 (SkillAim·SkillDef.aim): 끝까지 붙잡는 영웅이 붙잡은 적이 reach 안이면 그 적, 아니면 null.
static func skill_target(p: Player, reach: float) -> Enemy:
	var k := of(p)
	if k == null or p.hero == null or mode(p.hero.attack) != Mode.FULL:
		return null
	var h := k.held(p, p.hero.attack)
	return h if h and h.global_position.distance_to(p.global_position) <= reach else null


## 기술이 고른 가장 가까운 적(best) 대신 칠 적: 붙잡은 큰 적, 아니면 best와 비슷한 거리의 방금 치던 졸병, 아니면 best.
static func skill_pick(p: Player, best: Enemy, reach: float) -> Enemy:
	var big := skill_target(p, reach)
	if big:
		return big
	var k := of(p)
	if k == null or best == null or p.hero == null or mode(p.hero.attack) != Mode.FULL or not is_instance_valid(k.last):
		return best
	var from := p.global_position
	var near := best.global_position.distance_to(from) * AimKeepData.get_default().same_mult
	return k.last if k.last.global_position.distance_to(from) <= minf(near, reach) and seen(k.last, from, view_of(p, p.hero.attack)) else best


## 끝까지 붙잡는 영웅의 기술은 숨은 몸(땅속·뛴 몸)·안 보이는 적에 떨어지지 않는다 (순신·광개토는 예전 그대로).
static func skip_hidden(p: Player, e: Enemy) -> bool:
	return p != null and p.hero != null and mode(p.hero.attack) == Mode.FULL \
		and (EnemyLeap.is_hidden(e) or not on_screen(e, AimView.rect(p, 0.0)))


## 보이는 산 적이 하나도 없나 (목책·답 물체도 있으면 있는 것). 넷째 기술을 아낄 때 (TapChain).
static func nobody_seen(p: Player, d: BasicAttackData, nodes: Array) -> bool:
	var view := view_of(p, d)
	var far := AimKeepData.get_default().keep_px
	for n in nodes:
		if is_instance_valid(n) and n is Enemy and (n as Enemy).global_position.distance_to(p.global_position) <= far \
				and seen(n as Enemy, p.global_position, view):
			return false
	return true
