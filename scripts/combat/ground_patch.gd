class_name GroundPatch
extends Node2D
## 적 공격이 남긴 느리게 장판 (GroundPatchData). 영웅이 안에 있고 내닫기 중이 아니면 잠깐씩 느리게 (EnemyAura와 같은 HOLD).

const GROUP := &"ground_patch"

var data: GroundPatchData
var player: Player
var owner_id := 0
## 깐 차례 (상한을 넘으면 가장 작은 것부터 지운다).
var born := 0
static var _count := 0
var _age := 0.0
var _hurt_wait := 0.0
## 독으로 깎은 횟수 (시험·시뮬 보고).
var hurt_ticks := 0


## at에 장판을 깐다. 같은 적이 남긴 장판이 cap개 넘으면 오래된 것부터 지운다.
static func lay(parent: Node, d: GroundPatchData, at: Vector2, p: Player, src: Object) -> GroundPatch:
	var mine: Array[GroundPatch] = []
	for n in parent.get_tree().get_nodes_in_group(GROUP):
		var g := n as GroundPatch
		if g and g.owner_id == src.get_instance_id() and not g.is_queued_for_deletion():
			mine.append(g)
	mine.sort_custom(func(x: GroundPatch, y: GroundPatch) -> bool: return x.born < y.born)  # 나무 순서가 아니라 깐 순서 (move_child로 앞에 넣으므로)
	while mine.size() >= maxi(d.cap, 1):
		mine.pop_front().queue_free()
	_count += 1
	var g := GroundPatch.new()
	g.born = _count
	g.data = d
	g.player = p
	g.owner_id = src.get_instance_id()
	parent.add_child(g)
	parent.move_child(g, 0)  # 몸 아래: 같은 z에서 먼저 그린다 (z -1이면 전장 바닥 Arena 밑에 깔려 안 보인다)
	g.global_position = at
	g.add_to_group(GROUP)
	if d.flame_piece and d.flame_stroke:
		g._light()
	return g


## 획 자리 (순수, 시험용): [{a, aim, len}] — 원의 가로 현을 번갈아 오가며, 두 끝이 원 안.
static func rows(radius: float, spec: PackedVector2Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in spec.size():
		var y := spec[i].x * radius
		var half := sqrt(maxf(radius * radius - y * y, 1.0))
		var side := 1.0 if i % 2 == 0 else -1.0
		out.append({"a": Vector2(-half * side, y), "aim": Vector2(side, 0.0), "len": half * 2.0 * spec[i].y})
	return out


## 불길 획을 깐다 (겉모습만): 장판이 사라질 때까지 머물고 마른다.
func _light() -> void:
	var s := data.flame_stroke.duplicate() as ElementStrokeData
	s.hold = maxf(data.duration - data.flame_delay - s.draw_on - s.dry, 0.0)
	for r in rows(data.radius, data.flame_rows):
		var turn := deg_to_rad(VfxRng.range_f(-data.flame_turn, data.flame_turn))
		var fx := ElementStrokeFx.band(self, s, global_position + (r["a"] as Vector2).rotated(turn), (r["aim"] as Vector2).rotated(turn), r["len"],
			data.radius * data.flame_width)
		if fx == null:
			continue
		fx.twist_amp = data.radius * data.flame_bend * (r["aim"] as Vector2).x
		fx.delay = data.flame_delay
		BandMarkFx.dress(fx, data.flame_piece)
		(fx.material as ShaderMaterial).set_shader_parameter("boil", data.flame_boil)
		(fx.material as ShaderMaterial).set_shader_parameter("step_fps", 9.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= data.duration:
		queue_free()
		return
	_hurt_wait = maxf(_hurt_wait - delta, 0.0)
	if is_instance_valid(player) and not player.is_dashing() and player.global_position.distance_to(global_position) <= data.radius:
		player.slow_for(EnemyAura.HOLD, data.slow_mult)
		if data.hurt_frac > 0.0 and _hurt_wait <= 0.0 and not player.is_dead() and not player.is_invulnerable():
			_hurt_wait = data.hurt_every
			hurt_ticks += 1
			player.hit_log.note(&"poison")
			PlayerHurt.light(player, maxi(roundi(player.health.max * data.hurt_frac), 1), &"poison")  # 풀불 화상처럼 무적·밀쳐내기 없이 알림만 (16.1)
	queue_redraw()


func _draw() -> void:
	if data.flame_piece:
		return
	var k := clampf((data.duration - _age) / maxf(data.fade, 0.001), 0.0, 1.0)
	var st := InkUiStyle.default()
	InkPaint.wash(self, Vector2.ZERO, data.radius, Color(data.color, data.alpha * k * st.wash_alpha_mult))
	InkPaint.ring(self, Vector2.ZERO, data.radius, Color(data.color, data.alpha * 2.0 * k * st.ring_alpha_mult))
