class_name YiCrescentData
extends Resource
## 순신 칼바람의 초승달 검기 값 (12-25 사용자 "검기 초승달 모양으로 하고 그려지는 속도를 높혀줘", YiCrescentFx). 그림 없이 BladeCutFx가 긋는다.
## 길이·자리는 반경(BladeStormSkill.radius)의 몫이라 넓게 패가 그대로 키운다. 수열은 칼 번호의 황금비 (난수 없음).

@export_group("잔 칼 한 획")
@export var cut: BladeCutData
## 길이 (반경의 몫, 짧은 것 ~ 긴 것), 휜 폭 (길이의 몫, 덜 휜 것 ~ 많이 휜 것).
@export var len_k: Vector2 = Vector2(0.62, 0.86)
@export var bend_k: Vector2 = Vector2(0.3, 0.42)
## 넓게 장 수마다 두께 배율 (길이는 반경이 키운다).
@export var thick_by_stage: PackedFloat32Array = PackedFloat32Array([1.0])
## 불룩한 끝이 놓이는 자리 (반경의 몫, 칼마다 차례로) — 가장 먼 것이 맞는 거리.
@export var reach_k: PackedFloat32Array = PackedFloat32Array([1.0])
## 왼 → 오른 → 가운데로 도는 각 (도)과 기울기 (도, 칼마다 번갈아 ±).
@export var spread_deg: float = 42.0
@export var lean_deg: float = 18.0
## 획의 앞머리(물마루)만 적 위에 그린다 (12-27): 보이는 길이 몫과 절대 z. 해룡참 머리와 같은 방식. 0 = 없음.
@export var head_span: float = 0.0
@export var head_z: int = 24
## 그림에서 날(갈필로 풀리는 끝)이 안 보이는 만큼 획 끝을 더 길게 (맞는 끝에 대한 배). 막타도 같은 몫. 12-27: 그림에서 끝이 맞는 끝의 7할이었다.
## 가로 베기 줄 쌓기: 첫 줄 거리(px), 마지막 잔 줄은 맞는 끝(반경)의 이 몫, 줄 굵기(휜 폭 px: 가까운 줄 ~ 먼 줄), 막타 뒤 남는 초와 줄마다 늦춰 사라지는 초, 마르는 초.
@export var hit_near: float = 130.0  ## 몸 앞 이 거리 안은 칼마다 맞는다 (그리는 첫 줄 거리 row_near와 따로: 줄을 옮겨도 피해가 안 바뀌게)
@export var row_near: float = 130.0
@export var row_far_k: float = 0.9
@export var row_bend: Vector2 = Vector2(40.0, 58.0)
@export var beat_sync: bool = true  ## 줄은 몸 휘두름(blink_step마다 attack·attack2·attack3)에 묶는다: 줄 = 그 휘두름에서 칼이 멈추는 때에 다 그어짐 (순신 액션에 맞춤)
@export var beat_end := PackedFloat32Array([0.085, 0.1, 0.103])  ## 동작마다: 휘두름 시작 뒤 칼이 앞을 지나는 초 (칼끝 표 1·2·1 칸, 네 쪽 평균)
@export var beat_ltr := PackedInt32Array([0, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 1])  ## 동작(1·2·3타)마다 오른·아래·왼·위를 볼 때 몸 기준 왼→오(1) 오→왼(0) (칼끝 표)
@export var beat_pair_gap: float = 0.03  ## 한 휘두름에 줄이 둘 이상이면 이 초 간격
@export var row_t: Vector2 = Vector2(0.10, 0.55)  ## 줄이 닿는 때 = 총 시간 × (첫 줄 ~ 마지막 줄)
@export var row_size: PackedFloat32Array = PackedFloat32Array([0.45, 0.52, 0.60, 0.68, 0.76])  ## 줄 크기 = 큰 파도(띠 폭 = 반경)의 몫
@export var row_wave_k: float = 0.3  ## 위 몫에 곱 (줄 사이에 바닥이 보이게)
@export var lift_s: float = 0.1  ## 긋는 첫 이 초만 적 위
@export var catch_s: float = 0.14  ## 못 맞은 잔 칼을 끝의 큰 파도가 이 초 동안 이어 맞는다
@export var keep_rows: int = 3  ## 또렷하게 남는 줄 수 (새 줄이 그어지면 이만큼 앞 줄은 걷힘)
@export var fold_s: float = 0.12  ## 걷히는 초
@export var row_gap_k: float = 1.3  ## 띠 폭 ≤ 줄 간격 × 이 값
@export var behind_rows: int = 99  ## 앞 이만큼 줄만 영웅 뒤 층 (나머지는 적 밑·영웅 위가 아니라 기술 층 그대로)
@export var row_shift: float = 40.0  ## 줄마다 번갈아 왼·오로 치우침(px)
@export var fold_push: float = 20.0  ## 걷힐 때 앞으로 밀리는 px
@export var row_z: int = -1  ## 적 위로 올린 첫 순간 뒤 층 (영웅 뒤)
@export var redraw_draw: float = 0.08  ## 줄이 다 놓인 뒤 칼마다 보이는 줄을 다시 긋는 시간(초)
@export var redraw_hold: float = 0.12  ## 다시 그은 줄이 남는 시간(초)
@export var touch_k: float = 0.8  ## 줄에 닿는 폭: 앞(적 쪽, 불룩한 쪽) = 띠 폭 × 이 값 (+ 적 몸)
@export var touch_back: float = 0.2  ## 줄 뒤쪽 폭 = 띠 폭 × 이 값
@export var row_tilt: float = 6.0  ## 줄마다 번갈아 기울기(도)
@export var row_margin: float = 45.0  ## 줄 판정이 줄 거리보다 더 닿는 몸 반지름
@export var stack_hold: float = 0.12
@export var stack_step: float = 0.035
@export var stack_dry: float = 0.22
@export var reach_over: float = 1.26
@export var last_over: float = 1.0
## 앞으로 뻗는 획 (12-27 사용자 "앞으로 길어져야"): 시작은 영웅 앞 (반경의 몫, 짧은 것 ~ 긴 것), 끝은 reach_k. 휜 폭은 길이의 몫 (bend_k).
@export var start_k: Vector2 = Vector2(0.1, 0.3)
## 마르는 초 = 다음 칼까지 간격 × dry_gaps, dry 안에서 (한 번에 둘셋만 보이게).
@export var dry_gaps: float = 2.0
@export var dry: Vector2 = Vector2(0.08, 0.12)
@export_group("완성의 옆 칼")
@export var side_len_k: float = 0.5
## 두 획이 함께 나가니 그만큼 빨리 마른다 (간격 배율, 가장 짧은 초).
@export var pair_gap_k: float = 0.7
@export var pair_dry: float = 0.05
## 외줄기 (좁고 긴 부채)의 획 길이 (반경의 몫): 맞는 줄 폭 안.
@export var line_len_k: float = 0.26
@export_group("막타")
@export var last: BladeCutData
## 훑는 각 = 판정 부채 × 이 배, 많아야 last_max_deg (고리로 안 보이게).
@export var last_arc_k: float = 0.86
@export var last_max_deg: float = 185.0
## 완성: 큰 획보다 이만큼 먼저, 이만한 크기로 반대쪽에서 스치는 작은 획.
@export var pre_lead: float = 0.18
@export var pre_k: float = 0.6
@export var pre_dry: float = 0.1
## 먼저 스치는 획이 가져가는 막타 피해의 몫 (31: 그림은 대장을 베는데 피해가 없었다). 그만큼 큰 획에서 빼니 한 적이 받는 합은 같다.
@export var pre_share: float = 0.3
@export_group("파도 붓 (32 한 붓 규칙)")
## 획 굵기 (잔 칼은 휜 폭의 몫, 막타는 반지름의 몫)와 붓 안쪽 물빛 (울돌목 휜 획과 같은 색).
@export var brush_w: float = 1.35
@export var last_w: float = 0.2
@export var up_extra: float = 0.0  ## 위로 쏠 때 첫 줄을 더 앞으로 (몸 그림 끝에서 90px 비움), 먼 줄로 갈수록 0
@export var tex_stroke: bool = false  ## 33: 평평한 채움 대신 29의 붓획 재료(wave_strip 결·kalbaram_final_b)를 휜 띠(YiBowStroke 원호)에 입힌다
@export var fly_start_k: float = 0.3  ## 막타: 영웅 앞에서 이 몫의 반지름으로 그어져
@export var fly_time: float = 0.2  ## 이 시간에 길이 끝까지 날아간다 (끝 = 맞는 순간)
@export var row_draw: float = 0.12  ## 줄 하나 그어지는 시간 (초)
@export var wave_px: PackedFloat32Array = PackedFloat32Array([48.0, 56.0, 62.0, 66.0, 68.0])  ## 붓획 잔 칼 물결 그림 높이 px, 넓게 장마다 (실제 값은 yi_crescent.tres)
## 막타 (YiFinalWave): 29의 훑는 획 — 장마다 29의 반경(px, × final_stroke_len_k = 획 길이)·훑는 각·보이는 끝 몫
@export var sweep_r: PackedFloat32Array = PackedFloat32Array([334.0, 379.5, 379.5, 387.0, 391.0])
@export var sweep_deg: float = 220.0
@export var sweep_tip_k: float = 0.9
@export var side_share := PackedFloat32Array([0.56, 0.57, 0.5, 0.38, 0.34, 0.5])  ## 넓게 장 수마다 막타가 부채 밖 졸병에게 주는 몫, 끝 칸 = 다 채움 (YiFinalWave.side_k). 둘러싼 떼 = 33의 1.0~1.1배 (12-28 12판 재기)
@export var finale_early: float = 0.1  ## 막타가 칼질 총 시간보다 앞서는 초 (그동안 흰 줄이 멀리 간다)
@export var charge_at := Vector2(0.872, 1.099)  ## 패 없는 칼질 총 시간이 이 초부터 두 칸 · 다 모음 (YiCrescentFx.charge_step)
@export var charge_thick := PackedFloat32Array([0.75, 0.87, 1.0])  ## 모은 칸마다 물결·막타 굵기 (닿는 끝은 그대로)
@export var charge_stay := PackedFloat32Array([0.8, 0.9, 1.0])  ## 모은 칸마다 머무는 시간
@export var row_stay: Vector2 = Vector2(0.2, 0.2)  ## 줄이 다 그어진 뒤 또렷이 머무는 초, 꼬리부터 마르는 초 (37)
@export var stay_from: float = 430.0  ## 닿는 끝이 이보다 길면 (넓게 장부터) 줄이 두 줄 뒤까지, 마지막 두 줄은 막타 직전까지 머문다 (37)
@export var stay_end: float = 0.1  ## 막타 이 초 전부터 마른다
@export var seen_pad: float = 24.0  ## 줄의 앞날과 화면 끝 사이 px
@export var seen_min: float = 200.0  ## 옆이 좁은 화면에서도 마지막 줄은 이만큼 앞에
@export var row_most: float = 820.0  ## 줄 한 획의 가장 긴 현 px (38: 닿는 끝이 길어져도 양 끝이 화면 밖으로 안 잘리게. 앞날 자리는 그대로)
@export var ease_at: Vector2 = Vector2(550.0, 800.0)  ## 닿는 끝이 이 사이에서 앞 줄들이 점점 가까이 모인다 (row_ease)
@export var top_from: float = 750.0  ## 닿는 끝이 이보다 길면 넷째 장: 줄 양 끝이 더 길다 (YiStormRows.longer)
@export var top_end: float = -0.08  ## 넷째 장의 가장 먼 줄은 막타 뒤 이만큼까지 또렷하다
@export var echo_thick: float = 1.0  ## 짝패가 부른 칼바람(물결 탄 칼바람)의 물결 높이 배: 0장 크기라 밝은 바닥에서 실처럼 가늘던 것 (39, 그림만)
@export var echo_shade: float = 1.0  ## 그 물결의 밑 먹 그림자 진하기 배
@export var brush_root: float = 0.0  ## 모든 물결 획: 그어지는 동안 떠난 쪽에서 붓끝처럼 가늘게 모이는 몫 (YiBowStroke.cres_root, 다 그어지면 그림 그대로, 39)
@export var spread_thick: float = 0.85  ## 번지는 바람: 물결 높이 배 (줄이 많아 이웃 줄끼리 붙지 않게 기본보다 덜 두껍다, 38)
@export var wrap_half: PackedFloat32Array = PackedFloat32Array([130.0, 200.0, 270.0, 340.0])  ## 번지는 바람: 양옆까지 감는 앞 줄들의 반 폭 px (안에서 밖으로, YiStormRows.spread)
@export var wrap_step: float = 4.0  ## 화면이 짧을 때 (옆으로 쏠 때) 그 뒤 줄들의 앞날 사이 px: 거의 그 자리에서 펴지며 양 끝이 벌어진다
@export_group("긴 칼바람 획 (37)")
@export var long_from: float = 60.0  ## 획이 시작하는 자리 (칼끝, px)
@export var long_min: float = 160.0  ## 가장 짧은 획
@export var long_px: float = 46.0  ## 획 그림 높이 px
@export var long_slim: float = 0.24  ## 획 굵기는 길이의 이 몫까지 (짧은 첫 줄이 덩어리로 안 보이게, 38)
@export var long_tip: float = 0.0  ## 획 앞쪽 이 몫이 뾰족하게 모인다 (38: 굵어진 만큼 끝이 뭉툭한 덩어리로 보이지 않게). 0 = 그림 그대로
@export var long_final_px: PackedFloat32Array = PackedFloat32Array()  ## 긴 칼바람 막타 초승달의 높이 px, 넓게 장마다 (38). 비면 wave_px
@export var long_ratio: float = 1.9  ## 휨 (반지름 ÷ 길이): 클수록 곧다
@export var long_turn: float = 4.0  ## 가운데에서 양옆으로 벌어지는 가장 작은 각 (도)
@export var long_fan: PackedFloat32Array = PackedFloat32Array([-1.0, 0.33, -0.33, 1.0])  ## 줄마다 놓이는 자리 (부채 끝 = ±1): 함께 남는 셋이 늘 0.66 넘게 떨어져 겹쳐 붙지 않고, 자리가 넷이라 살 셋짜리로 안 보인다 (38)
@export var long_final_w0: PackedFloat32Array = PackedFloat32Array()  ## 막타 초승달이 떠날 때의 현 px, 넓게 장마다 (37의 크기 = 하한). 여기서부터 끝의 부채 폭까지 벌어진다 (38). 비면 처음부터 끝 폭
@export var long_final_h0: PackedFloat32Array = PackedFloat32Array()  ## 막타가 떠날 때의 높이 px, 넓게 장마다 (37의 두께 = 하한)
@export var long_final_full: float = 300.0  ## 막타가 이 거리(px)를 지나면 long_final_px 두께가 다 찬다 (화면 가운데쯤)
@export var long_ink: float = 0.25  ## 획 한쪽으로 보이는 붓결 (그림 높이의 몫): 이만큼 더한 바깥 끝이 부채 끝에 온다 (그림은 가운데쯤에서 높이의 절반만 차 있다)
@export var long_fly_ratio: float = 0.62  ## 막타 초승달의 휨 (반지름 ÷ 현): 작을수록 둥글다 (양 끝이 부채 밖으로 처지지 않을 만큼, 38)
@export_group("막타 머묾")
@export var sweep_stay: Vector2 = Vector2(0.05, 0.4)  ## 막타 훑는 획이 다 벤 뒤 머무는 초, 영웅 쪽 뿌리부터 마르는 초
@export var wave_hold: float = 0.08  ## 흰 줄이 길이 끝에 닿은 뒤 머무는 초
@export var wave_from: float = 130.0  ## 흰 줄이 떠나는 거리 px (칼끝)
@export var wave_round: Vector2 = Vector2(0.5, 0.8)  ## 흰 줄의 휨 (반지름 ÷ 현) 가장 둥근(반원)·가장 곧은
@export var wave_thin: float = 0.55  ## 길이 끝에서 남는 굵기 몫
@export var wave_dry: float = 0.32  ## 끝에서 풀어지는 초
@export var last_px: float = 0.0  ## > 0이면 막타 띠 두께 px (반지름과 떼어서), 장마다 thick_by_stage
@export var brush_ink: Color = Color.WHITE
## 잔 칼 획 길이·휨의 기준 반지름 (px): 닿는 끝이 앞으로 넓어져도 획을 늘이지 않는다 (자리만 앞으로). 0 = 반지름 그대로.
@export var len_radius: float = 340.0
@export var line_min_w: float = 200.0  ## 긴 칼바람(줄 모드) 한 줄의 가장 좁은 폭 (px, 가까운 쪽이 좁아 안 보이던 것)
@export var line_near: float = 70.0  ## 긴 칼바람(줄 모드) 첫 줄 거리 (px, 영웅 가까이서 보이게)
@export var line_t: Vector2 = Vector2(0.08, 0.92)  ## 긴 칼바람: 줄이 닿는 때 = 총 시간 × (첫 ~ 끝을 묶음으로 똑같이 나눔)
@export var line_bend_k: float = 1.35  ## 긴 칼바람 줄의 띠 두께 배 (흰 물마루 굵기가 완성의 줄만큼 보이게)


## 칼질 총 시간(패·당김 몫 뺀 것)이 몇째 모은 칸인가: 0 = 한 칸, 1 = 두 칸, 2 = 다 모음.
func charge_step(t: float) -> int:
	return 2 if t + 0.0005 >= charge_at.y else (1 if t + 0.0005 >= charge_at.x else 0)


## 그려진 초승달 앞날의 점들: 가운데가 bend만큼 앞, 양끝은 현 위. arc = 그린 원호 그대로 (번지는 바람의 반원은 어깨가 넓어 어림으로는 모자란다).
func arc_front(a: Vector2, b: Vector2, bend: Vector2, arc := false) -> PackedVector2Array:
	var out := PackedVector2Array()
	if arc and a != b and bend != Vector2.ZERO:
		var half := a.distance_to(b) * 0.5
		var sag := bend.length()
		var rc := (half * half + sag * sag) / (2.0 * sag)
		var phi := 2.0 * atan(sag / half)
		var c := (a + b) * 0.5 + bend.normalized() * (sag - rc)
		for i in range(-4, 5):
			out.append(c + bend.normalized().rotated(phi * i / 4.0) * rc)
		return out
	for u: float in [0.25, 0.5, 0.75]:
		out.append(a.lerp(b, u) + bend * (1.0 - pow(u * 2.0 - 1.0, 2.0)))
	return out


## 닿는 끝이 화면(위로 약 540px)보다 멀면 앞 줄들은 화면 안에 모으고 마지막 줄만 끝까지 간다 (37).
func row_ease(reach: float) -> float:
	return lerpf(1.0, 1.4, clampf((reach - ease_at.x) / (ease_at.y - ease_at.x), 0.0, 1.0))


## 몸 앞에서 칼마다 맞는 거리 (긴 칼바람은 첫 줄 거리 그대로).
func hit_dist(line: bool) -> float:
	return line_near if line else hit_near
