class_name FoeHuntData
extends Resource
## 적장 사냥의 수치 (data/runs/foe_hunt.tres). 적의 수치·기술은 전장 것 그대로 — 여기는 칸 짜임·회복·경험치만.

## 모든 칸을 치르는 지도 (사용자 12-24 "맵도 바꿔, 공통 맵으로"): 이 전장의 바닥·테두리·소품만 쓰고, 적·대장·음악은 제 전장 것.
@export_file("*.tres") var field: String = "res://data/stages/survival_field.tres"
## 늘어나는 차례 (사용자 12-24 "초반엔 적게 나중엔 다수로"): 칸마다 (대장 수, 중장 수). 중장 하나 → 중장 둘 → 대장 하나 →
## 대장 + 중장 → 대장 둘 → 대장 둘 + 중장. 끝을 넘으면 마지막 모양 그대로, 넘은 칸마다 적 수치가 곱으로 (아래 growth).
@export var ladder: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1)]
## 필살 (큰 박자: 외침·답·절정)을 이 모드에서 쓰나. 끔 = 평소 공격만으로 싸운다 (사용자 12-24 "필살 답은 없애고 싸움만").
@export var pilsal: bool = false
## 큰 대장 줄이기 (사용자 12-24 "큰 대장들은 줄이고", "태생이 거인형은 없어"): 크기 기준표 값 (EnemyData.look_size)이 small_over 이상인
## 대장은 small_look으로 — 그림·몸 판정·공격 넓이를 같은 비로. 몸 판정은 small_body 아래로는 안 줄인다 (사람 대장 46).
@export var small_over: float = 250.0
@export var small_look: float = 185.0
@export var small_body: float = 46.0
## 제자리에 박힌 대장 (고정 거대형)을 걷게 할 때 (적 id → Vector2(걷는 빠르기, 쫓는 빠르기) px/초) + 멀어지면 내달려 따라붙기 (walk_dash).
## 구루시마 85·170 + 따라붙기 = 거인이 되기 전 (2026-12-08 0409d24fb 앞) 값. 여기 없는 고정 거대형은 제 움직임 (오이당 깡충 뛰기) 그대로.
@export var walk_speed: Dictionary = {&"myeongnyang_kurushima": Vector2(85.0, 170.0)}
@export_file("*.tres") var walk_dash: String = "res://data/enemies/feel/boss_chase_dash.tres"
## 대장 칸에서 같이 오는 적장이 대장 뒤에 나타나는 틈(초)과 대장에게서 떨어진 거리.
@export var join_gap: float = 0.5
@export var join_apart: float = 260.0
## 칸을 깰 때마다 채우는 체력 (최대 체력의 몫).
@export_range(0.0, 1.0, 0.01) var heal: float = 0.2
## 전장 차례마다 처치 경험치에 곱하는 값: 물결이 여섯에서 둘로 줄고 졸병이 없는 만큼 (모자라면 마지막 값). 졸병을 뺀 뒤 값은 어림 (재지 않음, 12-24).
@export var xp_scale: PackedFloat32Array = PackedFloat32Array([6.0, 3.0, 1.8])  # 칸마다 (어림, 재지 않음 12-24: 칸 하나에 적장 한둘뿐)
## 숨 고르기의 패 고르기 (LevelRules와 같은 뜻): 숨 고르기가 여섯에서 둘로 줄어, 전장 규칙 그대로면 적립한 패를 거의 버린다.
## 힘 (메인 12-24 "칸 사이에 패를 더", 체력은 안 깎는다): 첫 칸을 싸우기 전에 고르는 패 수 · 칸을 깰 때마다 더 주는 패 수. 어림값 (새 패가 들어오면 다시 잼).
@export var start_picks: int = 4
@export var rung_cards: int = 2
## 세운 것 (와키자카 군기)이 대장을 막아 주나. 끔 = 필살이 없으니 군기의 뜻도 없다, 안 끝나는 싸움이 없게 (메인 12-24).
@export var guard: bool = false
## 평소 받는 피해 몫 (BossFrameData.armor)의 바닥: 필살 답·그로기가 없는 모드라 틀이 다르다 (메인 12-24, ×0.25 → ×0.35부터 잼). 더 높은 대장은 제 값.
@export var armor: float = 0.35
## 두 대장의 평소 공격 예고가 같은 순간에 시작하지 않게 엇갈리는 초.
@export var tell_gap: float = 0.4
## 칸을 시작하고 이 초 뒤부터 다음 칸의 적 그림·모델을 뒤에서 미리 읽는다 (폰 끊김).
@export var ahead_after: float = 4.0
## 벌판에서 안 가져오고 칸 주인 전장 것을 쓰는 바닥 빛·소품 (칸마다 바닥이 조금씩 달라 보이게, 메인 12-24).
@export var look_keys: PackedStringArray = PackedStringArray(["floor_base", "floor_stain", "floor_value", "floor_saturation", "grass_color", "rock_color", "prop_textures"])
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
