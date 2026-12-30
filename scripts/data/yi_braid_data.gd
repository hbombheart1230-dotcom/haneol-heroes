class_name YiBraidData
extends Resource
## 해룡참 많이의 꽈배기 용 (32, 사용자 12-26 "용 마리수가 잘 안 보여, 동시에 나와서. 4마리까지 꽈배기 어때?"). 그림·재질은 clean_dragon 그대로.

const PATH := "res://data/heroes/ink_dragon/yi_braid.tres"
static var _d: YiBraidData

@export var most: int = 4  ## 용은 이만큼까지. 그 위의 장은 끝에서 한꺼번에 무는 것으로
@export_group("꼬임")
## 넓게 장 수(0~4)마다 한 마리의 굵기 (같은 장 수의 큰 용 = 1). 꼬인 용은 모두 같은 굵기.
@export var body_k: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0])  ## 12-27: 굵기는 용 자료의 size_by_stage (46~84px)가 정하고, 꼬임은 thin으로만
## 마리 수(2부터)마다 머리 크기 (큰 용의 머리 × body_k ÷ 0.8에 곱함).
@export var head_k: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0])
## 가운데 줄에서 좌우로 흔들리는 폭(px, 마리 수마다). 꼬인 몸 전체의 폭 = 이것 × 2 + 몸 굵기, band_max까지.
@export var swing_px: PackedFloat32Array = PackedFloat32Array([48.0, 56.0, 62.0])  ## 12-27: 둘·셋·넷이 한 줄기로 보이던 것 → 마리 수가 늘수록 전체 폭이 분명히 넓게
## 마리 수마다 꼬인 몸의 굵기 몫 (사용자 12-26 "더 꼬이게": 많을수록 가늘게, 가닥이 한 덩어리로 뭉치지 않게). 머리 크기는 그대로.
@export var thin: PackedFloat32Array = PackedFloat32Array([0.9, 0.85, 0.8])
@export var band_max: float = 175.0
@export_group("마리마다 색")
## 둘째·셋째·넷째 용의 어두운 쪽 / 밝은 쪽 색 (첫째는 그림 그대로: 남색 몸 + 흰 물마루). 같은 그림에 색표만 바꿈 (사용자 12-27, 해룡참 덧용만 예외).
@export var pal_dark: PackedColorArray = PackedColorArray([Color(0.14, 0.25, 0.62), Color(0.1, 0.4, 0.86), Color(0.05, 0.08, 0.27)])
@export var pal_light: PackedColorArray = PackedColorArray([Color(0.95, 0.98, 1.0), Color(0.96, 0.99, 1.0), Color(0.72, 0.87, 1.0)])
## 그림 밝기가 이 둘 사이에서 어두운 색 → 밝은 색 (둘째는 몸 대부분이 흰색이라 낮게)
@export var pal_cut: PackedVector2Array = PackedVector2Array([Vector2(0.15, 0.42), Vector2(0.34, 0.66), Vector2(0.34, 0.66)])
@export var body_floor: float = 40.0  ## 꼬인 한 마리의 굵기 바닥(px): 실처럼 보이지 않게
@export_group("꼬임 나머지")
@export var turns: PackedFloat32Array = PackedFloat32Array([2.1, 2.4, 2.3])  ## 마리 수마다 부채 끝에서 끝까지 감기는 바퀴 수 (두 가닥은 바퀴마다 두 번 교차). 가닥이 맞닿는 폭에서는 많이 감아야 결이 비스듬히 보인다
@export var shade: float = 0.68  ## 뒤로 지나가는 가닥의 밝기 (앞 가닥이 앞에 있음이 보이게, 색은 그대로 짙게만)
@export var tight: float = 2.4  ## 나아가는 동안 머리 자리의 흔들림 몫 (머리들이 한데 모여 간다)
@export var tight_len: float = 0.3  ## 머리 뒤 이 길 동안 제 폭으로 벌어진다
@export var body_len: float = 1.0  ## 한 마리가 보이는 몸 길이 (길 대비)
@export var keep_len: float = 0.75  ## 물 때까지 남는 몸 길이
@export var run_k: float = 1.15  ## 감기는 만큼 길어진 몸 길이 배 (비늘 되풀이)
@export var tail_w: float = 0.25  ## 꼬리 끝 굵기 몫
@export_group("앞에 모여 엇갈려 물기")
## 맨 앞 머리가 서는 길 자리, 마리마다 그 뒤로 물러난 길 (둘·셋·넷마다 넷씩). 모두 길의 앞쪽 3분의 1 안.
@export var end_p: float = 1.06
@export var back: PackedFloat32Array = PackedFloat32Array([0.0, 0.05, 0.0, 0.0, 0.0, 0.08, 0.02, 0.0, 0.0, 0.07, 0.02, 0.1])
## 무는 순간 마리마다 서는 쪽 (sin 1 = 맨 바깥, -1 = 맨 안쪽).
@export var ang: PackedFloat32Array = PackedFloat32Array([1.57, 4.71, 0.0, 0.0, 1.57, 3.14, 4.71, 0.0, 1.57, 0.34, 3.48, 4.71])
@export var join: float = 0.16  ## 꼬리 끝은 이 길 동안 한 점으로 모인다 (가닥 끝이 실처럼 따로 뻗지 않게)
@export var part: float = 0.25  ## 끝에서 이 길 동안만 꼬임이 풀려 머리가 저마다의 자리로 갈라진다 (마지막 4분의 1)
@export var lane_k: float = 2.4  ## 물 때 머리끼리 나란히 서는 사이 (머리 높이 대비). 벌어지는 것은 머리 하나 폭 안
@export var spread_k: float = 0.3  ## 무는 순간 머리들이 반지름으로 벌어지는 전체 폭의 상한 (닿는 끝 대비): 어느 머리도 끝의 0.7보다 안쪽에 안 선다
@export var out_k: float = 0.25  ## 물 때 맨 바깥 머리가 닿는 끝을 넘는 몫 (머리 높이 대비): 영웅에게 가리지 않게 앞으로
## 같은 그림을 나란히 매단 것처럼 보이지 않게: 바깥 머리는 바깥, 안쪽 머리는 안쪽을 향해 벌어지는 각(도), 마리마다 크기(가로·세로 따로: 세로가 크면 입이 더 벌어져 보인다).
@export var fan_deg: float = 28.0  ## (구) 마리 수별 값은 bite_fan
## 마리 수(2부터)마다 무는 순간 머리가 부채꼴로 벌어지는 각(도, 바깥 머리 기준): 2마리 ±14, 3마리 -20/0/20, 4마리 -27/-9/9/27 (사용자 12-27)
@export var bite_fan: PackedFloat32Array = PackedFloat32Array([14.0, 20.0, 27.0])
## 마리끼리 무는 모습의 간격(초). 마지막 마리가 때리는 시각과 같고 앞선 마리는 이만큼씩 먼저 (그림만).
@export var bite_step: float = 0.06
@export var head_x: PackedFloat32Array = PackedFloat32Array([1.05, 0.95, 1.0, 0.94])
@export var head_y: PackedFloat32Array = PackedFloat32Array([1.0, 1.08, 0.93, 1.02])
@export var lunge: float = 0.16  ## 멈칫했다가 달려들어 무는 길
@export var lunge_k: float = 0.45  ## 그 가운데 멈칫하는 동안 나아가는 몫
@export_group("박자")
@export var late: float = 0.02  ## 뒤 용이 뒤따르는 시각(초)
@export var bite: PackedFloat32Array = PackedFloat32Array([0.14, 0.165, 0.19, 0.215])  ## 마리마다 무는 시각(초)
@export var bite_show: PackedFloat32Array = PackedFloat32Array([0.11, 0.15, 0.185, 0.215])  ## 그림만: 마리마다 무는 모습의 시각 (간격 약 0.037초, "하나 둘 셋"). 때리는 시각은 bite 그대로
@export var bite_all: float = 0.21  ## 넷째 장·완성: 머리들이 한꺼번에 무는 시각 (마지막 머리)
@export var bite_early: PackedFloat32Array = PackedFloat32Array([0.02, 0.0, 0.03, 0.01])  ## 한꺼번에 물 때 마리마다 먼저 무는 초
@export var shake_all: float = 6.0
@export var all_damage: float = 1.0  ## 한꺼번에 물 때 덧용 피해 배율
@export var gone: float = 0.26  ## 마지막으로 문 뒤 다 사라지기까지(초)
@export var split: float = 0.09  ## 그 끝에서 머리와 목이 같이 갈라지며 사라지는 시간(초). 그 앞은 꼬리부터 걷힌다
@export var neck_k: float = 1.05  ## 걷혀도 머리 뒤에 남는 몸 길이 (머리 길이 대비, 갈기가 절반 가까이 덮는다)
## 머리는 무는 순간 앞뒤 이만큼(초)만 적 위로 올라온다 (합 0.1초: 적과 예고를 더 오래 덮지 않게). 몸은 늘 적 아래.
@export var over_before: float = 0.06
@export var over_after: float = 0.1
@export var over_z: int = 24  ## 적마다 솟는 맞은 줄기(HitImpactLayer z 20) 위: 용 머리가 줄기에 가리지 않게 (12-27)

@export_group("부서지는 용 (변형): 문 뒤 몸째 앞으로 터져 나가며 물보라로 갈라진다")
@export var burst_time: float = 0.17  ## 터져 나가 다 사라지기까지(초)
@export var burst_near: float = 0.75  ## 물보라의 들쭉날쭉: 덜 나가는 자리의 몫 (더 나가는 자리 = 1)
@export var burst_keep: float = 0.35  ## 끝에 남는 몸 길이 (길 몫). 꼬리는 앞으로 딸려 간다
@export var burst_wave: float = 11.0  ## 몸 하나에 들고 나는 굽이(라디안)

@export_group("무는 용 (변형): 꼬인 몸들이 물러나 모여 한 마리가 되고, 그 용이 옆에서 파고들어 문다")
@export var merge_at: float = 0.5  ## 모이는 때 (문 뒤부터 무는 순간까지 가운데 몫). 그 뒤 달려든다
@export var bite_back: float = 0.74  ## 모였을 때 머리가 물러난 자리 (무는 길 대비)
@export var bite_len: float = 235.0  ## 무는 길의 길이(px): 과녁이 가까워도 용이 짧아지지 않게
@export var bite_side: float = 50.0  ## 과녁에 옆에서 파고드는 각(도): 벌린 입이 옆모습으로 보이게
@export var bite_bend: float = 60.0  ## 몸이 휘는 각(도)
@export var bite_body: float = 85.0  ## 모인 용의 굵기(px)
@export var bite_head: float = 1.92  ## 모인 용의 머리 (head_size 배, 무는 순간 큰 적 앞에서 읽히게 1.08 → 1.6 → 38 사용자 "1.2배" 1.92, 몸 굵기 bite_body는 그대로)
@export var bite_neck: float = 1.25  ## 머리 바로 뒤 목의 굵기 배 (머리만 매단 것처럼 안 보이게)
@export var bite_dry: float = 0.35  ## 꼬리 끝에서 몸의 이만큼까지 붓결로 풀린다 (곧은 변으로 잘려 보였다)
## 무는 용의 색 (38 사용자 "색이 좀 바뀌면 잘 보일 듯"): 모이기 시작할 때 남색 → 무는 순간 이 색. 어두운 획 · 몸 · 갈기 · 바깥 윤곽(a = 세기), 그림 밝기의 경계 넷.
@export var bite_dark: Color = Color(0.03, 0.13, 0.36)
@export var bite_mid: Color = Color(0.05, 0.6, 0.68)
@export var bite_light: Color = Color(0.97, 1.0, 1.0)
@export var bite_rim: Color = Color(0.04, 0.1, 0.32, 0.9)
@export var bite_cut: Vector4 = Vector4(0.14, 0.27, 0.46, 0.72)
@export var behind_s: float = 0.14  ## 나온 뒤 이 초까지는 영웅 뒤 층
@export var start_out: float = 0.0  ## 용이 나오는 자리 = 영웅 중심에서 이만큼 밖 (영웅 몸을 덮지 않게)
@export var start_sway: float = 0.0  ## 나오는 순간부터 벌어지는 정도 (마리 수에 따라 맞은편)
@export var bite_weave: float = 1.3  ## 모이는 동안 남는 꼬임(바퀴)
@export var bite_wait: float = 0.05  ## 문 뒤 모이라는 말이 올 때까지 꼬리를 안 걷는 시간(초). 물 적이 없으면 그 뒤에 걷힌다
@export var bite_stay: float = 0.12  ## 문 채 머무는 시간(초, 그림만). 그 뒤 split초에 갈라진다 (0.05 → 0.12: 머리가 마르기 전에 읽힘)
@export var bite_over: Vector2 = Vector2(0.06, 0.16)  ## 무는 용: 무는 순간 앞뒤로 머리가 적 위에 있는 초 (그림만, 때리는 때는 그대로)


static func get_default() -> YiBraidData:
	if _d == null:
		_d = load(PATH) as YiBraidData
	return _d


static func of(a: PackedFloat32Array, n: int) -> float:
	return a[clampi(n - 2, 0, a.size() - 1)]


## 마리 수 n의 i째 값 (한 줄에 넷씩).
static func at(a: PackedFloat32Array, n: int, i: int) -> float:
	return a[clampi(n - 2, 0, 2) * 4 + clampi(i, 0, 3)]
