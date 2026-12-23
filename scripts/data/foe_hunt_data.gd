class_name FoeHuntData
extends Resource
## 적장 사냥의 수치 (data/runs/foe_hunt.tres). 적의 수치·기술은 전장 것 그대로 — 여기는 칸 짜임·회복·경험치만.

## 정예 칸: 같은 무리가 groups번 (앞 무리가 next_left 이하로 남으면 다음). 한 무리 = 전장 마지막 물결의 졸병 몇 + 정예 몇
## (정예가 모자라면 되풀이해 최소를 채운다). 고를 큰 변형 수는 한 무리의 정예 수까지만 (FoeHuntRun).
@export var groups: int = 2
@export var next_left: int = 3
@export var grunts: int = 12
@export var elites_min: int = 2
@export var elites_max: int = 3
## 칸을 깰 때마다 채우는 체력 (최대 체력의 몫).
@export_range(0.0, 1.0, 0.01) var heal: float = 0.2
## 전장 차례마다 처치 경험치에 곱하는 값: 물결이 여섯에서 둘로 줄어든 만큼 (모자라면 마지막 값).
@export var xp_scale: PackedFloat32Array = PackedFloat32Array([3.5, 1.4, 1.4])
## 숨 고르기의 패 고르기 (LevelRules와 같은 뜻): 숨 고르기가 여섯에서 둘로 줄어, 전장 규칙 그대로면 적립한 패를 거의 버린다.
@export var picks_per_break: int = 3
@export var cards_per_break: int = 6
@export var last_break_picks: int = 5
## 길어지게(체력)보다 아프게(공격) 하는 쪽으로 (메인 12-23: 한 판이 30분은 길다).
## 바퀴(아홉 칸)마다 적의 체력·공격·걷는 속도에 곱하는 값, 한도 없음. 첫 바퀴는 그대로 (예고 시간은 안 바뀐다).
@export var hp_growth: float = 1.45
@export var damage_growth: float = 1.6
@export var speed_growth: float = 1.08
## 전장을 넘어갈 때 먹이 덮이고 걷히는 시간(초).
@export var cover_time: float = 0.45
@export var uncover_time: float = 0.6
## 칸 이름 (전장마다 이 차례).
@export var step_names: PackedStringArray = PackedStringArray(["정예", "중장", "대장"])
## 알림 띠의 작은 줄 (첫 바퀴는 몇째 적장인지만, 그 뒤 몇째 바퀴까지), 다음 구역 화살 옆 글 (%s = 다음 칸 이름), 결과 한 줄 (%s = 쓰러진 칸).
@export var first_format: String = "%s 적장"
@export var note_format: String = "%s 바퀴 · %s 적장"
@export var fell_format: String = "%s에서 쓰러짐"
@export var next_format: String = "다음은 %s · 이쪽으로 내닫기"


## 첫째·둘째… (넘치면 "11번째").
static func nth(i: int) -> String:
	var o := WaveBannerData.default().ordinals
	return Loc.t(o[i]) if i < o.size() else Loc.t("%d번째") % (i + 1)


func xp_of(stage_index: int) -> float:
	return xp_scale[clampi(stage_index, 0, xp_scale.size() - 1)] if not xp_scale.is_empty() else 1.0
