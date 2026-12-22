class_name BossTether
extends RefCounted
## 디버프 TETHER '쇠사슬 끌기' (와키 12-23): 사슬에 걸려 대장 쪽으로 계속 끌린다. 걷기·공격은 되고(걷기는 느려짐), 내닫기 한 번이면 사슬이
## 끊기며 대장이 비틀거린다. 끝까지 끌리면 이어지는 베기. 지옥은 끌리는 끝 무렵에 그 베기의 예고가 겹친다 (예고는 줄이지 않음).

const STOP_GAP := 24.0  ## 대장 몸 앞 이만큼에서 멈춘다
const HOLD := 0.06  ## 매 틱 다시 거는 값이 남는 시간 (걸 이가 없으면 저절로 풀림)

var d: BossDebuffData
var until := 0.0
var speed := 0.0
var overlap := 0.0
var broken := false
var _stretched := false


func start(e: Enemy, data: BossDebuffData, p: Player, secs: float) -> void:
	d = data
	until = EnemyAttack.now_sec() + secs
	speed = BossDebuffData.at(d.pull_px, e.difficulty_mode) / maxf(secs, 0.05)
	overlap = BossDebuffData.at(d.overlap, e.difficulty_mode)
	var a := e.attack
	if a.state == EnemyAttack.State.RECOVER:  # 끄는 동안 대장은 버티고 선다: 다음 수는 다 끈 뒤 (지옥은 overlap초 앞서)
		a._timer = maxf(secs - overlap, a._timer if overlap <= 0.0 else 0.0)
		a._recover_total = a._timer
		a._cooldown = minf(a._cooldown, a._timer)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossChainView
	if v:
		v.catch_hero(p)


## 끝났으면 true.
func tick(e: Enemy, p: Player) -> bool:
	if p.is_dashing():
		broken = true
		return true
	if EnemyAttack.now_sec() >= until or p.knock.active():
		return true
	_stretch(e.attack)
	var to := e.global_position - p.global_position
	var near := to.length() <= e.body_radius * e.size_mult + p.body_radius + STOP_GAP
	p.hinder.hold(Vector2.ZERO if near else to.normalized() * speed * p.cc_taken_scale(), false, 1.0, HOLD)
	p.slow_for(HOLD, d.walk_mult)
	return false


## 겹치는 수의 예고를 overlap초로 (데이터 예고가 더 짧을 때만 늘린다).
func _stretch(a: EnemyAttack) -> void:
	if _stretched or overlap <= 0.0 or a.state != EnemyAttack.State.WINDUP:
		return
	_stretched = true
	var more := overlap - a._timer
	if more > 0.0:
		a._timer += more
		a._windup_total += more


func clear(e: Enemy, p: Player) -> void:
	if p:
		p.hinder.hold(Vector2.ZERO, false, 1.0, 0.0)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossChainView
	if v:
		v.let_go(broken)
	if not broken:
		return
	e.set_meta(BossDebuff.BROKEN, int(e.get_meta(BossDebuff.BROKEN, 0)) + 1)
	e.attack._skip_follow = true  # 끊었으면 이어지는 베기 없음
	BossReel.reel(e, d.break_reel)
