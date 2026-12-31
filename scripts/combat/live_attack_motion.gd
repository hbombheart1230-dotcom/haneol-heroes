class_name LiveAttackMotion
extends RefCounted
## 실시간 3D 우두머리 공격 동작의 시각 고르기 (순수 계산, 그림만). 3D만의 동작(live_clips, strike_i 있음)에 쓴다.
## 구운 그림은 칸이 끊겨 BossMotion.wind(빨리 치켜들고 버팀)를 그대로 쓰면 되지만, 3D는 칸 사이가 이어져
## 같은 곡선이면 마지막 휘두름이 느린 화면처럼 늘어진다. 그래서 3D는 셋으로 나눈다:
##   1) 치켜들기 → 꼭대기(strike_i - 1): BossMotion.wind로 빨리 올라가 꼭대기 근처에서 버팀 (가)
##   2) 휘두름(꼭대기 → 맞닿음): 원본 빠르기 그대로, 예고 끝(= 피해 순간)에 딱 맞닿음
##   3) 회복: 친 자세 버팀 뒤 부드럽게 (BossMotion.recover)
## k = 우두머리급 세기 (BossMotion.weight: 우두머리 1, 중간 0.7, 나머지 0 → 곧게).

## 공격 사본에: 난이도 때문에 늘어난 예고의 몫 (늘어난 초 / 예고, BossLevels). 치켜들기·휘두름은 늘기 전 빠르기, 버팀만 길어진다.
const HELD := &"tell_held"


## 늘어난 예고의 진행 r → 늘기 전 예고의 진행 (순수). held = 늘어난 몫, snap = 늘기 전 예고에서 휘두름이 시작하는 진행.
static func held_ratio(r: float, held: float, snap: float) -> float:
	var keep := 1.0 - held  # 늘기 전 길이 (늘어난 예고를 1로)
	var up := BossMotionData.get_default().apex * snap * keep  # 다 치켜든 때까지
	var hold := snap * keep - up
	if r <= up or held <= 0.0 or hold <= 0.0:
		return minf(r / maxf(keep, 0.001), 1.0)
	if r < up + hold + held:
		return (up + (r - up) * hold / (hold + held)) / keep
	return (r - held) / keep


## 예고 진행 r(0~1, 실제 칠 때까지) → 칸 번호(소수). windup_secs = 그 예고 길이(초).
static func windup_index(times: Array, s: int, r: float, windup_secs: float, k: float, swing_mult: float = 1.0) -> float:
	if times.size() < 2 or s <= 0:
		return 0.0
	s = mini(s, times.size() - 1)
	r = clampf(r, 0.0, 1.0)
	var swing := clampf((float(times[s]) - float(times[s - 1])) / maxf(swing_mult, 0.1), 0.0, windup_secs * 0.5)  # 대장 결정타: 휘두름 빠르게
	var snap := 1.0 - swing / maxf(windup_secs, 0.001)
	if r >= snap:
		return (s - 1) + (r - snap) / maxf(1.0 - snap, 0.001)
	var q := r / maxf(snap, 0.001)
	return (s - 1) * lerpf(q, BossMotion.wind(q, BossMotionData.get_default()), clampf(k, 0.0, 1.0))


## 회복 진행 r(0~1) → 칸 번호(소수): 맞닿는 칸에서 버팀 뒤 끝 칸까지.
static func recover_index(times: Array, s: int, r: float, k: float) -> float:
	var last := times.size() - 1
	s = clampi(s, 0, last)
	r = clampf(r, 0.0, 1.0)
	return lerpf(s, last, lerpf(r, BossMotion.recover(r, BossMotionData.get_default()), clampf(k, 0.0, 1.0)))


## 칸 번호(소수) → 원본 시각 (칸 사이는 곧게).
static func time_at(times: Array, f: float) -> float:
	if times.is_empty():
		return 0.0
	var last := times.size() - 1
	f = clampf(f, 0.0, last)
	var i := mini(int(f), last)
	var j := mini(i + 1, last)
	return lerpf(float(times[i]), float(times[j]), f - i)


## 예고 첫머리에 앞 자세에서 이어 들어가기 (clip "enter" 초, 39 아다랑가: 깊이 숙인 서기 → 허리 편 쏘기). (섞는 초, 트리 빠르기).
## 자세의 시각은 늘 clip_time이 놓으니 예고 길이·치는 때는 그대로. 값이 없으면 (0, 0) = 전처럼 바로 바뀐다.
static func enter(a: EnemyAttack, clip: Dictionary) -> Vector2:
	var secs := float(clip.get("enter", 0.0))
	if secs <= 0.0 or a.state != EnemyAttack.State.WINDUP:
		return Vector2.ZERO
	var gone := a.windup_ratio() * a._windup_total
	if gone >= secs + 0.1:  # 섞기가 끝날 때까지만 트리를 흘린다
		return Vector2.ZERO
	return Vector2(secs if gone < 0.05 else -1.0, 1.0)  # 예고 도중에 (맞았다가) 돌아오면 바로: 섞다 멈추면 두 자세 사이에 갇힌다


## 그 적의 지금 공격 → 3D 동작 시각 (원본 초).
static func clip_time(e: Enemy, clip: Dictionary) -> float:
	var a := e.attack
	var times: Array = clip["times"]
	var s := int(clip["strike_i"])
	var k := BossMotion.weight(e)
	if a.state == EnemyAttack.State.RECOVER:
		return time_at(times, recover_index(times, s, a.recover_ratio(), k))
	if bool(clip.get("wind_even", false)):  # 버팀 없이 끝까지 이어지는 예고 (와키 부채가 바람을 모음, 12-22): 빠르기는 times 간격으로
		k = 0.0
	var mult := BossCommit.swing_mult(a.data) * CommanderBasic.swing_speed(e)
	if clip.has("swing_sec") and s > 0 and s < times.size():  # 느린 원본도 짧게 내려침: 젖힌 점 → 맞는 점을 이 초에 (36)
		mult *= maxf((float(times[s]) - float(times[s - 1])) / maxf(float(clip["swing_sec"]), 0.01), 1.0)
	if LateStop.on(a) and s > 0 and s < times.size():  # 지옥 늦춤: 느리게 늘어나지 않고 치켜든 꼭대기에서 멎었다가 제 빠르기로 친다
		LateStop.swing(a, minf((float(times[s]) - float(times[s - 1])) / maxf(mult, 0.1), a._windup_total * 0.5))
		return time_at(times, windup_index(times, s, LateStop.ratio(a), a._windup_total, k, mult))
	var r := a.strike_progress()
	if s > 0 and s < times.size() and SlamBeat.breathes(e):  # 큰 한 방: 치켜든 꼭대기에서 한 번 숨을 멈춘다 (35)
		r = SlamBeat.ratio(a, minf((float(times[s]) - float(times[s - 1])) / maxf(mult, 0.1), a._windup_total * 0.5))
	var held := float(a.data.get_meta(HELD, 0.0)) if a.data else 0.0
	if held > 0.0 and s > 0 and s < times.size():  # 난이도로 늘린 예고: 치켜든 채 버티는 동안만 길다
		var was := strike_total(a) * (1.0 - held)
		var swing := minf((float(times[s]) - float(times[s - 1])) / maxf(mult, 0.1), was * 0.5)
		return time_at(times, windup_index(times, s, held_ratio(r, held, 1.0 - swing / maxf(was, 0.001)), was, k, mult))
	return time_at(times, windup_index(times, s, r, strike_total(a), k, mult))


## 실제로 칠 때까지의 전체 초 = EnemyAttack.strike_progress의 분모 (예고 + 늦게 치기 한 박자, 이어치기·사격은 박자 없음).
## (enemy_attack.gd가 400줄 한도라 같은 식을 여기 둔다 — 그쪽 식이 바뀌면 함께.)
static func strike_total(a: EnemyAttack) -> float:
	var extra := a.late_hold if a.late_hold > 0.0 and not a._chain_hit and not a.is_shoot() else 0.0
	return a._windup_total + extra
