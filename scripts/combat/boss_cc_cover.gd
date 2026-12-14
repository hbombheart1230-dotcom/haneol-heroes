class_name BossCcCover
extends RefCounted
## 묶임 몫은 덮은 시간만 (메인 12-13, 사임당 무력화 원인): 틀 우두머리(BossFrameData.cc_cover)는 느려짐·기절이 무력화 게이지를 깎을 때
## 이미 덮인 시간(우두머리마다 '느려짐 끝'·'기절 끝' 시각)을 넘는 새 시간만 센다. 겹친 장판·거듭 거는 느려짐이 쌓이지 않는다.
## 시뮬 비교 HH_CC_COVER=0이면 예전 (걸 때마다 셈, 디버그 빌드만). 틀이 없는 우두머리는 그대로.

const SLOW_UNTIL := &"boss_cc_slow_until"
const STUN_UNTIL := &"boss_cc_stun_until"


static func on(e: Enemy) -> bool:
	var f := BossFrame.of(e)
	if f == null or not f.cc_cover:
		return false
	return not (OS.is_debug_build() and OS.get_environment("HH_CC_COVER") == "0")


## 이번에 걸린 seconds 중 새로 덮는 시간 (덮개를 늘린다). 덮개를 안 쓰면 seconds 그대로.
static func fresh(e: Enemy, key: StringName, seconds: float) -> float:
	if seconds <= 0.0 or not on(e):
		return seconds
	var now := EnemyAttack.now_sec()
	var until := maxf(float(e.get_meta(key, -INF)), now)
	var end := now + seconds
	if end <= until:
		return 0.0
	e.set_meta(key, end)
	return end - until


## 셈이 시작됐다 (BossBreakCheck.start): 셈 밖에서 덮은 시간이 셈 안의 새 묶임 몫을 지우지 않게 덮개를 비운다 (검토 12-13).
static func clear(e: Enemy) -> void:
	e.remove_meta(SLOW_UNTIL)
	e.remove_meta(STUN_UNTIL)
