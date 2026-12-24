class_name PilsalFallData
extends Resource
## 침을 삼킨 오이당의 몸 (PilsalFallBody, 27 사용자 "발랑 뒤집어지는 연출도 너무 가벼워"): 꿀꺽 → 배탈로 두 걸음 뒷걸음 → 버팀 →
## 뒤로 넘어가 쿵 → 튕김·출렁 → 누운 채 버둥 → 굴러 일어남. 앞의 셋은 기꺾이 열리기 전(PilsalAnswerData.lob_gulp 동안)이라 때릴 시간은 그대로다.

const PATH := "res://data/combat/oidang_fall.tres"

## 꿀꺽 · 뒷걸음 두 번 · 버팀 (초, 셋의 합 = lob_gulp).
@export var gulp: float = 0.2
@export var steps: float = 0.46
@export var teeter: float = 0.16
## 넘어감(초, 무력화가 열린 때부터 등이 닿을 때까지) · 굴러 일어남(초) · 그중 무력화가 끝나기 전에 시작하는 몫(초).
@export var fall: float = 0.42
@export var rise: float = 0.8
@export var rise_before: float = 0.45
## 뒷걸음 거리(m, 넘어질 때 발이 앞으로 미끄러져 제자리로) · 한 걸음마다 좌우로 휘청이는 각 · 허리 접음 · 버틸 때 뒤로 젖힌 각 (라디안).
@export var back_step: float = 0.42
@export var sway: float = 0.13
@export var fold: float = 0.45
@export var lean: float = 0.24
## 뒷걸음에 거꾸로 트는 걷기 동작 길이(초).
@export var walk_secs: float = 1.0
## 누운 몸의 등 두께(m) · 첫 튕김 높이(m)와 시간(초) · 둘째 튕김의 몫 · 출렁임(배율)과 잦아드는 빠르기.
@export var back: float = 0.34
@export var bounce: float = 0.24
@export var bounce_time: float = 0.28
@export var bounce_again: float = 0.3
@export var jiggle: float = 0.09
@export var settle: float = 5.0
## 버둥: 한 바퀴(초당) · 몸 비틂 · 다리 · 옆으로 뒤뚱 (라디안) · 팔다리 벌림 0~1.
@export var kick_hz: float = 1.7
@export var kick_twist: float = 0.22
@export var kick_knee: float = 0.7
@export var kick_roll: float = 0.08
@export var spread: float = 0.75
## 일어날 때 옆으로 구르는 각(라디안).
@export var roll: float = 1.35
## 누운 몸이 잘리지 않게 넓히는 3D 칸 배율 · 바라보는 쪽과 그리로 도는 빠르기(배).
@export var wide: float = 1.5
@export var face: Vector2 = Vector2(0.08, 1.0)
@export var turn: float = 2.0
## 누워 있는 동안 카메라가 위를 보는 거리(px, 머리가 화면 위 막대에 안 가리게).
@export var look_up: float = 80.0
## 쿵: 화면 흔들림 · 땅 갈라짐 반지름(px) · 먼지 세기 · 등이 닿는 자리(발에서 px). 둘째 튕김·발걸음은 몫만.
@export var trauma: float = 0.6
@export var crack_px: float = 520.0
@export var crack_time: float = 2.4
@export var dust: float = 1.0
@export var dust_from: float = 210.0
@export var dust_time: float = 1.15
@export var dust_at: Vector2 = Vector2(0, -60)
@export var small: float = 0.3

static var _d: PilsalFallData


static func get_default() -> PilsalFallData:
	if _d == null:
		_d = load(PATH) as PilsalFallData
	return _d
