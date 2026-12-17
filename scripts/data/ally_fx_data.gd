class_name AllyFxData
extends Resource
## 아군 효과 (메인 12-17 효과 뿌리 3부, 시험 스위치 '아군 효과'): 집 영웅 부름 나타남·물러감 + 역사 장면 끝 자국·정점 빛.
## 나타남: 예전엔 군대 죽음 모양(KillFx 연기 덩어리 + 금빛 고리 — 코드 도형, 금은 '무력화' 몫)이었다 →
## 부른 영웅 색 붓 고리(ink_ring) + 밝은 심(더하기 빛 기둥·번쩍) + 붓 연기. 물러감은 심 없이 작은 고리·연기.
## 역사 장면: 장면마다 제 끝 자국·정점 빛 (AllyShowData.moment_new). on = false면 예전 그대로.

const PATH := "res://data/feel/ally_fx.tres"

@export var on: bool = true

@export_group("그림")
@export var ring_art: Texture2D
@export var glow_art: Texture2D
@export var core_art: Texture2D
@export var smoke_art: Texture2D

@export_group("나타남")
## 빛 기둥 (너비·높이 px), 수명, 색 (더하기 빛 — 흰빛, 영웅 색은 고리가).
@export var pillar_size: Vector2 = Vector2(110, 300)
@export var pillar_time: float = 0.3
@export var pillar_color: Color = Color(0.95, 0.92, 0.85, 0.85)
## 발밑 번쩍 심 (px), 수명.
@export var core_size: float = 150.0
@export var core_time: float = 0.16
@export var core_color: Color = Color(1.1, 1.05, 0.95, 1.0)
## 영웅 색 붓 고리: 처음 → 끝 지름(px), 납작함, 수명, 진하기.
@export var ring_size: Vector2 = Vector2(90, 260)
@export var ring_squash: float = 0.55
@export var ring_time: float = 0.45
@export var ring_alpha: float = 0.9
## 붓 연기 (수, 크기 px, 수명, 오름 px/초, 색).
@export var smoke_count: int = 4
@export var smoke_size: float = 90.0
@export var smoke_time: float = 0.6
@export var smoke_rise: float = 70.0
@export var smoke_color: Color = Color(0.2, 0.2, 0.24, 0.45)

@export_group("물러감")
## 나타남 대비 고리 크기 배율 (심·기둥 없음).
@export var exit_scale: float = 0.7

static var _cached: AllyFxData


static func get_default() -> AllyFxData:
	if _cached == null:
		_cached = load(PATH) as AllyFxData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = AllyFxData.new()
	return _cached


static func enabled() -> bool:
	var d := get_default()
	return d.on and d.ring_art != null
