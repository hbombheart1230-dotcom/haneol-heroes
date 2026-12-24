class_name BossPilsalLookData
extends Resource
## 대장 필살 겉모습 (12-16 '필살 한 단계 위', 사용자 "대장은 영웅만큼 세 보여야"): 그림 등급은 BossFxFrame.pilsal_tier,
## 마지막 칼 흔들림은 PilsalCamData.boss_trauma (영웅 4번 마지막 0.35와 같은 add_trauma 단위). 여기는 하늘과 북.
## 하늘: 광개토 기 모으기처럼 바닥 바로 위(Arena, LowHpVignette 뒤)에 화면만 한 먹 씻김 — 적·영웅·예고는 그 위에 그대로 보인다.
## 외침부터 사슬 끝까지(BossBigBeat RUN) 차오르고, 끝나면 옅어진다. 그리기 +1 (보일 때만). 겉모습만: 판정·시간·피해는 그대로.

const PATH := "res://data/feel/boss_pilsal_look.tres"

@export var enabled: bool = true
@export var sky_art: Texture2D
## 먹 (빨강·금·보라 아님).
@export var sky_color: Color = Color(0.03, 0.03, 0.04, 1)
## 하늘 가장 어두울 때 (광개토 0.45, 12-16 0.3~0.45).
@export_range(0.0, 0.6) var sky_max: float = 0.38
## 차오르는 실제 초 (외침 한 박자 안에).
@export var rise_time: float = 0.8
## 옅어지는 실제 초.
@export var fade_time: float = 0.7
## 필살 예고(외침·예고 시작)마다 붙잡는 초: 큰 박자가 RUN이 아니어도(필살 칸만 있는 공격) 마지막 칼까지 어둡게.
@export var hold: float = 1.6
## 외침에 얹는 큰 북 (Feedback 소리 이름, 기존 북·징 위에 한 겹).
@export var drum: StringName = &"gugak_big"

static var _cached: BossPilsalLookData


static func data() -> BossPilsalLookData:
	if _cached == null:
		_cached = load(PATH) as BossPilsalLookData if ResourceLoader.exists(PATH) else BossPilsalLookData.new()
	return _cached
## 둘레 어둠 (12-24: 꺾을 수 있는 필살은 하늘과 둘레가 어두워진다): 가장 짙을 때 불투명, 화면에서 차지하는 몫 (0이면 없음).
@export var edge_a: float = 0.55
@export var edge_fast: float = 2.5
@export var edge_share: float = 0.14
