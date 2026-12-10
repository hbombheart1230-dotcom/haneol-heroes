class_name FinisherOptions
extends RefCounted
## 4타 마무리·반격 순간이동 손맛 방안 (사용자 18.2 피드백 12-07, 메인 전달): 찍기 도구(skill_gif HH_FIN_AB=now-a-b-c)가
## 같은 장면에서 방안만 바꿔 차례로 찍는다 (데이터 파일은 그대로, 판 안 자원만 바꿈). 범위·피해는 그대로, 그림·박자만.
## 가 = 박자·무게: 누르는 순간 멈칫 0.1초 + 닿음 멈춤 길게·더 멈춤 + 큰 흔들림·진동 (광개토는 더 높이·오래 뜸).
## 나 = 크고 느린 그림: 파도·고리가 천천히 퍼지고 오래 남음 + 바닥 먹 번짐 + 북 소리 (멈춤은 지금 그대로).
## 다 = 가 + 나.
## 반격(순신 순간이동 세 벰): 가 = 벰마다 0.05초 멈칫, 나 = 멈칫 + 떠난 자리 잔상, 다 = 나 + 몸이 머무는 시간 0.16 → 0.2초.

static var _orig := {}


## 영웅 h의 넷째 탭·반격 자원을 opt 방안으로 (now = 처음 값으로 되돌림). 같은 판에서 여러 번 불러도 된다.
static func apply(h: HeroData, opt: String) -> void:
	if h == null or h.kit == null:
		return
	var bite := h.blade_bite
	var tap := h.kit.tap
	var fan: FanWaveData = tap.get("fan") if tap and "fan" in tap else null
	var bm: BodyMotionData = tap.body_motion if tap else null
	var imp: SkillVfxData = fan.burst_vfx if fan else (tap.vfx_impact if tap else null)
	var cbm: BodyMotionData = h.kit.counter.body_motion if h.kit.counter else null
	var all: Array[Resource] = [bite, fan, bm, imp, cbm]
	for r in all:
		_save(r)
		_restore(r)
	var a := opt == "a" or opt == "c"
	var b := opt == "b" or opt == "c"
	if bite and a:
		bite.finisher_cast_stop = 0.1
		bite.finisher_stop = maxf(bite.finisher_stop * 1.5, 0.16)
		bite.finisher_stop_scale = 0.02
		bite.finisher_contact_trauma = 0.7
		bite.finisher_haptic_ms = 70
		bite.finisher_haptic_amp = 1.0
	if bm and a and bm.kind == BodyMotionData.Kind.LEAP:
		bm.leap_up = 0.12
		bm.leap_px = 64.0
	if fan and b:
		fan.wave_time = 0.22
		fan.crests = 8
		fan.crest_size = fan.crest_size * Vector2(1.25, 1.4)
		fan.fade_time = 0.55
	if imp and b:
		imp.life = imp.life * 1.6
		imp.ground_time = maxf(imp.ground_time * 1.5, 1.6)
		imp.ground_size = maxf(imp.ground_size * 1.5, 300.0)
		imp.ground_color = Color(0.07, 0.06, 0.06, 0.75)
		imp.piece_sweep = imp.piece_sweep * 2.0
	if bite and b:
		bite.finisher_contact_sfx = &"gugak_buk"
	if cbm and cbm.kind == BodyMotionData.Kind.BLINK and opt != "now":
		cbm.blink_hold = 0.05
		cbm.blink_ghost = b
		if opt == "c":
			cbm.blink_step = 0.2


static func _save(r: Resource) -> void:
	if r == null or _orig.has(r.get_instance_id()):
		return
	var d := {}
	for p in r.get_property_list():
		var v: Variant = r.get(p["name"])
		if p["usage"] & PROPERTY_USAGE_STORAGE and not (v is Object):
			d[p["name"]] = v
	_orig[r.get_instance_id()] = d


static func _restore(r: Resource) -> void:
	if r == null:
		return
	var d: Dictionary = _orig.get(r.get_instance_id(), {})
	for k in d:
		r.set(k, d[k])
