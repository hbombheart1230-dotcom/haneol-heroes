class_name StripTip
extends RefCounted
## 그림 띠의 끝을 옅게 (메인 12-23): 곁 모드에서 긴 기술(파도격)이 화면 안 700에서 끝나면 띠 끝이 네모로 잘려 보인다 —
## 끝 px만큼을 몇 계단으로 옅어지게 나눠 그린다. px = 0 (보통 전장)이면 나누지 않아 예전과 같은 그리기.
## 값은 자료 (SkillGrowthData.free_tip_fade), StageApply가 곁 모드 판에만 켠다.

const STEPS := 4

static var px: float = 0.0


## 보이는 길이 shown 가운데 [u0, u1] 조각 (0~1)을 그릴 토막들 [[u0, u1, 진하기 배율], …]. 띠 전체 길이 total의 끝 px 안은 계단으로 옅어짐.
static func cuts(u0: float, u1: float, shown: float, total: float) -> Array:
	if px <= 0.0 or shown <= 0.0 or shown * u1 <= total - px:
		return [[u0, u1, 1.0]]
	var out: Array = []
	var from := maxf(total - px, 0.0) / shown  # 옅어지기 시작하는 자리 (0~1)
	if u0 < from:
		out.append([u0, from, 1.0])
	var lo := maxf(u0, from)
	var span := px / shown / STEPS
	for i in STEPS:
		var s0 := from + span * i
		var s1 := s0 + span
		if s1 <= lo or s0 >= u1:
			continue
		out.append([maxf(s0, lo), minf(s1, u1), 1.0 - (i + 0.5) / STEPS])
	return out
