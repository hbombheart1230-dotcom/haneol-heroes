class_name EnemySpriteFrame
## 잡몹 그림 고르기·자세를 그리기 프레임당 한 번만 (화면 그대로).
## 물리 따라잡기로 한 프레임에 물리 걸음이 여러 번 돌면 화면엔 마지막 걸음의 그림만 보인다 → 잡몹은 걸음마다 줄에 올리고
## 그 프레임의 _process(EnemySpawner)에서 한 번 고른다 (S20 무리 4~6물결, 적 물리의 약 3할이 그림 고르기, 12-14).
## 대장·중간 우두머리도 (40, S20 대장전 끝: 몸 하나 한 걸음 0.24ms × 네다섯): 커짐(BossDuelPresence)은 쌓인 시간(dt_of)으로 나아간다.
## 걸음마다 그대로인 것은 영웅을 쥐거나 누워 몸이 판정·뼈 자리와 맞물린 때만 (own_body). 정예·중장·변종·3D 몸도 그리기 프레임당 한 번
## (그림 칸을 읽어 터지는 판정·소리가 없고, 걸음 걸이는 EnemyGait.elapsed가 건너뛴 걸음을 메운다. 대장전 걸음 비용 7.5ms → 줄임, 12-29).
## 생성기가 없으면(시험 몸) 예전처럼 걸음마다. 같은 프레임 안에 물리가 꺼진(죽음·날아감·물러남) 적은 줄에서 빠진다.
## 정적 신호 연결은 쓰지 않는다 (끝날 때 남으면 종료가 멈춘다): 줄을 비우는 쪽은 장면 노드인 생성기.

static var on := true  ## 끄면 예전처럼 걸음마다 (비교·시험용)
static var host: Node = null  ## 줄을 비우는 생성기 (EnemySpawner._ready가 건다)
static var _pending := {}  # Enemy → busy (마지막 걸음 값)
static var _owed := {}  # Enemy → 줄에 올린 뒤 쌓인 물리 시간 (건너뛴 걸음 포함)
static var _flush_dt := 0.0  # 지금 고르는 적이 이 틀에서 쌓은 시간 (dt_of)


## 물리 걸음마다 Enemy가 부른다.
static func step(e: Enemy, busy: bool) -> void:
	if not on or host == null or not is_instance_valid(host) or not host.is_inside_tree() or own_body(e):
		_pending.erase(e)  # 이 틀 앞 걸음에 올린 것이 남아 두 번 고르지 않게
		_owed.erase(e)
		EnemySprite.tick(e, busy)
		return
	_pending[e] = busy
	_owed[e] = float(_owed.get(e, 0.0)) + e.get_physics_process_delta_time()


## 몸 자세를 걸음마다 놓아야 하는 때: 영웅을 쥔·끄는 대장(BossDebuff), 삼키고 넘어지는 거인(PilsalFallBody), 치켜들고 버팀(BossHeldPose).
static func own_body(e: Enemy) -> bool:
	return e.has_meta(BossDebuff.META) or e.has_meta(PilsalFallBody.BODY) or e.has_meta(BossHeldPose.META)


## 그리기 프레임마다 생성기가 부른다 (모든 물리 걸음 뒤, 그리기 전).
static func flush() -> void:
	if _pending.is_empty():
		return
	var list := _pending
	var owed := _owed
	_pending = {}
	_owed = {}
	var f := Engine.get_process_frames()
	for e: Variant in list.keys():  # 같은 걸음에 지워진 적이 열쇠면 사전을 바로 돌 때 끝없이 돌 수 있다 — 목록을 떠서 (12-23)
		if is_instance_valid(e) and (e as Enemy).is_physics_processing() and (e as Enemy).sprite:
			_flush_dt = float(owed.get(e, 0.0))
			EnemySprite.tick(e, list[e], f)
	_flush_dt = 0.0


## 그림 쪽이 시간 단위(돌아서기·눕기·풀기)로 나아갈 때 쓰는 dt: 틀에 한 번 고르는 중이면 그 틀에 쌓인 물리 시간(건너뛴 걸음 포함), 아니면 물리 걸음 하나.
static func dt_of(e: Node) -> float:
	return _flush_dt if _flush_dt > 0.0 else e.get_physics_process_delta_time()


## 생성기가 나무를 떠날 때·판 사이: 남은 줄을 비우고 주인을 놓는다.
static func release(by: Node = null) -> void:
	if by == null or host == by:
		host = null
	_pending = {}
	_owed = {}
	_flush_dt = 0.0


static func reset() -> void:
	release()
