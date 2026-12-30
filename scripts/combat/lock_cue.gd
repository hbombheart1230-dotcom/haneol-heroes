class_name LockCue
extends RefCounted
## 굳는 순간의 신호 (12-25): 영웅을 따라오던 공격 (따라 겨눔 AttackTrack · 숨었다 떨어지기 EnemyLeap)이 자리를 굳힌 때 = 이제 움직이면 되는 때.
## 짧은 '딱' 한 번 (세 난이도 모두)과, 바닥 예고가 없는 지옥에서는 과녁 점이 커진 채 따라오다 딱 멎으며 조여든다 (EnemyArt).
## 전에는 이 순간이 바닥 그림의 번쩍임에만 있어 지옥에서는 알 길이 없었다. 겉모습과 소리만 — 판정·시각은 그대로.

## [예고 번호, 굳은 때 (EnemyAttack.age)]
const META := &"lock_cue"
## 무리에 가려진 채 굳은 예고 번호 (굳을 때 한 번 정하고 내려칠 때까지 그대로).
const CROWD := &"lock_crowd"
## 있는 소리에서: 0.03초짜리 짧은 딱. 세종 해시계 째깍과 같은 음원이지만 이름을 따로 둔다 (서로 간격·목소리 수로 지우지 않게), 더 낮고 크게.
const SFX := &"lock_click"
const PITCH := 0.72
const DB := 9.0
## 따라오는 동안 점의 크기, 굳는 순간 가장 조여든 크기, 조여드는 시간(초).
const LOOSE := 1.7
const TIGHT := 0.75
const SNAP := 0.12


## 굳은 뒤 치기까지의 초 (따라오지 않는 공격·다치지 않는 몸짓이면 0).
static func lock_of(d: EnemyAttackData) -> float:
	if d == null or d.damage <= 0:
		return 0.0
	if d.leap:
		return maxf(d.leap_lock, 0.01)
	return d.track.lock if d.track else 0.0


## 매 틱 (Enemy): 굳는 순간 한 번.
static func tick(e: Enemy) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP:
		return
	var lock := lock_of(a.data)
	if lock <= 0.0 or (a.windup_left() > lock and not a._holding) or since(e) >= 0.0:
		return
	e.set_meta(META, [a.windup_serial, a.age])
	if a.data.leap and TellShowData.get_default().no_floor(a.tell_level) and _covered(e):
		e.set_meta(CROWD, a.windup_serial)
	if Feedback.instance:
		FeedbackAudio.play(Feedback.instance, SFX, 0.05, PITCH, 0.0, DB, true)


## 이번 예고가 굳은 지 몇 초 (아직이면 -1).
static func since(e: Enemy) -> float:
	if not e.has_meta(META):
		return -1.0
	var m: Array = e.get_meta(META)
	return e.attack.age - float(m[1]) if int(m[0]) == e.attack.windup_serial else -1.0


## 이번 예고가 무리 속에서 굳었나 (떨어질 자리 그림자가 선 몸들에 가려짐).
static func crowded(e: Enemy) -> bool:
	return e.has_meta(CROWD) and int(e.get_meta(CROWD)) == e.attack.windup_serial


static func _covered(e: Enemy) -> bool:
	var f := LeapFeelData.default()
	var at := spot(e.attack)
	var n := 0
	for o in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := o as Enemy
		if en != null and en != e and en.health != null and en.health.is_alive() and not EnemyLeap.is_hidden(en) \
				and en.global_position.distance_to(at) <= f.hell_crowd_px:
			n += 1
	return n >= f.hell_crowd_n


## 순수: 점의 크기 배율 (s = 굳은 지 몇 초, 음수 = 따라오는 중).
static func dot_scale(s: float) -> float:
	if s < 0.0:
		return LOOSE
	if s < SNAP * 0.5:
		return lerpf(LOOSE, TIGHT, s / (SNAP * 0.5))
	return lerpf(TIGHT, 1.0, clampf((s - SNAP * 0.5) / (SNAP * 0.5), 0.0, 1.0))


## 점의 자리 (전장 좌표): 내려찍기는 떨어질 자리, 띠·부채는 겨눈 쪽으로 닿는 거리의 반.
static func spot(a: EnemyAttack) -> Vector2:
	if a.data.kind == EnemyAttackData.Kind.SLAM:
		return a.target_point
	return a.aim_origin + a.aim_dir * (a.data.radius if a.data.kind == EnemyAttackData.Kind.CONE else a.data.length) * 0.5
