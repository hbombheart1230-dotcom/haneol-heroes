class_name StageHazards
extends Node2D
## 무대 장치들을 담는 노드 (Arena 자식이라 바닥 위·적 아래에 그려진다). 무대마다 StageTheme.hazards로 다시 만든다.
## 장치 노드는 host(이 노드)에게 영웅·적·박자가 흐르는지를 묻는다. 장치가 없는 무대는 자식이 없어 아무것도 안 한다.

var player: Player
## 무대 장치 무리 (FrenzyRing 등이 찾아 붙는다).
const GROUP := &"stage_hazards"
var spawner: EnemySpawner
## 지금 구역 번호 (ZoneHop이 장치를 새로 깔기 전에 넣는다): 바닥에 맞는 그림을 고르는 장면(4군 매복)이 읽는다.
var zone: int = 0
## 박자가 흐를 수 있는 판 상태인가 (Main이 넣는다: 판 진행 중, 강화 고르기·길잡이 아님). 비면 늘 참 (도구·시험).
var running_check: Callable
## 막히는 원들 (Arena.obstacles, 시뮬은 자기 것). 엄폐처럼 걸음을 막는 장치가 원을 더하고 뺀다. 비면 걸음은 안 막는다.
var obstacles: Obstacles
## 고른 난이도 단계 (StageApply가 넣는다, 0 보통). 장치마다 StageHazardData.period_mult_by_level로 박자를 바꾼다.
## 무대를 다시 만들어도(구역 넘기) 이 값을 다시 입힌다.
var level: int = 0:
	set(v):
		level = maxi(v, 0)
		for c in get_children():
			_apply_tempo(c)


## 전장 사건 쉬는 틈 끝 (EnemyAttack.now_sec 기준, 시뮬은 시뮬 시간).
var _quiet_until: float = -1000.0


func setup(list: Array[StageHazardData]) -> void:
	_quiet_until = -1000.0
	SetPieceHush.reset()
	var asked: Array[StageHazardData] = []  # 불렀는데 아직 안 온 아군 장면: 구역을 넘어 장치를 새로 깔아도 새 구역에서 온다 (단추만 쓰이고 안 오던 것, 12-24)
	for c in get_children():
		var ev := c as BattleEvent
		if ev and ev.set_piece and ev.set_piece.asked:
			asked.append(ev.data)
		remove_child(c)
		c.queue_free()
	for d in list:
		var n := d.make() if d else null
		if n:
			n.set(&"host", self)
			add_child(n)
			_apply_tempo(n)
			if n is BattleEvent and asked.has(d):
				(n as BattleEvent).set_piece.ask()


## 박자(clock)가 있는 장치에 난이도 배율을 입힌다 (엄폐·풀숲처럼 박자가 없는 장치는 건너뛴다).
func _apply_tempo(n: Node) -> void:
	var c: Variant = n.get(&"clock")
	var d: Variant = n.get(&"data")
	if c is HazardClock and d is StageHazardData:
		(c as HazardClock).set_period_mult((d as StageHazardData).period_mult_at(level))


## 전장 사건(BattleEvent)이 새 예고를 시작해도 되는가: 다른 장치·사건이 예고 중이 아니고 (위험 예고 동시 2종 이하 —
## 적 자기 예고 + 장치 하나), 마지막 사건 뒤 쉬는 틈이 지났고, 우두머리 큰 한 방(큰 박자 포함) 중이 아닐 때.
func event_free(asker: Node) -> bool:
	if EnemyAttack.now_sec() < _quiet_until or SetPieceHush.holding():  # 역사 장면 동안 다른 사건도 쉰다
		return false
	if must_hold():
		return false
	for c in get_children():
		var k: Variant = c.get(&"clock")
		if c != asker and k is HazardClock and (k as HazardClock).warning():
			return false
		if c != asker and c.has_method(&"lingering") and c.call(&"lingering"):
			return false  # 남은 소용돌이·눈보라도 보이는 위험 하나
	return not big_tell_now()


## 반드시 맞는 필살 칼 동안: 전장 사건·불씨 등 새 예고를 미룬다 (이미 시작한 예고는 끝까지, 스위치 '필살 위협', 메인 12-17).
func must_hold() -> bool:
	return is_inside_tree() and (PilsalThreat.holds_events(get_tree()) or PilsalQuiet.asking(get_tree()))  # 숨죽이기 답 앞뒤 (갈다합 12-23)


## 우두머리가 큰 한 방을 겨누는 중인가 (BossHush.big_tell: 큰 박자 외침부터 쓰러짐 창 끝까지 포함).
func big_tell_now() -> bool:
	if not is_inside_tree():
		return false
	for b in get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		if b is Enemy and is_instance_valid(b) and BossHush.big_tell(b):
			return true
	return false


## 사건이 쳤다: rest초 동안 모든 사건이 쉰다.
func note_event_strike(rest: float) -> void:
	_quiet_until = maxf(_quiet_until, EnemyAttack.now_sec() + maxf(rest, 0.0))


## 지금 물결이 w(0부터) 이상인가 (w < 0이면 늘 참, 물결 모드가 아니면 참).
func wave_at_least(w: int) -> bool:
	if w < 0 or spawner == null or spawner.waves == null:
		return true
	return spawner.waves.number() - 1 >= w


func hazard_count() -> int:
	return get_child_count()


## 박자가 흐르는가: 판 상태가 되고, 물결 모드면 물결 싸움(RUN)이나 우두머리전(BOSS)일 때만
## (숨 고르기 GAP·우두머리 등장 BOSS_WAIT에는 멈춤).
func running() -> bool:
	if running_check.is_valid() and not running_check.call():
		return false
	if player == null or not is_instance_valid(player) or player.is_dead():
		return false
	if spawner and spawner.waves:
		var ph := spawner.waves.phase
		return ph == WaveRunner.Phase.RUN or ph == WaveRunner.Phase.BOSS
	return true


func boss() -> bool:
	if spawner and spawner.waves:
		return spawner.waves.phase == WaveRunner.Phase.BOSS
	return is_inside_tree() and not get_tree().get_nodes_in_group(Enemy.BOSS_GROUP).is_empty()


## 무대 장치가 건드릴 적: 필살 답 물체(북 신호수·화약통·도장…)는 뺀다 — 아군 사건·불·통이 답을 대신 풀지 않게 (12-18 노량 영상: 아군 사건이 북수를 베어 답이 풀림).
func enemies() -> Array:
	if not is_inside_tree():
		return []
	return get_tree().get_nodes_in_group(Enemy.GROUP).filter(func(n: Node) -> bool: return not n.is_in_group(BossPilsalAnswer.GROUP))


## 지금 화면에 보이는 월드 영역. 카메라가 없으면 (시뮬·시험) 영웅을 가운데 둔 기준 화면 크기.
func view_rect() -> Rect2:
	var vp := get_viewport() if is_inside_tree() else null
	if vp and vp.get_camera_2d():
		return CameraView.rect(vp)  # 흔들림 뺀 화면 (사건 자리 판정)
	var size := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 720),
		ProjectSettings.get_setting("display/window/size/viewport_height", 1280))
	var c := player.global_position if player and is_instance_valid(player) else Vector2.ZERO
	return Rect2(c - size * 0.5, size)


## 판이 멈춘 채 화면이 to로 옮겨 가기 직전 (FrenzyFreeze): 화면 안만 그리는 장치가 미리 그려 둔다.
func draw_ahead(to: Rect2) -> void:
	for c in get_children():
		if c.has_method(&"draw_ahead"):
			c.call(&"draw_ahead", to)


func _enter_tree() -> void:
	add_to_group(GROUP)
