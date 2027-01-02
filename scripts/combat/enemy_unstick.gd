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
## 옮긴 횟수 (시험·탐침).
var moved: int = 0
var _owed := 0.0  # 늦은 틀의 둘째 걸음부터 미뤄 둔 시간 (step)


## 걸음마다: 늦은 틀의 둘째 걸음(생각을 다시 하지 않은 걸음, fresh false)은 시간만 모으고 다음 걸음에 한꺼번에 센다.
## 옮길 때가 다 된 걸음은 미루지 않는다: 한 걸음 늦추면 그새 공격을 시작해 옮김이 통째로 취소될 수 있다. 틀당 한 걸음이면 (제때 도는 폰·시뮬·시험) tick 그대로.
func step(e: Enemy, delta: float, wanted: Vector2, fresh: bool) -> void:
	_owed += delta
	if fresh or _due():
		var d := _owed
		_owed = 0.0
		tick(e, d, wanted)


## 미뤄 둔 시간까지 더하면 옮길 때가 되나.
func _due() -> bool:
	var ai := Enemy.ai_data()
	return _t + _owed >= ai.unstick_secs or (_pocket_t > 0.0 and _pocket_t + _owed >= minf(ai.pocket_secs, ai.unstick_secs))


## Enemy._physics_process에서 move_and_slide 뒤: wanted = 이번 틱 가려던 속도 (밀림 빼고).
func tick(e: Enemy, delta: float, wanted: Vector2) -> void:
	var ai := Enemy.ai_data()
	if ai.unstick_secs <= 0.0 or CritterSwat.is_boss_tier(e):
		return
	var tgt := MetaRef.valid(e.target) as Node2D
	var here := e.global_position
	if _pocket_tick(e, tgt, here, delta, ai):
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


## 옮길 자리: 화면 바로 밖 (12-27: 보는 앞에서 툭 옮겨지지 않게 — 만주 재기에서 넷 다 화면 안으로 옮겨졌다).
## 화면 밖 자리가 없거나 화면을 모르면 (시뮬) 예전처럼 영웅 둘레 등장 자리.
static func _spot(sp: EnemySpawner, around: Vector2, dmin: float, dmax: float, d: EnemyData) -> Vector2:
	if sp.view_half().x < INF:
		var at := SpawnEntry.walk_in_point(sp, around, WaveData.new(), sp.waves.data if sp.waves and sp.waves.data else WaveSetData.new(), d)
		if at != Vector2.INF:
			return at
	return sp.near_point(around, dmin, dmax)


## 영웅 둘레 등장 자리로 옮겨 솟게 한다. 생성기 밖 적(시험 등)은 그대로. 생성기 난수는 쓴 뒤 되돌린다 (다른 등장은 옮김이 없을 때와 같다).
func relocate(e: Enemy, around: Vector2, rise: float) -> void:
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return
	if ShieldBand.bound(e):  # 옮겨진 사람을 방패 무리가 기다리며 줄째 끌려가지 않게 (12-29 검토)
		ShieldBand.gone(e)
		e.set_meta(ShieldMarch.REST, EnemyAttack.now_sec() + ShieldMarch.DATA.rest)
	var dmin := 260.0
	var dmax := 420.0
	if sp.waves and sp.waves.data:
		dmin = sp.waves.data.spawn_min
		dmax = sp.waves.data.spawn_max
	var keep := sp.rng.state  # 생성기 난수 차례를 쓰지 않는다: 옮김 한 번이 뒤 등장 자리를 모두 바꿔 판이 통째로 갈리지 않게 (cover_sim 12-04)
	e.global_position = _spot(sp, around, dmin, dmax, e.data)
	sp.rng.state = keep
	e.knockback = Vector2.ZERO
	moved += 1
	SpawnEntry.begin_rise(e, rise)
