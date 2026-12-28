class_name YiFinisherFrame
extends Resource
## 순신 효과 사임당식 (12-18 사용자 '사임당식으로 전부', 12-20 스위치 접음): 판정을 hit_window초 안에 모으고, 4타 칼 박힘 멈춤을 첫 닿음 대신 마지막 판정(정점)에.
## 그림(용·띠·터짐)은 맞기 직전까지 칠해져 맞는 순간 가장 굵고 진하고,
## 맞은 뒤 꼬리부터 갉아지며 마름 (YiSwingStroke, SwingStripData). 통째로 움직이던 한 장 그림(끝 해일·검기)은 띠로.

const PATH := "res://data/feel/yi_finisher_frame.tres"

## 용이 무는 때 (초) = 맞는 때의 끝. 33 (사용자 12-28 "너무 빨리 지나가버리던데"): 0.15 → 휘감기(clean_dragon.sweep_time) + 멈칫 + 달려듦(bite_snap).
@export var hit_window: float = 0.34
## 물기 앞에 멈칫하는 자리까지 남긴 길 (길 비율)·그 길을 확 달려드는 시간(초)·멈칫하는 동안 기어가는 몫.
@export var bite_lunge: float = 0.16
@export var bite_snap: float = 0.04
@export var bite_creep: float = 0.12
## 문 채 머무는 시간, 그 뒤 꼬리부터 머리까지 마르는 시간(초). 통째로 옅어지지 않는다.
@export var bite_hold: float = 0.1
@export var bite_dry: float = 0.31
## 칼 박힘 멈춤을 마지막 판정(정점)에.
@export var bite_at_apex: bool = true
@export_group("용·정점")
## 손그림 용 (sweep_time = 멈칫하는 자리까지 휘감는 시간).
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

## 사임당 방식 (12-18 메인 'saimdang_method.md 값 그대로'): 띠는 brush_draw초에 꼬리 → 머리로 칠함 곡선 펼침, 맞은 뒤
## max(정리판 수명, brush_after)초 머물며 꼬리부터 마름; 터짐 그림은 수명 동안 1.0 → brush_grow로 부풂 (StrikePeak).
@export var brush_draw: float = 0.24
@export var brush_after: float = 0.3
@export var brush_grow: float = 1.35
## 사임당 붓획 차례 (YiSwingStroke.paint, 12-20): 밑 먹 윤곽(paint_ink 색, 그림자 없는 띠에 쓰는 기본)이 색 띠보다 paint_ink_lead초 먼저.
@export var paint_ink_lead: float = 0.03
## 사임당식 먹 용 몸이 한 번에 보이는 길이 (부채 길 비율, 12-20 메인 '꼬리부터 바로 말라 짧게').
@export var dragon_body_keep: float = 0.4
@export var paint_ink: Color = Color(0.02, 0.06, 0.12, 0.55)
## 밑 먹 윤곽 폭 (띠 폭 배율). 1 = 띠와 같은 폭: 크기는 그대로, 먹이 먼저 보이고 색이 덮으며 가장자리에만 먹이 남는다 (12-21 사임당 세부).
@export var paint_ink_size: float = 1.3
## 먹 용 몸을 값 순위로 칠한다 (짙은 먹 → 색 → 빛, StrokeReveal paint 차례; 12-21 사임당 세부).
@export var dragon_rank: bool = false
## 노드 그림(먹 용·울돌목 물살)만 brush_after에 더 머무는 시간 (astra 12-19 '용 몸통 60~90ms 더'; 띠 값은 사임당 그대로).
@export var brush_node_extra: float = 0.08
## 12-21 사용자 '14에 사임당식만 추가': 켜면 기술 띠(YiSwingStroke.strip)가 맞은 뒤 정리판 수명(time)만큼만 머물고 마른다
## (사임당 띠의 hold·dry를 정리판 수명에 맞춤 — 그어짐 brush_draw만 더함, 머묾 늘리기 없음).
@export var clean_life: bool = false

static var _d: YiFinisherFrame


static func get_default() -> YiFinisherFrame:
	if _d == null:
		_d = load(PATH) as YiFinisherFrame if ResourceLoader.exists(PATH) else YiFinisherFrame.new()
	return _d


func is_brush() -> bool:
	return swing_cut != null


## 한 마리 용의 머리가 t초에 간 길 (0~1): 그어지며 나아감 → 멈칫 → 확 묾 → 그 자리.
func head_p(t: float) -> float:
	var stop := 1.0 - bite_lunge
	var sweep := clean_dragon.sweep_time
	if t <= sweep:
		return stop * t / sweep
	return stop + bite_lunge * snap_k(t, sweep, hit_window, bite_snap, bite_creep)


## 멈칫하는 자리(0)에서 무는 자리(1)까지: from에 멈춰 creep만큼 기다가, at의 snap초 앞부터 달려든다.
static func snap_k(t: float, from: float, at: float, snap: float, creep: float) -> float:
	var go := maxf(at - snap, from)
	if t < go:
		return creep * clampf((t - from) / maxf(go - from, 0.001), 0.0, 1.0)
	var q := clampf((t - go) / maxf(at - go, 0.001), 0.0, 1.0)
	return lerpf(creep, 1.0, q * q)


## 한 마리 용의 머리가 길 p(0~1)를 지나는 시각: 멈칫하는 자리 너머는 무는 때.
func pass_at(p: float) -> float:
	var stop := 1.0 - bite_lunge
	return clean_dragon.sweep_time * maxf(p, 0.0) / stop if p <= stop else hit_window


func life() -> float:
	return hit_window + bite_hold + bite_dry
