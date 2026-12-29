class_name EnemySpriteFrame
## 잡몹 그림 고르기·자세를 그리기 프레임당 한 번만 (화면 그대로).
## 물리 따라잡기로 한 프레임에 물리 걸음이 여러 번 돌면 화면엔 마지막 걸음의 그림만 보인다 → 잡몹은 걸음마다 줄에 올리고
## 그 프레임의 _process(EnemySpawner)에서 한 번 고른다 (S20 무리 4~6물결, 적 물리의 약 3할이 그림 고르기, 12-14).
## 우두머리급만 걸음마다 그대로 (BossDuelPresence가 물리 걸음 시간으로 나아간다). 정예·중장·변종·3D 몸도 이제 그리기 프레임당 한 번
## (그림 칸을 읽어 터지는 판정·소리가 없고, 걸음 걸이는 EnemyGait.elapsed가 건너뛴 걸음을 메운다. 대장전 걸음 비용 7.5ms → 줄임, 12-29).
## 생성기가 없으면(시험 몸) 예전처럼 걸음마다. 같은 프레임 안에 물리가 꺼진(죽음·날아감·물러남) 적은 줄에서 빠진다.
## 정적 신호 연결은 쓰지 않는다 (끝날 때 남으면 종료가 멈춘다): 줄을 비우는 쪽은 장면 노드인 생성기.

static var on := true  ## 끄면 예전처럼 걸음마다 (비교·시험용)
static var host: Node = null  ## 줄을 비우는 생성기 (EnemySpawner._ready가 건다)
static var _pending := {}  # Enemy → busy (마지막 걸음 값)


## 물리 걸음마다 Enemy가 부른다.
static func step(e: Enemy, busy: bool) -> void:
	if not on or host == null or not is_instance_valid(host) or not host.is_inside_tree() or CritterSwat.is_boss_tier(e):
		EnemySprite.tick(e, busy)
		return
	_pending[e] = busy


## 그리기 프레임마다 생성기가 부른다 (모든 물리 걸음 뒤, 그리기 전).
static func flush() -> void:
	if _pending.is_empty():
		return
	var list := _pending
	_pending = {}
	var f := Engine.get_process_frames()
	for e: Variant in list.keys():  # 같은 걸음에 지워진 적이 열쇠면 사전을 바로 돌 때 끝없이 돌 수 있다 — 목록을 떠서 (12-23)
		if is_instance_valid(e) and (e as Enemy).is_physics_processing() and (e as Enemy).sprite:
			EnemySprite.tick(e, list[e], f)


## 생성기가 나무를 떠날 때·판 사이: 남은 줄을 비우고 주인을 놓는다.
static func release(by: Node = null) -> void:
	if by == null or host == by:
		host = null
	_pending = {}


static func reset() -> void:
	release()
