class_name PlantKickFx
extends Node2D
## 세운 것(방패벽)이 땅에 박히며 흙이 튄다 (30, PlantKickData ← BossElementSet.plant). 던진 물체 셈은 낙뢰의 셰이더·겹(gw_debris, GwStormLayer)을 그대로 쓴다.
## 몇 개를 세워도 그리기 두 번 (흙덩이 하나, 흙줄기 하나), 몸 아래. 판정·막는 때는 그대로.

const NAME := "PlantKickFx"
const DEBRIS := preload("res://shaders/gw_debris.gdshader")
const DROP := &"plant_drop"  ## 아직 떠 있는 높이 (px, EnemyArt가 읽음)
const CAP := 8

var data: PlantKickData
var _now := 0.0
var _clods: GwStormLayer
var _jets: GwStormLayer


## 하나 세웠다 (EnemyActions.plant): 자료가 있는 대장만.
static func on_plant(e: Enemy, w: Enemy, first: bool = false) -> void:
	var s := e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	var f := Feedback.instance
	if s == null or s.plant == null or f == null or f.fx == null or not f.fx.is_inside_tree():
		return
	of(f.fx, s.plant).kick(w.global_position + Vector2(0, w.body_radius * 0.6))
	if first and e.attack.data and e.attack.data.radius > 0.0:  # 맞는 자리의 땅도 함께 울린다 (방패는 그 둘레에 선다)
		of(f.fx, s.plant).kick(e.attack.target_point + Vector2(0, 14))
	fall(w, s.plant)


static func of(fx: Node, d: PlantKickData) -> PlantKickFx:
	var k := fx.get_node_or_null(NodePath(NAME)) as PlantKickFx
	if k and k.data != d:  # 다른 대장의 흙
		k.name = NAME + "Old"
		k.queue_free()
		k = null
	if k == null:
		k = PlantKickFx.new()
		k.name = NAME
		k.data = d
		fx.add_child(k)
	return k


## 판 시작 예열: 그물을 만들고 한 번 거의 안 보이게 그린다 (parent = FxWarmupLayer).
static func warm(parent: Node, d: PlantKickData) -> void:
	var k := PlantKickFx.new()
	k.data = d
	k.modulate = Color(0.01, 0.01, 0.01, 0.01)
	parent.add_child(k)
	k.kick(Vector2.ZERO)


## 내려와 박히는 짧은 움직임 (그림만).
static func fall(w: Enemy, d: PlantKickData) -> void:
	if d.drop_time <= 0.0 or not w.is_inside_tree():
		return
	var put := func(y: float) -> void:
		w.set_meta(DROP, y)
		w.queue_redraw()
	put.call(d.drop_px)
	w.create_tween().tween_method(put, d.drop_px, 0.0, d.drop_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _ready() -> void:
	z_as_relative = false
	z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	var cols := {"soil": data.soil, "soil_light": data.soil_light, "ink": data.ink, "deep": Color.BLACK}
	_clods = GwStormLayer.make(self, _clod_mesh(data), DEBRIS, CAP, cols.merged({"stones": true}))
	_jets = GwStormLayer.make(self, _jet_mesh(data), DEBRIS, CAP, {"gold": data.soil, "deep": data.soil.darkened(0.45), "hot": data.soil_light})


func kick(at: Vector2) -> void:
	var xf := Transform2D(0.0, Vector2(-1.0 if VfxRng.f() < 0.5 else 1.0, 1.0), 0.0, at)
	_clods.put(xf, _now, 0.0, 0, data.power * VfxRng.range_f(0.85, 1.15), data.life, data.life)
	_jets.put(xf.scaled_local(Vector2(0.85, 0.85)), _now, 0.0, 0, data.jet_power * VfxRng.range_f(0.85, 1.15), data.jet_life, data.jet_life)


func _process(delta: float) -> void:
	_now += delta
	_clods.tick(_now)
	_jets.tick(_now)


## 흙덩이: 옆으로 낮게 (앞뒤로는 덜 — 세운 것의 몸을 덮지 않게).
static func _clod_mesh(d: PlantKickData) -> ArrayMesh:
	var b := GwStormMesh.Ribbons.new()
	for i in d.clods:
		var a := VfxRng.range_f(-0.75, 0.75) + (PI if i % 2 == 0 else 0.0)
		var c := Color(fposmod(a / TAU, 1.0), VfxRng.range_f(0.2, 1.0), VfxRng.range_f(0.05, 0.6), VfxRng.f())
		var rim := PackedVector2Array()
		var m := VfxRng.range_i(5, 7)
		for k in m:
			rim.append(Vector2.from_angle(TAU * (k + VfxRng.range_f(-0.3, 0.3)) / m) * VfxRng.range_f(0.7, 1.0))
		b.shard(rim, lerpf(d.clod_px.y, d.clod_px.x, pow(float(i) / maxi(d.clods - 1, 1), 0.6)), c)
	return _done(b)


## 흙줄기: 발치 양옆에서 비스듬히 위로.
static func _jet_mesh(d: PlantKickData) -> ArrayMesh:
	var b := GwStormMesh.Ribbons.new()
	for i in d.jets:
		var side := 1.0 if i % 2 == 0 else -1.0
		var a := -PI * 0.5 + side * VfxRng.range_f(0.3, 1.25)
		b.quad(Color(fposmod(a / TAU, 1.0), VfxRng.range_f(0.0, 0.7), VfxRng.range_f(0.5, 1.0), 0.0))
	return _done(b)


static func _done(b: GwStormMesh.Ribbons) -> ArrayMesh:
	var m := b.commit()
	m.custom_aabb = GwStormMesh.FAR
	return m
