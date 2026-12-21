class_name GiantAura
extends Node2D
## 거인 기운 (GiantAuraData, Live3DHeroData.aura — 12-20 사용자 승인 '추천안'): 소다 불붙은 배 거인, 모용희 눈보라 얼음 거인.
## 겹은 시간에 따른 단계 (한꺼번에 X): B 늘 — 몸 가장자리(뼈)에서 획이 나고 바닥에 조각이 번진다 → A 광폭(BossFrenzy) 때 몸 뒤에
## 열린 기운 (불 광배 활 / 눈 소용돌이, 거인 변신이면 커지는 만큼) → C 체력 c_hp 이하에 화면 가장자리만 옅게.
## 획 하나는 사임당식으로 칠해지고 마른다 (AuraStrokes). A는 몸 그림 뒤 (자식 0번), 몸 가장자리 획은 몸 앞, 바닥은 바닥 층, C는 예고 아래.
## 그리기: 몸 앞 1 + 몸 뒤 1 + 바닥 1 + 가장자리 1 (켜진 것만). 시뮬(GameTime.clock)에서는 붙이지 않는다.

const META := &"giant_aura"

var data: GiantAuraData
var enemy: Enemy
var bones: Live3DBonePoints
## A 기운 가운데 뼈 (GiantAuraData.a_bone, 없으면 null).
var a_bone: Live3DBonePoints
var ground: GiantAuraGround
var edge: GiantAuraEdge
## 몸 가장자리 획(B)은 몸 그림 앞에 (뒤면 거인 몸에 다 가려진다 — 12-20 첫 판). 몸 뒤 노드(self)는 A만.
var front: Node2D
var strokes := AuraStrokes.new()
var _a_strokes := AuraStrokes.new()
## 단계 세기 (0~1, fade초에 걸쳐 오르내림).
var b_level: float = 0.0
var a_level: float = 0.0
var c_level: float = 0.0


## EnemySprite3D._wire가 부른다: 자료가 있고 그림이 있는 판에서만 한 번 붙인다 (다시 쓰는 리그면 뼈만 다시 잇는다).
static func attach(e: Enemy, l: Live3DHeroData, r: Node) -> GiantAura:
	if e == null or l == null or l.aura == null or r == null or GameTime.clock.is_valid():
		return null
	var old := (e.get_meta(META) if e.has_meta(META) else null) as GiantAura
	if is_instance_valid(old):
		old.bones.rebind(r)
		if old.a_bone:
			old.a_bone.rebind(r)
		return old
	var g := GiantAura.new()
	g.data = l.aura
	g.enemy = e
	g.bones = Live3DBonePoints.new(r, PackedStringArray(g.data.bones.slice(0, mini(g.data.bones.size(), g.data.offsets.size()))))
	if g.data.a_bone != "":
		g.a_bone = Live3DBonePoints.new(r, PackedStringArray([g.data.a_bone]))
	g.name = "GiantAura"
	e.add_child(g)
	e.move_child(g, 0)  # 몸 그림보다 먼저 = 뒤에 (BossFrenzyAura와 같은 길)
	e.set_meta(META, g)
	g.front = Node2D.new()
	g.front.name = "GiantAuraFront"
	e.add_child(g.front)
	g.front.draw.connect(g._draw_front)
	if g.data.ground:
		g.ground = GiantAuraGround.new()
		g.ground.data = g.data
		var fb := Feedback.instance
		var host: Node = fb.decals if fb and is_instance_valid(fb.decals) else null
		if host:
			host.add_child(g.ground)
			e.tree_exiting.connect(g.ground.queue_free, CONNECT_ONE_SHOT)
		else:
			g.ground.z_as_relative = true
			g.ground.z_index = -1  # 바닥 층이 없는 장면 (촬영·시험): 적 몸 아래
			g.add_child(g.ground)
			g.ground.top_level = true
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


func _process(delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	var hp := enemy.health
	var alive := hp != null and not hp.is_dead() and not enemy.has_meta(EnemyDeathPose.META)
	var frac := float(hp.current) / maxf(hp.max, 1) if hp else 1.0
	var tg := targets(alive, BossFrenzy.on(enemy), GiantForm.progress(enemy), GiantForm.of(enemy) != null, frac, data.c_hp)
	var step := delta / maxf(data.fade, 0.01)
	b_level = move_toward(b_level, tg.x, step)
	a_level = move_toward(a_level, tg.y, step)
	c_level = move_toward(c_level, tg.z, step)
	var unit := enemy.body_radius * EnemySprite.look(enemy)
	_emit_body(delta, unit)
	_emit_a(delta, unit)
	strokes.step(delta)
	_a_strokes.step(delta)
	front.queue_redraw()
	if ground:
		ground.level = b_level
		var n := ground.strokes.due(data.ground, b_level, delta)
		if n > 0:
			ground.spawn(enemy.global_position, unit, n)
		ground.tick(delta)
	if edge:
		edge.level = c_level
		var n := edge.strokes.due(data.c, c_level, delta)
		if n > 0:
			edge.spawn(n)
		edge.tick(delta)
	queue_redraw()


func _emit_body(delta: float, unit: float) -> void:
	var n := strokes.due(data.body, b_level, delta)
	if n <= 0 or enemy.sprite == null or not bones.ready():
		return
	var pts: Array[Vector2] = []
	var mid := Vector2.ZERO
	for k in bones.ids.size():
		pts.append(bones.to_node(front, enemy, bones.px(k) + data.offsets[k]) if bones.ids[k] >= 0 else Vector2.INF)
		if bones.ids[k] >= 0:
			mid += pts[k]
	var found := pts.filter(func(p: Vector2) -> bool: return p != Vector2.INF).size()
	if found == 0:
		return
	mid /= float(found)
	for i in n:
		var k := VfxRng.range_i(0, pts.size() - 1)
		if pts[k] == Vector2.INF:
			continue
		var out := (pts[k] - mid).normalized()
		var dir := data.body.speed.normalized() + out * data.out_lean
		strokes.add(data.body, pts[k] + out * data.out_push * unit, unit, dir)


func _emit_a(delta: float, unit: float) -> void:
	var n := _a_strokes.due(data.a, a_level, delta)
	if n <= 0:
		return
	var center := Vector2(0.0, -data.a_height * unit)
	if a_bone and enemy.sprite and a_bone.ready() and a_bone.ids[0] >= 0:
		center = a_bone.to_node(self, enemy, a_bone.px(0))
	for i in n:
		if data.a_mode == GiantAuraData.AMode.SPIRAL:
			var r := data.a_radius * unit * VfxRng.range_f(0.65, 1.1)
			_a_strokes.add_orbit(data.a, center, r, VfxRng.f() * TAU, data.a_spin, data.a_rise, data.a_squash, unit)
		else:
			var ang := deg_to_rad(_arc_angle())
			var out := Vector2.from_angle(ang)
			_a_strokes.add(data.a, center + out * data.a_radius * unit, unit, out + Vector2(0.0, -1.3))  # 바깥·위로 (불은 오른다)


## 활 위 한 자리 (도): a_from~a_to에서 바로 위 a_gap 폭은 뺀다.
func _arc_angle() -> float:
	var lo := -90.0 - data.a_gap * 0.5
	var hi := -90.0 + data.a_gap * 0.5
	var left := maxf(lo - data.a_from, 0.0)
	var right := maxf(data.a_to - hi, 0.0)
	var u := VfxRng.f() * (left + right)
	return data.a_from + u if u < left else hi + (u - left)


func _draw() -> void:
	if _a_strokes.items.is_empty() or not _shown():
		return
	var b := BrushStrip.new()
	_a_strokes.paint(b, 1.0)
	b.flush(self, AuraStrokes.tex_of(data.a))


func _draw_front() -> void:
	if strokes.items.is_empty() or not _shown():
		return
	var b := BrushStrip.new()
	strokes.paint(b, 1.0)
	b.flush(front, AuraStrokes.tex_of(data.body))


func _shown() -> bool:
	return is_instance_valid(enemy) and enemy.sprite != null and enemy.sprite.visible
