class_name GiantAura
extends Node2D
## 거인 기운 (GiantAuraData, Live3DHeroData.aura — 12-20 사용자 승인 '추천안', 12-21 astra와 합의한 설계): 소다 불붙은 먹, 모용희 몰아치는 설묵.
## 겹은 시간에 따른 단계 (한꺼번에 X): B 늘 — 옷자락·발밑 → A 광폭(BossFrenzy) 때 몸 양옆 큰 획 → C 체력 c_hp 이하에 화면 가장자리.
## 획 자리는 뼈가 아니라 화면 자리 (AuraSlot, 거인은 화면 위 절반을 채워 어깨 둘레는 화면 밖): 적 몸을 따라 좌우로만 옮긴다.
## 획 층은 모두 몸 그림 뒤 (자식 0번) — 겹치는 곳은 몸이 가려 적·영웅 앞에 획이 없다. C는 예고 아래.
## 그리기: A 1 + B 1 + 가장자리 1 (켜진 것만). 시뮬(GameTime.clock)에서는 붙이지 않는다.

const META := &"giant_aura"
## 획 머리가 나올 수 있는 화면 안 (기준 px): 위 HUD 아래 ~ 아래 HUD 위, 좌우 여백.
const SAFE := Rect2(8, 112, 314, 380)

var data: GiantAuraData
var enemy: Enemy
var edge: GiantAuraEdge
## B 획은 따로 그리는 자식 (그림이 달라 묶음이 다르다). 둘 다 몸 그림 뒤.
var low: Node2D
var strokes := AuraStrokes.new()
var _a_strokes := AuraStrokes.new()
## 단계 세기 (0~1, fade초에 걸쳐 오르내림).
var b_level: float = 0.0
var a_level: float = 0.0
var c_level: float = 0.0


## EnemySprite3D._wire가 부른다: 자료가 있고 그림이 있는 판에서만 한 번 붙인다.
static func attach(e: Enemy, l: Live3DHeroData, r: Node) -> GiantAura:
	if e == null or l == null or l.aura == null or r == null or GameTime.clock.is_valid():
		return null
	var old := MetaRef.live(e, META) as GiantAura
	if is_instance_valid(old):
		return old
	var g := GiantAura.new()
	g.data = l.aura
	g.enemy = e
	g.name = "GiantAura"
	if g.data.a:
		g.material = AuraStrokes.material_of(g.data.a)
	e.add_child(g)
	e.move_child(g, 0)  # 몸 그림보다 먼저 = 뒤에 (BossFrenzyAura와 같은 길)
	e.set_meta(META, g)
	g.low = Node2D.new()
	g.low.name = "GiantAuraLow"
	if g.data.body:
		g.low.material = AuraStrokes.material_of(g.data.body)
	g.add_child(g.low)
	g.low.draw.connect(g._draw_low)
	if g.data.c:
		g.edge = GiantAuraEdge.new()
		g.edge.data = g.data
		g.add_child(g.edge)
	return g


## 단계 목표 (순수 로직): 살아 있으면 B, 광폭이면 A (거인 변신 중이면 커진 만큼), 체력 c_hp 이하면 C.
static func targets(alive: bool, frenzy: bool, giant_progress: float, has_giant: bool, hp_frac: float, c_hp: float) -> Vector3:
	if not alive:
		return Vector3.ZERO
	var a := (giant_progress if has_giant else 1.0) if frenzy else 0.0
	return Vector3(1.0, a, 1.0 if hp_frac <= c_hp else 0.0)


## 자리 안 한 점을 화면 자리로 (순수 로직): 몸을 따라 좌우로 옮기고(follow) 화면 안(SAFE)에 가둔다. px = 기준 px 하나의 크기.
static func screen_point(slot: AuraSlot, at_ref: Vector2, body_x: float, view_w: float) -> Vector2:
	var px := view_w / AuraStrokes.REF_W
	var p := at_ref
	if slot.follow:
		p.x += (body_x - view_w * 0.5) / px
		p = p.clamp(SAFE.position, SAFE.end)
	return p * px


func _process(delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	var hp := enemy.health
	var alive := hp != null and not hp.is_dead() and not enemy.has_meta(EnemyDeathPose.META)
	var frac := float(hp.current) / maxf(hp.max, 1) if hp else 1.0
	var tg := targets(alive, BossFrenzy.on(enemy) and FrenzyReveal.aura_ok(enemy), GiantForm.progress(enemy), GiantForm.of(enemy) != null, frac, data.c_hp)
	var step := delta / maxf(data.fade, 0.01)
	b_level = move_toward(b_level, tg.x, step)
	a_level = move_toward(a_level, tg.y, step)
	c_level = move_toward(c_level, tg.z, step)
	_emit(strokes, data.body, data.b_slots, strokes.due(data.body, b_level * lerpf(1.0, data.b_in_frenzy, a_level), delta))
	if data.a_wave_gap > 0.0:
		_emit(_a_strokes, data.a, data.a_slots, _a_strokes.due_wave(a_level, delta, data.a_slots.size(), data.a_wave_gap, data.a_wave_rest))
	else:
		_emit(_a_strokes, data.a, data.a_slots, _a_strokes.due(data.a, a_level, delta))
	strokes.step(delta)
	_a_strokes.step(delta)
	low.queue_redraw()
	if edge:
		edge.level = c_level
		var n := edge.strokes.due(data.c, c_level, delta)
		if n > 0:
			edge.spawn(n)
		edge.tick(delta)
	queue_redraw()


func _emit(list: AuraStrokes, s: AuraStrokeSet, slots: Array[AuraSlot], n: int) -> void:
	emit_to(self, list, s, slots, n)


## 화면 자리에서 획을 낸다: 화면 자리 → node 자리 (획은 적 몸을 따라간다). FrenzyReveal 폭발 획도 같은 길.
static func emit_to(node: Node2D, list: AuraStrokes, s: AuraStrokeSet, slots: Array[AuraSlot], n: int) -> void:
	if n <= 0 or slots.is_empty():
		return
	var view_w := node.get_viewport_rect().size.x
	var px := view_w / AuraStrokes.REF_W
	var to_screen := node.get_global_transform_with_canvas()
	var inv := to_screen.affine_inverse()
	var body_x := to_screen.origin.x
	for i in n:
		var slot := list.next_slot(slots)
		var at := inv * screen_point(slot, AuraStrokes.pick(slot), body_x, view_w)
		list.add(s, at, inv.basis_xform(slot.to * px), slot.bend, inv.get_scale().x * px)


func _draw() -> void:
	if _a_strokes.items.is_empty() or not _shown():
		return
	var b := BrushStrip.new()
	_a_strokes.paint(b, 1.0)
	b.flush(self, data.a.painted)


func _draw_low() -> void:
	if strokes.items.is_empty() or not _shown():
		return
	var b := BrushStrip.new()
	strokes.paint(b, 1.0)
	b.flush(low, data.body.painted)


func _shown() -> bool:
	return is_instance_valid(enemy) and enemy.sprite != null and enemy.sprite.visible
