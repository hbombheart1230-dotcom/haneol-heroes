class_name YiFinisherFrame
extends Resource
## 순신 효과 (12-18 사용자 '사임당식으로 전부, 정리판은 비교로'): 시험 스위치 '순신 효과' 사임당식(기본) / 정리판. 지금(NOW)은 시험용으로만.
## 지금 = 예전 그대로. 정리판·사임당식: 판정을 hit_window초 안에 모으고, 4타 칼 박힘 멈춤을 첫 닿음 대신 마지막 판정(정점)에.
## 두 값은 같은 그림(용·띠·터짐)이고 나타나는 방식만 다르다: 사임당식 = 맞기 직전까지 칠해져 맞는 순간 가장 굵고 진하고,
## 맞은 뒤 꼬리부터 갉아지며 마름 (YiSwingStroke, SwingStripData). 통째로 움직이던 한 장 그림(끝 해일·검기)은 띠로.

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
## 정리판과 같은 기술 그림(칼줄·큰 초승달)을 사임당 방식으로 그린다: 판정 순간이 획 가운데가 되게 미리 그어지기 시작해
## 칠함 곡선으로 자라고, 판정 순간 가장 굵고 진하며, 지나면 끝이 가늘어지며 마른다 (SwingStripData).
@export var swing_cut: SwingStripData
@export var swing_final: SwingStripData
## 네 기술·패의 띠 (파도격 연타 띠, 울돌목 물줄기, 물길, 검기 띠): 칼바람 칼줄과 같은 박자, 굵기·밝기 배율 1.
@export var swing_hit: SwingStripData
## 사방 검기·칼물결·검기 폭풍 (12-18 메인): 검기 그림(머리)은 그대로 날고, 그 뒤 붓 꼬리(길이 = 날아간 길 × blade_tail_k,
## 폭 = 검기 그림 폭 × blade_w_k)가 머리를 따라감 — 영웅까지 이어진 바퀴살 띠 없음.
@export var swing_blade: SwingStripData
@export var blade_w_k: float = 1.0
@export var blade_tail_k: float = 0.33
## 끝 해일 (12-18 사용자 '막타 큰 덩어리 파도'): 한 장 그림 대신 순신 물 띠(wave_band)가 판정 길을 따라 꼬리 → 머리로 칠해지며 나아감.
## 폭 wave_w px(화면 가로 약 40%, 20.14 파도 폭), 그림 길이 wave_len px (판정 168px은 그대로, 그림만 앞줄 적 너머까지).
## 그림은 wave_band.png의 굵은 몸(가는 꼬리 뺀 오른쪽 448px, yi_finisher_frame.tres AtlasTexture) — 짧게 줄여도 꼬리 실만 보이지 않게.
## 12-18 메인 '물띠가 안 보임': 같은 띠를 먼저 짙은 먹으로 조금 넓게(rim_k, 밝기 rim_bright) 깔아 가장자리 먹 윤곽,
## 그 위 물 띠(남색 몸·머리 흰 포말) — 청록 바다에서 한눈에 보이게.
@export var swing_wave: SwingStripData
@export var swing_wave_tex: Texture2D
@export var swing_wave_w: float = 290.0
@export var swing_wave_len: float = 320.0
@export var swing_wave_rim_k: float = 1.14
@export var swing_wave_rim_bright: float = 0.06
## 정리판 끝 해일 띠 (12-18 사용자 '정리판도 막타 파도 같이 개선'): 같은 물 띠를 정리판 박자(0.08초에 그어짐)로.
@export var clean_wave: SwingStripData

## 맞는 순간 최대 (12-18 메인 가, StrikePeak): 사임당식에서 이 색 띠(순신 ramp)의 터짐 그림은 다 큰 크기로 바로 나와
## 수명의 peak_hold 몫 동안 머문 뒤 가장자리부터 갉아짐.
@export var peak_ramp: VfxRamp
@export var peak_hold: float = 0.3
## 박자마다 줄어드는 터짐 그림 (StrikePeak.beat_k): 울돌목 맞음·터짐 — 첫 벰이 가장 크고 뒤 박자마다 beat_shrink배.
@export var beat_shrink_vfx: Array[SkillVfxData] = []
@export var beat_shrink_flips: Array[FlipbookData] = []
@export var beat_shrink: float = 0.8
@export var beat_window: float = 1.0
@export var beat_gap: float = 0.03
## 파도격 연타 띠 굵기 배율 (사임당식, 12-18 Codex '얇고 끊김').
@export var pado_band_w_k: float = 2.5

static var _d: YiFinisherFrame


static func get_default() -> YiFinisherFrame:
	if _d == null:
		_d = load(PATH) as YiFinisherFrame if ResourceLoader.exists(PATH) else YiFinisherFrame.new()
		var env := OS.get_environment("HH_YI_FRAME")  # 짝 시뮬용 (0 지금, 1 정리판 A, 2 사임당식)
		if env.is_valid_int():
			_d.mode = clampi(env.to_int(), 0, 2) as Mode
	return _d


func is_brush() -> bool:
	return mode == Mode.BRUSH and swing_cut != null


func is_now() -> bool:
	return mode == Mode.NOW


## 판정 시각용 용 박자 (사임당식은 휘감기 시간만 hit_window인 빈 용).
func timing() -> InkDragonData:
	if mode == Mode.CLEAN and clean_dragon:
		return clean_dragon
	var d := InkDragonData.new()
	d.sweep_time = hit_window
	return d
