class_name LateDodge
extends RefCounted
## 늦은 회피 봐주기 (LateDodgeData, 12-29): 예고 있는 적의 몸 공격에 맞은 뒤 window초 안에 내닫기가 실제로 칸을 쓰면 그 한 대를 되돌리고
## 제때 피한 것과 똑같이 친다 (Player.evaded 한 번). 맞은 표시는 늦추지 않고, 봐줄 때 거둔다 (Player.hurt_undone).
##   때리는 쪽(EnemyAttackHit)이 offer에 제 공격을 넣고 때린다 → PlayerHurt.take가 begin
##   → PlayerDash.request가 can이면 칸을 쓴 뒤 undo, 내닫기가 시작된 뒤 announce. 창이 지나면 tick이 settle.
## 죽는 한 대: 체력을 깎는 것 자체를 창 끝까지 미룬다 (쓰러짐 신호·결과·저장은 늘 한 번). 칸이 없으면 미루지 않는다.
## 둘레 적 밀어내기(HurtResponse.breathe)·정예 재촉은 창이 지난 뒤에: 맞고 피하는 쪽이 적까지 밀어 더 이로우면 안 된다.
## 시간은 FightClock.hand — 게임이 멈추면 안 흐르고, 맞는 순간 멈춤의 느린 시간에 늘어지지도 뛰지도 않는다.

## 봐준 한 번: enemy(적 id)·kind·dmg(되돌린 피해)·lived(죽을 뻔함)·age(맞은 뒤 초)·hits(되돌린 대 수).
signal forgiven(info: Dictionary)

## 시험용 시계: [지금 초, 한 칸 초]를 주는 함수. 비면 FightClock.
static var clock: Callable

## 지금 때리는 공격. 봐주지 않는 공격이면 null. 때리는 쪽이 바로 뒤에 비운다.
var offer: EnemyAttack = null
var _hits: Array[Dictionary] = []
var _claimed_at := -1.0
var _said: Array[Dictionary] = []
var _giving := false
var _gave_at := -1.0e9


## 봐주는 공격인가: 예고 있는 몸 공격만. 필살 사슬·붙잡기·끌기·묶기·디버프·날아오는 것은 아니다.
static func fits(a: EnemyAttack, e: Enemy) -> bool:
	var d := a.data
	if a.is_shoot() or d.kind == EnemyAttackData.Kind.PULL or d.pull_distance > 0.0 or d.root_time > 0.0 \
			or d.debuff != null or d.wall_slam_root > 0.0:
		return false
	var b := BossBigBeat.of(e)
	return b == null or not b.in_chain(d)


## 봐줄 수 있는 창이 열려 있고 칸도 있나.
func can(p: Player) -> bool:
	return not p.is_dead() and p.dash != null and p.dash.can_consume() and _hits.any(func(h: Dictionary) -> bool: return not _over(h))


## 죽는 한 대를 쥐고 있나 (제어·날아감을 걸지 않는다).
func fatal() -> bool:
	return _hits.any(func(h: Dictionary) -> bool: return h["fatal"] > 0)


## 이번 타를 봐줄 수 있나 (PlayerHurt.take).
func wants(p: Player) -> bool:
	return offer != null and LateDodgeData.get_default().window > 0.0 and p.dash != null and p.dash.can_consume()


## 맞기 바로 전: 되돌릴 것을 적어 둔다. 반환: 죽는 한 대라 피해를 미뤘으면 true.
func begin(p: Player, amount: int) -> bool:
	var a := offer
	var hp := p.health.current
	var dies := amount >= hp
	var fb := Feedback.instance
	_hits.append({"at": _now()[0], "hp": hp, "lost": mini(amount, hp), "fatal": amount if dies else 0,
		"src": weakref(HitLog.cur) if is_instance_valid(HitLog.cur) else null, "a": a, "d": a.data,
		"serial": a.windup_serial, "big": a.is_big_hit(),
		"cd": p._hurt_cd, "total": p._hurt_total, "log": p.hit_log.snap(), "rally": p.rally.snap(), "cc": p.cc_guard.snap(),
		"beat": p.hurt_beat._last_ms, "trauma": fb.trauma if fb else 0.0, "focus": SfxFocus.left, "stop": GameTime.mark()})
	return dies


## 누른 내닫기를 칼 박힘·큰 밀기가 쥐었다: 나갈 때까지 창을 붙들어 둔다.
func claim() -> void:
	if _claimed_at < 0.0:
		_claimed_at = _now()[0]


## 내닫기가 칸을 썼다: 창 안의 맞음을 모두 되돌린다 (나중 것부터 → 맨 처음 맞기 전으로). 창보다 앞에 맞은 것은 그대로.
func undo(p: Player) -> void:
	tick(p)
	_said = _hits.duplicate()
	if _said.is_empty():
		return
	for i in range(_hits.size() - 1, -1, -1):
		_undo_one(p, _hits[i])
	_clear()
	p.knock.stop()
	if p._recoil_hurt:
		p._recoil_left = 0.0
	p.hurt_beat.over_left = 0.0
	if p.has_meta(HeroKnockRun.PUSH_BOUNCE):
		p.remove_meta(HeroKnockRun.PUSH_BOUNCE)
	_hush(p, _said[0]["trauma"])
	SfxFocus.left = minf(SfxFocus.left, _said[0]["focus"])
	GameTime.unstop(_said[0]["stop"])
	p.hurt_undone.emit()


func _undo_one(p: Player, h: Dictionary) -> void:
	if h["fatal"] <= 0:  # 그 사이 찬 체력은 두되, 되돌린 몫으로 맞기 전보다 많아지지 않는다
		p.health.current = maxi(p.health.current, mini(p.health.current + int(h["lost"]), int(h["hp"])))
	p._hurt_cd = h["cd"]
	p._hurt_total = h["total"]
	p.hit_log.restore(h["log"])
	p.rally.restore(h["rally"])
	p.cc_guard.restore(h["cc"])
	p.hurt_beat._last_ms = h["beat"]


## 내닫기가 시작된 뒤: 피함을 한 번 알리고, 친 적들에게도 빗나간 것으로.
func announce(p: Player) -> void:
	if _said.is_empty():
		return
	var said := _said
	_said = []
	var dmg := 0
	var big := false
	var lived := false
	for h in said:
		dmg += h["lost"]
		big = big or h["big"]
		lived = lived or h["fatal"] > 0
	var e := _enemy(said[0])
	_giving = true
	_gave_at = _now()[0]
	_said = said
	HitLog.evade_from(e, p, big)
	_giving = false
	_said = []
	for h in said:
		var by := _enemy(h)
		var a: EnemyAttack = h["a"]
		if by and by.attack == a and a.data == h["d"] and a.windup_serial == h["serial"]:
			EnemyAttackPhase.forgive(by)
	var d: EnemyAttackData = said[0]["d"]
	forgiven.emit({"enemy": String(e.data.id) if e and e.data else "-", "dmg": dmg, "lived": lived, "hits": said.size(),
		"kind": String(EnemyAttackData.Kind.find_key(d.kind)).to_lower(), "age": _now()[0] - float(said[0]["at"])})


## 지금 알리는 피함이 이 적의 공격을 늦게 피한 것인가 (LandingRead: 제때 피한 것과 같이 센다).
func gave(e: Enemy) -> bool:
	return _giving and _said.any(func(h: Dictionary) -> bool: return _enemy(h) == e)


## 방금 봐줬나 (ParryFx: 이 동안 회피의 화면 번쩍만 뺀다).
func hushed() -> bool:
	return _now()[0] - _gave_at < LateDodgeData.get_default().flash_quiet


## 매 틱 (PlayerHurt.contact): 창이 지난 맞음은 굳힌다.
func tick(p: Player) -> void:
	if _hits.is_empty():
		return
	if p.is_dead():
		_clear()
		return
	var due := _hits.filter(_over)
	if due.is_empty():
		return
	_hits = _hits.filter(func(h: Dictionary) -> bool: return not due.has(h))
	if _hits.is_empty():
		_claimed_at = -1.0
	for h: Dictionary in due:
		if h["fatal"] > 0:  # 쓰러짐 신호는 이때 한 번
			_clear()
			p.health.damage(maxi(h["fatal"], p.health.current))
			return
	PlayerHurt.shake_off(p)


func _clear() -> void:
	_hits.clear()
	_claimed_at = -1.0


## 창이 지났나. 이번 칸에 누른 것은 앞 칸 끝과 지금 사이 어느 때이므로 앞 칸 끝으로 잰다 (30·60·120fps가 같게).
func _over(h: Dictionary) -> bool:
	var d := LateDodgeData.get_default()
	var now := _now()
	if _claimed_at >= 0.0:
		return now[0] - _claimed_at > d.claim_max
	return now[0] - minf(now[1], d.frame_max) - float(h["at"]) > d.window + 0.001


## 맞은 소리와 흔들림을 거둔다 (진동은 이미 울린 만큼 못 거둔다).
static func _hush(p: Player, trauma: float) -> void:
	var fb := Feedback.instance
	if fb == null:
		return
	fb.trauma = minf(fb.trauma, trauma)
	var voice: VoiceData = p.hero.voice if p.hero else null
	var kinds: Array[StringName] = [&"hurt", StringName(voice.lines.get(&"hurt", &"")) if voice else &""]
	for id: StringName in [&"hurt", &"hurt_big"]:
		for s: Array in BigMomentData.get_default().entry(id).get("snd", []):
			kinds.append(StringName(s[0]))
	FeedbackAudio.hush(fb, kinds)


## [지금 초, 한 칸 초].
static func _now() -> Array:
	if clock.is_valid():
		return clock.call()
	if GameTime.clock.is_valid():  # 시뮬: 판 시각 (한 틱 = 게임 1/60초, 빨리 돌려도)
		return [GameTime.now_ms() / 1000.0, 1.0 / 60.0]
	return FightClock.hand()


static func _enemy(h: Dictionary) -> Enemy:
	return MetaRef.valid((h["src"] as WeakRef).get_ref()) as Enemy if h["src"] else null
