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
## 정예·중장의 붓 호 (36): 앞머리가 때린 놈 쪽 arc_from에서 들어와 맞닿는 자리 앞 arc_to에서 멈춘다 (몸 반지름의 몫, 음수 = 영웅 앞 — 얼굴을 덮지 않게).
## 전에는 영웅 발밑을 감싸 떠서 영웅이 낸 획처럼 보였다. 색은 전장 원소 것 (BossElementSet.hit_tone), 세기·때·크기는 그대로.
@export var arc_from: float = -0.8
@export var arc_to: float = -0.25
## 그림 크기 기준 반지름의 최소 (px): 작은 졸개(총수 등)는 몸 반지름 그대로면 번쩍·연기가 점으로 사라졌다 (12-17 낱장).
@export var min_radius: float = 34.0
## 정예·중장 배율.
@export var commander_k: float = 1.5

@export_group("졸병이 영웅을 맞힌 획 (39)")
## 짧은 붓 한 획이 어두운 막 위에 뜬다. 때린 졸병 쪽에서 들어온다. 베기 = 붓 호(arc_art), 내려치기 = 비스듬히 기운 붓 호, 찌르기·돌진 = 가는 곧은 획(stroke_art).
## 먹 심(ink) 대신이라 그리는 수는 그대로. 붓 호의 크기 = 기준 반지름의 배 (깊이, 길이), 길이는 hit_long에서 막힌다.
@export var hit_arc: Vector2 = Vector2(2.4, 4.2)
## 획의 가장 긴 길이 (px, 보이는 길이가 영웅 키의 0.8배쯤): 중갑·방패도 졸병 획이다.
@export var hit_long: float = 136.0
## 찌르기: 때린 놈의 몸 앞에서 영웅 몸 가운데까지. 붙어 있으면 그 길이 그대로 영웅을 꿰뚫어 붓끝이 등 뒤로 나온다 (몸 사이가 좁아 획이 영웅 뒤에 다 묻히지 않게).
## 굵기 (px), 제 몸을 덮어도 되는 몫, 꼬리가 말라 가늘어지는 몫.
@export var hit_thick: float = 17.0
@export var hit_over: float = 0.25
@export var hit_dry: float = 0.3
@export var hit_time: float = 0.22
@export var hit_alpha: float = 0.95
## 붓 호의 배가 영웅 몸 가장자리(때린 쪽)에 닿게 가운데에서 물린 거리와, 뜬 동안 다가오는 거리 (px).
@export var hit_back: float = 20.0
@export var hit_push: float = 8.0
## 내려치기의 기울기 (라디안).
@export var hit_tilt: float = 0.5
## 한 번에 또렷한 획의 수: 떼로 맞아도 새 것 둘만.
@export var hit_most: int = 2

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

## 곧은 붓 한 획 그림 (왼쪽 갈라진 털 → 오른쪽 붓끝): 물살 띠가 쓸고 가는 획 (LaneStrike).
@export var stroke_art: Texture2D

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
