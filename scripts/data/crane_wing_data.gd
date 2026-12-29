class_name CraneWingData
extends SetPieceSceneData
## 한산 학익진 (33 → 35): 화면 양옆에서 판옥선 뱃머리 넷이 넓은 V로 밀고 들어와 (AllyBowsData) 왼 날개 끝부터 차례로, 마지막에 한꺼번에 쏜다.

@export var bows: AllyBowsData  ## 왼 날개 끝 → 오른 날개 끝 (쏘는 차례)
@export var shots: int = 8  ## 차례 포의 발 수 (일제 포도 같은 수). 배가 나눠 쏜다
@export var flight: float = 0.2  ## 포탄이 나는 시간
@export var arc: float = 0.35  ## 포물선 높이 (AllyShowData.arc_height 대비)
@export var volley_scale: float = 1.2  ## 마지막 일제 포의 불·연기 크기
@export var burst_size: Vector2 = Vector2(200, 230)  ## 닿은 자리의 크기: 차례 포 · 일제 포 (px)


func painter() -> String:
	return "res://scripts/world/hazards/crane_wing_painter.gd"


func after_time() -> float:
	return bows.leave.y


func warm_textures() -> Array[Texture2D]:
	return bows.warm_textures()


## 차례 포 k(0 … shots-1)를 쏘는 배.
func gunner(k: int) -> int:
	return mini(int((k + 0.5) * bows.count() / maxi(shots, 1)), bows.count() - 1)
