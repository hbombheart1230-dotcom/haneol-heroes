class_name ZoneData
extends Resource
## 전장 안 구역 하나 (하데스의 섬 건너뛰기: 한산은 우리 배 → 왜 적선 → 대장선). StageTheme.zones 차례대로 지나간다.
## 구역의 물결을 다 깨면 다음 구역 쪽 화살이 뜨고, 그쪽으로 내닫으면 뛰어넘는다 (ZoneHop).

## 넘어올 때 화면 가운데 띄울 이름 (예: "왜 적선").
@export var title: String = ""
## 이 구역에서 치르는 물결 수 (WaveSetData.waves 차례대로 이어 센다). 마지막 구역은 남은 물결과 우두머리.
@export var waves: int = 1
## 배경 위에 덮는 색 (임시 색판: 같은 갑판 그림을 구역마다 다른 색으로, 알파 = 세기). 투명 = 그대로.
@export var wash: Color = Color(0, 0, 0, 0)
## 걸을 수 있는 곳 (WalkArea 다각형). 비면 무대 walk_area 그대로.
@export var walk_area: PackedVector2Array = PackedVector2Array()
## 다음 구역 방향 (화살 표시, 이쪽으로 내닫으면 넘어간다). 마지막 구역은 쓰지 않는다.
@export var exit_dir: Vector2 = Vector2.UP
## 이 구역으로 넘어와 내려앉는 자리 (전장 좌표).
@export var entry: Vector2 = Vector2(0, 900)
## 화살 옆 안내 (비면 "<다음 구역 이름> 쪽으로 내닫기").
@export var prompt: String = ""

## 화면 가장자리 먹 비네트 진하기 (0~1). 0보다 작으면 무대 vignette 그대로. 초충도는 구역마다 짙어진다 (먹 번짐 단계).
@export var vignette: float = -1.0
## 이 구역의 가장자리 번짐·먹이 들어오는 폭 (0보다 작으면 무대 값). 초충도는 우두머리 구역에서 확 번진다.
@export var vignette_bleed: float = -1.0
@export var vignette_reach: float = -1.0

@export_group("배 그림")
## 이 구역 바닥 그림 (res:// 경로, 비면 무대 그림 그대로). 같은 전장 영역에 놓는다 (StageTheme.background_rect).
@export var background_path: String = ""
## 이 구역 바닥 종류 (GroundHitFx: wood·earth·ice·water·paper). 비면 무대 것 (StageTheme.floor_kind).
@export var floor_kind: StringName = &""
## 이 배의 바닥 색 입힘·빛 웅덩이 (비면 무대 look 그대로). 배마다 달라 보이게: 한산 중형선 검은 옻칠·연기, 대장선 노을.
@export var look: StageLook
## 무대 소품(대포·통 등)을 이 구역에도 두는지. 다른 배 그림 위에는 끈다 (그림에 갑판 물건이 그려져 있다).
@export var props: bool = true
## 그림에 그려진 막는 것 (x, y, 반지름) — 소품을 끄면 이것만 막는다.
@export var blockers: PackedVector3Array = PackedVector3Array()
## 자리 박은 큰 소품 (전장 표지를 싸우는 곳 안에, ZoneLandmarkData). 구역 1도 여기 (무대 시작 때 Arena가 첫 구역 것을 쓴다).
@export var landmarks: Array[ZoneLandmarkData] = []

@export_group("무대 장치")
## 이 구역의 무대 장치 (StageTheme.hazards와 같은 꼴, 자리만 이 구역 걸을 곳에 맞춘 것). 비면 무대 장치 그대로.
## 장치 자리는 전장 좌표라 구역 그림이 바뀌면 걸을 곳 밖(난간·목책·연못)에 놓일 수 있다 → 구역마다 자리를 따로.
@export var hazards: Array[StageHazardData] = []

@export_group("바닥")
## 얼음 바닥 (IceFloorData): 이 구역에서 적만 미끄러진다. 비면 얼음 없음.
## ⚠ 그림은 아직 — 요동 구역 1 바닥이 모래 그림이라 얼음 바닥 그림(background_path)이 따로 필요하다.
@export var ice: IceFloorData
@export_group("가장자리·앞 가림")
## 구역 그림의 큰 소품 앞 가림 (PropOccluders). 비면 없음 (무대 지도를 쓰는 구역은 무대 것).
@export var occluder: PropOccluderData
## 전장 끝 둑 (EdgeBank). 비면 무대 것 (StageTheme.edge_bank).
@export var edge_bank: EdgeBankData

@export_group("우두머리")
## 이 구역에서 우두머리가 나오는 자리를 정하는지 (끄면 영웅 둘레 아무 데나). 한산 대장선은 누각 계단 위.
@export var has_boss_at: bool = false
## 우두머리가 나오는 자리 (전장 좌표, 걸을 수 있는 곳 안).
@export var boss_at: Vector2 = Vector2.ZERO

@export_group("뛰어넘기")
## 뛰어넘는 난간 자리 (전장 좌표, 여럿이면 가까운 곳). 비면 exit_dir 쪽 아무 데서나.
## 한산 중형선 → 대장선: 안 B(계단 밟고 선실 지붕 넘기) 한 점이 기본, 안 A는 지붕 옆 모서리 둘 — 데이터만 바꿔 고른다.
@export var exits: PackedVector2Array = PackedVector2Array()
## 난간 자리에서 이 거리(px) 안에서 그쪽으로 내닫아야 넘어간다.
@export var exit_reach: float = 480.0


## 이 구역에서 쓸 무대 장치: 구역 것이 있으면 그것, 없으면 무대 것.
func hazards_in(st: StageTheme) -> Array[StageHazardData]:
	if not hazards.is_empty():
		return hazards
	return st.hazards if st else ([] as Array[StageHazardData])
