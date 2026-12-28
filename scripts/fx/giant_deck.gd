class_name GiantDeck
extends Node2D
## 고정 거대형 뱃전 그림 (FixedGiantData.deck·deck_low·hook, 명량 구루시마 — Codex 원화 12-08): 우두머리 몸 뒤에 기함 뱃전을 깔고,
## 뱃전이 낮아지면(FixedGiant.sink_k) 낮아진 뱃전 그림으로 겹쳐 바꾸며 내려앉는다. 갈고리(PULL) 공격 때는 쇠갈고리가 줄 끝으로 날아간다.
## 뱃전 둘 (겹칠 때만 둘 다) + 포 (포격 예고 동안만) + 갈고리 (그 공격 동안만).
## 그리는 층: 무대(Arena)의 바닥 소품 바로 위 (가림 층 앞) — 우두머리 몸 노드에 두면 그보다 앞 순서로 깔리는
## 우두머리 표시(BossMark 채움)·몸 아래 기술 그림(Feedback.decals)·부하가 뱃전에 덮였다 (12-14 사용자: 갑판 위에서 기술이 안 보임).
## 무대가 없으면(시험) 예전처럼 우두머리 몸 뒤.

var giant: FixedGiant
var _high: Sprite2D
var _low: Sprite2D
var _low_a: float = 0.0
var _hook: Sprite2D
var _cannons: Array[Sprite2D] = []
## 무대 바닥 층에 깔렸나 (자리를 우두머리 전장 좌표에서 따라감).
var on_floor: bool = false


static func attach(g: FixedGiant) -> GiantDeck:
	var d := g.data
	if (d.deck == null and d.deck_low == null) or g.boss == null:
		return null
	var n := GiantDeck.new()
	n.name = "GiantDeck"
	n.giant = g
	n.position = d.deck_offset
	n._high = n._sprite(d.deck, d.deck_scale)
	n._low = n._sprite(d.deck_low if d.deck_low else d.deck, d.deck_scale)
	if d.deck_floor and d.deck:  # 난간 앞 = 갑판 (영웅이 서는 자리, 36)
		n._high.material = d.deck_floor.material(d.deck, false)
		n._low.material = d.deck_floor.material(d.deck, true)
	n._show(n._low, 0.0)
	if d.deck_low_front:  # 움직이는 거인 진흙 (오이당 12-14): 몸 앞, 땅 자리에 그대로 — 몸만 내려앉아 발·배가 진흙에 묻혀 보인다
		n.remove_child(n._low)
		g.boss.add_child(n._low)
		n._low.z_index = 1
		n._low.position = d.deck_offset
		n._low.scale = Vector2(d.deck_scale, d.deck_scale * d.deck_low_squash)
	for at in d.cannon_ports if d.cannon else PackedVector2Array():
		var c := n._sprite(d.cannon, d.cannon_scale)
		c.position = at * d.deck_scale
		c.visible = false
		n._cannons.append(c)
	if d.hook:
		n._hook = n._sprite(d.hook, d.hook_scale)
		n._hook.visible = false
		n._hook.top_level = true  # 줄 끝 자리는 전장 좌표로
		n._hook.z_index = 1
	var arena := floor_of(g)
	if arena:  # 무대 바닥 층: 지도·소품 위, 무대 장치·표시·기술 그림·적·영웅 아래
		n.on_floor = true
		arena.add_child(n)
		arena.move_child(n, arena.occluders.get_index())
		g.boss.tree_exiting.connect(n.queue_free)
		n.global_position = g.boss.global_position + d.deck_offset
	else:
		n.show_behind_parent = true  # 우두머리 몸 그림 뒤 (바닥 위 — 첫 자식으로 둠)
		g.boss.add_child(n)
		g.boss.move_child(n, 0)  # 몸 그림(스프라이트)보다 먼저 그린다
	return n


## 뱃전을 깔 무대 (생성기와 같은 부모의 Arena, 가림 층이 있을 때만). 없으면 null.
static func floor_of(g: FixedGiant) -> Arena:
	var sp := MetaRef.valid(g.spawner) as Node  # 담아 둔 생성기는 풀렸을 수 있다 (출시 엔진 as = SIGSEGV, test_freed_cast)
	var main := sp.get_parent() if sp else null
	var arena := main.get_node_or_null(^"Arena") as Arena if main else null
	return arena if arena and is_instance_valid(arena.occluders) else null


func _sprite(t: Texture2D, s: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = t
	sp.scale = Vector2.ONE * s
	add_child(sp)
	return sp


## 뱃전 한 장의 짙기. 갑판으로 잇는 뱃전은 난간만 바뀐다: 높은 난간이 갑판 뒤로 가라앉으며 옅어지고 낮은 난간이 위에 나타난다
## (널은 그동안 비쳐 보이지 않는다).
func _show(sp: Sprite2D, a: float) -> void:
	var m := sp.material as ShaderMaterial
	if m == null:
		sp.modulate.a = a
		return
	sp.visible = a > 0.0
	m.set_shader_parameter("show", a)
	if sp == _low:
		m.set_shader_parameter("wood_show", a)
	else:
		m.set_shader_parameter("drop", giant.data.deck_floor.drop * (1.0 - a))


func _process(_delta: float) -> void:
	if giant == null or not is_instance_valid(giant.boss):
		return
	var k := giant.sink_k
	var low_a := clampf(k, 0.0, 1.0)
	if not is_equal_approx(_low_a, low_a):
		_low_a = low_a
		_show(_low, low_a)
		_show(_high, 1.0 - low_a)
	if giant.data.deck_floor:
		_leave(BossFall.on(giant.boss))
	var floats := giant.data.deck_floor == null  # 갑판으로 이은 뱃전은 난간만 내려간다: 영웅이 선 널은 그대로
	var at := giant.data.deck_offset + Vector2(0.0, giant.data.sink_px * k if floats else 0.0)
	if on_floor:  # 무대 좌표 (무대 노드는 원점이지만 혹시 옮겨도)
		at += giant.boss.global_position - (get_parent() as Node2D).global_position
	if not position.is_equal_approx(at):
		position = at
	if _hook:
		_tick_hook()
	if not _cannons.is_empty():
		var a := giant.boss.attack
		var fire := a != null and a.data != null and a.state == EnemyAttack.State.WINDUP \
			and giant.data.open_after.has(String(a.data.resource_name))
		for c in _cannons:
			if c.visible != fire:
				c.visible = fire


## 대장이 쓰러져 몸이 사라질 때 뱃전도 물러나 기함 계단이 드러난다 (전에는 몸 노드가 지워지는 순간 한 번에 사라졌다).
func _leave(f: BossFall) -> void:
	var k := f.after_rest(giant.data.deck_floor.leave_time) if f else 0.0
	if k <= 0.0:
		return
	for sp: Sprite2D in [_high, _low]:
		var m := sp.material as ShaderMaterial
		if m and sp.visible:
			giant.data.deck_floor.leave(m, sp == _low, k, giant.data.deck_floor.drop * _low_a if sp == _high else 0.0)


## 갈고리 공격: 예고 동안은 우두머리 손에서 겨눈 쪽으로 흔들고, 친 뒤 회복 동안은 줄 끝에 박혔다 사라진다.
func _tick_hook() -> void:
	var a := giant.boss.attack
	var on := a != null and a.data != null and a.data.kind == EnemyAttackData.Kind.PULL \
		and a.state != EnemyAttack.State.READY and not giant.part_broken  # 부서진 팔은 그리지 않음
	if _hook.visible != on:
		_hook.visible = on
	if not on:
		return
	if a.state == EnemyAttack.State.WINDUP:  # 손에서 겨눈 쪽으로 흔듦
		_hook.global_position = giant.boss.global_position + a.aim_dir * giant.boss.body_radius * giant.boss.size_mult
	else:  # 줄 끝에 박혔다 끌려옴
		_hook.global_position = a.aim_origin + a.aim_dir * a.data.length * (1.0 - a.recover_ratio() * 0.5)
	_hook.rotation = a.aim_dir.angle() - PI * 0.25  # 그림은 왼쪽 위에서 오른쪽 아래로 (45도)
