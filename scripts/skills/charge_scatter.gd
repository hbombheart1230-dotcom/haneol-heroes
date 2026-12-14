class_name ChargeScatter
extends RefCounted
## 모으기가 안 나가고 사라지는 순간 (ChargeScatterData): 발밑 고리가 먹 조각으로 깨져 흩어짐 + '툭' + 짧은 진동 + 머리 위 '흩어짐'.
## SkillCaster.scatter 하나가 맡고, 부르는 곳: cancel_input(끄는 화면 제외)·M1 끌기 취소·첫 마디 전 뗌·쿨타임 중 뗌·
## 날며 뗀 모으기를 새 누름이 버림·날다 죽음 (KnockRelease). 조각은 월드 자리에 남는다 (영웅이 날아가도 그 자리에서 깨짐).

const DATA_PATH := "res://data/feel/charge_scatter.tres"
static var _data: ChargeScatterData

## 보인 흩어짐 횟수 (시험이 본다).
var count: int = 0
var _left: float = 0.0
var _at: Vector2 = Vector2.ZERO
var _r: float = 0.0
var _spin: float = 0.0


static func data() -> ChargeScatterData:
	if _data == null:
		_data = load(DATA_PATH) as ChargeScatterData if ResourceLoader.exists(DATA_PATH) else null
		if _data == null:
			_data = ChargeScatterData.new()
	return _data


func active() -> bool:
	return _left > 0.0


## 흩어짐 하나 (영웅이 없으면 세기만). 이미 흩어지는 중이면 아무것도 안 함: 조각이 순간이동하거나 소리·글씨가 겹치지 않게.
func burst(c: SkillCaster) -> void:
	if active():
		return
	count += 1
	var d := data()
	if c == null or c.player == null:
		return
	_left = d.time
	_at = c.player.global_position
	var m := c._marker()
	_r = m.data.size_min * 0.5 if m.data else d.radius
	_spin = VfxRng.range_f(0.0, TAU)
	var fb := Feedback.instance
	if fb == null:
		return
	if d.sfx != &"":
		fb.play(d.sfx, 0.04, d.sfx_pitch)
	HapticPlayer.cue(fb, &"charge_scatter", d.haptic_ms, d.haptic_amp)
	if fb.fx and d.label != "":
		fb.fx.add_label(_at + Vector2(0.0, -d.label_rise), d.label, d.label_color, d.label_size)


## 깨진 조각을 k(0~1)만큼 벌어진 순간으로 둔다 (재기 도구·시험용, 0이면 끝).
func hold_at(k: float) -> void:
	_left = data().time * (1.0 - clampf(k, 0.0, 1.0)) if k > 0.0 else 0.0


func tick(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)


## 깨진 고리 조각: InkPaint.arc = 붓 획 그림(ink_edge.png) 마디 (기본 도형 아님), 같은 그림이라 그리기 묶음 하나 (재기 +1). canvas = SkillCaster (영웅 발 기준).
func draw(c: SkillCaster) -> void:
	if _left <= 0.0 or c.player == null:
		return
	var d := data()
	var k := 1.0 - _left / maxf(d.time, 0.001)  # 0 → 1
	var off := _at - c.player.global_position + Vector2(0.0, d.drop * k * k)
	var n := maxi(d.shards, 1)
	var share := TAU / n
	var col := Color(d.ink, d.ink.a * (1.0 - k))
	for i in n:
		var a0 := _spin + share * i
		var mid := a0 + share * 0.5
		var at := off + Vector2.from_angle(mid) * d.spread * (1.0 - (1.0 - k) * (1.0 - k))  # 빨리 튀고 느려짐: 깨지는 순간의 튐 (모양 식, 거리는 spread)
		var tilt := d.tilt * k * (1.0 if i % 2 == 0 else -1.0)  # 조각마다 번갈아 비틀림
		InkPaint.arc(c, at, _r, a0 + tilt, a0 + tilt + share * d.arc_share, d.thick * (1.0 - d.thin * k), col, maxi(d.segs, 1))


## 날거나 쓰러진 동안 살아 있는 모으기의 깜빡임 (투명도 배율 blink_min~1).
static func blink(now: float) -> float:
	var d := data()
	return lerpf(d.blink_min, 1.0, 0.5 + 0.5 * cos(now * TAU * d.blink_hz))
