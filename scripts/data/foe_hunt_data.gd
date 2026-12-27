class_name FoeHuntData
extends Resource
## 적장 사냥의 수치 (data/runs/foe_hunt.tres). 적의 수치·기술은 전장 것 그대로 — 여기는 칸 짜임·회복·경험치만.

## 모든 칸을 치르는 지도 (사용자 12-24 "맵도 바꿔, 공통 맵으로"): 이 전장의 바닥·테두리·소품만 쓰고, 적·대장·음악은 제 전장 것.
@export_file("*.tres") var field: String = "res://data/stages/survival_field.tres"
## 차례 (FoeHuntCourse, 사용자 12-26 "보통 쭉 나오고 어려움 지옥으로 계속 이어지게"). 모양은 (대장 수, 중장 수).
## 몸풀기 싸움들 → 난이도마다 (보통·어려움·지옥) leg_fights번을 leg_shape 모양으로 → 끝없이 endless_shape.
@export var warm: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, 2)]
@export var leg_fights: PackedInt32Array = PackedInt32Array([12, 12, 6])
@export var leg_shape: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0)]
@export var endless_shape: Vector2i = Vector2i(2, 1)
## 대장마다 추가 기술 수 (보통·어려움·지옥), 끝없는 구간에서 싸움마다 하나씩 늘어 닿는 끝. 그 뒤에만 아래 growth.
@export var leg_draws: PackedInt32Array = PackedInt32Array([0, 1, 2])
@export var top_draws: int = 3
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
## 몸풀기 싸움마다 처치 경험치에 곱하는 값 (졸병이 없는 만큼 첫 경지 오름을 당긴다). 그 뒤는 1. 어림값.
@export var xp_scale: PackedFloat32Array = PackedFloat32Array([6.0, 3.0])
## 첫 싸움 전에 고르는 패 수 (사용자 12-26: 처음 4장 그대로).
@export var start_picks: int = 4
## 싸움 하나 뒤: 고르는 횟수 · 한꺼번에 쓰는 적립 패 · 더해지는 적립 패 · 큰 변형 (x = 중장만 이긴 뒤, y = 대장을 이긴 뒤).
## 대장 뒤 1~2장, 중장 뒤 1장에서 재기 시작 (메인 12-26). 횟수를 넘는 적립은 다음 싸움 뒤로.
@export var picks: Vector2i = Vector2i(1, 1)
@export var cards: Vector2i = Vector2i(1, 2)
@export var rung_cards: Vector2i = Vector2i(0, 1)
@export var majors: Vector2i = Vector2i(0, 1)
## 세운 것 (와키자카 군기)이 대장을 막아 주나. 끔 = 필살이 없으니 군기의 뜻도 없다, 안 끝나는 싸움이 없게 (메인 12-24).
@export var guard: bool = false
## 평소 받는 피해 몫 (BossFrameData.armor)의 바닥: 필살 답·그로기가 없는 모드라 틀이 다르다 (메인 12-24, ×0.25 → ×0.35부터 잼). 더 높은 대장은 제 값.
@export var armor: float = 0.35
## 두 대장의 평소 공격 예고가 같은 순간에 시작하지 않게 엇갈리는 초.
@export var tell_gap: float = 0.4
## 사냥에서도 띄우는 처음 안내 (TipData.id): 그 대장만의 답만. 나머지 배우는 안내는 싸움 한가운데를 가려 안 띄운다 (메인 12-27, 본 것으로 안 쳐서 본편에서 뜬다).
@export var tips: PackedStringArray = PackedStringArray(["boss_wall"])
## 칸을 시작하고 이 초 뒤부터 다음 칸의 적 그림·모델을 뒤에서 미리 읽는다 (폰 끊김).
@export var ahead_after: float = 4.0
## 벌판에서 안 가져오고 칸 주인 전장 것을 쓰는 바닥 빛·소품 (칸마다 바닥이 조금씩 달라 보이게, 메인 12-24).
@export var look_keys: PackedStringArray = PackedStringArray(["floor_base", "floor_stain", "floor_value", "floor_saturation", "grass_color", "rock_color", "prop_textures"])
## 길어지게(체력)보다 아프게(공격) 하는 쪽으로 (메인 12-23: 한 판이 30분은 길다).
## 끝없는 구간에서 추가 기술이 다 나온 뒤 싸움마다 적의 체력·공격·걷는 속도에 곱하는 값, 한도 없음 (예고 시간은 안 바뀐다).
## 값은 어림 (재지 않음, 12-24).
@export var hp_growth: float = 1.2
@export var damage_growth: float = 1.25
@export var speed_growth: float = 1.03
## 마지막 적장이 쓰러진 뒤 패를 고르기까지 (초, 쓰러지는 몸을 보는 짧은 틈) · 느려지는 동안과 그 빠르기.
@export var fall_time: float = 1.4
@export var fall_slow: float = 0.35
@export_range(0.05, 1.0, 0.01) var fall_slow_scale: float = 0.35
## 패를 다 고른 뒤 다음 적장이 걸어 들어오기까지 (초). 그 앞에 영웅을 막는 것은 없다.
@export var rest_time: float = 1.5
## 적장 이름이 떠 있는 초 · 난이도가 바뀔 때 '어려움'·'지옥'이 떠 있는 초 · 높이 (화면 몫) · 글씨 크기.
@export var name_time: float = 1.0
@export var level_time: float = 1.4
@export var words_y: Vector2 = Vector2(0.2, 0.3)
@export var words_px: Vector2i = Vector2i(38, 92)
## 어려움·지옥의 첫 싸움에서 바닥이 번져 바뀌는 데 걸리는 초 · 새 바닥의 빛 웅덩이 사이 (px, 화면마다 하나쯤).
@export var floor_time: float = 0.6
@export var floor_pool_cell: float = 880.0
## 칸 이름: 중장만 오는 칸 · 대장이 있는 칸.
@export var step_names: PackedStringArray = PackedStringArray(["중장", "대장"])
## 적장이 여럿인 칸의 이름 (%s = 앞장선 적장, %d = 나머지 수).
@export var more_format: String = "%s 외 %d"
## 결과 한 줄 (%s = 쓰러진 싸움).
@export var fell_format: String = "%s에서 쓰러짐"


func xp_of(step: int) -> float:
	return xp_scale[step] if step >= 0 and step < xp_scale.size() else 1.0


## (중장만 · 대장이 있던) 싸움 값에서 하나.
static func of(v: Vector2i, had_boss: bool) -> int:
	return v.y if had_boss else v.x
