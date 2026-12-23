class_name AimKeepData
extends Resource
## 겨눈 적 붙잡기 (AimKeep, 사용자 12-23 "때리고 싶은 목표를 못 잡는 게 좀 들떨어지는 느낌" → "해보자"): 한 번 친 적을 끝까지 친다.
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

@export_group("붙잡아 두기")
## 화면(+ 이 여백 px) 밖으로 나가면 놓는다 (BasicAttackData.aim_on_screen_margin이 -1인 영웅).
@export var view_margin: float = 40.0
## 이 거리(px)보다 멀면 놓는다 (화면을 모를 때의 끝).
@export var keep_px: float = 1100.0

@export_group("보이는 적이 없을 때")
## 앞으로 던진 글자가 날아가는 몫 가운데 이만큼 지나면 먹으로 흐려진다 (판정도 그때 끝, 0~1).
@export var air_fade_from: float = 0.45
## 흐려지며 물드는 먹색.
@export var air_ink: Color = Color(0.2, 0.17, 0.17)

@export_group("맞는 적 발밑 표시 (AimMark)")
@export var mark: bool = true
## 근접 영웅은 칼 닿는 거리 × mark_near_mult 안에 산 적이 이 수 이상일 때만.
@export var mark_melee_min: int = 2
@export var mark_near_mult: float = 1.4
## 획 길이 = 몸 반지름 × mark_len_k (mark_len_min~max px), 굵기 = 길이 × mark_thick_k (붓 획 그림의 제 비율 가까이: 짧고 굵으면 쐐기로 보인다), 두 획 사이·아래로 내린 px, 기울기(도).
@export var mark_len_k: float = 1.1
@export var mark_len_min: float = 52.0
@export var mark_len_max: float = 104.0
@export var mark_thick_k: float = 0.17
@export var mark_gap: float = 12.0
@export var mark_down: float = 14.0
## 몸이 클수록 더 내린다 (몸 반지름 몫): 제 그림자 아래 끝에 걸쳐 먹이 그림자에 묻히지 않게.
@export var mark_down_k: float = 0.75
@export var mark_tilt_deg: float = -14.0
@export var mark_ink: Color = Color(0.09, 0.08, 0.1, 0.95)
@export var mark_edge: Color = Color(0.96, 0.92, 0.82, 0.8)
## 옅은 테가 획 밖으로 나가는 px, 나타나는 시간(초).
@export var mark_edge_px: float = 2.5
@export var mark_in: float = 0.1

static var _cached: AimKeepData


static func get_default() -> AimKeepData:
	if _cached == null:
		_cached = load(PATH) as AimKeepData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = AimKeepData.new()
	return _cached
