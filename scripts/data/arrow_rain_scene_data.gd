class_name ArrowRainSceneData
extends SetPieceSceneData
## 요동 402 숙군성 화살 비 (33, 아군 지원 ㉡): 화살 그늘이 먼저 바닥을 지나고, 위 → 아래로 세 차례(둘째·셋째일수록 빽빽) 쏟아져 꽂힌다.
## 화살 한 발씩 떨어지는 때·각도·길이·꽂힌 뒤 떨림이 다르다 (한 장 묶음 그림 없음). 판정은 위 → 아래 판정 획 하나 (strokes[0]): 차례마다 그 띠의 졸병이 맞는 때에 맞춰 꽂힌다.
## 새 그림 없음: 화살은 먹 획(brush_line) 대 + 밝은 쇠 촉, 그늘은 ink_wash, 꽂힌 자리는 같은 먹 획으로 얼음 금·눈 튐. 그리기 호출은 종류별 한 번.

@export var volleys: PackedInt32Array = PackedInt32Array([55, 75, 130])  ## 차례마다 화살 수 (뒤로 갈수록 빽빽)
@export var band_weights: PackedFloat32Array = PackedFloat32Array([0.85, 1.0, 1.35])  ## 차례마다 맡는 높이 띠의 두께 몫 (마지막이 넓어 앞 차례와 간격이 벌어짐 = 한 박자 쉼)
@export var margin: float = 0.05  ## 화면 위아래·양옆 밖 몫 (띠가 화면 끝까지 덮게)
@export var jitter: float = 0.22  ## 한 차례 안에서 화살이 꽂히는 때가 흩어지는 폭 (초, ±)
@export var fall_time: Vector2 = Vector2(0.26, 0.4)  ## 떨어지는 데 걸리는 시간 (초, 발마다)
@export var fall_height: float = 520.0  ## 떨어지기 시작하는 높이 (px)
@export var lean_base_deg: float = 20.0  ## 모두 한쪽으로 기운 정도 (고구려 진영 쪽에서 날아온 듯)
@export var lean_deg: float = 9.0  ## 발마다 ± 흩어짐
@export var arrow_len: Vector2 = Vector2(70.0, 120.0)
@export var arrow_width: float = 6.5
@export var arrow_tex: Texture2D  ## 화살대·촉 먹 획 (brush_line)
@export var shaft_color: Color = Color(0.78, 0.68, 0.5, 1.0)
@export var head_color: Color = Color(0.85, 0.86, 0.9, 1.0)
@export var head_len: float = 18.0
@export var feather_color: Color = Color(0.96, 0.96, 0.92, 1.0)  ## 깃 두 획 (하나는 쪽빛 섞임)
@export var feather_tint: Color = Color(0.82, 0.89, 0.98, 1.0)
@export var feather_len: float = 0.25  ## 대 길이 몫 (대에 붙어 눕는 길이)
@export var feather_open_deg: float = 7.0  ## 두 깃이 대와 벌어진 각 (12도 안)
@export var buried: float = 0.5  ## 꽂힌 뒤 땅 위에 남는 대 길이 몫 (촉은 묻힘)
@export var stuck_life: float = 0.5  ## 꽂힌 뒤 옅어지는 시간
@export var wobble: float = 0.09  ## 꽂힌 뒤 떨리는 각 (라디안, 발마다 시작 방향이 다름)

@export_group("꽂힌 자리")
@export var crack_color: Color = Color(0.74, 0.87, 0.95, 0.6)  ## 얼음 금 (한 번 꺾인 긴 획과 짧은 획, 화살과 함께 옅어진다)
@export var crack_len: Vector2 = Vector2(8.0, 40.0)
@export var crack_width: float = 2.0
@export var crack_flat: float = 0.45  ## 땅에 누운 납작함
@export var snow_color: Color = Color(0.95, 0.97, 1.0, 0.9)
@export var earth_crack: Color = Color(0.2, 0.14, 0.1, 0.55)  ## 흙바닥 구역(성 밑·성 위)에서는 얼음 금 대신 흙 금
@export var earth_clod: Color = Color(0.42, 0.32, 0.23, 0.9)  ## 눈 조각 대신 흙덩이
@export var snow_life: float = 0.26  ## 튄 눈 조각이 떨어지기까지
@export var snow_most: int = 3

@export_group("화살 그늘")
@export var shade_tex: Texture2D  ## 부드러운 번짐 (ink_wash)
@export var shade_color: Color = Color(0.03, 0.04, 0.08, 0.26)
@export var shade_lead: float = 0.55  ## 차례 앞서 그늘이 차오르는 시간 (초)
@export var hero_clear: float = 70.0  ## 영웅 둘레 이만큼엔 꽂히지 않는다 (px)
@export var shake: float = 0.22  ## 차례마다 한 번 (마지막은 1.5배)
@export var seed_value: int = 402
@export var after: float = 0.7


func painter() -> String:
	return "res://scripts/world/hazards/arrow_rain_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in [arrow_tex, shade_tex]:
		if t:
			out.append(t)
	return out
