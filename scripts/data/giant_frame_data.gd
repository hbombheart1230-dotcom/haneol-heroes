class_name GiantFrameData
extends Resource
## 거인 화면 맞추기 (12-17 사용자 '응 그렇게 해 구루시마도 같이 보고'): 거인 우두머리가 화면 가까이 있으면 카메라를 조금 물리고
## 영웅과 거인 사이로 당겨 몸 전체가 위 HUD 밑에 깔리지 않게. 카메라만 (판정·싸움 그대로), 시뮬에선 끔.
## 거인 = ids의 우두머리, 또는 거인 변신(GiantForm)이 시작된 우두머리 (모용희는 변신 뒤부터).

const PATH := "res://data/feel/giant_frame.tres"

## 켬/끔 (시험판 스위치 '거인 화면').
@export var enabled: bool = true
## 늘 거인인 우두머리 id (보이는 몸 ÷ 영웅 ≥ 2.3, 내보낸 20.10 pck 실측 tools/shots/giant_probe.gd 12-17):
## 소다 3.6(크기 고친 뒤) · 오이당 3.7 · 사마귀 2.5 · 다람쥐 2.45 · 구루시마 2.3. 그 밖 대장 1.2~2.0, 모용희 1.35 → 변신 뒤 3.8.
@export var ids: Array[StringName] = [&"tsushima_pirate_chief", &"cc_frog", &"myeongnyang_kurushima", &"chochungdo2_mantis", &"mukpodo_squirrel"]
## 보이는 넓이를 이만큼 더 (0.18 = 18% 물림: zoom ÷ 1.18).
@export var zoom_out: float = 0.18
## 카메라를 영웅 → 거인 쪽으로 사이 거리의 이만큼 (0.5면 가운데).
@export var bias: float = 0.35
## 당기는 거리 상한 (월드 px).
@export var bias_max: float = 260.0
## 거인이 이 거리(월드 px) 안이면 맞춘다 (그 밖이면 원래 화면으로).
@export var near_px: float = 900.0
## 맞추기·돌아오기에 걸리는 시간 (초, 95%까지).
@export var ease_time: float = 0.6

static var _cache: GiantFrameData


static func get_default() -> GiantFrameData:
	if _cache == null:
		_cache = load(PATH) as GiantFrameData
	return _cache
