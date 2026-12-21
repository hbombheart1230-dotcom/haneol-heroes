class_name ShotFixed
extends RefCounted
## 장면 판 결정성 (12-21 북방 원소 마무리): 같은 인자로 두 번 찍으면 같은 칸 번호가 같은 순간이 되게.
## 전에는 seed(5)만 있어 실행마다 (스위치 지금/새로가 아니라도) 장면 박자가 갈렸다:
## - 싸움 난수 FightRng·그림 난수 VfxRng·우두머리 뽑기 BossDraw·흔들림(Feedback)·패 난수(main.rng)가 프로세스마다 randomize,
## - 멈춤(GameTime)·적 박자(EnemyAttack)·내닫기(DashStyleRunner)가 실제 시계(Time.get_ticks_msec)라
##   그리기 무게(원소 그림이 더 무거움)에 따라 예고·멈춤 길이가 달라졌다.
## 고침: 시뮬(game_autopilot)과 같은 길 — 모든 줄을 같은 씨앗으로, 시계를 그린 칸 수(--fixed-fps 60)로. 게임 코드는 그대로.

const FPS := 60.0


static var _seed := 0
static var _tree: SceneTree


## main을 열기 전에 (난수·시계). 트리에 붙는 노드의 제 난수(rng·_rng: 적 생성 자리 EnemySpawner.rng 등)도 씨앗으로.
static func pin(tree: SceneTree, s: int) -> void:
	_seed = s
	_tree = tree
	if not tree.node_added.is_connected(_on_added):
		tree.node_added.connect(_on_added)
	FightRng.seed_run(s)
	VfxRng.seed_for_test(s)
	BossDraw._rng = RandomNumberGenerator.new()
	BossDraw._rng.seed = s
	GameTime.clock = func() -> int: return int(Engine.get_process_frames() * 1000.0 / FPS)
	EnemyAttack.clock = func() -> float: return Engine.get_process_frames() / FPS
	DashStyleRunner.clock = func() -> float: return Engine.get_process_frames() / FPS
	EnemySprite.step_clock = func() -> int: return Engine.get_process_frames()


## 붙는 노드마다: 제 난수가 있으면 (씨앗 + 경로 해시)로 — 같은 노드는 늘 같은 줄.
static func _on_added(n: Node) -> void:
	for k in ["rng", "_rng"]:
		var r = n.get(k)
		if r is RandomNumberGenerator:
			(r as RandomNumberGenerator).seed = _seed + hash(String(n.get_path())) + hash(k)


## 끝내기 전에: 정적 변수에 람다를 남긴 채 끝내면 double free (stop_audit 참고).
static func unpin() -> void:
	if _tree and _tree.node_added.is_connected(_on_added):
		_tree.node_added.disconnect(_on_added)
	GameTime.clock = Callable()
	EnemyAttack.clock = Callable()
	DashStyleRunner.clock = Callable()
	EnemySprite.step_clock = Callable()
	VfxRng.reset()
