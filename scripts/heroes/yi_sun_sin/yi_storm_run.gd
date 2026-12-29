class_name YiStormRun
extends SkillRun
## 칼바람 진행 (BladeStormSkill.cast가 begin, 늦은 칼은 영웅 아래 TickDelay가 친다): 칼질 동안 영웅은 무적·제자리.
## 떠남 (사용자 12-23 '시전 중에 이동하면 그림자는 그냥 계속 남아서 썰게'): 시전 뒤 새로 걷거나 내닫으면 영웅은 바로 풀려나고
## 무적도 끝나며 (무적은 서 있는 값), 그림자(YiStormShadow)가 시전 자리에서 남은 칼을 이어 벤다. 판정은 처음부터 시전 자리 기준이라 그대로.
## 새로 움직임 = 시전 뒤 이동 입력이 한 번 0(문턱 아래)이 된 다음의 입력: 모으던 손가락의 조준·쥔 스틱은 세지 않는다.

const META := &"yi_storm_run"

var player: Player
var ctx: SkillContext
var skill: BladeStormSkill
var center := Vector2.ZERO
var dir := Vector2.UP
var total := 0.0
## 시전 뒤 지난 시간, 영웅이 떠났는지, 남긴 그림자 (그림이 없으면 null).
var elapsed := 0.0
var left := false
var shadow: YiStormShadow
var _stick_let_go := false


## 새 칼질을 연다. 앞 칼질(그림자)이 아직 베고 있으면 그것부터 끝낸다 (그림자는 하나, 쿨타임은 돌려주지 않음).
static func begin(c: SkillContext, s: BladeStormSkill, at: Vector2, d: Vector2, sec: float, last_at := -1.0) -> YiStormRun:
	var p := c.player
	var old := p.get_meta(META) as YiStormRun if p.has_meta(META) else null  # 없는 이름표를 바로 읽으면 엔진이 오류 줄을 낸다
	var echo := c.has_meta(SynergyEcho.META_ECHO)  # 짝패가 부른 칼바람 (32): 영웅의 칼바람을 끊지 않고, 제자리·무적·그림자 없이 시전 자리에서 따로 벤다
	if old and not echo:
		old.cancel()
	c.origin = Vector2.INF
	c.stopped = false
	var r := YiStormRun.new()
	r.player = p
	r.ctx = c
	r.skill = s
	r.center = at
	r.dir = d
	r.total = sec if last_at < 0.0 else last_at  # 막타 때
	if echo:
		r.left = true  # 떠난 것으로 쳐서 걷기·내닫기에 그림자를 안 만든다, 판정은 시전 자리 기준
		c.origin = at
		return r
	p.stand_invuln = maxf(p.stand_invuln, sec + s.invuln_tail)
	p.stand_left = maxf(p.stand_left, sec + s.invuln_tail)
	p.set_meta(META, r)
	p.dash_started.connect(r._on_dash)
	return r


## 마지막 칼까지 쳤다.
func done() -> void:
	finished = true
	_close()


## sec초 뒤 마친다 (막타 뒤 흰 줄이 멀리 가는 동안도 떠나거나 그만둘 수 있게).
func finish_in(sec: float) -> void:
	if sec <= 0.0:
		done()
		return
	TickDelay.after(player, sec, func() -> void:
		if not finished:
			done())


## 구역 넘기 전 (ZoneHop → SkillCaster.cancel_runs)·다시 시전: 남은 칼·마지막 칼·끝 해일을 버리고 제자리 묶임도 푼다
## (Codex 19.0: 넘은 뒤 새 구역에서 치지 않게).
func cancel() -> bool:
	if finished:
		return false
	cancelled = true
	_abort()
	return true


func tick(delta: float) -> bool:
	elapsed += delta
	if finished:
		return true
	if not is_instance_valid(player) or player.is_dead():
		_abort()  # 쓰러지면 제자리 묶임도 푼다 (Codex 19.0 둘째: 죽은 동안 묶임이 남아 다음 판·되살리기에 묶인 채 시작)
	elif not left:
		_watch_walk()
	return finished


## 영웅을 풀어 준다: 제자리·시전 무적 끝, 몸 동작 그만, 그림자가 이어 벤다.
func leave() -> void:
	if left or finished or skill.leave_input <= 0.0 or player.has_meta(&"ally_hero"):  # 부른 동료는 AI가 늘 걷게 한다: 예전 그대로
		return
	left = true
	ctx.origin = center
	player.stand_left = 0.0
	player.walk_locked = false
	player.stand_invuln = 0.0
	player.look_hold = 0.0
	shadow = YiStormShadow.spawn(self) if elapsed < total else null  # 막타까지 벤 뒤에는 남길 그림자가 없다
	StormLagCam.start(self)
	BodyMotion.stop(BodyMotion.view_of(player))
	_unclip()


func _on_dash(_d: Vector2) -> void:
	leave()


func _watch_walk() -> void:
	if player.move_input.length() <= skill.leave_input:
		_stick_let_go = true
	elif _stick_let_go and _can_walk():
		leave()


## 입력이 정말 걸음이 되는 때: 다음 모으기의 조준 끌기·묶임·걷기 막힘이면 아니다 (무적만 잃고 못 움직이지 않게).
func _can_walk() -> bool:
	if player.cc_guard.rooted() or player.hinder.walk_blocked() or player.knock.active():
		return false
	if not player.is_inside_tree():
		return true
	for c in player.get_tree().get_nodes_in_group(SkillCaster.GROUP):
		if (c as SkillCaster).player == player and (c as SkillCaster).is_charging():
			return false
	return true


func _abort() -> void:
	finished = true
	ctx.stopped = true
	_unclip()
	if is_instance_valid(player) and not left:  # 이미 떠난 영웅의 다른 제자리는 건드리지 않는다
		player.stand_left = 0.0
	if is_instance_valid(shadow):
		shadow.vanish()
	_close()


## 앞쪽만 남기던 칼자국 잘라내기를 푼다 (떠나거나 그만둔 뒤의 공격은 제 칼자국을 그린다).
func _unclip() -> void:
	var trail := BladeTrailFx.of(player) if is_instance_valid(player) and not player.has_meta(&"ally_hero") else null
	if trail != null:
		trail.unclip()


func _close() -> void:
	if not is_instance_valid(player):
		return
	if player.dash_started.is_connected(_on_dash):
		player.dash_started.disconnect(_on_dash)
	if player.has_meta(META) and player.get_meta(META) == self:
		player.remove_meta(META)
