class_name InfantryWallSceneData
extends SetPieceSceneData
## 신라 400 고구려 보병 벽 (33, 아군 지원 ㉡): 화면 폭 가득 선 보병이 아래 → 위로 북 세 번에 세 걸음씩 밀고 올라간다.
## 군사 한 명씩 제 칸·걸음 빠르기·크기·자리·찌르는 때가 다르고(SetPieceCrowd), 북이 칠 때만 다 함께 멈춘다 (발도 멎음). 판정은 판정 획 하나(strokes[0]) 그대로.
## 창은 군사마다 먹 획 + 쇠 창끝 (앞 두 줄은 비스듬히 겨누고 북마다 내지름), 깃발은 깃대가 있는 두세 명만. 새 그림 없음.

@export var crowd: SetPieceCrowdData  ## 걷기 시트 한 줄 (frames칸, 위로 걷는 뒷모습)
@export var cols: int = 8  ## 한 줄에 선 군사 수
@export var rows: int = 4  ## 줄 수 (군사 수 = cols × rows)
@export var row_gap: float = 0.075  ## 줄 간격 (화면 높이 몫, 뒤쪽 = 아래)
@export var stagger: float = 0.5  ## 홀수 줄이 비켜 선 몫 (칸 폭 대비)
@export var margin: float = 0.04  ## 화면 양옆 밖으로 넘치는 폭 (화면 폭 몫)
@export var hop: float = 4.0  ## 걸을 때 위아래로 뜨는 px
@export var steps: int = 3  ## 북 박자(걸음) 수
@export_range(0.0, 0.9) var wait_share: float = 0.3  ## 걸음마다 선 채 기다리는 몫 (한 걸음 시간 대비), 나머지는 확 나아감 (가속)
@export var ease_pow: float = 1.6  ## 나아갈 때 가속 (1 = 고름)
@export var cycles: float = 16.0  ## 머리가 끝까지 가는 동안 걷는 걸음 바퀴 수 (걸음은 간 거리를 따라 → 북에서 서면 발도 멎음)
@export var shadow: Texture2D
@export var shadow_color: Color = Color(0.06, 0.05, 0.04, 0.3)
@export var shadow_size: Vector2 = Vector2(150, 55)
@export var seed_value: int = 400
@export var after: float = 0.8
@export var shake: float = 0.25  ## 북마다 한 번

@export_group("창·방패 (군사마다 긴 창)")
@export var spear_tex: Texture2D  ## 창대·창끝 먹 획 (brush_line)
@export var spear_len: float = 250.0
@export var spear_width: float = 7.0
@export var spear_color: Color = Color(0.1, 0.08, 0.06, 1.0)
@export var head_len: float = 38.0  ## 창끝 쇠 (밝은 쇠빛)
@export var head_color: Color = Color(0.8, 0.82, 0.86, 1.0)
@export var hand: Vector2 = Vector2(24.0, -70.0)  ## 창을 쥔 손 자리 (발 기준 px, 오른손)
@export var front_rows: int = 2  ## 앞 몇 줄은 창을 비스듬히 겨눈다 (나머지는 세움)
@export var lean_deg: float = 16.0  ## 겨눈 기울기 (±몫은 군사마다)
@export var jab_len: float = 46.0  ## 북마다 앞줄 창이 내질러지는 길이
@export var jab_time: float = 0.18

@export_group("깃발 (깃대가 있는 것만)")
@export var banner_soldiers: PackedInt32Array = PackedInt32Array([9, 18, 29])  ## 깃대를 든 군사 (두세 명)
@export var cloth_tex: Texture2D  ## 깃발 붓 획
@export var pole_len: float = 270.0
@export var cloth_color: Color = Color(0.09, 0.17, 0.42, 1.0)
@export var cloth_len: float = 150.0
@export var cloth_width: float = 112.0
@export var cloth_wave: float = 12.0

@export_group("부딪힘·먼지")
@export var splat_tex: Texture2D  ## 북마다 앞줄에 튀는 짧은 먹 획 (brush_splat)
@export var splat_color: Color = Color(0.06, 0.05, 0.05, 0.75)
@export var splat_count: int = 10
@export var splat_life: float = 0.3
@export var hero_clear: float = 95.0  ## 영웅 둘레 이만큼은 비우고 지나감 (px)

@export_group("북마다 이는 먼지")
@export var dust_tex: Texture2D  ## 부드러운 번짐 (ink_wash)
@export var dust_tint: Color = Color(0.94, 0.87, 0.72, 0.4)
@export var dust_life: float = 0.5
@export var dust_size: float = 110.0


func painter() -> String:
	return "res://scripts/world/hazards/infantry_wall_painter.gd"


func after_time() -> float:
	return after


func warm_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for t in [crowd.tex if crowd else null, spear_tex, cloth_tex, dust_tex, splat_tex]:
		if t:
			out.append(t)
	return out
