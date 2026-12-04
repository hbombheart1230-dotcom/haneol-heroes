class_name EnemyUnstick
extends RefCounted
## 갇힘 풀기 (값: EnemyAIData.unstick_*): 길 찾기 없이 영웅에게 곧장 가는 적이 막는 원과 벽 사이 주머니·판 구석에 끼면
## (영웅은 지름이 커서 못 들어가는 틈), 영웅 쪽으로 가려 해도 제자리라 물결이 끝나지 않았다 (초충도 들쥐, 난이도 탐침 12-03).
## 가려는데 못 가는 시간이 쌓이면 영웅 둘레 등장 자리(SpawnPlace, 막힌 자리 피함)에 솟아오름(SpawnEntry)으로 옮긴다.
## 우두머리·중간 우두머리는 빼고 (BossChaseDash·BossStaging이 따로). 주머니(PocketGuard)에 오래 있으면 바로 옮기고 (_pocket_tick), 그 밖엔 영웅 쪽으로 다가가려는 때만 센다 (_pressing):
## 물러나는 궁수·둘레 옆걸음·공격 중(예고·경직)·대형 자리 찾기는 세지 않는다 (검토 12-04).
## 그 사이 장애물에 한 번도 안 닿았으면(무리에 밀려 못 가는 바깥 줄) 옮기지 않는다 — 장애물 닿음 = Enemy._detour_left (EnemySteer.note_obstacle).

var _t: float = 0.0
var _from: Vector2 = Vector2.INF
var _touched: bool = false
## 주머니(영웅이 못 닿는 곳, PocketGuard)에 있은 시간 — 다가가려는지와 상관없이 센다 (제자리에서 쏘는 사수, 한산 14.1).
var _pocket_t: float = 0.0
var _pocket_from := Vector2.INF
## 주머니 검사 차례 (EnemyAIData.pocket_check_secs마다): 지난 검사 뒤 흐른 시간, 처음 한 번만 앞당기는 몫 (적마다 어긋나게, 셈에는 안 들어감).
var _pocket_dt: float = 0.0
var _pocket_head: float = -1.0
## 옮긴 횟수 (시험·탐침).
var moved: int = 0


## Enemy._physics_process에서 move_and_slide 뒤: wanted = 이번 틱 가려던 속도 (밀림 빼고).
func tick(e: Enemy, delta: float, wanted: Vector2) -> void:
	var ai := Enemy.ai_data()
	if ai.unstick_secs <= 0.0 or CritterSwat.is_boss_tier(e):
		return
	var tgt := MetaRef.valid(e.target) as Node2D
	var here := e.global_position
	if _pocket_due(here, delta, ai) and _pocket_tick(e, tgt, here, _take_pocket_dt(), ai):
		return
	if not _pressing(e, tgt, here, wanted, ai):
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


## 주머니에 pocket_secs, 또는 (사수가) 영웅까지 막는 원에 가린 채 제자리 unstick_secs 넘게 있으면 옮긴다.
## 대형 구성원도: 상자 뒤에 서 있는 것 자체가 화면에서 이상해 보여 (메인 12-04) 대형에서 빼고 옮긴다. 공격 중이면 끝난 뒤. 옮겼으면 true.
func _pocket_tick(e: Enemy, tgt: Node2D, here: Vector2, delta: float, ai: EnemyAIData) -> bool:
	var sp := e.get_parent() as EnemySpawner
	if ai.pocket_secs <= 0.0 or sp == null or tgt == null:
		_pocket_t = 0.0
		return false
	var pocket := sp.pockets.in_pocket(here)
	var hidden := not pocket and e.attack != null and e.attack.is_shoot() and not sp.pockets.clear_line(here, tgt.global_position)
	if not pocket and not hidden:
		_pocket_t = 0.0
		return false
	if _pocket_t == 0.0 or here.distance_to(_pocket_from) >= ai.unstick_min_net:  # 가린 채라도 움직이고 있으면 (물러나며 자리 찾기) 새로 센다
		_pocket_from = here
		_pocket_t = 0.0
	_pocket_t += delta
	if _pocket_t < (ai.pocket_secs if pocket else ai.unstick_secs) or (e.attack and e.attack.is_busy()):
		return false
	_pocket_t = 0.0
	_reset(here)
	if e.formation:
		e.formation.release(e)
	relocate(e, tgt.global_position, ai.unstick_rise)
	return true


## 이번 틱에 주머니 검사를 할 차례인지. 처음 차례는 첫 자리로 정해 적마다 어긋난다 (같은 씨앗이면 같다, 난수 안 씀).
func _pocket_due(here: Vector2, delta: float, ai: EnemyAIData) -> bool:
	_pocket_dt += delta
	var every := ai.pocket_check_secs
	if every <= 0.0:
		return true
	if _pocket_head < 0.0:
		_pocket_head = every * float(absi(floori(here.x) * 7 + floori(here.y) * 13) % 6) / 6.0
	if _pocket_dt + _pocket_head < every - 0.00001:
		return false
	_pocket_head = 0.0
	return true


func _take_pocket_dt() -> float:
	var dt := _pocket_dt
	_pocket_dt = 0.0
	return dt


## 영웅 쪽으로 다가가려는 중인지.
static func _pressing(e: Enemy, tgt: Node2D, here: Vector2, wanted: Vector2, ai: EnemyAIData) -> bool:
	if tgt == null or e.formation != null:
		return false
	if e.attack and e.attack.is_busy():  # 예고·경직 중 옮기면 겨눈 쪽·칠 자리가 옛 자리에 남는다
		return false
	var to := tgt.global_position - here
	if to.length() < ai.unstick_far:
		return false
	if wanted.length() < e.move_speed * e.speed_scale() * 0.5:
		return false
	return wanted.normalized().dot(to.normalized()) >= ai.unstick_toward


func _reset(here: Vector2) -> void:
	_t = 0.0
	_from = here
	_touched = false


## 영웅 둘레 등장 자리로 옮겨 솟게 한다. 생성기 밖 적(시험 등)은 그대로. 생성기 난수는 쓴 뒤 되돌린다 (다른 등장은 옮김이 없을 때와 같다).
func relocate(e: Enemy, around: Vector2, rise: float) -> void:
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return
	var dmin := 260.0
	var dmax := 420.0
	if sp.waves and sp.waves.data:
		dmin = sp.waves.data.spawn_min
		dmax = sp.waves.data.spawn_max
	var keep := sp.rng.state  # 생성기 난수 차례를 쓰지 않는다: 옮김 한 번이 뒤 등장 자리를 모두 바꿔 판이 통째로 갈리지 않게 (cover_sim 12-04)
	e.global_position = sp.near_point(around, dmin, dmax)
	sp.rng.state = keep
	e.knockback = Vector2.ZERO
	moved += 1
	SpawnEntry.begin_rise(e, rise)
