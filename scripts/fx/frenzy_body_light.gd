class_name FrenzyBodyLight
extends RefCounted
## 광폭 몸빛 (FrenzyElementData.body_rim·body_gap, 12-24 사용자 "모용희 광폭이 제일 좋아, 몸이 색이 바뀌어서"):
## 몸 윤곽 안쪽에서 원소 빛이 혀처럼 핥아 오르고, 갑옷의 어두운 골에 불씨가 스민다. 가운데 몸 색은 그대로.
## 몸 그림 셰이더(enemy_live)의 값만 넣는다: 그리기 호출 0, 몸 바깥에는 아무것도 안 그리니 예고를 가리지 않는다.
## 3D 면의 기울기로 재면 (예전 시안) 각진 갑옷 면이 통째로 물든다 → 그려진 몸의 윤곽에서 잰다.
## 차오름은 FrenzyAuraFx가 넣는다.

## 켜지는 순간 크게 번졌다 가라앉는 시간 (초).
const FLARE_TIME := 0.9


static func on(el: FrenzyElementData) -> bool:
	return el != null and el.aura != null and (el.body_rim > 0.0 or el.body_gap > 0.0)


static func material(e: Enemy) -> ShaderMaterial:
	return (e.sprite.material if e != null and is_instance_valid(e.sprite) else null) as ShaderMaterial


## 매 틀: 차오름 (0~1), 켜진 뒤 지난 시간. 0이면 끈다 (셰이더가 이 갈래를 건너뛴다).
static func step(e: Enemy, el: FrenzyElementData, level: float, t: float) -> void:
	var m := material(e)
	if m == null or not on(el):
		return
	m.set_shader_parameter("fz_light", Vector3(el.body_rim, el.body_gap, flare(t)) * Vector3(level, level, 1.0))
	m.set_shader_parameter("fz_px", el.body_rim_px)
	m.set_shader_parameter("fz_main", el.body_main if el.body_main.a > 0.0 else el.aura.main)
	m.set_shader_parameter("fz_core", el.aura.light)


## 번짐 (순수): 켜지는 순간 1 → 0.
static func flare(t: float) -> float:
	return pow(clampf(1.0 - t / FLARE_TIME, 0.0, 1.0), 2.0)
