class_name SetPieceSceneData
extends Resource
## 화면을 쓰는 역사 장면 하나의 자료 뿌리 (33, AllyShowData.scene): 장면마다 이어받아 제 값을 두고 painter()로 제 그리기를 가리킨다.
## AllyShow는 이 셋만 안다 — 새 장면을 넣을 때 ally_show.gd를 고치지 않는다.

@export var hold: float = 0.033  ## 큰 타(u = 0)에 화면이 멎는 시간 (두 틀, 0 = 없음)
@export var under_red: float = 0.5  ## 붉은 예고 위 그림의 키 (몫, SetPieceReds): 예고 테두리가 이어져 보이게


## 그리기 스크립트 경로 (SetPiecePainter와 같은 꼴: _init(show), begin(), paint(part)). 실행 때 불러온다.
func painter() -> String:
	return ""


## 큰 타 뒤 모습이 끝나기까지(초).
func after_time() -> float:
	return 0.5


## 판 시작 몇 틀에 안 보이게 미리 그려 둘 그림 (처음 부를 때 멈칫하지 않게).
func warm_textures() -> Array[Texture2D]:
	return []
