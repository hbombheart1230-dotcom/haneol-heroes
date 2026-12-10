class_name BigHitFeelData
extends Resource
## 큰 한 방 맞는 느낌 (data/feel/big_hit_feel.tres, 2026-12-02 시안 build/plan/big_hit_options.gif — 아침에 사용자가 고른다):
## 한 번에 최대 체력의 min_frac 이상 잃으면 '아팠다'가 보이게. 기본은 모두 꺼짐 (게임은 지금 그대로).
## 안 칸: (다) 깎인 몫 남김 lost_chunk, (가) 흔들림·멈춤 shake_stop, (나) 느려짐 slow. 추천 '다+가'는 enabled + lost_chunk + shake_stop.
## 빨강은 적 예고 전용 (색 규칙) — 깎인 몫은 한지색, 가장자리 색은 HitReactionData.vignette_ink.

const PATH := "res://data/feel/big_hit_feel.tres"

## 전체 켬 (끄면 아래 칸 모두 무시).
@export var enabled: bool = false
## 이만큼(최대 체력 몫) 이상 한 번에 잃으면 큰 한 방.
@export_range(0.0, 1.0) var min_frac: float = 0.2

@export_group("(다) 깎인 몫 남김")
@export var lost_chunk: bool = true
## 잃은 몫이 체력 띠에 남아 있는 시간(초), 그 뒤 빠지는 시간(초), 색 (한지색), 띠 둘레 번쩍 시간(초).
@export var lost_hold: float = 0.4
@export var lost_drain: float = 0.5
@export var lost_color: Color = Color(0.97, 0.93, 0.82, 0.95)
@export var lost_flash: float = 0.12

@export_group("(가) 흔들림·멈춤")
@export var shake_stop: bool = true
## 화면 흔들림 세기 (Feedback.add_trauma), 멈춤 길이(실제 초)·그동안 시간 배율.
@export var trauma: float = 0.9
@export var stop_time: float = 0.12
@export var stop_scale: float = 0.02

@export_group("(나) 느려짐")
@export var slow: bool = false
## 느려짐 길이(실제 초)·시간 배율.
@export var slow_time: float = 0.4
@export var slow_scale: float = 0.3


static func get_default() -> BigHitFeelData:
	var d := load(PATH) as BigHitFeelData
	return d if d else BigHitFeelData.new()
