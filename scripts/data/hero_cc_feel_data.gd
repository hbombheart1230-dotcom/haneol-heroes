class_name HeroCcFeelData
extends Resource
## 영웅이 제어당할 때 (영웅 제어 B, 사용자 12-08 고름: B0 보이게 + B1 큰 한 방 밀림).
## B0: 끌기·밀치기·묶기·느린 화살이 걸리는 순간 몸이 붓처럼 '움찔' 기울고 둔탁한 소리, 묶인 동안 발밑에 먹 그물 획. 수치는 안 바뀜.
## B1: 정예·중간·우두머리의 큰 한 방(BigHit)에 맞으면 맞은 쪽 반대로 밀린다. 내닫기로 끊긴다. 0 = 끔 (지금 게임).
## 18.3부터 보이게 켬·밀림 120px로 굳힘 (사용자 12-07, 시험 스위치 뺌). 이 파일 값을 바꾸면 끄고 켠다.

const PATH := "res://data/feel/hero_cc_feel.tres"

@export_group("B0 보이게")
## 켬이면 몸 반응·소리·묶임 그물을 보인다 (그림·소리만, 판정·이동은 그대로).
@export var show: bool = true
## 움찔: 밀린 쪽으로 몸(발 축)이 기우는 각도(도)와 나갔다 돌아오는 시간(초).
@export var lean_deg: float = 14.0
@export var lean_time: float = 0.12
## 끌려가거나 밀려나는 동안 몸(3D)이 그쪽으로 기우는 각(도): 다 끌리거나 밀릴 때까지 붙잡는다 (12-23).
@export var drag_deg: float = 38.0
## 전장 바람(눈보라)에 이 초 넘게 이어서 밀리면 바람 쪽으로 무릎을 굽혀 버틴다 (메인 12-26). 치거나 내닫으면 곧바로 풀린다.
## 바람 쪽으로 기우는 각 · 허리 굽힘 · 무릎 굽힘 (도)과 다 굽히기까지의 초.
@export var brace_after: float = 0.3
@export var brace_deg: Vector3 = Vector3(24.0, 8.0, 14.0)
@export var brace_in: float = 0.25
## 둔탁한 소리 (빈 이름 = 없음)와 음높이.
@export var sfx: StringName = &"mat_blunt"
@export var sfx_pitch: float = 0.8
## 묶인 동안 발밑 먹 그물: 붓 획 그림, 획 수, 한 획 길이(px), 눌린 비율(세로), 색.
@export var net_tex: Texture2D
@export var net_strokes: int = 3
@export var net_len: float = 74.0
@export var net_flat: float = 0.45
@export var net_color: Color = Color(0.08, 0.07, 0.06, 0.85)

@export_group("B1 큰 한 방 밀림")
## 큰 한 방에 맞으면 밀리는 거리(px)와 시간(초). 0 = 끔. 공격 자체에 밀치기·끌기·묶기가 있으면 그것만 (겹치지 않음).
@export var big_push_px: float = 120.0
@export var big_push_time: float = 0.25

static var _cached: HeroCcFeelData


static func get_default() -> HeroCcFeelData:
	if _cached == null:
		_cached = load(PATH) as HeroCcFeelData if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = HeroCcFeelData.new()
	return _cached
