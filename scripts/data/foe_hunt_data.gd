class_name FoeHuntData
extends Resource
## 적장 사냥의 수치 (data/runs/foe_hunt.tres). 적의 수치·기술은 전장 것 그대로 — 여기는 칸 짜임·회복·경험치만.

## 모든 칸을 치르는 지도 (사용자 12-24 "맵도 바꿔, 공통 맵으로"): 이 전장의 바닥·테두리·소품만 쓰고, 적·대장·음악은 제 전장 것.
@export_file("*.tres") var field: String = "res://data/stages/survival_field.tres"
## 늘어나는 차례 (사용자 12-24 "초반엔 적게 나중엔 다수로"): 칸마다 (대장 수, 중장 수). 중장 하나 → 중장 둘 → 대장 하나 →
## 대장 + 중장 → 대장 둘 → 대장 둘 + 중장. 끝을 넘으면 마지막 모양 그대로, 넘은 칸마다 적 수치가 곱으로 (아래 growth).
@export var ladder: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1)]
## 대장이 둘 이상인 칸에는 안 나오는 대장 (적 id): 안 움직이는 거인 구루시마 (물살이 영웅을 늘 민다), 다른 적을 모두 멈추는 갈다합,
## 10초 걸어 푸는 묵포공 — 답을 바꾸기 전까지 (메인 12-24).
@export var solo_bosses: Array[StringName] = [&"myeongnyang_kurushima", &"jurchen_chieftain", &"mukpodo_squirrel"]
## 거인 (화면을 넓히는 대장): 한 칸에 하나까지.
@export var giants: Array[StringName] = [&"myeongnyang_kurushima", &"yodong_murongxi", &"tsushima_pirate_chief", &"cc_frog", &"chochungdo2_mantis",
	&"mukpodo_squirrel"]
## 대장 칸에서 같이 오는 적장이 대장 뒤에 나타나는 틈(초)과 대장에게서 떨어진 거리.
@export var join_gap: float = 0.5
@export var join_apart: float = 260.0
## 칸을 깰 때마다 채우는 체력 (최대 체력의 몫).
@export_range(0.0, 1.0, 0.01) var heal: float = 0.2
## 전장 차례마다 처치 경험치에 곱하는 값: 물결이 여섯에서 둘로 줄고 졸병이 없는 만큼 (모자라면 마지막 값). 졸병을 뺀 뒤 값은 어림 (재지 않음, 12-24).
@export var xp_scale: PackedFloat32Array = PackedFloat32Array([6.0, 3.0, 1.8])  # 칸마다 (어림, 재지 않음 12-24: 칸 하나에 적장 한둘뿐)
## 숨 고르기의 패 고르기 (LevelRules와 같은 뜻): 숨 고르기가 여섯에서 둘로 줄어, 전장 규칙 그대로면 적립한 패를 거의 버린다.
@export var picks_per_break: int = 3
@export var cards_per_break: int = 6
@export var last_break_picks: int = 5
## 길어지게(체력)보다 아프게(공격) 하는 쪽으로 (메인 12-23: 한 판이 30분은 길다).
## 늘어나는 차례를 넘은 칸마다 적의 체력·공격·걷는 속도에 곱하는 값, 한도 없음. 차례 안은 그대로 (예고 시간은 안 바뀐다).
## 값은 어림 (재지 않음, 12-24).
@export var hp_growth: float = 1.2
@export var damage_growth: float = 1.25
@export var speed_growth: float = 1.03
## 전장을 넘어갈 때 먹이 덮이고 걷히는 시간(초).
@export var cover_time: float = 0.45
@export var uncover_time: float = 0.6
## 칸 이름: 중장만 오는 칸 · 대장이 있는 칸.
@export var step_names: PackedStringArray = PackedStringArray(["중장", "대장"])
## 적장이 여럿인 칸의 이름 (%s = 앞장선 적장, %d = 나머지 수).
@export var more_format: String = "%s 외 %d"
## 알림 띠의 작은 줄 (첫 바퀴는 몇째 적장인지만, 그 뒤 몇째 바퀴까지), 다음 구역 화살 옆 글 (%s = 다음 칸 이름), 결과 한 줄 (%s = 쓰러진 칸).
@export var first_format: String = "%s 적장"
@export var fell_format: String = "%s에서 쓰러짐"


## 첫째·둘째… (넘치면 "11번째").
static func nth(i: int) -> String:
	var o := WaveBannerData.default().ordinals
	return Loc.t(o[i]) if i < o.size() else Loc.t("%d번째") % (i + 1)


func xp_of(step: int) -> float:
	return xp_scale[clampi(step, 0, xp_scale.size() - 1)] if not xp_scale.is_empty() else 1.0


## step번째 칸의 모양: (대장 수, 중장 수).
func shape(step: int) -> Vector2i:
	return ladder[clampi(step, 0, ladder.size() - 1)] if not ladder.is_empty() else Vector2i(1, 0)


## 늘어나는 차례를 넘은 칸 수 (0 = 아직 차례 안).
func over(step: int) -> int:
	return maxi(step - ladder.size() + 1, 0)
