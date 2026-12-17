class_name FxBeat
extends Resource
## 짜인 연출의 한 박자 (순신 12-15 '그림 한 덩이' → 예비·충격·잇기·흩어짐): 작은 붓 그림 하나를 정한 시각·자리에 여러 번 터뜨린다.
## 자리는 기술이 준 길(path, 0~1) 위 또는 가운데 둘레. 성장 단계는 그림을 키우지 않고 수(count_by_stage)·새 박자(from_stage)로 는다.
## 그리기는 본 그림과 같은 길(Feedback.vfx_burst → VfxDecals): 새 셰이더·새 노드 없음. 겉모습만, 판정·수치 그대로.

enum Phase { PREP, IMPACT, FOLLOW, FADE }
enum Place { CENTER, PATH, TARGETS }
enum Dir { KEEP, OUT, ALONG }

## 어느 마디인지 (시험·판 표시용; 시각은 at이 정한다).
@export var phase: Phase = Phase.IMPACT
## 스위치 '여러 장 효과'가 새로면 이 박자를 건너뜀 (그 순간을 여러 장 그림이 대신 맡을 때: 해룡참 정점 물 터짐, 12-17).
@export var skip_if_flipbook: bool = false
## 이 박자 자리·시각에 여러 장 그림을 건다 (스위치 '여러 장 효과' 새로일 때만; cue의 offset·delay는 박자 자리·시각 위에 더해짐).
## 박자가 길(PATH) 위면 길 끝 등 움직이는 그림과 맞는 자리에 터진다 (해룡참 정점 = 용 머리 끝, 12-17). vfx 없이 이것만 있어도 된다.
@export var flip: FlipbookCue
@export var vfx: SkillVfxData
## 이 단계부터 / 이 단계까지 (-1 = 끝까지).
@export var from_stage: int = 0
@export var to_stage: int = -1
## 단계(0~4)마다 몇 번 터뜨리나. 비면 1.
@export var count_by_stage: PackedInt32Array = PackedInt32Array()
## 첫 번째가 본 그림 뒤 몇 초에, 다음은 every초씩 늦게.
@export var at: float = 0.0
@export var every: float = 0.0
## 간격 배율: 1이 아니면 i번째 간격 = every × every_mul^(i-1) (0.75 = 사임당식 조이는 박자, 점점 빨라짐).
@export var every_mul: float = 1.0
## PATH: 길의 span.x → span.y 구간에 고르게 (길이 없으면 CENTER). CENTER: 가운데 + offset.
## TARGETS: 기술이 준 맞은 적 자리마다 하나 (그 적이 맞는 시각 + at, 수 = count_at 상한, 비면 6). 방향은 가운데 → 적.
@export var place: Place = Place.CENTER
@export var span: Vector2 = Vector2(0.0, 1.0)
## PATH에서 길 위 자리 p에 p × path_time초를 더한다 (용 머리가 지나갈 때 그 자리에서 터짐). 0 = 시각은 at·every만.
@export var path_time: float = 0.0
## 놓는 자리 보탬 (기준 반경 배수, x = 앞, y = 왼쪽).
@export var offset: Vector2 = Vector2.ZERO
## 자리마다 흩뜨림 (기준 반경 배수, 결정적: 차례로 번갈아).
@export var scatter: float = 0.0
## 그림을 맞출 반경 = 기준 반경 × size_k.
@export var size_k: float = 0.2
## KEEP = 기술 방향, OUT = 가운데에서 바깥, ALONG = 길 진행 방향.
@export var dir_mode: Dir = Dir.KEEP
@export_group("몸 위 (안 C '몸 위 0.1초')")
## 있으면 vfx 대신 이 그림을 적 몸 위 층(FxLayer)에 아주 짧게 그린다: 본 그림은 몸 밑이라 무리 속에서 묻힘 (12-15 Codex·Gemini).
## 길이 = 맞출 반경 × 2 × over_len, 폭 = 길이 × over_width. 색은 먹·남색만 (금빛 = 무력화, 붉은빛 = 예고).
@export var over_tex: Texture2D
@export var over_time: float = 0.1
@export var over_len: float = 1.0
@export var over_width: float = 0.18
@export var over_color: Color = Color(0.1, 0.16, 0.3, 0.85)
## 먹 테두리: 같은 그림을 폭 × over_rim으로 먹색 먼저 (붉은 적 몸 위에서 대비, Codex 12-15 2차). 0 = 없음.
@export var over_rim: float = 0.0
## 0보다 크면 몸 위 그림 길이를 이 px로 고정 (적 몸 너비 기준: 몸 밖으로 10~20% 튀어나오게, Codex 12-15 3차). 0 = 반경 배수.
@export var over_px: float = 0.0


func is_over() -> bool:
	return over_tex != null


func on_at(stage: int) -> bool:
	return stage >= from_stage and (to_stage < 0 or stage <= to_stage)


func count_at(stage: int) -> int:
	if count_by_stage.is_empty():
		return 1
	return count_by_stage[clampi(stage, 0, count_by_stage.size() - 1)]


## i번째(0부터)가 첫 번째 뒤 몇 초에 (every_mul로 간격이 줄거나 는다).
func gap_at(i: int) -> float:
	if i <= 0:
		return 0.0
	if is_equal_approx(every_mul, 1.0):
		return every * i
	return every * (1.0 - pow(every_mul, i)) / (1.0 - every_mul)
