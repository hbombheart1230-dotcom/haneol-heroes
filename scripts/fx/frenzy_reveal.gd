class_name FrenzyReveal
extends Node2D
## 광폭 변신 박자 (FrenzyRevealData): 평소엔 등 배 조각·잉걸 금을 감추고, 광폭(BossFrenzy)이 켜지면 화약 폭발 먹 번짐 → 배 조각 박힘 →
## 잉걸 금 번짐 → 광폭 불길 기운 차례로 연다. 이 노드는 시계와 폭발 획(몸 그림 뒤, 그리기 호출 +1 — 폭발 0.7초 동안만)을 맡고,
## 금은 EmberCracks가 crack_k로, 기운 A는 GiantAura가 aura_ok로 묻는다. 자료가 없는 적은 모두 1 (예전 그대로).
## 시뮬(GameTime.clock)에서는 붙이지 않는다 (겉모습만).

const META := &"frenzy_reveal"

var data: FrenzyRevealData
var enemy: Enemy
## 광폭이 켜진 뒤 지난 게임 시간 (초). 켜지기 전 -1.
var t: float = -1.0
var strokes := AuraStrokes.new()
var _blasted: bool = false
var _plates: Array = []  # 형 없음: 3D 화면을 다시 쓰면 풀린다 (MetaRef.valid)


## EnemySprite3D._wire가 부른다: 자료가 있고 그림이 있는 판에서만 한 번 붙인다.
static func attach(e: Enemy, l: Live3DHeroData, r: Node) -> FrenzyReveal:
	if e == null or l == null or l.frenzy_reveal == null or r == null or GameTime.clock.is_valid():
		return null
	var old := of(e)
	if old:
		old._plates.clear()
		old._apply_wreck()
		return old
	var n := FrenzyReveal.new()
	n.data = l.frenzy_reveal
	n.enemy = e
	n.name = "FrenzyReveal"
	if n.data.blast:
		n.material = AuraStrokes.material_of(n.data.blast)
	e.add_child(n)
	e.move_child(n, 0)  # 몸 그림 뒤
	e.set_meta(META, n)
	n._apply_wreck()
	return n


static func of(e: Enemy) -> FrenzyReveal:
	var n: Variant = e.get_meta(META) if e and is_instance_valid(e) and e.has_meta(META) else null
	return MetaRef.valid(n) as FrenzyReveal


## 순수 로직 — 배 조각 크기 (0 = 없음): 박히며 over까지 넘쳤다가 1로.
static func wreck_scale(t_now: float, d: FrenzyRevealData) -> float:
	if t_now < d.wreck_at:
		return 0.0
	var k := clampf((t_now - d.wreck_at) / maxf(d.wreck_pop, 0.001), 0.0, 1.0)
	return lerpf(0.0, d.wreck_over, k / 0.6) if k < 0.6 else lerpf(d.wreck_over, 1.0, (k - 0.6) / 0.4)


## 순수 로직 — 금 i (n개 가운데)가 그어진 몫 (0~1): 차례로 번진다.
static func crack_part(t_now: float, i: int, n: int, d: FrenzyRevealData) -> float:
	if t_now < d.crack_at:
		return 0.0
	var k := (t_now - d.crack_at) / maxf(d.crack_time, 0.001)
	var from := (1.0 - d.crack_draw) * float(i) / maxf(float(n - 1), 1.0)
	return clampf((k - from) / d.crack_draw, 0.0, 1.0)


## 금 i가 그어진 몫 (EmberCracks). 변신 자료가 없는 적은 1.
static func crack_k(e: Enemy, i: int, n: int) -> float:
	var r := of(e)
	return crack_part(r.t, i, n, r.data) if r else 1.0


## 광폭 불길 기운을 내도 되나 (GiantAura). 변신 자료가 없는 적은 늘 참.
static func aura_ok(e: Enemy) -> bool:
	var r := of(e)
	return r == null or r.t >= r.data.aura_at


func _process(delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	if BossFrenzy.on(enemy):
		t = maxf(t, 0.0) + delta
	if not _blasted and t >= data.blast_at and data.blast:
		_blasted = true
		GiantAura.emit_to(self, strokes, data.blast, data.blast_slots, data.blast_slots.size())
	_apply_wreck()
	if not strokes.items.is_empty():
		strokes.step(delta)
		queue_redraw()


## 배 조각 판(Live3DAttach가 뼈에 붙인 Sprite3D)의 크기를 박자에 맞춘다.
func _apply_wreck() -> void:
	var k := wreck_scale(t, data)
	if _plates.is_empty() or MetaRef.valid(_plates[0]) == null:
		_plates = _find_plates()
	for v in _plates:
		var s := MetaRef.valid(v) as Node3D
		if s == null:
			continue
		if s.visible != (k > 0.0):
			s.visible = k > 0.0
		if k > 0.0 and not is_equal_approx(s.scale.x, k):
			s.scale = Vector3.ONE * k


func _find_plates() -> Array:
	var out: Array = []
	var rig := EnemySprite3D.rig_of(enemy)
	var pivot := MetaRef.valid(rig.get("pivot")) as Node3D if rig else null
	if pivot:
		for n in pivot.find_children(Live3DAttach.NODE_PREFIX + "*", "BoneAttachment3D", true, false):
			out.append_array(n.get_children())
	return out


func _draw() -> void:
	if strokes.items.is_empty() or enemy.sprite == null or not enemy.sprite.visible:
		return
	var b := BrushStrip.new()
	strokes.paint(b, 1.0)
	b.flush(self, data.blast.painted)
