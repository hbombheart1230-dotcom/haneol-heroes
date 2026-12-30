class_name GwSlabThings
extends Node2D
## 들린 땅덩이(GwLiftSlab) 위에 선 물건 (38, 메인 12-30: 못 피한 큰북이 땅에 덮여 0.5초 사라졌다): 소품·표지·단지를 그 그림 그대로 땅 위 층에 한 번 더 그린다.
## 폭이 다 땅 안이면 땅과 함께 오르내리고, 가장자리에 걸친 것은 제자리에 서 있다 (끊긴 변 밖에 뜨지 않게). 금도 물건 위로는 안 지난다. 그림자는 땅을 타는 것만: 선 것은 제 그림자가 그대로 보인다. 그림만, 자리와 막는 것은 그대로.

const FOOT := 0.45  ## 땅에 다 올라야 하는 반 폭 (그림 폭의 몫): 큰 표지가 덜 걸친 채 오르면 땅 밖에 남은 제 그림과 두 겹이 된다
const SEEP := 0.12  ## 땅이 앉고 나서 옅어지기 시작하는 때 (gw_lifted_slab 셰이더와 같은 값)

var plan: GwLiftSlab
var _items: Array = []  # [그림, 네모 (땅 가운데에서의 px), 그림자 진하기, 밑동, 땅을 타나, 아직 있나(Callable)]
var _t := 0.0
var dark := 0.0  ## 어두운 하늘이 바닥을 덮은 몫 (GwLiftedGround.sky)


func _init(p_plan: GwLiftSlab) -> void:
	plan = p_plan


## 무대의 물건 가운데 이 땅이 덮을 것들.
func gather(main: Node, center: Vector2) -> void:
	for p: Array in GroundThings.pictures(main):
		put(p[0], Rect2((p[1] as Rect2).position - center, (p[1] as Rect2).size), p[2], (p[3] as Vector2) - center, p[4])


func put(tex: Texture2D, r: Rect2, shade: float, foot: Vector2, there: Callable = Callable()) -> void:
	var shut := r.grow_side(SIDE_BOTTOM, GwLiftSlab.HIGH)
	var box := PackedVector2Array([shut.position, Vector2(shut.end.x, shut.position.y), shut.end, Vector2(shut.position.x, shut.end.y)])
	if Geometry2D.intersect_polygons(plan.shape, box).is_empty():
		return
	var rides := [-FOOT, 0.0, FOOT].all(func(k: float) -> bool: return Geometry2D.is_point_in_polygon(foot + Vector2(r.size.x * k, 0.0), plan.shape))
	_items.append([tex, r, shade, foot, rides, there])


func tick(t: float) -> void:
	_t = t
	if not _items.is_empty():
		queue_redraw()


## 물건 하나가 지금 땅을 타고 오른 높이 (px).
func lift(it: Array) -> float:
	return plan.height(it[3], _t) if it[4] and _t < BrokenGround.DOWN_AT else 0.0


## 땅을 탄 물건의 그림자 몫: 땅이 옅어지는 바로 그만큼.
func shadow() -> float:
	return 1.0 - smoothstep(SEEP, GwLiftSlab.FADE, _t - BrokenGround.DOWN_AT)


## 소품과 표지는 하늘 밑이라 함께 어둡다. 단지(아직 있나를 묻는 것)는 원래 하늘 위에 그려져 제 밝기 그대로.
func tint(it: Array) -> Color:
	var k := 1.0 if (it[5] as Callable).is_valid() else 1.0 - dark
	return Color(k, k, k)


func _draw() -> void:
	var left := shadow()  # 땅이 스며들며 제 그림자가 드러나는 만큼 걷는다 (겹쳐 짙어지지 않게)
	for it: Array in _items:
		if (it[5] as Callable).is_valid() and not it[5].call():
			continue
		var up := Vector2(0.0, -lift(it))
		StageProps.picture(self, it[0], Rect2(it[1].position + up, it[1].size), it[3] + up, it[2] * left if it[4] else 0.0, tint(it))
