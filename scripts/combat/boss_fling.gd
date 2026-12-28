class_name BossFling
extends RefCounted
## 디버프 FLING 튕겨 날림 (오이당 광폭 "배 튕기기" 27): 부푼 배에 튕긴 영웅이 대장 반대쪽으로 멀리 날아간다. 아픈 것보다 자리를 잃는 것이 벌.
## 날아가는 동안 걷지는 못하고, 내닫기 한 번이면 그 자리에서 바로 서며 (그 쪽으로 내달음) 대장이 비틀거린다. 쓰러짐·기절·벽 튕김 없음 — 막히면 거기서 끝.
## 처음 빠르고 끝에서 느려진다. 빠져나올 내닫기 한 칸은 늘 있다.

const HOLD := 0.05  ## 매 틱 다시 거는 값이 남는 시간 — 조정값이 아니라 걸 이가 사라지면 풀리는 안전 장치 (BossTether.HOLD와 같음)
const STUCK := 3  ## 이만큼 잇달아 막혀야 벽 — 소품을 스치는 한두 틱을 거르는 문턱 (HeroBlast.BLOCKED_MAX와 같음)

var d: BossDebuffData
var way := Vector2.DOWN
var px := 0.0
var secs := 0.6
var gone := 0.0  # 지난 초
var broken := false
var _last := 0.0
var _at := Vector2.ZERO
var _want := 0.0
var _stuck := 0


func start(e: Enemy, data: BossDebuffData, p: Player, time: float) -> void:
	d = data
	secs = maxf(time, 0.1)
	px = BossDebuffData.at(d.fling_px, e.difficulty_mode) * p.cc_taken_scale()
	var off := p.global_position - e.global_position
	way = off.normalized() if off.length() > 1.0 else Vector2.DOWN
	_last = EnemyAttack.now_sec()
	_at = p.global_position
	PlayerDash.cut(p)  # 치는 순간 내닫던 것은 여기서 끝: 튕긴 뒤에 누른 것만 빠져나오기로 (무적이면 애초에 안 맞는다)
	if p.dash.charges < 1:
		p.dash.charges = 1
	_push(p)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossFlingView
	if v:
		v.strike(p, way, px)


## 지금 빠르기 (px/초): 처음 (꺾임+1)배, 끝에 0 → 다 더하면 px.
func speed() -> float:
	return px / secs * (d.fling_snap + 1.0) * pow(maxf(1.0 - gone / secs, 0.0), d.fling_snap)


func _push(p: Player) -> void:
	p.hinder.fling(way * speed(), HOLD, Vector2(d.fling_tilt, secs), d.fling_lift)
	p.hinder.air_rise = d.fling_rise


## 끝났으면 true.
func tick(_e: Enemy, p: Player) -> bool:
	var now := EnemyAttack.now_sec()
	var dt := now - _last
	_last = now
	if p.is_dashing():
		broken = true
		return true
	if p.knock.active():
		return true
	var went := (p.global_position - _at).dot(way)
	_stuck = _stuck + 1 if _want > 2.0 and went < _want * 0.3 else 0
	_at = p.global_position
	gone += dt
	if gone >= secs or _stuck >= STUCK:
		return true
	_push(p)
	_want = speed() * dt
	return false


func clear(e: Enemy, p: Player) -> void:
	if p:
		p.hinder.fling(Vector2.ZERO, 0.0, Vector2.ZERO, 0.0)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossFlingView
	if v:
		v.land(broken)
	if broken:
		BossDebuff.broke_free(e, d.break_reel)
