class_name TouchLogScan
extends RefCounted
## 손가락 기록에서 의심스러운 순간을 찾는다 (순수 로직, TouchLog가 쓸 때 한 번). 사람이 뜻한 것은 알 수 없으니 모두 '의심'이다:
## - 놓침: 튕기려다 못 미친 손짓(거리의 절반은 넘음) 뒤 RETRY초 안에 같은 쪽으로 다시 튕겨 내닫음.
## - 끊김: 뗀 뒤 GAP초 안에 거의 같은 자리를 다시 누름 (손가락이 아니라 닿음이 끊긴 것일 수 있다).
## - 느린 프레임: 이벤트 앞 프레임이 SLOW ms를 넘음.

const RETRY := 600.0
const GAP := 60.0
const NEAR := 45.0
const SLOW := 50.0


## rows = TouchLog.rows (오래된 것부터). 반환: 줄 글.
static func find(rows: Array) -> PackedStringArray:
	var out: PackedStringArray = []
	var down := {}  # 손가락 → 누른 줄
	var up: Array = []
	var miss: Array = []  # [뗀 시각, 방향, 까닭, 거리]
	var slow := 0
	var refused := 0
	for r: Array in rows:
		if float(r[1]) > SLOW:
			slow += 1
		var at := Vector2(r[4], r[5])
		var hit := String(r[7]) == "플릭"
		if hit and String(r[12]) == "막힘":
			refused += 1
		if r[2] == "d":
			if not up.is_empty() and up[3] == r[3] and float(r[0]) - float(up[0]) <= GAP and at.distance_to(Vector2(up[4], up[5])) <= NEAR:
				out.append("끊김? %.0fms 틈 %.0fms 거리 %.0fpx 상태 %s" % [r[0], float(r[0]) - float(up[0]), at.distance_to(Vector2(up[4], up[5])), up[6]])
			down[r[3]] = {"row": r, "dash": false, "why": "", "dist": 0.0}
			continue
		if not down.has(r[3]):
			continue
		var s: Dictionary = down[r[3]]
		var from := Vector2(s["row"][4], s["row"][5])
		if hit:
			var dir := (at - from).normalized()
			if not miss.is_empty() and float(r[0]) - float(miss[0]) <= RETRY and dir.dot(miss[1]) > 0.7:
				out.append("놓침? %.0fms %s %.0fpx → %.0fms 뒤 같은 쪽 내닫기" % [miss[0], miss[2], miss[3], float(r[0]) - float(miss[0])])
			miss = []
			s["dash"] = true
		elif String(r[7]) != "":
			s["why"] = r[7]
			s["dist"] = r[8]
		if r[2] == "u" or r[2] == "c":
			if not s["dash"] and s["why"] != "":
				miss = [r[0], (at - from).normalized(), s["why"], s["dist"]]
			up = r
			down.erase(r[3])
	if refused > 0:
		out.append("튕김은 읽었지만 막힌 내닫기(충전 없음 등) %d번" % refused)
	if slow > 0:
		out.append("느린 프레임(%.0fms 넘음) 뒤 이벤트 %d개" % [SLOW, slow])
	return out
