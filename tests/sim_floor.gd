class_name SimFloor
extends RefCounted
## 봇의 눈 규칙: 보이는 지속 장판 (끈끈이 침 GroundPatch, 들불 타는 칸 StepGuard 무리) 위에 서 있으면
## 반응 REACT초 뒤 가장 가까운 밖으로 걸어 나간다. 사람은 보이는 늪에서 걸어 나가는데 봇은 서서 틱만 맞던 것
## (보스 세션 2026-12-03: 초충도 어려움 우두머리 피해가 판당 ~22 부풀려짐). 몸에 붙어 다니는 둘레(EnemyAura)는 장판이 아니다.
## HH_FLOOR_ESCAPE=0이면 끈다 (전후 비교).

static var ENABLED: bool = OS.get_environment("HH_FLOOR_ESCAPE") != "0"
## 장판을 보고 움직이기까지(초).
const REACT := 0.25
## 밖을 찾는 방향 수, 한 걸음(px), 가장 멀리(px).
const DIRS := 16
const STEP := 20.0
const REACH := 400.0

## 이번에 장판 위에 서 있은 시간(초), 걸어 나간 틱 수 (보고).
var inside := 0.0
var walks := 0


## 장판 위면 (반응 뒤) 밖으로 걷게 하고 true. 내닫기 중이면 그대로 둔다.
func escape(pl: Player, dt: float) -> bool:
	if not ENABLED or pl == null or not pl.is_inside_tree() or pl.is_dashing():
		return false
	var tree := pl.get_tree()
	var p := pl.global_position
	if not danger(tree, p, pl.body_radius):
		inside = 0.0
		return false
	inside += dt
	if inside < REACT:
		return false
	var to: Variant = nearest_out(tree, p, pl.body_radius)
	if to == null:
		return false
	pl.set_move_input(((to as Vector2) - p).normalized())
	walks += 1
	return true


## p(몸 반지름 r)가 보이는 지속 장판 위인지.
static func danger(tree: SceneTree, p: Vector2, r: float) -> bool:
	for n in tree.get_nodes_in_group(GroundPatch.GROUP):
		var g := n as GroundPatch
		if g and is_instance_valid(g) and not g.is_queued_for_deletion() and g.data and p.distance_to(g.global_position) <= g.data.radius:
			return true
	return StepGuard.danger_at(tree.get_nodes_in_group(StepGuard.GROUP), p, r)


## 가장 가까운 장판 밖 자리 (DIRS 방향 × STEP 걸음, REACH 안에 없으면 null).
static func nearest_out(tree: SceneTree, p: Vector2, r: float) -> Variant:
	var d := STEP
	while d <= REACH:
		for i in DIRS:
			var q := p + Vector2.RIGHT.rotated(TAU * i / DIRS) * d
			if not danger(tree, q, r):
				return q
		d += STEP
	return null
