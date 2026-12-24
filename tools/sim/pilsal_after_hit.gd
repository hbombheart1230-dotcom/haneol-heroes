extends "res://tools/sim/pilsal_accident.gd"
## 필살에 맞고 날아간 뒤 이어 맞는가 (메인 12-24): 진짜 판에서 작은 필살을 거듭 걸고, 손은 패다가 범위가 굳으면 서서 맞는다.
## 맞은 뒤 일어난 때부터 0.3초 안 · 1초 안에 또 맞은 수, 날아가 벽에 박힌 수를 센다. HH_AFTER_RISE = 일어난 뒤 무적 초 (비면 자료 값).
## env는 pilsal_accident와 같음 (HH_ACC_STAGE·HERO·SCENES·TRIES). 줄: [after] 이어 맞은 것 하나씩 · [after-sum]

var _p: Player
var _stage := ""
var _hits := 0
var _soon := 0
var _late := 0
var _walls := 0
var _up_at := INF  # 일어난 때
var _down := false
var _wall0 := 0


func _initialize() -> void:
	var r := OS.get_environment("HH_AFTER_RISE")
	if r != "":
		PilsalHitLookData.get_default().rise_invuln = float(r)
	super()


func _one(main: Node, e: Enemy, p: Player, c: SkillCaster, hand: String) -> Dictionary:
	_nth = 1
	if _p != p:
		_p = p
		_stage = String(e.data.id)
		p.hurt.connect(_on_hurt)
	var out: Dictionary = await super(main, e, p, c, hand)
	for i in 90:  # 맞은 뒤 1.5초: 같은 손으로 계속
		p.health.current = p.health.max
		if is_instance_valid(e):
			_play(e, p, c, hand, i)
		await _frame(false)
	print("[after-sum] boss %s hero %s rise %.1f 맞음 %d 0.3초안 %d 1초안 %d 벽 %d" % [_stage, p.hero.id, PilsalHitLookData.get_default().rise_invuln, _hits, _soon, _late, _walls])
	return out


func _on_hurt(amount: int) -> void:
	if _p.hit_log.last == &"pilsal" and not _down:  # 날아감은 이 신호 바로 뒤에 걸린다
		_hits += 1
		_down = true
		_up_at = INF
		_wall0 = _p.knock.walls
		return
	var since := EnemyAttack.now_sec() - _up_at
	if since >= 0.0 and since < 1.0:  # 아직 한 번도 안 맞았으면 음수 (필살 앞의 평소 타)
		_late += 1
		_soon += int(since <= 0.35)
		print("[after] boss %s 일어나고 %.2f초에 또 맞음 %d 까닭 %s" % [_stage, since, amount, _p.hit_log.last])


func _frame(armed: bool) -> void:
	if _down and is_instance_valid(_p) and not _p.knock.active():
		_down = false
		_up_at = EnemyAttack.now_sec()
		_walls += _p.knock.walls - _wall0
	await super(armed)


func _play(e: Enemy, p: Player, c: SkillCaster, hand: String, f: int) -> void:
	if e.has_meta(PilsalRange.LOCKED):
		p.set_move_input(Vector2.ZERO)
		return
	super(e, p, c, hand, f)
