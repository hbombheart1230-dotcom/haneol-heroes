class_name SaButterflyFx
extends Node2D
## 사임당 벌레 갈래의 큰 나비 (28, CritterPile 그림 자리): 쌓인 벌레가 붓 획으로 날아올라 한 점에 모이고 → 큰 나비가 그어지고 →
## 날개를 접고 숨을 멈췄다가 → 내리꽂혀 매화로 터진다.
## 모으는 데까지는 사임당식 (그어짐 → 진함 → 마름), 꽂히는 데는 낙뢰식 (숨 멈춤 → 하나). 그림은 사임당의 나비·꽃잎 그대로 (새 그림 없음).
## 땅에 남는 자국은 없다 (사용자가 바닥 자국을 여러 번 뺌). 꽃잎이 마무리한다.
## 그림만: 치는 시각과 피해는 CritterPile. launch가 부른 뒤 lead초에 slam이 온다. 난수는 VfxRng만.

const ART := preload("res://assets/vfx/butterfly.png")
const PETAL := preload("res://assets/vfx/plum_petal.png")
const WING := preload("res://shaders/sa_butterfly.gdshader")
const RISE := preload("res://shaders/sa_rise.gdshader")
const PETALS := preload("res://shaders/sa_petal.gdshader")
const META := &"sa_butterfly"

const HIGH := 168.0       ## 날아오르는 높이 px (적 가슴 위)
const LEAD := 0.42       ## 날아올라 꽂힐 때까지 초 (메인 12-24: 0.35~0.45)
const PAINT_AT := 0.07    ## 나비가 그어지기 시작하는 초, 그어지는 초
const PAINT := 0.17
const FALL := 0.07        ## 내리꽂히는 초
const HOLD := 0.09         ## 꽂히기 전 날개를 접고 멈춰 있는 초 (숨 멈춤은 그림으로만: 시간을 멈추면 기술 한 번에 한 번뿐인 맞는 멈춤을 빼앗는다)
const BLOOM := 0.1         ## 꽂힌 나비가 펴지며 부서지는 초 (짧게: 대장 몸과 예고를 가리지 않게)
const AFTER := 1.05       ## 터진 뒤 사는 초
const CHEST := Vector2(0, -34)
const SIZE := Vector2(150.0, 214.0)  ## 날개 폭 px: 문턱(8마리) → 상한(12마리)

static var _wing: ArrayMesh
static var _petal: ArrayMesh

var target: Enemy
var lead := LEAD
var size := 180.0
var _chest := CHEST  # 큰 적은 가슴도 나는 높이도 위로
var _high := HIGH
var hit := false
var _age := 0.0
var _since := 0.0  # 꽂힌 뒤
var _strokes: Node2D
var _body: Node2D
var _burst: Node2D


## 쌓인 벌레가 날아오르는 순간 (CritterPile.on_launch). from = 벌레 자리들. p_lead = 꽂힐 때까지 초.
static func launch(ctx: SkillContext, en: Enemy, n: int, from: Array, p_lead: float = LEAD) -> SaButterflyFx:
	var fx := _spawn(ctx, en, n)
	if fx:
		fx.lead = maxf(p_lead, PAINT_AT + PAINT)
		fx._rise(from)
		en.set_meta(META, fx.get_instance_id())
	return fx


## 내리꽂히는 순간 (CritterPile.on_slam): 날아오른 나비가 있으면 그 나비가, 없으면(거듭 꽃잎의 둘째) 작은 나비가 바로 꽂힌다.
static func slam(ctx: SkillContext, en: Enemy, n: int, _damage: int) -> void:
	if en == null or not is_instance_valid(en):
		return
	var id := int(en.get_meta(META, 0)) if en.has_meta(META) else 0
	var fx := MetaRef.valid(instance_from_id(id)) as SaButterflyFx
	en.remove_meta(META)
	if fx == null or not is_instance_valid(fx) or fx.hit:
		fx = _spawn(ctx, en, n)
		if fx == null:
			return
		fx.size *= 0.72
	fx.land()


static func _spawn(ctx: SkillContext, en: Enemy, n: int) -> SaButterflyFx:
	if ctx == null or ctx.fx == null or en == null or not is_instance_valid(en):
		return null
	var fx := SaButterflyFx.new()
	fx.target = en
	fx.size = lerpf(SIZE.x, SIZE.y, clampf((n - 8) / 4.0, 0.0, 1.0))
	var up: float = (en.data.sprite_offset.y if en.data else -24.0) * EnemySprite.look(en)
	fx._chest = Vector2(0, clampf(up, -120.0, CHEST.y))
	fx._high = HIGH + (absf(fx._chest.y) - absf(CHEST.y)) * 0.7
	ctx.fx.add_child(fx)
	fx.global_position = en.global_position
	return fx


## 판 시작 예열: 셰이더 셋을 제 그물로 거의 안 보이게 한 번.
static func warm(parent: Node2D) -> void:
	var fx := SaButterflyFx.new()
	parent.add_child(fx)
	fx.size = 1.0
	fx._rise([Vector2.ZERO])
	fx.land()
	fx._strokes.visible = true  # land가 숨기면 획 셰이더가 데워지지 않는다


func _ready() -> void:
	_strokes = _layer(RISE, {})
	_strokes.visible = false
	_body = _layer(WING, {"tex": ART, "size": size, "paint": 0.0, "seed": VfxRng.f()})
	_burst = _layer(PETALS, {"tex": PETAL, "life": AFTER, "power": size / 180.0})
	_burst.visible = false
	_body.draw.connect(func() -> void: _body.draw_mesh(wing_mesh(), null))
	_burst.draw.connect(func() -> void: _burst.draw_mesh(petal_mesh(), null))


func _layer(sh: Shader, values: Dictionary) -> Node2D:
	var n := Node2D.new()
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	for k: String in values:
		m.set_shader_parameter(k, values[k])
	n.material = m
	add_child(n)
	return n


func _set_on(n: Node2D, key: String, v: Variant) -> void:
	(n.material as ShaderMaterial).set_shader_parameter(key, v)


## 벌레 자리마다 휘어 오르는 획 하나 (낼 때 한 번만 만든다).
func _rise(from: Array) -> void:
	var mesh := rise_mesh(from, global_position, Vector2(0, -_high) + _chest)
	if mesh == null:
		return
	_strokes.visible = true
	_strokes.draw.connect(func() -> void: _strokes.draw_mesh(mesh, null))


func _process(delta: float) -> void:
	_age += delta
	if not hit:
		if _since > 0.0 or not _alive() or _age > lead + 0.4:  # 그사이 쓰러졌거나 slam이 오지 않았다: 꽂히지 않고 조용히 흩어진다
			_scatter(delta)
			return
		global_position = target.global_position  # 움직이면 따라간다
		_fly()
		return
	_since += delta
	if _since >= AFTER:
		queue_free()
		return
	var open := clampf(_since / BLOOM, 0.0, 1.0)  # 날개가 활짝 펴지며 꽃잎으로 부서진다
	_body.visible = open < 1.0
	_set_on(_body, "size", size * lerpf(0.8, 1.2, 1.0 - (1.0 - open) * (1.0 - open)))
	_set_on(_body, "flash", 1.0 - open)
	_set_on(_body, "gone", open * open)
	_set_on(_burst, "age", _since)


## 날아오르는 동안: 그어짐 → 날갯짓 → 접고 멈춤 → 내리꽂힘.
func _fly() -> void:
	_set_on(_strokes, "age", _age)
	_strokes.visible = _strokes.visible and _age < 0.75
	_set_on(_body, "size", size)
	var p := clampf((_age - PAINT_AT) / PAINT, 0.0, 1.0)
	_set_on(_body, "paint", 1.0 - (1.0 - p) * (1.0 - p))
	var fold_at := lead - FALL - HOLD
	var fold := clampf((_age - fold_at) / (HOLD * 0.5), 0.0, 1.0)  # 앞 절반에 접고, 나머지는 꼼짝 않는다
	var beat := 0.5 + 0.35 * sin(maxf(_age - PAINT_AT, 0.0) * 26.0)
	_set_on(_body, "flap", lerpf(beat, 1.22, fold * fold))
	var down := clampf((_age - (lead - FALL)) / FALL, 0.0, 1.0)
	_set_on(_body, "dive", down)
	_body.position = _chest + Vector2(0, lerpf(-_high - 16.0 * fold, 0.0, down * down))


## 꽂힘: 나비는 번쩍이며 사라지고, 꽃잎이 터진다.
func land() -> void:
	hit = true
	_since = 0.0
	if is_instance_valid(target) and target.is_inside_tree():
		global_position = target.global_position
	_strokes.visible = false
	_set_on(_body, "size", size)
	_set_on(_body, "paint", 1.0)
	_set_on(_body, "dive", 0.0)
	_set_on(_body, "flap", 0.0)
	_set_on(_body, "flash", 1.0)
	_body.position = _chest
	_burst.visible = true
	_burst.position = _chest
	_set_on(_burst, "power", size / 180.0)


func _alive() -> bool:
	return is_instance_valid(target) and target.is_inside_tree() and target.health != null and target.health.is_alive()


func _scatter(delta: float) -> void:
	_since += delta
	_set_on(_body, "gone", _since / 0.3)
	_strokes.visible = false
	if _since > 0.3:
		queue_free()


static func wing_mesh() -> ArrayMesh:
	if _wing == null:
		var p := PackedVector2Array()
		for x: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			for y: float in [0.0, 1.0]:
				p.append(Vector2(x, y))
		var idx := PackedInt32Array()
		for i in 4:
			var v := i * 2
			idx.append_array(PackedInt32Array([v, v + 2, v + 3, v, v + 3, v + 1]))
		_wing = _commit(p, p, PackedColorArray(), idx)
	return _wing


static func petal_mesh() -> ArrayMesh:
	if _petal == null:
		var p := PackedVector2Array()
		var c := PackedColorArray()
		var idx := PackedInt32Array()
		var rng := RandomNumberGenerator.new()  # 한 번만 만드는 그물이라 제 난수 줄로 (몇 번째 판이든 VfxRng 차례가 같게)
		rng.seed = 28
		for i in 58:
			var col := Color(rng.randf(), rng.randf_range(0.05, 1.0), rng.randf(), rng.randf())
			for at: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				p.append(at)
				c.append(col)
			idx.append_array(PackedInt32Array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3]))
		_petal = _commit(p, p, c, idx)
	return _petal


## 획 묶음: 자리마다 바깥으로 휘었다가 top(기준 at)에서 만난다. 자리가 없으면 null.
static func rise_mesh(from: Array, at: Vector2, top: Vector2) -> ArrayMesh:
	const STEPS := 14
	var p := PackedVector2Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var idx := PackedInt32Array()
	for i in from.size():
		var a: Vector2 = from[i] - at
		var side := 1.0 if a.x >= 0.0 else -1.0
		var mid := a.lerp(top, 0.45) + Vector2(side * VfxRng.range_f(46.0, 104.0), VfxRng.range_f(-20.0, 26.0))
		var col := Color(0.007 * i, VfxRng.f(), 0.0, 1.0)
		var half := VfxRng.range_f(4.0, 7.5)
		for k in STEPS + 1:
			var s := float(k) / STEPS
			var q := a.lerp(mid, s).lerp(mid.lerp(top, s), s)
			var way := (mid - a).lerp(top - mid, s).normalized()
			var w := half * sin(PI * clampf(s * 0.92 + 0.08, 0.0, 1.0))
			for e: float in [-1.0, 1.0]:
				p.append(q + way.orthogonal() * e * maxf(w, 0.6))
				u.append(Vector2(s, e))
				c.append(col)
			if k > 0:
				var v := p.size() - 4
				idx.append_array(PackedInt32Array([v, v + 1, v + 3, v, v + 3, v + 2]))
	return _commit(p, u, c, idx) if p.size() > 0 else null


static func _commit(p: PackedVector2Array, u: PackedVector2Array, c: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = p
	arr[Mesh.ARRAY_TEX_UV] = u
	if not c.is_empty():
		arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.custom_aabb = AABB(Vector3(-700, -700, -1), Vector3(1400, 1400, 2))
	return m
