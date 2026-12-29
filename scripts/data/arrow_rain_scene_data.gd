class_name ArrowRainSceneData
extends SetPieceSceneData
## 요동 402 숙군성 화살 비 (33 → 36, 아군 지원 ㉡): 왼쪽 가장자리에 고구려 궁수들이 나와 세 번 쏘고 (archers), 화살 그늘이 바닥을 지나고, 위 → 아래로 세 차례 쏟아져 꽂힌다.
## 화살마다 떨어지는 때는 판정 획이 그 자리에 닿는 때다. 졸병마다 굵은 화살이 하나씩 따로 떨어져 그때 쓰러진다.
## 떨어지는 화살은 긴 붓 꼬리, 꽂힌 화살은 짧은 대 + 바닥 그림자 + 튄 눈. 꽂힌 자리는 땅에 박혀 화면이 움직여도 안 미끄러진다.

@export var archers: ArcherRowData
@export var volleys: PackedInt32Array = PackedInt32Array([55, 75, 130])  ## 차례마다 화살 수 (뒤로 갈수록 빽빽)
@export var band_weights: PackedFloat32Array = PackedFloat32Array([0.85, 1.0, 1.35])  ## 차례마다 맡는 높이 띠의 두께 몫
@export var margin: float = 0.05  ## 화면 위아래·양옆 밖 몫 (띠가 화면 끝까지 덮게)
@export var clump: Vector2i = Vector2i(3, 7)  ## 한 떼의 화살 수
@export var clump_room: Vector2 = Vector2(0.1, 0.045)  ## 떼가 퍼진 반지름 (화면 폭·높이 몫)
@export var jitter: float = 0.05  ## 화살이 판정의 때에서 어긋나는 폭 (초, ±)
@export var fall_time: Vector2 = Vector2(0.24, 0.32)  ## 떨어지는 데 걸리는 시간 (초, 발마다)
@export var fall_height: float = 620.0  ## 떨어지기 시작하는 높이 (px)
@export var lean_base_deg: float = 22.0  ## 모두 궁수 쪽(왼쪽)에서 날아온 기울기
@export var lean_deg: float = 11.0  ## 발마다 ± 흩어짐
@export var arrow_len: Vector2 = Vector2(92.0, 118.0)  ## 보통 화살 (굵은 것·가는 것은 ArrowRainPlan.SIZES 배)
@export var arrow_part: Rect2 = Rect2(0.0, 0.0, 1.0, 0.2)  ## 궁수 시트 안 날아가는 화살 (arrow_cell 칸 안 몫, 오른쪽이 촉)
@export var stuck_part: Rect2 = Rect2(0.0, 0.2, 1.0, 0.2)  ## 꽂힌 화살 (촉이 묻혀 없음)
@export var arrow_cell: int = 15
@export var aim_len: float = 165.0  ## 졸병마다 떨어지는 굵은 화살
@export var streak_tex: Texture2D  ## 붓 획 (brush_line): 꼬리·바닥 그림자·얼음 금
@export var streak: Vector2 = Vector2(210.0, 13.0)  ## 떨어지는 화살의 꼬리 (길이·폭 px, 보통 화살)
@export var streak_color: Color = Color(0.86, 0.93, 1.0, 0.62)
@export_group("꽂힌 자리")
@export var buried: float = 0.56  ## 꽂힌 뒤 땅 위에 남는 대 길이 몫
@export var stuck_life: float = 1.5  ## 꽂힌 뒤 걷히기까지 (끝 1/4에 옅어짐)
@export var stuck_tint: Color = Color(0.8, 0.83, 0.9, 1.0)  ## 꽂힌 것은 조금 어둡게: 떨어지는 것이 먼저 보이게
@export var wobble: float = 0.12  ## 꽂힌 뒤 떨리는 각 (라디안)
@export var cast_color: Color = Color(0.02, 0.04, 0.09, 0.5)  ## 꽂힌 대의 바닥 그림자
@export var splash_tex: Texture2D  ## 튄 눈·흙 (brush_splat)
@export var splash: Vector2 = Vector2(0.6, 0.3)  ## 튄 자리의 폭·높이 (굵은 화살 길이 몫)
@export var splash_life: float = 0.4  ## 튄 자리가 가라앉기까지 (화살보다 먼저: 바닥이 어지럽지 않게)
@export var mound: Vector2 = Vector2(24.0, 9.0)  ## 밑동에 남는 눈·흙 무더기 (px)
@export var snow_color: Color = Color(0.93, 0.97, 1.0, 0.8)
@export var earth_clod: Color = Color(0.36, 0.26, 0.18, 0.85)  ## 흙바닥 구역(성 밑·성 위)에서는 흙
@export var crack_color: Color = Color(0.8, 0.92, 1.0, 0.8)  ## 굵은 화살이 낸 얼음 금
@export var earth_crack: Color = Color(0.12, 0.08, 0.06, 0.7)
@export var crack_len: float = 62.0
@export var crack_flat: float = 0.45  ## 땅에 누운 납작함
@export var bits_life: float = 0.3  ## 튄 조각이 떨어지기까지
@export_group("화살 그늘")
@export var shade_tex: Texture2D  ## 부드러운 번짐 (ink_wash)
@export var shade_color: Color = Color(0.03, 0.04, 0.08, 0.17)
@export var shade_lead: float = 0.55  ## 차례 앞서 그늘이 차오르는 시간 (초)
@export var mate_clear: Vector2 = Vector2(70.0, 60.0)  ## 우리 궁수 둘레 (좌우·위아래 px)
@export var hero_clear: float = 70.0  ## 영웅 둘레 이만큼엔 떨어지지 않는다 (px)
@export var shake: float = 0.22  ## 차례마다 한 번 (마지막은 1.5배)
@export var seed_value: int = 402
@export var after: float = 1.4


func painter() -> String:
	return "res://scripts/world/hazards/arrow_rain_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t: Texture2D in [streak_tex, shade_tex, splash_tex, archers.crowd.tex if archers else null]:
		if t:
			out.append(t)
	return out
