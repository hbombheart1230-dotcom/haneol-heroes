class_name AuraStrokes
extends RefCounted
## 거인 기운 붓 획 목록 (GiantAura·GiantAuraEdge 공용, 순수 계산): 사임당식 삶 — 머리부터 그어짐 → 머묾 → 가는 끝부터 마름.
## 획 하나 = 그림 띠 한 장을 휜 길(머리 o → 끝 o + to)에 입힌 것. 무작위는 VfxRng (시뮬 결정성). 한 묶음 = 그리기 호출 1.

const REF_W := 330.0
const SEGS := 8
## 그어짐 차례 (초, astra 합의): 먹 머리 0~0.08 → 원소색 0.08~0.17 → 빛 0.17~0.24.
const COLOUR_FROM := 0.33
const COLOUR_TO := 0.7

## {o, to, bend, age, life, on, dry, w, drift, wob, hz, ph, a}
var items: Array[Dictionary] = []
var _due: float = 0.0
var _next: int = -1
var _wave_t: float = 0.0
var _wave_i: int = 0


## level(0~1)만큼 set.rate로 이번 틱에 낼 획 수 (모자란 몫은 다음 틱으로).
func due(s: AuraStrokeSet, level: float, delta: float) -> int:
	if s == null or level <= 0.0:
		_due = 0.0
		return 0
	_due += s.rate * level * delta
	var n := int(_due)
	_due -= n
	return n


## 물결로 내기 (모용희 눈보라, 12-21 astra 최종 10번): 자리 n곳을 gap초 간격으로 연달아 낸 뒤 rest초 쉰다 — 한 바퀴가 한눈에 보이게.
func due_wave(level: float, delta: float, n: int, gap: float, rest: float) -> int:
	if level <= 0.0 or n <= 0:
		_wave_t = 0.0
		_wave_i = 0
		return 0
	_wave_t -= delta
	var out := 0
	while _wave_t <= 0.0 and out < n:
		out += 1
		_wave_i += 1
		_wave_t += gap if _wave_i % n != 0 else rest
	return out


## 다음 자리 (차례로 돌아감, 첫 번째부터).
func next_slot(slots: Array[AuraSlot]) -> AuraSlot:
	if slots.is_empty():
		return null
	_next = (_next + 1) % slots.size()
	return slots[_next]


## 자리 안 한 점 (기준 px).
static func pick(slot: AuraSlot) -> Vector2:
	return slot.rect.position + Vector2(VfxRng.f(), VfxRng.f()) * slot.rect.size


## 획 하나: at = 머리 자리, to = 그어지는 쪽·길이 (둘 다 그리는 노드의 자리 단위), px = 기준 px 하나의 크기.
func add(s: AuraStrokeSet, at: Vector2, to: Vector2, bend: float, px: float) -> void:
	if items.size() >= s.max_count:
		return
	var k := 1.0 + VfxRng.range_f(-s.len_jitter, s.len_jitter)
	items.append({"o": at, "to": to * k, "bend": bend, "age": 0.0, "life": s.life * VfxRng.range_f(0.9, 1.1),
		"on": s.draw_on, "dry": s.dry_frac, "w": s.width * px * k, "drift": s.drift, "wob": s.wobble, "hz": s.wobble_hz,
		"ph": VfxRng.f() * TAU, "a": s.opacity})


## 나이 들기, 다 마른 획은 뺀다.
func step(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for it in items:
		it["age"] = float(it["age"]) + delta
		if float(it["age"]) < float(it["life"]):
			keep.append(it)
	items = keep


## 그어진 몫 (0~1): 붓 빠르기처럼 처음 빠르고 끝이 느리게 (사임당 1-(1-k)²).
static func drawn(it: Dictionary) -> float:
	var k := clampf(float(it["age"]) / maxf(float(it["on"]), 0.001), 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


## 마른 몫 (0~1): 삶의 끝 dry 몫 동안 0 → 1.
static func dried(it: Dictionary) -> float:
	var life := float(it["life"])
	var dry := life * float(it["dry"])
	return 0.0 if dry <= 0.0 else clampf((float(it["age"]) - (life - dry)) / dry, 0.0, 1.0)


## 그림이 보이는 끝 (0~1, 그림 +x): 그어진 데까지, 마르면 가는 끝부터 머리 쪽으로 줄어든다.
static func shown_to(it: Dictionary) -> float:
	return minf(drawn(it), 1.0 - 0.9 * dried(it))


## 그어짐 차례: 원소색이 번진 몫·빛이 켜진 몫 (먹 → 색 → 빛).
static func phases(it: Dictionary) -> Vector2:
	var k := clampf(float(it["age"]) / maxf(float(it["on"]), 0.001), 0.0, 1.0)
	return Vector2(smoothstep(COLOUR_FROM, COLOUR_TO, k), smoothstep(COLOUR_TO, 1.0, k))


## 길 위 s(0 머리 ~ 1 끝) 자리: 곧은 길 + 옆으로 한 번 볼록 (너울로 흔들림) + 머문 뒤 흐름.
static func at(it: Dictionary, s: float) -> Vector2:
	var to: Vector2 = it["to"]
	var age := float(it["age"])
	var bend := float(it["bend"]) * (1.0 + float(it["wob"]) * sin(TAU * float(it["hz"]) * age + float(it["ph"])))
	var flow := to * float(it["drift"]) * maxf(age - float(it["on"]), 0.0)
	return (it["o"] as Vector2) + flow + to * s + to.orthogonal() * bend * sin(PI * s) * s


## 획을 batch에 (그림 좌표 u = 길 위 자리, 꼭짓점 색 = 차례·불투명도 → aura_ramp). alpha = 단계 세기.
func paint(b: BrushStrip, alpha: float) -> void:
	for it in items:
		var end := shown_to(it)
		if end <= 0.02:
			continue
		var ph := phases(it)
		var c := Color(ph.x, ph.y, 0.0, float(it["a"]) * alpha)
		b.cut()
		for i in SEGS:
			var s := end * float(i) / float(SEGS - 1)
			var p := at(it, s)
			var d := (at(it, minf(s + 0.04, 1.0)) - at(it, maxf(s - 0.04, 0.0))).normalized()
			var half := d.orthogonal() * float(it["w"]) * 0.5
			b.pair(p + half, p - half, s, c, c)


## 이 벌을 물들이는 재질 (먹·원소색·빛).
static func material_of(s: AuraStrokeSet) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/aura_ramp.gdshader")
	m.set_shader_parameter(&"ink", Vector3(s.ink.r, s.ink.g, s.ink.b))
	m.set_shader_parameter(&"mid", Vector3(s.mid.r, s.mid.g, s.mid.b))
	m.set_shader_parameter(&"light", Vector3(s.light.r, s.light.g, s.light.b))
	m.set_shader_parameter(&"mid_from", s.mid_from)
	m.set_shader_parameter(&"mid_to", s.mid_to)
	return m
