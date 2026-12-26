class_name AirLook
extends RefCounted
## 띄워서 패기 '위로' 읽기 (사용자 20.9 "위로 띄워야지 몹을", 메인 12-16): 그림만 — 체공 시간·판정·상한은 AirJuggle/EnemyAir 그대로.
## 20.9 진단 (폰 세로 720x1280, 3D 켬): 뇌진격이 띄우긴 하나 69px (몸 하나도 안 됨), 끌려 영웅 위에 쌓인 채라 위로 솟은 게
## 아니라 뒤(북쪽)에 서 있는 것처럼 읽히고, 땅 그림자는 무더기·영웅 밑에 묻혀 제 크기 그대로였다.
## 그래서: (1) 그린 높이 = 물리 높이 × up_mult, up_max_px로 부드럽게 눌러 꼭대기에서 머무는 듯 (tanh),
## (2) 발밑 그림자는 제자리에서 높이 따라 작고 옅게, (3) 몸이 높이 따라 살짝 커짐 (화면 쪽으로), (4) 띄우는 순간 발밑 흙기둥
## (AirSlamFx.on_launch), (5) 뇌진격으로 함께 뜬 몸은 높이만 엇갈리게 (가운데가 조금 더 높게) — 좌우 부채는 12-17에 뺐다
## (사용자 '날아가 버린다 위로 뜨는게 아냐': 곧장 위). 순신 칼바람 살짝 뜸(pop, 묶지 않음)은 건드리지 않는다.
## 데이터 AirJuggleData up_* 칸 (기본, 스위치 없음). 모두 그림 자리만 — 적 자리·판정은 땅 그대로.

const SIDE := &"air_side"
const RIDE := &"plate_ride"  # 솟은 땅판에 실린 높이 (px, 광개토 짝패 무너지는 땅)
const GATE := &"air_gate"  # 그린 높이 몫 0~1 (끌려 오는 동안 낮게, AirJuggleData.pulled_lift)


static func on() -> bool:
	var d := AirJuggleData.get_default()
	return d.enabled


## 솟은 땅판에 실린 만큼 그림만 올린다 (0 = 내려놓음). 자리·판정·행동은 그대로.
static func ride(e: Enemy, px: float) -> void:
	if px > 0.0:
		e.set_meta(RIDE, px)
	elif e.has_meta(RIDE):
		e.remove_meta(RIDE)
	e.queue_redraw()  # 발밑 그림자


## 그린 높이 (px): 제가 뜬 높이와 실린 판 높이 가운데 큰 쪽.
static func height(e: Enemy) -> float:
	var own := _own(e)
	return maxf(own, float(e.get_meta(RIDE))) if e.has_meta(RIDE) else own


## 띄워 묶인 몸은 키워 그리고, 살짝 뜸은 그대로.
static func _own(e: Enemy) -> float:
	var a := AirJuggle.of(e)
	if a == null or a.h <= 0.0:
		return 0.0
	if not a.disabled:
		return a.h
	return lift(a.h) * gate(e) * (1.0 + AirJuggleData.get_default().up_stagger * (1.0 - absf(_side(e))) if on() and e.has_meta(SIDE) else 1.0)


## 그린 높이 몫: 끌려 오는 동안 pulled_lift, 끌림이 끝나면 gate_rise초에 1로 (AirJuggle.tick이 물리 걸음마다).
static func gate(e: Enemy) -> float:
	return float(e.get_meta(GATE, 1.0))


static func gate_tick(e: Enemy, delta: float) -> void:
	if not e.has_meta(GATE):  # 끌려 오며 뜬 몸만 (AirJuggle.launch가 걸어 둠)
		return
	if e.launch != null and e.launch.active() and AirJuggle.flying(e):
		return  # 아직 끌려 오는 중: 낮게
	var g := move_toward(gate(e), 1.0, delta / maxf(AirJuggleData.get_default().gate_rise, 0.001))
	if g >= 1.0:
		e.remove_meta(GATE)
	else:
		e.set_meta(GATE, g)


## 함께 띄운 무리 (뇌진격): 땅 x 차례로 -1~1 자리 (높이 엇갈림만 — 가운데가 높다). 못 뜨는 적은 빼고, 하나면 가운데 0.
static func fan(targets: Array) -> void:
	if not on():
		return
	var list: Array = []
	for t in targets:
		var en := t as Enemy
		if en != null and is_instance_valid(en) and AirJuggle.lift_scale(en) > 0.0:
			list.append(en)
	list.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.x < b.global_position.x)
	var n := list.size()
	for i in n:
		(list[i] as Enemy).set_meta(SIDE, 0.0 if n < 2 else (i - (n - 1) * 0.5) / ((n - 1) * 0.5))


## 내려앉음·죽음: 부채 자리 지움 (다음 띄우기가 다른 기술이면 가운데).
static func land(e: Enemy) -> void:
	if e and e.has_meta(SIDE):
		e.remove_meta(SIDE)
	if e and e.has_meta(GATE):
		e.remove_meta(GATE)


static func _side(e: Enemy) -> float:
	return float(e.get_meta(SIDE, 0.0))


## 물리 높이 → 그린 높이. up_max_px 쪽으로 부드럽게 눌린다 (꼭대기 머묾).
static func lift(h: float) -> float:
	var d := AirJuggleData.get_default()
	if not on() or h <= 0.0:
		return maxf(h, 0.0)
	if d.up_max_px <= 0.0:
		return h * d.up_mult
	return d.up_max_px * tanh(h * d.up_mult / d.up_max_px)


## 0~1: 그린 높이 / up_max_px (띄워 묶인 몸만).
static func rise(e: Enemy) -> float:
	var d := AirJuggleData.get_default()
	if not on() or d.up_max_px <= 0.0 or not AirJuggle.flying(e):
		return 0.0
	var a := AirJuggle.of(e)
	return clampf(lift(a.h) / d.up_max_px, 0.0, 1.0)


## 발밑 그림자 [크기 배율, 진하기 배율]: 높이 뜰수록 작고 옅게 (자리는 땅 그대로).
static func shadow(e: Enemy) -> Vector2:
	if e.has_meta(RIDE):
		return Vector2(1.0, 1.0 - minf(float(e.get_meta(RIDE)) / 30.0, 1.0))  # 판을 딛고 섰다: 땅에 남은 그림자는 거짓
	var t := rise(e)
	if t <= 0.0:
		return Vector2.ONE
	var d := AirJuggleData.get_default()
	return Vector2(lerpf(1.0, d.up_shadow_scale, t), lerpf(1.0, d.up_shadow_alpha, t))


## 몸 크기 배율: 높이 뜰수록 살짝 크게 (보는 쪽으로 다가옴).
static func body_scale(e: Enemy) -> float:
	return 1.0 + AirJuggleData.get_default().up_body_scale * rise(e)
