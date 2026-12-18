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
## 정리판과 같은 기술 그림(칼줄·큰 초승달)을 사임당 방식으로 그린다: 판정 순간이 획 가운데가 되게 미리 그어지기 시작해
## 칠함 곡선으로 자라고, 판정 순간 가장 굵고 진하며, 지나면 끝이 가늘어지며 마른다 (SwingStripData).
@export var swing_cut: SwingStripData
@export var swing_final: SwingStripData
## 끝 해일 (12-18 사용자 '막타 큰 덩어리 파도'): 한 장 그림 대신 순신 물 띠(wave_band)가 판정 길을 따라 꼬리 → 머리로 칠해지며 나아감.
## 폭 = 기술 반경 × wave_w_k.
@export var swing_wave: SwingStripData
@export var swing_wave_tex: Texture2D
@export var swing_wave_w_k: float = 0.28
## 정리판 끝 해일 띠 (12-18 사용자 '정리판도 막타 파도 같이 개선'): 같은 물 띠를 정리판 박자(0.08초에 그어짐)로.
@export var clean_wave: SwingStripData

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
