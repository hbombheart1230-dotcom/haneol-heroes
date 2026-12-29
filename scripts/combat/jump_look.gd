class_name JumpLook
extends RefCounted
## 뛴 몸의 입체감 (사용자 12-29 "공중으로 뛰는애들 입체감 더 높여줘 뛴건지 뭔지 모르겠네 그림자 라던가"): 뜬 높이를 한곳에서 읽어
## 그림자는 땅에 남아 작고 옅게, 몸은 조금 크게, 뛰기 직전·내려앉은 직후는 눌림. 그림만 — 자리·시간·판정·예고는 그대로.
## 광개토 띄우기는 제 것(AirLook)이 있어 여기서 빼고, 큰 기술에 날아가는 몸(EnemyLaunch)은 함께 읽는다. 값은 LeapFeelData "뜬 몸".

## 그림자를 다시 그리는 높이 간격 (0~1 가운데): 조금씩 통통 뛰는 무리가 매 틀 다시 그리지 않게.
const STEP := 0.1


## 지금 뜬 높이 (px): 뛰기(HOP)·걷기 통통·크게 뛰는 공격·필살 자리 옮김·날아감.
static func height(e: Enemy) -> float:
	return (e.brain.hop_lift() if e.brain else 0.0) + (e.launch.lift() if e.launch else 0.0) + EnemyLeap.lift(e) + StepHop.lift(e)


## 높이 몫 0~1 (순수): full_px부터 1.
static func rise(px: float) -> float:
	return clampf(px / maxf(LeapFeelData.default().air_full_px, 1.0), 0.0, 1.0)


## 제힘으로 못 움직이는 몸 (기절·넘어짐·띄워짐): 뛰기 시계가 멈춰 있어 눌림·착지 진하기가 굳지 않게 0으로 본다.
static func halted(e: Enemy) -> bool:
	return e._stun_left > 0.0 or (e.reaction != null and e.reaction.is_down()) or AirJuggle.flying(e)


## 땅 그림자 [크기, 진하기] 배율 (순수).
static func shadow(k: float) -> Vector2:
	var f := LeapFeelData.default()
	return Vector2(lerpf(1.0, f.air_shadow_scale, k), lerpf(1.0, f.air_shadow_alpha, k))


static func body_scale(k: float) -> float:
	return 1.0 + LeapFeelData.default().air_body_grow * k


## 뛰기 직전·내려앉은 직후 눌림 0~1. 크게 뛰는 공격은 뛰기 직전만 (칠 때 몸짓은 BossMotion이 이미 한다).
static func press(e: Enemy) -> float:
	var f := LeapFeelData.default()
	var a := e.attack
	if EnemyLeap.jumping(e):
		return 1.0 - clampf((maxf(a._windup_total, a.data.windup) - LateStop.left(a)) / maxf(f.press_time, 0.001), 0.0, 1.0)
	if e.brain == null or halted(e) or (a and a.state != EnemyAttack.State.READY):
		return 0.0
	return clampf(maxf(1.0 - e.brain.hop_landed() / maxf(f.land_time, 0.001), float(_will_hop(e, f.press_time))), 0.0, 1.0)


## 곧 뛰나: 다음 뛰기까지 t초 안이고, 제자리에 머물 자리(hop_stop 안)가 아니다.
static func _will_hop(e: Enemy, t: float) -> bool:
	return e.brain.hop_in() <= t and (e.brain.beh.hop_stop <= 0.0 or EnemySteer.hop_dir(e).length_squared() > 0.0025)


static func squash(e: Enemy) -> Vector2:
	return Vector2.ONE.lerp(LeapFeelData.default().press_squash, press(e))


## 땅 그림자 진하기: 서 있을 때 값(base)에서, 뜬 동안은 air_ink(닿을 때 가장 진함)부터 높이만큼 옅어진 값으로.
static func ink(e: Enemy, base: float) -> float:
	return lerpf(base, maxf(base, LeapFeelData.default().air_ink) * shadow(e.air_k).y, e.air_on)


## 그림자가 눈에 띄게 바뀌면 다시 그린다 (적은 맞을 때만 다시 그려, 뛰어도 그림자가 그대로였다). 걸음마다 통통은 진하기를 안 바꾼다 (깜빡임).
static func track(e: Enemy, k: float, px: float) -> void:
	var landed := e.brain.hop_landed() / maxf(LeapFeelData.default().land_time, 0.001) if e.brain and not halted(e) else INF
	var on := 0.0 if AirJuggle.flying(e) else maxf(clampf(rise(px - StepHop.lift(e)) * 6.0, 0.0, 1.0), clampf(1.0 - landed, 0.0, 1.0))
	if absf(k - e.air_k) >= STEP or absf(on - e.air_on) >= 0.1 or (k == 0.0 and e.air_k != 0.0) or (on == 0.0 and e.air_on != 0.0):
		e.air_k = k
		e.air_on = on
		e.queue_redraw()
