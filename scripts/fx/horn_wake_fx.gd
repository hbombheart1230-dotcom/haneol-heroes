class_name HornWakeFx
extends Node2D
## 뿔나팔이 아군을 깨운 순간 (HornWakeData, 요동 지옥): 소리 결 몇 가닥 → 깨어난 적의 발밑 자국. 왜 적이 안 멈추는지가 보이게.
## 획은 거인 기운과 같은 것 (AuraStrokes: 그어짐 → 머묾 → 마름), 갈래마다 한 묶음이라 그리기 호출 둘. 몸 아래 층.

const SHADER := preload("res://shaders/aura_ramp.gdshader")

var strokes := AuraStrokes.new()
var _tex: Texture2D
var _batch := BrushStrip.new()


## 깨어난 적이 하나도 없으면 아무것도 없다. [소리 결, 발밑 자국]을 돌려준다.
static func play(horn: Enemy, woken: Array[Enemy], d: HornWakeData) -> Array[HornWakeFx]:
	var out: Array[HornWakeFx] = []
	if d == null or d.sound == null or d.foot == null or woken.is_empty() or horn.get_parent() == null:
		return out
	var sound := _layer(horn, d.sound)
	var mouth := horn.global_position + Vector2(0, -horn.body_radius * d.mouth_up)
	for e in spread(mouth, woken, d.sound_max):
		var way := e.global_position - mouth
		var n := way.normalized()
		sound.strokes.add(d.sound, mouth + n * d.sound_from, n * maxf(way.length() * d.sound_reach - d.sound_from, d.sound_from), d.sound_bend, 1.0)
	var foot := _layer(horn, d.foot)
	for i in mini(woken.size(), d.foot_max):
		var e := woken[i]
		var side := 1.0 if i % 2 == 0 else -1.0  # 한 도장처럼 보이지 않게 번갈아 긋는다
		var to := Vector2(side, -0.12) * e.body_radius * d.foot_len
		foot.strokes.add(d.foot, e.global_position + Vector2(0, e.body_radius * d.foot_down) - to * 0.5, to, 0.1, 1.0)
		foot.strokes.items[-1]["age"] = -d.foot_delay
	out.assign([sound, foot])
	return out


static func _layer(horn: Enemy, s: AuraStrokeSet) -> HornWakeFx:
	var fx := HornWakeFx.new()
	fx.top_level = true  # 획의 자리 = 세상 자리
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	fx._tex = s.painted
	fx.material = AuraStrokes.material_of(s)
	horn.get_parent().add_child(fx)
	return fx


## 소리 결이 갈 적: 둘레를 고르게 (방향 차례로 늘어놓고 n명).
static func spread(from: Vector2, woken: Array[Enemy], n: int) -> Array[Enemy]:
	var all := woken.duplicate()
	all.sort_custom(func(a: Enemy, b: Enemy) -> bool: return (a.global_position - from).angle() < (b.global_position - from).angle())
	var out: Array[Enemy] = []
	for i in mini(n, all.size()):
		out.append(all[i * all.size() / mini(n, all.size())])
	return out


func _process(delta: float) -> void:
	strokes.step(delta)
	if strokes.items.is_empty():
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	_batch.clear()
	strokes.paint(_batch, 1.0)
	_batch.flush(self, _tex)
