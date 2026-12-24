class_name TroopHitData
extends Resource
## 졸개·정예·중장 '친 순간' (메인 12-17 효과 뿌리 3부): 공격이 나가는 순간 밝은 번쩍(0.08초) + 먹 호. 병종별로 하나씩 더 —
## 총수 = 총구 번쩍 + 연기, 중갑 = 부딪힘 불똥, 기병 = 흙먼지, 궁수는 그대로(화살 꽂힘이 이미 읽힘). 정예·중장은 1.5배 + 바닥 자국.
## 그림은 모두 기존 붓 그림 (brush_dot·brush_crescent·brush_splat·dash_spark), 기본 도형 없음. 색: 빨강·금·보라 안 씀.
## 군대 벌(EnemyFxSet)이 없는 졸개도 받도록 벌 칸이 아니라 공격 순간 하나(TroopHitFx → PaintFlashLayer, 조각 상한 48)에서 그린다.

const PATH := "res://data/feel/troop_hit.tres"

@export_group("그림")
@export var flash_art: Texture2D
@export var arc_art: Texture2D
@export var splat_art: Texture2D
@export var spark_art: Texture2D

@export_group("친 순간 (모두)")
## 그림 크기 = 몸 반지름(그림 배율 포함) × 이 값.
## 번쩍 = 옅은 찬 빛 번짐(flash_art). 별 심은 뺌 (Codex 12-17: 도형·금빛으로 읽힘). 크고 진하면 밝은 바닥에서 흰 종이 덩이 (12-17 낱장).
@export var flash_k: float = 2.2
@export var flash_time: float = 0.08
@export var flash_color: Color = Color(0.86, 0.92, 1.0, 0.6)
## 먹 심: 빛 아래 짧은 먹 튐 — 밝은 바닥(파란 갑판·한지)에서도 친 자리가 보이게 (Codex 12-17 2차: 찬 빛만이면 놓침).
@export var ink_k: float = 1.3
@export var ink_time: float = 0.22
@export var ink_color: Color = Color(0.05, 0.04, 0.07, 0.75)
@export var arc_k: float = 3.4
@export var arc_time: float = 0.3
## 옅은 붓 호 (먹 호는 몸 위에 겹치면 검은 얼룩으로 보였다 — 12-17 낱장, 정예·기병): 밝은 바닥·어두운 바닥 모두 읽힘.
@export var arc_color: Color = Color(0.96, 0.94, 0.88, 0.75)
## 그림 크기 기준 반지름의 최소 (px): 작은 졸개(총수 등)는 몸 반지름 그대로면 번쩍·연기가 점으로 사라졌다 (12-17 낱장).
@export var min_radius: float = 34.0
## 정예·중장 배율.
@export var commander_k: float = 1.5

@export_group("총수")
@export var muzzle_k: float = 3.2
@export var muzzle_time: float = 0.09
@export var muzzle_color: Color = Color(1.15, 1.15, 1.2, 1.0)
@export var smoke_k: float = 3.2
@export var smoke_time: float = 0.7
@export var smoke_rise: float = 40.0
@export var smoke_color: Color = Color(0.62, 0.62, 0.66, 0.75)

@export_group("중갑")
@export var spark_k: float = 2.4
@export var spark_time: float = 0.16
@export var spark_color: Color = Color(1.1, 1.15, 1.25, 1.0)
@export var sparks: int = 2

@export_group("기병")
@export var dust_k: float = 3.0
@export var dust_time: float = 0.55
@export var dust_color: Color = Color(0.62, 0.52, 0.4, 0.5)

@export_group("졸개 바닥 자국")
## 5점 잣대 공통 뿌리 (12-17 '좋은 효과는 바닥에 남는 자국 + 몸에서 바닥으로 이어지는 겹'): 졸개도 맞닿은 자리 바닥에 짧은 먹 자국.
## 번쩍·먹 호(몸 높이)가 위, 자국(발 높이)이 아래 — 둘이 이어져 보인다.
@export var grunt_mark_k: float = 2.0
@export var grunt_mark_time: float = 0.5
@export var grunt_mark_color: Color = Color(0.06, 0.05, 0.07, 0.4)

@export_group("정예·중장 바닥 자국")
@export var mark_k: float = 3.0
@export var mark_time: float = 1.0
@export var mark_color: Color = Color(0.06, 0.05, 0.07, 0.5)

@export_group("내려찍기 · 찌르기 (12-24 troops-29)")
## 곧은 붓 한 획 그림 (왼쪽 갈라진 털 → 오른쪽 붓끝): 내려찍기 획·찌르기·물살 띠.
@export var stroke_art: Texture2D
## 내려찍기: 찍힌 자리에서 바깥으로 그어지는 붓 획 수 (0 = 예전 초승달), 길이(예고 반지름 몫), 굵기(길이 몫), 시간, 색.
@export var slam_streaks: int = 6
@export var slam_len_k: float = 0.75
@export var slam_thick: float = 0.18
@export var slam_time: float = 0.42
@export var slam_color: Color = Color(0.98, 0.97, 0.93, 0.95)
## 밀려 나가는 흙먼지: 수, 크기(반지름 몫), 시간, 색 (옅은 잿빛 — 검지 않게).
@export var slam_dust: int = 3
@export var slam_dust_k: float = 0.7
@export var slam_dust_time: float = 0.5
@export var slam_dust_color: Color = Color(0.74, 0.7, 0.62, 0.5)
## 찌르기·돌진: 곧은 한 획이 맞닿는 자리 너머로 나가는 길이(몸 반지름 몫, 0 = 예전 초승달), 굵기(몸 반지름 몫), 시간, 색.
@export var thrust_k: float = 1.6
@export var thrust_thick: float = 0.85
@export var thrust_time: float = 0.22
@export var thrust_color: Color = Color(0.97, 0.95, 0.9, 0.95)

static var _cached: TroopHitData


static func get_default() -> TroopHitData:
	if _cached == null:
		_cached = load(PATH) as TroopHitData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = TroopHitData.new()
	return _cached


static func enabled() -> bool:
	var d := get_default()
	return d.flash_art != null and d.arc_art != null
