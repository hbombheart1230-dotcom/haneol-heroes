class_name ZoneLandmarkData
extends Resource
## 구역에 자리 박은 큰 소품 하나 (2026-12-07, 2장 차별화 ②: 배경 위쪽 끝에만 있던 전장 표지를 싸우는 곳 안으로).
## 흩뿌림 소품(StageTheme.prop_textures)은 자리가 무작위이고 구역 1에만 나오지만, 이것은 구역마다 정한 자리에 늘 선다.
## 그림 아래 가운데가 position (바닥에 닿는 곳). 막는 원은 position 기준 상대 자리 (x, y, 반지름) — 비우면 안 막는다.

@export var texture: Texture2D
## 바닥에 닿는 아래 가운데 (월드 px, 구역 걸을 곳 안).
@export var position: Vector2 = Vector2.ZERO
## 그려지는 높이 (월드 px, 너비는 그림 비율대로).
@export var height: float = 320.0
## 막는 원들 (position에서의 x, y, 반지름) — 영웅·적이 부딪혀 돌아간다 (Obstacles).
@export var blockers: PackedVector3Array = PackedVector3Array()
## 발밑 옅은 먹 그림자 세기 (0이면 없음).
@export var shadow: float = 1.0


## 그려지는 칸 (StageProps.picture_rect와 같은 기준: 아래 가운데에서 92% 위로).
func rect() -> Rect2:
	if texture == null:
		return Rect2(position, Vector2.ZERO)
	var s := texture.get_size()
	var size := Vector2(s.x * height / maxf(s.y, 1.0), height)
	return Rect2(position - Vector2(size.x * 0.5, size.y * 0.92), size)


## 막는 원들 월드 좌표로.
func world_blockers() -> PackedVector3Array:
	var out := PackedVector3Array()
	for c in blockers:
		out.append(Vector3(position.x + c.x, position.y + c.y, c.z))
	return out


## 구역 표지들의 막는 원을 한데 (Arena·ZoneLook이 장애물 목록에 붙인다).
static func all_blockers(list: Array[ZoneLandmarkData]) -> PackedVector3Array:
	var out := PackedVector3Array()
	for l in list:
		if l:
			out.append_array(l.world_blockers())
	return out
