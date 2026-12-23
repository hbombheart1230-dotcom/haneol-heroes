class_name KegOrbit
extends RefCounted
## 광폭 화약통이 몸 둘레를 도는 자리 (12-22 사용자 '나': 이기어검술처럼 어깨 높이로 빙빙 — 귀신 대장. 도화선이 탈수록 빨라지고,
## 마지막 tell초(붉은 예고와 같은 때)에 머리 위로 솟는다). 순수 로직만 — FuseArt가 그리고, 시험은 이것만 본다.
## 비스듬히 내려다보는 직교 카메라에서 수평 원 = 화면 타원: 아래쪽 반 바퀴가 카메라 쪽(몸 앞), 위쪽 반 바퀴가 몸 뒤.


## 불 붙은 뒤 tau초 동안 돈 바퀴 수: 빠르기가 w0 → w1 (바퀴/초)로 고르게 오른다 (한 주기 span초, 넘으면 w1 그대로).
static func turns(tau: float, span: float, w0: float, w1: float) -> float:
	var s := maxf(span, 0.01)
	var x := clampf(tau, 0.0, s)
	return w0 * x + (w1 - w0) * x * x / (2.0 * s) + w1 * maxf(tau - s, 0.0)


## 이번 주기 불 붙은 뒤 지난 초(x)와 주기 길이(y) — FuseBlastData.state_at 결과에서.
static func burn_clock(d: FuseBlastData, st: Dictionary) -> Vector2:
	if st.has("tau"):  # 그림만 도는 통 (picture_only): 켜진 뒤 지난 초 그대로
		return Vector2(float(st.tau), maxf(d.first_burn, 0.01))
	var span := d.first_burn if int(st.cycle) == 0 else d.burn
	return Vector2(span * (1.0 - float(st.frac)), span)


## 타원 위 자리 (중심 기준 x, y)와 앞뒤 z (1 = 몸 앞 한가운데, -1 = 몸 뒤 한가운데).
static func ring(turn: float, rx: float, ry: float) -> Vector3:
	var a := TAU * turn
	return Vector3(cos(a) * rx, sin(a) * ry, sin(a))


## 머리 위로 솟는 정도: 남은 시간이 tell초 넘으면 0, 터질 때 1 (부드럽게). 불 없음(left < 0)도 0.
static func rise(left: float, tell: float) -> float:
	if tell <= 0.0 or left < 0.0 or left > tell:
		return 0.0
	var u := 1.0 - left / tell
	return u * u * (3.0 - 2.0 * u)
