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
var floor_art: PatchFloor.Spot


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
	if d.pool:
		FirePool.join(g)
	elif d.flame:
		FlowFlames.light(g, d.flame, d.radius, d.duration)
	elif d.look:
		g.floor_art = PatchFloor.join(parent, g, d.look, d.radius)
	return g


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
	if floor_art:
		PatchFloor.tick(floor_art, global_position, _age, data.duration - _age, data.fade, MetaRef.valid(player) as Player)  # 지워진 영웅은 null로 (형 검사에서 오류)
	elif data.pool == null:
		queue_redraw()


func _draw() -> void:
	if data.flame or data.look or data.pool:
		return
	var k := clampf((data.duration - _age) / maxf(data.fade, 0.001), 0.0, 1.0)
	var st := InkUiStyle.default()
	InkPaint.wash(self, Vector2.ZERO, data.radius, Color(data.color, data.alpha * k * st.wash_alpha_mult))
	InkPaint.ring(self, Vector2.ZERO, data.radius, Color(data.color, data.alpha * 2.0 * k * st.ring_alpha_mult))
