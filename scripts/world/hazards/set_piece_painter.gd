class_name SetPiecePainter
extends RefCounted
## 화면을 쓰는 장면의 그리기 뿌리 (33): SetPieceSceneData.painter()가 가리키는 스크립트가 이어받는다.
## AllyShow가 예고 시작에 begin(), 그릴 때마다 paint(part)를 부른다 (HULL = 적·영웅 몸 아래, FIRE = 위 — body_under일 때 둘로).
## 판정은 하지 않는다: 때와 자리는 sweep()의 획을 읽어 그림과 판정이 같은 순간에 닿게 한다. 순환 참조를 만들지 않게 느슨한 타입.

var show: Node2D
var reds: SetPieceReds  # 붉은 예고에 비키기
var _pins: Dictionary = {}  # 번호 → 처음 나타난 때의 화면 왼쪽 위
var _leads := PackedVector2Array()
var _leads_at := INF


func _init(owner_show: Node2D) -> void:
	show = owner_show
	reds = SetPieceReds.new(show)


func begin() -> void:
	_pins.clear()
	_leads_at = INF
	reds.reset()


func paint(_part: int) -> void:
	pass


func view() -> Rect2:
	return show.view_now()


func warn() -> float:
	return show.ev.data.warn_time


func sweep() -> SetPieceSweepData:
	return show.ev.data.sweep


## 땅에 붙은 그림 (말뚝·불꽃·거품)의 기준점: 처음 나타난 때의 화면 왼쪽 위에 박아 둔다. 영웅이 달려 화면이 움직여도 땅 위에서 미끄러지지 않게.
## 판정도 그 순간의 화면으로 재므로 닿는 때는 서로 맞는다.
func pin(key: int) -> Vector2:
	if not _pins.has(key):
		_pins[key] = view().position
	return _pins[key]


## 그림이 덮으면 안 되는 몸 (영웅 + 중장·대장) 자리. 둘레의 그림은 몸 아래 층에 그린다 (near_lead).
func leads() -> PackedVector2Array:
	if _leads_at == show.u:  # 한 때에 한 번만 모은다 (층마다 부른다)
		return _leads
	var out := PackedVector2Array()
	if show.ev.host and show.ev.host.player:
		out.append(show.ev.host.player.global_position)
	for n in show.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e and e.data and (e.data.is_boss or CommanderBrain.is_commander(e)) \
				and e.health and e.health.is_alive():
			out.append(e.global_position)
	_leads = out
	_leads_at = show.u
	return out


## 발이 at에 닿고 키가 tall인 그림이 그 몸을 가리는가 (몸 = 가운데에서 위 240(대장 키)·아래 70px, 옆으로 clear).
static func near_lead(at: Vector2, bodies: PackedVector2Array, clear: float, tall: float = 0.0) -> bool:
	for b in bodies:
		var off := at - b
		if absf(off.x) < clear and off.y > -240.0 and off.y < 70.0 + tall:
			return true
	return false
