class_name BossTether
extends RefCounted
## 디버프 TETHER 계속 끌기 (와키 쇠사슬 12-23): 줄에 걸려 대장 쪽으로 계속 끌린다. 걷기·공격은 되고(걷기는 느려짐), 내닫기 한 번이면 줄이
## 끊기며 대장이 비틀거린다. 끝까지 끌리면 자료의 이어치기로.

const STOP_GAP := 24.0  ## 대장 몸 앞 이만큼에서 멈춘다
const HOLD := 0.06  ## 매 틱 다시 거는 값이 남는 시간 (걸 이가 없으면 저절로 풀림)

var d: BossDebuffData
var until := 0.0
var speed := 0.0
var broken := false


func start(e: Enemy, data: BossDebuffData, p: Player, secs: float) -> void:
	d = data
	until = EnemyAttack.now_sec() + secs
	speed = BossDebuffData.at(d.pull_px, e.difficulty_mode) / maxf(secs, 0.05)
	if p.dash.charges < 1:  # "내달려 끊어라"를 할 한 칸은 늘 있다 (다른 내닫기 디버프와 같게, 메인 12-28)
		p.dash.charges = 1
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
	var to := e.global_position - p.global_position
	var near := to.length() <= e.body_radius * e.size_mult + p.body_radius + STOP_GAP
	p.hinder.hold(Vector2.ZERO if near else to.normalized() * speed * p.cc_taken_scale(), false, 1.0, HOLD)
	p.slow_for(HOLD, d.walk_mult)
	return false


func clear(e: Enemy, p: Player) -> void:
	if p:
		p.hinder.hold(Vector2.ZERO, false, 1.0, 0.0)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossChainView
	if v:
		v.let_go(broken)
	if broken:
		BossDebuff.broke_free(e, d.break_reel)
