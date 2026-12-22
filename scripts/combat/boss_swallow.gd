class_name BossSwallow
extends RefCounted
## 디버프 SWALLOW 삼킴 (오이당 12-23): 입으로 빨려 들어가 뱃속에 있는 동안 손을 못 쓰지만 다치지도 않는다. 화면을 두드릴수록 빨리 뱉고,
## 넓은 쪽으로 뱉어 날아간 뒤에도 잠깐 안 다친다. 대장은 뱉은 뒤 제 회복만큼 빈틈.

var d: BossDebuffData
var until := 0.0
var least_at := 0.0
var in_at := 0.0
var _seen := 0


func start(e: Enemy, data: BossDebuffData, p: Player, secs: float) -> void:
	d = data
	var now := EnemyAttack.now_sec()
	in_at = now + d.gulp
	until = now + secs
	least_at = now + minf(d.least, secs)
	p.hinder.blast.stop()
	_seen = p.hinder.struggles
	p.hinder.lock((e.global_position + d.mouth - p.global_position) / maxf(d.gulp, 0.02))
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossSwallowView
	if v:
		v.gulp(p, d.gulp)


## 뱃속에 완전히 들어갔나.
func inside() -> bool:
	return EnemyAttack.now_sec() >= in_at


func tick(e: Enemy, p: Player) -> bool:
	var now := EnemyAttack.now_sec()
	p.hinder.lock(Vector2.ZERO if inside() else (e.global_position + d.mouth - p.global_position) / maxf(in_at - now, 0.02))
	if p.hinder.struggles != _seen:  # 두드림: 들썩이며 빨리 뱉음
		until = maxf(until - d.tap_cut * (p.hinder.struggles - _seen), least_at)
		_seen = p.hinder.struggles
		BossDebuff.hold_boss(e, until - now)
		var v := MetaRef.live(e, BossDebuff.VIEW) as BossSwallowView
		if v:
			v.kick()
	return now >= until


## 뱉는다 (쓰러지거나 비틀거려도 언제나 이 길 — 영웅이 갇힌 채 남지 않게).
func clear(e: Enemy, p: Player) -> void:
	var to := Vector2.DOWN
	if p:
		p.hinder.unlock()
		p.grant_invulnerability(d.spit_time + d.spit_safe)
		if not p.is_dead():
			p.global_position = e.global_position + d.mouth * 0.2
			to = spit_dir(e, p, d.spit_px)
			p.hinder.throw(to, d.spit_px, d.spit_time, 30.0, 0.12, Vector2(20.0, d.spit_time), 46.0)
	var v := MetaRef.live(e, BossDebuff.VIEW) as BossSwallowView
	if v:
		v.spit(to)


## 뱉을 쪽: 화면 아래(대장 앞)에서 가까우면서 가장 넓은 데.
static func spit_dir(e: Enemy, p: Player, px: float) -> Vector2:
	var s := PilsalPushPlan.space_of(e, p)
	s.boss_r = 0.0  # 대장 몸에서 나온다
	s.boss = Vector2.INF
	return PilsalPushPlan.best_dir(p.global_position, Vector2.DOWN, px, s)["dir"]
