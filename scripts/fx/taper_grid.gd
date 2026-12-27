class_name TaperGrid
extends RefCounted
## 폭이 바뀌는 띠의 톱니를 없애는 그물 (12-28): 마디 네모를 세모 둘로만 나누면 폭이 급히 바뀔 때 두 세모의 그림 결이 다른 쪽을 봐
## 가장자리가 톱니로 꺾인다 (높이 = 폭 바뀜 ÷ 4). 그런 마디만 가로세로로 잘게 나눈다. 바깥 꼴·그림 자리·색·그리기 수는 그대로.
## 셰이더를 고칠 수 있는 획은 ink_stroke의 taper를 쓴다 (ElementStrokeFx). 이쪽은 재질을 같이 쓰는 띠용 (지금은 세종 별 꼬리 StarThread만: 세모가 네 배쯤 늘어 획이 많은 묶음에는 쓰지 않는다).

const TOOTH := 1.0  ## 이만큼(px)까지는 안 보인다
const MOST := 8


## 순수: 폭이 w0 → w1로 바뀌는 마디를 한쪽에 몇 칸으로 나눌까 (1 = 그대로).
static func cells(w0: float, w1: float) -> int:
	return clampi(ceili(sqrt(absf(w1 - w0) * 0.25 / TOOTH)), 1, MOST)


## from번째 점부터 놓인 마디 count개(점 둘씩)를 띠로 잇는다. 잘게 나눈 점은 배열 끝에 더한다. thin = 두 끝이 다 이보다 가늘면 안 잇는다.
static func join(pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, from: int, count: int, thin: float = -1.0) -> void:
	for i in count - 1:
		var k := from + i * 2
		var w0 := pts[k].distance_to(pts[k + 1])
		var w1 := pts[k + 2].distance_to(pts[k + 3])
		if w0 <= thin and w1 <= thin:
			continue
		var n := cells(w0, w1)
		if n == 1:
			idx.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
			continue
		var at := pts.size()
		for a in n + 1:
			var u := float(a) / n
			for b in n + 1:
				var v := float(b) / n
				pts.append(pts[k].lerp(pts[k + 2], u).lerp(pts[k + 1].lerp(pts[k + 3], u), v))
				uvs.append(uvs[k].lerp(uvs[k + 2], u).lerp(uvs[k + 1].lerp(uvs[k + 3], u), v))
				cols.append(cols[k].lerp(cols[k + 2], u).lerp(cols[k + 1].lerp(cols[k + 3], u), v))
		for a in n:
			for b in n:
				var q := at + a * (n + 1) + b
				idx.append_array([q, q + 1, q + n + 1, q + 1, q + n + 2, q + n + 1])
