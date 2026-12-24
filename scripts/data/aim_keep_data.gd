class_name AimKeepData
extends Resource
## 겨눈 적 붙잡기 (AimKeep, 사용자 12-23 "때리고 싶은 목표를 못 잡는 게 좀 들떨어지는 느낌" → "해보자"): 한 번 친 적을 끝까지 친다.
## 27.1 (사용자 12-24 "세종 타겟팅이 더 안 좋아졌어"): 끝까지 붙잡는 것은 정예·중간·대장만. 졸병은 매번 앞쪽 가까운 적 — 물러나며 던지는
## 세종이 코앞에 붙은 적을 두고 처음 친 먼 졸병에게 계속 던지던 것.
## on = 거짓이면 모두 예전 그대로 (매번 앞쪽 가장 가까운 적, 빈 곳에도 넷째 기술, 표시 없음).
## 누가 어디까지 쓰는지는 영웅 평타 자료(BasicAttackData.aim_keep): 끝까지 = 세종·사임당, 칼 닿는 곳만 = 순신·광개토.

const PATH := "res://data/feel/aim_keep.tres"

@export var on: bool = true

@export_group("다른 적으로 옮기기 (걷는 쪽)")
## 걷는 쪽과 다른 적 사이 각이 이 안이면 그 적에게 다가가는 것 (도).
@export var intent_deg: float = 35.0
## 그렇게 이만큼(초) 걸으면 옮긴다.
@export var intent_sec: float = 0.2
## 다시 보는 틈(초): 매 틱 훑지 않는다.
@export var intent_every: float = 0.05
## 지금 대상이 걷는 쪽에서 이 각보다 뒤면 물러나는 것 (도): 더 높은 적(대장 > 중간 > 정예 > 졸병)에게 갈 때만 옮긴다.
@export var retreat_deg: float = 110.0

@export_group("첫 대상")
## 뒤쪽 벌점 (BasicAttackData.aim_back_penalty가 0인 영웅이 끝까지 붙잡을 때, 뜻은 같음).
@export var back_penalty: float = 1.5
## 점수(거리)에 곱하는 값: 졸병 · 정예 · 중간 우두머리 · 대장. 작을수록 먼저.
@export var rank_mults: PackedFloat32Array = PackedFloat32Array([1.0, 0.85, 0.75, 0.7])

## 이 거리(px) 안의 적은 등 뒤여도 뒤쪽 벌점을 받지 않는다 (0 = 끔).
@export var close_px: float = 120.0
## 방금 치던 졸병은 점수(거리)가 가장 좋은 적의 이 배 안이면 그대로 친다 (비슷한 둘 사이에서 왔다 갔다 하지 않게).
@export var same_mult: float = 1.2
## 큰 적을 치다가 졸병에게 걸어가 옮기면 이만큼(초) 동안 그 큰 적을 저절로 다시 고르지 않는다.
@export var let_go_sec: float = 1.0

@export_group("내닫기 뒤 첫 한 발")
## 내닫기가 끝나고 이만큼(초) 안의 첫 한 발은 내달은 쪽 dash_deg(도) 안의 적에게 (뒤로 빠지기는 아님).
@export var dash_sec: float = 0.8
@export var dash_deg: float = 45.0

@export_group("붙잡아 두기")
## 화면(+ 이 여백 px) 밖으로 나가면 놓는다 (BasicAttackData.aim_on_screen_margin이 -1인 영웅).
@export var view_margin: float = 40.0
## 이 거리(px)보다 멀면 놓는다 (화면을 모를 때의 끝).
@export var keep_px: float = 1100.0

@export_group("적을 찍어 고르기 (28, TapTarget)")
## 찍은 자리에서 적의 몸까지 이만큼(손가락 px, 11px = 1mm) 안이면 닿은 것 (0 = 고르기 없음).
@export var tap_pad_px: float = 65.0
## 앞 탭 자리에서 이만큼 넘게 옮겨 찍어야 고르기.
@export var tap_move_px: float = 120.0
## 바로 앞 말고도 이만큼(초) 안의 탭·손 뗀 자리는 모두 앞 자리로 센다 (두 엄지로 번갈아 두드리기).
@export var tap_recent_sec: float = 1.5
## 고른 적 머리 위 표시(초).
@export var tap_mark_sec: float = 0.4

@export_group("보이는 적이 없을 때")
## 앞으로 던진 글자가 날아가는 몫 가운데 이만큼 지나면 먹으로 흐려진다 (판정도 그때 끝, 0~1).
@export var air_fade_from: float = 0.45
## 흐려지며 물드는 먹색.
@export var air_ink: Color = Color(0.2, 0.17, 0.17)

static var _cached: AimKeepData


static func get_default() -> AimKeepData:
	if _cached == null:
		_cached = load(PATH) as AimKeepData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = AimKeepData.new()
	return _cached
