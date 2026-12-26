class_name YiBraidData
extends Resource
## 해룡참 많이의 꽈배기 용 (32, 사용자 12-26 "용 마리수가 잘 안 보여, 동시에 나와서. 4마리까지 꽈배기 어때?"). 그림·재질은 clean_dragon 그대로.

const PATH := "res://data/heroes/ink_dragon/yi_braid.tres"
static var _d: YiBraidData

@export var most: int = 4  ## 용은 이만큼까지. 그 위의 장은 끝에서 한꺼번에 무는 것으로
@export_group("꼬임")
## 넓게 장 수(0~4)마다 한 마리의 굵기 (같은 장 수의 큰 용 = 1). 꼬인 용은 모두 같은 굵기.
@export var body_k: PackedFloat32Array = PackedFloat32Array([0.8, 0.8, 0.8, 0.75, 0.7])
## 마리 수(2부터)마다 머리 크기 (큰 용의 머리 × body_k ÷ 0.8에 곱함).
@export var head_k: PackedFloat32Array = PackedFloat32Array([0.8, 0.74, 0.66])
## 가운데 줄에서 좌우로 흔들리는 폭(px, 마리 수마다). 꼬인 몸 전체의 폭 = 이것 × 2 + 몸 굵기, band_max까지.
@export var swing_px: PackedFloat32Array = PackedFloat32Array([46.0, 54.0, 60.0])
@export var band_max: float = 175.0
@export var turns: float = 1.35  ## 부채 끝에서 끝까지 감기는 바퀴 수
@export var body_len: float = 1.0  ## 한 마리가 보이는 몸 길이 (길 대비)
@export var keep_len: float = 0.6  ## 물 때까지 남는 몸 길이
@export var run_k: float = 1.15  ## 감기는 만큼 길어진 몸 길이 배 (비늘 되풀이)
@export var tail_w: float = 0.25  ## 꼬리 끝 굵기 몫
@export_group("앞에 모여 엇갈려 물기")
## 맨 앞 머리가 서는 길 자리, 마리마다 그 뒤로 물러난 길 (둘·셋·넷마다 넷씩). 모두 길의 앞쪽 3분의 1 안.
@export var end_p: float = 1.06
@export var back: PackedFloat32Array = PackedFloat32Array([0.0, 0.05, 0.0, 0.0, 0.0, 0.08, 0.02, 0.0, 0.0, 0.07, 0.02, 0.1])
## 무는 순간 마리마다 꼬임의 각(라디안): 여기서 거꾸로 감아 올라가므로 꼬임이 무는 순간까지 이어진다.
@export var ang: PackedFloat32Array = PackedFloat32Array([1.57, 4.71, 0.0, 0.0, 1.57, 3.14, 4.71, 0.0, 1.57, 0.34, 3.48, 4.71])
@export var calm: float = 0.3  ## 끝에서 이 길 동안 감김이 잦아들어 머리가 앞을 본다
@export var lane_k: float = 0.82  ## 물 때 머리끼리 나란히 서는 사이 (머리 높이 대비). 벌어지는 것은 머리 하나 폭 안
@export var out_k: float = 0.25  ## 물 때 맨 바깥 머리가 닿는 끝을 넘는 몫 (머리 높이 대비): 영웅에게 가리지 않게 앞으로
@export var lunge: float = 0.16  ## 멈칫했다가 달려들어 무는 길
@export var lunge_k: float = 0.45  ## 그 가운데 멈칫하는 동안 나아가는 몫
@export_group("박자")
@export var late: float = 0.02  ## 뒤 용이 뒤따르는 시각(초)
@export var bite: PackedFloat32Array = PackedFloat32Array([0.14, 0.165, 0.19, 0.215])  ## 마리마다 무는 시각(초)
@export var bite_all: float = 0.21  ## 넷째 장·완성: 머리들이 한꺼번에 무는 시각
@export var shake_all: float = 6.0
@export var all_damage: float = 1.0  ## 한꺼번에 물 때 덧용 피해 배율
@export var gone: float = 0.08  ## 마지막으로 문 뒤 꼬리부터 머리까지 걷히는 시간(초)
## 머리는 무는 순간 앞뒤 이만큼(초)만 적 위로 올라온다 (합 0.1초: 적과 예고를 더 오래 덮지 않게). 몸은 늘 적 아래.
@export var over_before: float = 0.04
@export var over_after: float = 0.06
@export var over_z: int = 12
@export_group("완성 (두 줄 가득)")
## 0 = 함께 무는 것과 흔들림만, 1 = 문 자리마다 흰 물마루가 crest_time초 (쪽빛 물 몸통 없음).
@export var finish_crest: int = 0
@export var crest_time: float = 0.15
@export var crest_px: float = 34.0  ## 물마루가 이빨 앞에서 나아가는 거리
@export var crest_k: float = 2.2  ## 물마루 너비 (머리 높이 대비)
## 용 등 그림에서 잘라 쓰는 물마루: 첫 자리·다음 자리까지·너비·높이 (그림 대비).
@export var crest_from: float = 0.2
@export var crest_step: float = 0.125
@export var crest_span: float = 0.16
@export var crest_top: float = 0.46
@export var crest_bend: float = 0.22  ## 초승달로 휘는 정도 (너비 대비)


static func get_default() -> YiBraidData:
	if _d == null:
		_d = load(PATH) as YiBraidData
	return _d


static func of(a: PackedFloat32Array, n: int) -> float:
	return a[clampi(n - 2, 0, a.size() - 1)]


## 마리 수 n의 i째 값 (한 줄에 넷씩).
static func at(a: PackedFloat32Array, n: int, i: int) -> float:
	return a[clampi(n - 2, 0, 2) * 4 + clampi(i, 0, 3)]
