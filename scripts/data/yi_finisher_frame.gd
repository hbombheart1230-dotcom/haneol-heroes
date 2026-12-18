class_name YiFinisherFrame
extends Resource
## 순신 효과 (12-18 메인: 예전 '순신 4타 틀'을 대체): 시험 스위치 '순신 효과' 사임당식(네 기술 + 패 모두 붓획, YiBrushCast) / 정리판. 지금(NOW)은 시험용으로만 남음.
## 지금 = 예전 그대로. 정리판 A·사임당식: 판정을 hit_window초 안에 모으고, 4타 칼 박힘 멈춤을 첫 닿음 대신 마지막 판정(정점)에.
## 정리판 A = 손그림 용 하나 + 정점 박자(여러 장 터짐·물방울)만. 사임당식 = 붓획 하나가 그어지고 정점 붓 터짐 하나 (층 ≤4).

const PATH := "res://data/feel/yi_finisher_frame.tres"

enum Mode { NOW, CLEAN, BRUSH }

@export var mode: Mode = Mode.NOW
## 판정이 모이는 시간 (초): 휘감기 판정을 이 안에 (용·붓끝도 이 시간에 부채 끝까지).
@export var hit_window: float = 0.15
## 칼 박힘 멈춤을 마지막 판정(정점)에.
@export var bite_at_apex: bool = true
@export_group("정리판 A")
## 손그림 용 (휘감기 시간 = hit_window).
@export var clean_dragon: InkDragonData
## 정점 박자만 (여러 장 터짐 + 물방울).
@export var clean_beats: FxBeatSeq
@export_group("사임당식")
@export var brush: BrushStrokeData
## 사임당식 전체판 (12-18 메인 3번): 파도격·칼바람·울돌목도 붓획 하나씩. 판정이 한꺼번에인 기술은 획이 이 시간에 다 그어진다.
@export var brush_draw: float = 0.07
## 잔 칼·연타 획 굵기 배율과 머묾(초).
@export var cut_width_k: float = 0.45
@export var cut_hold: float = 0.08
@export_group("사임당 방식 칼질 (12-18 시제품, 칼바람)")
## 칼질 몸 번쩍임(blink_step)마다 그 칼 쪽을 가로지르는 획: 먹 선 먼저, 물빛 번짐이 wash_delay초 뒤 (사임당 먹 선 → 색 차례).
@export var swing_ink: BrushStrokeData
@export var swing_wash: BrushStrokeData
@export var wash_delay: float = 0.04
## 칼 획 반경(기술 반경 몫)·호 각도(도).
@export var swing_reach_k: float = 0.42
@export var swing_deg: float = 150.0
## 칼 획(초승달)의 가운데를 칼 쪽으로 이만큼(기술 반경 몫) 앞에 — 칼날이 지나는 자리를 가로지른다.
@export var swing_ahead_k: float = 0.4
## 마지막 큰 칼 획 굵기 배율.
@export var final_width_k: float = 1.5
## 마지막 큰 칼 획: 그어지는 시간(초, 사임당 draw_on 0.24) — 판정 순간이 그 가운데(peak_at)가 되게 미리 시작. 반경 배율·호 각도 = 부채 몫.
@export var final_draw: float = 0.24
@export var final_deg_k: float = 0.8

static var _d: YiFinisherFrame


static func get_default() -> YiFinisherFrame:
	if _d == null:
		_d = load(PATH) as YiFinisherFrame if ResourceLoader.exists(PATH) else YiFinisherFrame.new()
		var env := OS.get_environment("HH_YI_FRAME")  # 짝 시뮬용 (0 지금, 1 정리판 A, 2 사임당식)
		if env.is_valid_int():
			_d.mode = clampi(env.to_int(), 0, 2) as Mode
	return _d


func is_brush() -> bool:
	return mode == Mode.BRUSH and brush != null


func is_now() -> bool:
	return mode == Mode.NOW


## 판정 시각용 용 박자 (사임당식은 휘감기 시간만 hit_window인 빈 용).
func timing() -> InkDragonData:
	if mode == Mode.CLEAN and clean_dragon:
		return clean_dragon
	var d := InkDragonData.new()
	d.sweep_time = hit_window
	return d
