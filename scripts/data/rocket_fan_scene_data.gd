class_name RocketFanSceneData
extends SetPieceSceneData
## 경복궁 1433 주화 (33, 아군 지원 ㉡): 영웅 뒤 아래 가운데에서 주화(로켓 화살)가 부채꼴로 왼쪽 → 오른쪽으로 차례로 날아가고, 연기 줄이 부챗살로 남는다. 마지막엔 온 부채가 한꺼번에.
## 주화 한 발씩 떠나는 때·길의 흔들림·흔들리는 빠르기·연기 꼬리 길이가 다르고, 몇 발은 비뚤게 간다. 판정은 같은 부채(SetPieceFan): 주화가 지나는 자리의 졸병이 맞는 때에 쓰러진다.
## 그림: 먹 획 대 + 붓 불꼬리 + 붓 연기 가닥 셋 + 번진 먹 그을음. 그리기 호출은 종류(그을음·연기·몸·불꼬리)별 한 번.

@export var rockets: int = 54  ## 쓸어 가는 부채의 주화 수
@export var finale: int = 30  ## 마지막에 한꺼번에 나가는 주화 수
@export var finale_u: float = -0.5  ## 한꺼번에 나가는 때
@export var finale_spread: float = 0.1  ## 한꺼번에여도 발마다 흩어지는 때 (초, ±)
@export var origin: Vector2 = Vector2(0.5, 1.06)  ## 부채의 가운데 자리 (화면 몫, 판정 부채와 같게)
@export var origin_spread: float = 0.25  ## 떠나는 자리가 아래 가장자리에서 좌우로 흩어지는 폭 (화면 폭 몫, ±) — 한 점에서 뻗는 빛살로 안 보이게
@export var aim_r: float = 1.0  ## 흩어진 자리에서도 부채 방향 이만큼(화면 폭) 앞의 점을 겨눈다
@export var fan_from_deg: float = -168.0
@export var fan_to_deg: float = -12.0
@export var finale_from_deg: float = -150.0  ## 마지막 한꺼번에는 위쪽까지 닿게 모아서
@export var finale_to_deg: float = -30.0
@export var speed: float = 2.3  ## 날아가는 빠르기 (화면 폭 / 초)
@export var reach_w: float = 1.7  ## 이만큼(화면 폭) 가면 사라진다
@export var wobble: float = 26.0  ## 길이 좌우로 흔들리는 크기 (px, 발마다 달라짐)
@export var wobble_hz: Vector2 = Vector2(5.0, 11.0)
@export var crooked_share: float = 0.18  ## 비뚤게 가는 주화 몫
@export var crooked_deg: float = 11.0
@export var jitter_deg: float = 3.0  ## 발마다 방향이 흩어지는 폭 (±)
@export var rocket_len: Vector2 = Vector2(110.0, 146.0)
@export var rocket_width: float = 8.5
@export var rocket_tex: Texture2D  ## 대 (brush_line)
@export var shaft_color: Color = Color(0.82, 0.7, 0.5, 1.0)
@export var tube_color: Color = Color(0.4, 0.31, 0.23, 1.0)  ## 화약통 (종이를 만 통: 흙빛. 빨강은 적 예고만 쓴다)
@export var tip_color: Color = Color(0.6, 0.62, 0.65, 1.0)  ## 쇠 촉
@export var flame_tex: Texture2D  ## 불꼬리 (붓 흙먼지 획을 주황으로: 통 쪽이 짙고 뒤로 흩어진다)
@export var flame_color: Color = Color(1.0, 0.62, 0.2, 0.95)
@export var flame_size: Vector2 = Vector2(92.0, 30.0)  ## 뒤로 길게 뿜는 불꼬리

@export_group("터짐 (닿은 자리)")
@export var burst_y: Vector2 = Vector2(0.1, 0.4)  ## 쓸어 가는 주화가 터지는 높이 (화면 높이 몫, 발마다)
@export var finale_burst_y: float = 0.2  ## 마지막 서른 발이 줄지어 터지는 높이
@export var burst_life: float = 0.55
@export var burst_size: float = 90.0  ## 불꽃이 바깥으로 번지는 거리 (px, 터짐마다 ×0.8~1.2)
@export var burst_smoke_size: float = 190.0  ## 불에서 피어오르는 먹빛 연기 가닥의 길이
@export var burst_smoke_color: Color = Color(0.13, 0.12, 0.11, 0.85)
@export var flame_life: float = 0.25  ## 불꽃이 타는 시간 (그 뒤 먹빛 연기만)
@export var burst_edge: float = 0.12  ## 화면 양옆 이만큼(폭 몫)은 터뜨리지 않음
@export var fire_radius: Vector2 = Vector2(24.0, 52.0)  ## 불꽃 반지름 (노량 불과 같음)
@export var fire_colors: Array[Color] = [Color(1.0, 0.52, 0.12), Color(1.0, 0.66, 0.24), Color(0.95, 0.42, 0.1)]  ## 속 밝은 노랑~주황, 끝 짙은 주황 (색마다 점 색을 기억하니 투명도는 바꾸지 않음)
@export var soot_tex: Texture2D  ## 가장자리가 번진 먹 (ink_bleed)
@export var soot_color: Color = Color(0.06, 0.05, 0.045, 0.46)  ## 불 밑 바닥의 그을음 (먹 획, 몸 아래 층)
@export var soot_size: Vector2 = Vector2(164.0, 58.0)
@export var soot_life: float = 0.95  ## 터진 뒤 그을음이 걷히기까지 (초)

@export_group("연기")
@export var smoke_tex: Texture2D  ## 붓 연기 가닥들 (세로로 smoke_rows줄: 왼쪽 = 말려 풀린 꼬리, 오른쪽 = 가는 머리)
@export var smoke_rows: int = 3
@export var smoke_color: Color = Color(0.95, 0.94, 0.9, 0.6)
@export var smoke_life: Vector2 = Vector2(0.5, 0.9)  ## 연기 꼬리가 남는 시간 (초, 발마다)
@export var smoke_width: Vector2 = Vector2(34.0, 60.0)  ## 반폭 (그림이 머리 쪽으로 스스로 가늘어진다)
@export var smoke_thin: float = 0.35  ## 한 발 걸러 하나는 이만큼만 짙고 가늘게: 굵은 가닥 사이가 비게
@export var smoke_low: float = 0.4  ## 떠난 자리 둘레에서는 이만큼만 짙게 (밑에 하얗게 엉키지 않게)
@export var reds_dim: float = 0.4  ## 큰 붉은 예고(필살)가 떠 있는 동안 연기는 이만큼만 짙게
@export var smoke_points: int = 12
@export var smoke_drift: float = 26.0  ## 연기가 뒤로 갈수록 옆으로 구불거리는 크기 (px)
@export var shake: float = 0.2  ## 쓸기 시작과 마지막 한꺼번에에 한 번씩
@export var seed_value: int = 1433
@export var after: float = 1.35  ## 마지막 그을음까지 걷힌 뒤 끝난다


func painter() -> String:
	return "res://scripts/world/hazards/rocket_fan_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in [rocket_tex, flame_tex, smoke_tex, soot_tex]:
		if t:
			out.append(t)
	return out
