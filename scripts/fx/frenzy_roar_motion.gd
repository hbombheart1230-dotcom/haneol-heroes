class_name FrenzyRoarMotion
extends RefCounted
## 광폭 포효 몸짓 (BossFrenzyData.motion_* · lean_deg · rise · tremble_*): 구운 시트에 포효 동작이 없어,
## 광폭 자세(phase_anim) 그림 위에 영웅 반대쪽으로 몸 젖힘 + 조금 커짐 + 떨림을 얹는다 (그림만 — 판정·위치 그대로).
## 실제 시간으로 돈다 (멈춤 연출 FrenzyFreeze 동안 몸의 물리가 멈춰도 — 그동안은 FrenzyFreeze가 매 프레임 EnemySprite.pose를 부른다).
## EnemySprite.pose가 매 프레임 turn·size·흔들림에 더한다.

## {t0: 시작 실제 시각(초), side: 젖히는 쪽(+1 오른쪽으로 눕힘), d: BossFrenzyData}
const META := &"frenzy_roar_motion"
const REST := [0.0, 1.0, 0.0]  ## 포효 없음 (읽기 전용)


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


## 광폭 외침 시작 (FrenzyCry.start): 몸짓을 건다. 영웅이 오른쪽이면 왼쪽(뒤)으로 젖힌다.
static func start(e: Enemy, d: BossFrenzyData) -> void:
	if d == null or d.motion_time <= 0.0 or not is_instance_valid(e):
		return
	var side := 1.0
	if e.target and is_instance_valid(e.target):
		side = -1.0 if e.target.global_position.x >= e.global_position.x else 1.0
	e.set_meta(META, {"t0": now(), "side": side, "d": d})


## 지금 몸짓 세기 0~1 (들어가며 오르고, 끝에서 내려온다). 끝났으면 메타를 지우고 0.
static func amount(e: Enemy) -> float:
	if not e.has_meta(META):
		return 0.0
	var m: Dictionary = e.get_meta(META)
	var d: BossFrenzyData = m["d"]
	var t := now() - float(m["t0"])
	if t >= d.motion_time or e.health == null or e.health.is_dead():
		e.remove_meta(META)
		return 0.0
	var k_in := clampf(t / maxf(d.motion_in, 0.01), 0.0, 1.0)
	var k_out := clampf((d.motion_time - t) / maxf(d.motion_out, 0.01), 0.0, 1.0)
	return ease(k_in, 0.4) * smoothstep(0.0, 1.0, k_out)


## [더할 회전(라디안), 곱할 크기, 더할 가로 떨림 px] — EnemySprite.pose가 쓴다. 몸짓이 없으면 [0, 1, 0].
static func offset(e: Enemy) -> Array:
	var k := amount(e)
	if k <= 0.0:
		return REST
	var m: Dictionary = e.get_meta(META)
	var d: BossFrenzyData = m["d"]
	var t := now() - float(m["t0"])
	var shake := sin(t * TAU * d.tremble_hz) * d.tremble_px * k
	return [deg_to_rad(d.lean_deg) * float(m["side"]) * k, 1.0 + d.rise * k, shake]
