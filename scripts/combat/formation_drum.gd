class_name FormationDrum
extends RefCounted
## 대형을 북에 맞춤 (FormationData.on_drum, 설계 12-13 "북에 맞춰 철포 줄이 쏨"): 북 첫 박에 줄 전체가 같은 순간 겨누고
## (첫 박에 무릎 꿇고, 예고가 마지막 박에 끝나게 겨눔 시작) 마지막 박에 같이 쏜다. 북과 북 사이엔 제 박자로 한 번 더 (마지막 박 앞뒤 quiet초는 비움).
## 장전(reload_time)은 어느 때도 줄이지 않는다. 탄 수·예고 길이·피해 그대로.
## 북이 끊기면(기절·쓰러짐·긴 얼음) 겨눔을 풀고 흩어졌다 다시 서서 장전부터 (제 박자). 북이 다시 울리면 다시 맞춘다.

## 맞아 멈춤(짧은 얼음)으로는 끊기지 않는다. 이보다 길게 얼면 끊김(초).
const FREEZE_CUT := 0.3

var _v: DrumVolley = null
var _on := false
## 한 번이라도 북에 맞췄다: 이 줄은 스스로 북소리를 내지 않는다 (같은 북소리가 두 곳에서 나던 것).
var _was := false
var _seen := -INF
var _since := -INF
## 첫 박에 무릎 꿇은 뒤 겨눔을 시작할 시각 (0 이하 = 아님).
var _aim_at := 0.0
## 박자를 기다리는 중: 그동안에도 대형 가운데가 제 거리(stop_range)까지 영웅을 따라온다 (FormationMove).
var waiting := false


## 매 틱 (FormationBrain.tick 앞): 북을 찾고, 끊겼으면 흩고, 첫 박이면 줄 전체가 겨눈다.
func tick(b: FormationBrain, player: Player) -> void:
	if not b.data.on_drum or not TroopLink.on():
		return
	if _on and not (is_instance_valid(_v) and _usable(_v, b)):
		_on = false
		waiting = false
		_aim_at = 0.0
		_v = null
		_scatter(b)
		return
	if not _on:
		_v = _find(b)
		if _v == null:
			return
		_on = true
		_was = true
		_seen = _v.first_at
	if _v.first_at > _seen:
		_seen = _v.first_at
		if can_join(b) and not b.volley_blocked():  # 두 줄이면 한 박에 한 줄만 (다른 줄은 제 박자)
			waiting = false
			b.cycle.aim_now()
			b.aimed_at = EnemyAttack.now_sec()  # 이 박은 이 줄 몫 (무릎 꿇는 동안에도 다른 줄이 끼지 않게)
			var roll := _v.data.beat_gap * (_v.data.beats - 1)
			_aim_at = _seen + maxf(roll - _windup(b), 0.0)
			_kneel(b, _aim_at - EnemyAttack.now_sec())
			TroopLink.stroke(_v.drummer.global_position + Vector2(0, -_v.drummer.body_radius * 1.6), _center(b))
	if _aim_at > 0.0 and EnemyAttack.now_sec() >= _aim_at - 0.001:
		_aim_at = 0.0
		b.aim_together(player)


## 장전을 마쳤고 아무도 겨누는 중이 아니면 첫 박에 함께할 수 있다 (걷기·멈춤은 건너뛴다).
static func can_join(b: FormationBrain) -> bool:
	return b.cycle.phase != FormationCycle.Phase.FORM and b.cycle.phase != FormationCycle.Phase.RELOAD and not b.is_aiming()


## 제 박자 겨눔을 북 때문에 미뤄야 하면 true.
func holds(b: FormationBrain) -> bool:
	if not _on or not is_instance_valid(_v):
		waiting = false
		return false
	if _aim_at > 0.0:
		return true  # 무릎 꿇는 중
	var now := EnemyAttack.now_sec()
	if not waiting:
		_since = now
	var ok := fits(_v.until_first(), now - _v.struck_at, _windup(b) + b.data.group_gap * maxi(b.data.fire_groups - 1, 0), b.data.reload_time, _v.data.beat_gap * (_v.data.beats - 1), TroopLink.data().quiet)
	waiting = not ok and now - _since < _v.data.solo_after  # 너무 오래 못 맞추면 혼자 (박자 정예와 같은 받침)
	return waiting


## 순수: 지금 제 박자로 쏘기 시작하면 다 쏘고 장전까지 마친 뒤 다음 첫 박에 설 수 있고, 마지막 박 앞뒤 quiet초가 비나.
static func fits(until_first: float, since_last: float, solo_len: float, reload: float, roll: float, quiet: float) -> bool:
	return since_last >= quiet and until_first >= solo_len + maxf(reload, quiet - roll)


## 구성원의 실제 예고 길이 (행동 자료의 공격·난이도별 예고까지, 초).
static func _windup(b: FormationBrain) -> float:
	for e: Enemy in b.alive():
		if e.attack and e.attack.data:
			return TellShowData.get_default().windup_for(e.attack.data, e.attack.tell_level)
	return 0.0


## 첫 박: 줄 전체가 같은 순간 무릎 꿇고 총을 든다 (있는 공격 동작 앞부분).
func _kneel(b: FormationBrain, seconds: float) -> void:
	for e: Enemy in b.alive():
		if b.why_not(e) == "":
			EnemySprite.show_pose(e, TroopLink.data().arm_pose, maxf(seconds, 0.05))


func mutes() -> bool:
	return _was


## 흐트러짐: 겨눔을 풀고 저마다 다른 쪽으로 밀려났다 다시 제자리로. 넘어뜨리지는 않는다 (무너짐 FormationRout은 다 모은 한 방의 몫).
func _scatter(b: FormationBrain) -> void:
	var d := TroopLink.data()
	var mid := _center(b)
	for e: Enemy in b.alive():
		if e.attack and e.attack.state == EnemyAttack.State.WINDUP:
			e.attack.cancel()
		var out := (e.global_position - mid).normalized() if e.global_position.distance_squared_to(mid) > 1.0 else Vector2.UP
		e.apply_knockback(out.rotated(0.9 if e.formation_slot % 2 == 0 else -0.9) * d.scatter)
		EnemySprite.show_pose(e, &"hit", d.scatter_pose)
	b.break_aim()


static func _center(b: FormationBrain) -> Vector2:
	var al := b.alive()
	var c := Vector2.ZERO
	for e: Enemy in al:
		c += e.global_position
	return c / al.size() if not al.is_empty() else b.anchor


static func _find(b: FormationBrain) -> DrumVolley:
	if b.spawner == null or not b.spawner.is_inside_tree():
		return null
	for n in b.spawner.get_tree().get_nodes_in_group(DrumVolley.GROUP):
		if _usable(n as DrumVolley, b):
			return n
	return null


static func _usable(v: DrumVolley, b: FormationBrain) -> bool:
	return v != null and v.data != null and is_instance_valid(v.drummer) and not v.drummer.health.is_dead() \
			and not v.drummer.is_stunned() and v.drummer._freeze_left <= FREEZE_CUT \
			and v.drummer.global_position.distance_to(b.anchor) <= v.data.radius
