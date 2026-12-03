class_name EnemyUnstick
extends RefCounted
## 갇힘 풀기 (값: EnemyAIData.unstick_*): 길 찾기 없이 영웅에게 곧장 가는 적이 막는 원과 벽 사이 주머니·판 구석에 끼면
## (영웅은 지름이 커서 못 들어가는 틈), 영웅 쪽으로 가려 해도 제자리라 물결이 끝나지 않았다 (초충도 들쥐, 난이도 탐침 12-03).
## 가려는데 못 가는 시간이 쌓이면 영웅 둘레 등장 자리(SpawnPlace, 막힌 자리 피함)에 솟아오름(SpawnEntry)으로 옮긴다.
## 우두머리는 빼고 (BossChaseDash.stuck_grace가 따로), 일부러 서 있는 적(멀리 쏘기·대형 대기·공격 중·경직)은 가려는 속도가 없어 세지 않는다.
## 그 사이 장애물에 한 번도 안 닿았으면(무리에 밀려 못 가는 바깥 줄) 옮기지 않는다 — 장애물 닿음 = Enemy._detour_left (EnemySteer.note_obstacle).

var _t: float = 0.0
var _from: Vector2 = Vector2.INF
var _touched: bool = false
## 옮긴 횟수 (시험·탐침).
var moved: int = 0


## Enemy._physics_process에서 move_and_slide 뒤: wanted = 이번 틱 가려던 속도 (밀림 빼고).
func tick(e: Enemy, delta: float, wanted: Vector2) -> void:
	var ai := Enemy.ai_data()
	if ai.unstick_secs <= 0.0 or e.data == null or e.data.is_boss:
		return
	var tgt := e.target as Node2D
	var here := e.global_position
	if wanted.length() < e.move_speed * 0.5 or tgt == null or not is_instance_valid(tgt) \
			or here.distance_to(tgt.global_position) < ai.unstick_far:
		_reset(here)
		return
	if _from == Vector2.INF:
		_from = here
	if here.distance_to(_from) >= ai.unstick_min_net:
		_reset(here)
		return
	_t += delta
	_touched = _touched or e._detour_left > 0.0
	if _t >= ai.unstick_secs and _touched:
		_reset(here)
		relocate(e, tgt.global_position, ai.unstick_rise)


func _reset(here: Vector2) -> void:
	_t = 0.0
	_from = here
	_touched = false


## 영웅 둘레 등장 자리로 옮겨 솟게 한다. 생성기 밖 적(시험 등)은 그대로.
func relocate(e: Enemy, around: Vector2, rise: float) -> void:
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return
	var dmin := 260.0
	var dmax := 420.0
	if sp.waves and sp.waves.data:
		dmin = sp.waves.data.spawn_min
		dmax = sp.waves.data.spawn_max
	e.global_position = sp.near_point(around, dmin, dmax)
	e.knockback = Vector2.ZERO
	moved += 1
	SpawnEntry.begin_rise(e, rise)
