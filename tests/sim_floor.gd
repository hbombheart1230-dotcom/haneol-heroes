class_name SimFloor
extends RefCounted
## 봇의 눈 규칙: 보이는 지속 장판 (끈끈이 침 GroundPatch, 들불 타는 칸 StepGuard 무리) 위에 서 있으면
## 반응 REACT초 뒤 가장 가까운 밖(가장자리에서 MARGIN 더)으로 걸어 나가고, 나온 뒤 HOLD초는 그 자리에서 버틴다
## (곧장 다시 들어가 가장자리에서 들락날락하지 않게 — 사람은 장판이 사라질 때까지 둘레에서 싸운다).
## 사람은 보이는 늪에서 걸어 나가는데 봇은 서서 맞던 것 (보스 세션 2026-12-03: 초충도 어려움 우두머리 피해 판당 ~22 부풀려짐).
## 몸에 붙어 다니는 둘레(EnemyAura)는 장판이 아니다. HH_FLOOR_ESCAPE=0이면 끈다 (전후 비교).

static var ENABLED: bool = OS.get_environment("HH_FLOOR_ESCAPE") != "0"
## 장판을 보고 움직이기까지(초), 나온 뒤 버티는 시간(초).
const REACT := 0.25
const HOLD := 0.5
## 밖을 찾는 방향 수, 한 걸음(px), 가장 멀리(px), 가장자리 밖으로 더 가는 거리(px).
const DIRS := 16
const STEP := 20.0
const REACH := 400.0
const MARGIN := 40.0

## 이번에 장판 위에 서 있은 시간(초), 걸어 나가는 곳, 나온 뒤 남은 버티기(초).
var inside := 0.0
var target: Variant = null
var hold := 0.0
## 걸어 나가거나 버틴 틱 수 (보고 floor_walks).
var walks := 0


## 판 시작 (앞 판의 반응 시간·목표를 넘기지 않게).
func reset() -> void:
	inside = 0.0
	target = null
	hold = 0.0


## 장판 위면 (반응 뒤) 밖으로 걷게 하고 true. 나온 뒤 HOLD초도 true (제자리). 내닫기 중이면 처음부터.
func escape(pl: Player, dt: float) -> bool:
	if not ENABLED or pl == null or not pl.is_inside_tree():
		return false
	if pl.is_dashing():
		reset()
		return false
	var tree := pl.get_tree()
	var p := pl.global_position
	if target != null:
		if p.distance_to(target) > 8.0 and inside < REACT + 2.0:  # 목표까지 (막혀도 2초에서 끊음)
			inside += dt
			pl.set_move_input(((target as Vector2) - p).normalized())
			walks += 1
			return true
		target = null
		hold = HOLD
	if not danger(tree, p, pl.body_radius):
		inside = 0.0
		if hold > 0.0:
			hold -= dt
			pl.set_move_input(Vector2.ZERO)
			walks += 1
			return true
		return false
	hold = 0.0
	inside += dt
	if inside < REACT:
		return false
	target = nearest_out(pl, p)
	if target == null:
		return false
	pl.set_move_input(((target as Vector2) - p).normalized())
	walks += 1
	return true


## p(몸 반지름 r)가 보이는 지속 장판 위인지.
static func danger(tree: SceneTree, p: Vector2, r: float) -> bool:
	for n in tree.get_nodes_in_group(GroundPatch.GROUP):
		var g := n as GroundPatch
		if g and is_instance_valid(g) and not g.is_queued_for_deletion() and g.data and p.distance_to(g.global_position) <= g.data.radius:
			return true
	return StepGuard.danger_at(tree.get_nodes_in_group(StepGuard.GROUP), p, r)


## 가장 가까운 장판 밖 자리 + MARGIN (걸을 수 있는 곳 안만, DIRS 방향 × STEP 걸음, REACH 안에 없으면 null).
static func nearest_out(pl: Player, p: Vector2) -> Variant:
	var tree := pl.get_tree()
	var d := STEP
	while d <= REACH:
		for i in DIRS:
			var dir := Vector2.RIGHT.rotated(TAU * i / DIRS)
			var q := p + dir * (d + MARGIN)
			if not danger(tree, p + dir * d, pl.body_radius) and not danger(tree, q, pl.body_radius) and walkable(pl, q):
				return q
		d += STEP
	return null


## 영웅이 갈 수 있는 자리인지 (Player가 걸을 곳·무대 사각으로 묶는 것과 같게).
static func walkable(pl: Player, q: Vector2) -> bool:
	if pl.walk_area.size() >= 3:
		return WalkArea.contains(pl.walk_area, q)
	if pl.arena_rect.has_area():
		return pl.arena_rect.has_point(q)
	return true
