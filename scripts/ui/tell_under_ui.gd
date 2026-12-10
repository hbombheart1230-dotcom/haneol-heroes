class_name TellUnderUi
extends RefCounted
## 화면 글 띠 밑의 적 예고 (사용자 12-07 "1·2물결에 저 위에서 뜬금없이 죽는 것"): 첫 전장 이름 띠·'경지 오름' 같은 글이
## 예고를 덮지 않게 — 띠 자리(화면 좌표)에 예고 중인 적이나 그 과녁이 있으면 글을 옅게 (DIM). 판정은 그대로, 그림만.

## 예고가 밑에 있을 때 글 불투명 배율.
const DIM := 0.25
## 띠 둘레 여유 (화면 px): 예고 영역은 적 자리보다 넓다.
const MARGIN := 60.0

## 첫 띠가 떠 있는 마지막 프레임 (+1): 그때까지 begin_windup이 새 예고를 시작하지 않는다 (대형 일제 겨눔·맞서기 버릇처럼
## tick 밖에서 바로 예고를 여는 길까지 — 독립 검토 7cc6f36e). 프레임 수라 띠가 사라지면 저절로 풀린다 (멈춤·장면 바뀜에 남지 않음).
static var _banner_frame := -10
static var _banner_owner: WeakRef = null  # 띠를 띄운 HUD: 사라지거나 지워질 참이면 멈춤도 바로 풀린다 (다음 판·시험으로 새지 않게)


## rect(화면 좌표, c의 캔버스) 밑에 예고 중인 적이나 그 과녁이 있나.
static func tell_under(c: CanvasItem, rect: Rect2) -> bool:
	if c == null or not c.is_inside_tree():
		return false
	var r := rect.grow(MARGIN)
	var xf := c.get_viewport().get_canvas_transform()
	for o in c.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e == null or not is_instance_valid(e) or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP:
			continue
		if r.has_point(xf * e.global_position) or r.has_point(xf * e.attack.target_point):
			return true
	return false


## 글 띠의 불투명 배율: 밑에 예고가 있으면 DIM.
static func alpha_for(c: CanvasItem, rect: Rect2) -> float:
	return DIM if tell_under(c, rect) else 1.0


## Hud가 띠가 떠 있는 프레임마다 부른다.
static func mark_banner(owner: Node = null) -> void:
	_banner_frame = Engine.get_process_frames() + 1
	_banner_owner = weakref(owner) if owner else null


## 시험이 멈춤 표시를 지운다.
static func clear_banner_for_test() -> void:
	_banner_frame = -10
	_banner_owner = null


static func banner_holding() -> bool:
	if Engine.get_process_frames() > _banner_frame:
		return false
	if _banner_owner == null:
		return true
	var n := _banner_owner.get_ref() as Node
	if n == null or not n.is_inside_tree():
		return false
	while n:  # 판(main)째 지워질 참이어도 풀림
		if n.is_queued_for_deletion():
			return false
		n = n.get_parent()
	return true


## 첫 전장 이름 띠가 떠 있는 동안 아직 예고를 시작 안 한 적은 left초 더 기다린다 (EnemyAttack.hold, 큰 쪽을 남김).
static func hold_attacks(tree: SceneTree, left: float) -> void:
	if tree == null or left <= 0.0:
		return
	for o in tree.get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e and is_instance_valid(e) and e.attack and e.attack.state == EnemyAttack.State.READY:
			e.attack.hold(left)
