class_name GrassHide
extends Node2D
## 풀숲 (초충도): 먹 풀포기로 그린 면. 영웅이 들어가 숨으면 잡몹·정예의 겨냥(target)을 들어간 자리의 미끼로 바꾼다
## (공격 중인 적은 그 공격을 끝낸 뒤) — 적 파일은 건드리지 않는다 (target이 영웅이 아니면 공격을 시작하지 않는다).
## 숨은 채로·나온 뒤 잠깐 친 첫 공격은 기습: 맞은 적 피해 알림(Health.damaged)에 덤 피해를 얹고 금빛 글자.
## 수치·그림·소리는 GrassData, 상태 계산은 GrassPlan.

var data: GrassData
var host: StageHazards
var state: GrassPlan.State
## 센 것 (시험·시뮬).
var hides: int = 0
var lost_aims: int = 0
var ambushes: int = 0
var ambush_damage: int = 0

var _decoy: Node2D
var _dimmed := false  # 지금 영웅 몸을 비치게 해 둠
var _fooled: Array[Enemy] = []
var _hooked := {}
var _dealing: bool = false
var _spent_frame: int = -1
## 이 노드의 틀 번호 (시뮬은 한 엔진 틀 안에서 손으로 굴려 Engine 틀 번호가 안 바뀐다).
var _frame: int = 0
var _t: float = 0.0
var _pace := RedrawPace.new()
var _patches: Array[GrassPatchDraw] = []  # 덩이마다 그림 (GrassPatchDraw)
var _stir := PackedInt32Array()  # 지금 흔들리는 덩이 (영웅 곁)


func _init(d: GrassData) -> void:
	data = d
	state = GrassPlan.State.new(d)


func _ready() -> void:
	_decoy = Node2D.new()
	add_child(_decoy)
	for i in data.patches.size():  # 덩이 차례 = 그리는 차례 (겹침 그대로)
		var d := GrassPatchDraw.new()
		d.grass = self
		d.index = i
		add_child(d)
		_patches.append(d)


## 풀릴 때 (무대 장치를 새로 깔 때): 속아 있던 적의 겨냥을 영웅에게 돌린다. 남은 적이 풀린 미끼를 겨눈 채면
## `target as Player`에서 출시 엔진이 죽는다 (2026-12-03 독립 검토: 닿는 길은 못 찾았지만 같은 꼴).
func _exit_tree() -> void:
	var p: Variant = host.player if host else null
	for en in _fooled:
		if is_instance_valid(en) and en.target == _decoy:
			en.target = p if is_instance_valid(p) else null
	_fooled.clear()
	var view := (p as Player).get_node_or_null("PlayerView") as CanvasItem if is_instance_valid(p) else null
	if view and _dimmed:  # 숨은 채 다음 구역으로 가면 풀숲이 없는 곳에서도 비친 몸이 남았다 (37)
		view.modulate.a = 1.0


func report() -> Dictionary:
	return {"grass_hides": hides, "grass_lost_aims": lost_aims, "grass_ambushes": ambushes, "grass_ambush_damage": ambush_damage}


func _physics_process(delta: float) -> void:
	_t += delta
	_frame += 1
	var p := host.player if host else null
	if p == null or not is_instance_valid(p):
		return
	var was_hidden := state.hidden()
	var change := state.step(delta, GrassPlan.inside(data.patches, p.global_position) >= 0)
	if change != 0:
		_play(data.rustle_sfx)
	if state.hidden() and not was_hidden:
		hides += 1
		_decoy.global_position = p.global_position  # 마지막으로 본 자리
	if _spent_frame >= 0 and _frame != _spent_frame:
		_spent_frame = -1
		state.spend()
	for e in host.enemies():
		var en := e as Enemy
		if en and is_instance_valid(en) and not _hooked.has(en.get_instance_id()) and en.health:
			_hooked[en.get_instance_id()] = true
			en.health.damaged.connect(_on_enemy_damaged.bind(en))
		if state.hidden():
			_fool(en, p)
	if not state.hidden():
		_restore(p)
	var view := p.get_node_or_null("PlayerView") as CanvasItem
	if view:
		var flown := p.hinder != null and p.hinder.lift() > 0.0  # 튕겨 떠 있는 몸은 풀 위라 또렷하게 (숨음 셈은 그대로, 33)
		_dimmed = state.hidden() and not flown
		view.modulate.a = data.hidden_alpha if _dimmed else 1.0
	# 풀잎은 영웅이 곁에 있는 덩이만 흔들린다 (초당 20번, 2026-12-03 사용자 '끊김 부르는 배경 움직임은 최소로').
	# 곁에 없는 덩이는 멈춘 그림이라 한 번 그린 그대로 둔다 (덩이마다 노드라 화면이 옮겨 가도 다시 그리지 않는다, 끊김 12-07).
	var stir := stirring(p.global_position)
	if stir != _stir:
		for i in _stir:  # 벗어난 덩이는 멈춘 자세로 한 번 더
			_patches[i].queue_redraw()
		_stir = stir
		_pace.due(delta, stir)
		for i in stir:
			_patches[i].queue_redraw()
	elif not stir.is_empty() and _pace.due(delta, stir):
		for i in stir:
			_patches[i].queue_redraw()


func _fool(en: Enemy, p: Player) -> void:
	if en == null or not is_instance_valid(en) or en.target != p or en.is_in_group(Enemy.BOSS_GROUP):
		return
	if en.global_position.distance_to(p.global_position) <= data.sense_range:
		return
	if en.attack and en.attack.state != EnemyAttack.State.READY:
		return  # 하던 공격은 끝낸다
	en.target = _decoy
	_fooled.append(en)
	lost_aims += 1


func _restore(p: Player) -> void:
	for en in _fooled:
		if is_instance_valid(en) and en.target == _decoy:
			en.target = p
	_fooled.clear()


func _on_enemy_damaged(_ent: Node, _type: int, amount: int, _inc: int, _mul: float, applied: int, en: Enemy) -> void:
	if _dealing or applied <= 0 or not is_instance_valid(en):
		return
	var frame := _frame
	if not state.ambush_ready() and _spent_frame != frame:
		return
	var extra := GrassPlan.ambush_extra(amount, data.ambush_mult)
	if extra > 0 and en.health.is_alive():  # 이미 쓰러졌으면 덤은 없고 기습만 센다
		_dealing = true
		FxLayer.tag_last_number(en.get_instance_id(), en.global_position)
		FxLayer.stack_key = en.get_instance_id()  # 덤 피해는 방금 뜬 숫자에 쌓는다
		en.health.damage(extra)
		FxLayer.stack_key = 0
		_dealing = false
		ambush_damage += extra
	if _spent_frame != frame:  # 같은 틀에 맞은 적은 모두 기습 (한 번 휘두름)
		_spent_frame = frame
		ambushes += 1
		_play(data.ambush_sfx)
		if Feedback.instance and Feedback.instance.fx:
			Feedback.instance.fx.add_label(en.global_position + Vector2(0, -90), data.ambush_word, data.ambush_color)


func _play(kind: StringName) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play(kind, 0.1)


## 덩이 i 그림 (GrassPatchDraw._draw): 덩어리 바탕 + 풀잎. 곁에 영웅이 있으면 흔들린 자세.
func draw_patch(canvas: CanvasItem, batch: InkBatch, i: int) -> void:
	if _blade_from.size() != data.patches.size() + 1:
		_cache_blades()
	var hero := host.player.global_position if host and host.player else Vector2.INF
	var c := Vector2(data.patches[i].x, data.patches[i].y)
	var r := data.patches[i].z
	InkPaint.stain(canvas, c, r, Color(data.grass_color, 0.22), 0.62)  # 덩이 바탕: 먹 번짐 판 (단색 덩어리 대신, 12-20)
	var stir := 1.0 if beside(i, hero) else 0.0  # 곁에 없는 덩이는 멈춤 (예전 0.25: 살랑임)
	var speed := 3.0 + stir * 4.0
	var amp := 10.0 * stir
	for j in range(_blade_from[i], _blade_from[i + 1]):  # 뿌리·높이·색은 미리 계산해 둔 값, 흔들림만 그릴 때
		var k := _blade_k[j]
		var base := _blade_base[j]
		var tip := _blade_tip[j]
		tip.x += sin(_t * speed + k) * amp
		batch.stroke(base, base + tip, 7.0, data.grass_light if k % 3 == 0 else data.grass_color)
	batch.flush(canvas)  # 덩이 하나 한 번에 (InkBatch: 풀잎마다 그리기 호출이던 것)


## 풀잎들 [뿌리, 끝, 색] (읽기만: 종이에 비추는 PaperPicture).
func blades() -> Array:
	if _blade_from.size() != data.patches.size() + 1:
		_cache_blades()
	var out: Array = []
	for j in _blade_base.size():
		out.append([_blade_base[j], _blade_base[j] + _blade_tip[j], data.grass_light if _blade_k[j] % 3 == 0 else data.grass_color])
	return out


## 풀잎마다 뿌리 자리·흔들림 뺀 끝 자리 (덩이 번호·풀잎 번호로만 정해진다; 그릴 때마다 sqrt·sin·cos를 다시 하던 것, 값 그대로).
var _blade_from := PackedInt32Array()
var _blade_k := PackedInt32Array()
var _blade_base := PackedVector2Array()
var _blade_tip := PackedVector2Array()


func _cache_blades() -> void:
	_blade_from = PackedInt32Array([0])
	_blade_k.clear()
	_blade_base.clear()
	_blade_tip.clear()
	for i in data.patches.size():
		var c := Vector2(data.patches[i].x, data.patches[i].y)
		var r := data.patches[i].z
		var n := int(data.blades_per_100 * r / 100.0 * r / 100.0 * 3.0)
		for k in n:
			var a := k * 2.39996 + i
			var d := sqrt(float(k) / n) * r * 0.92
			_blade_k.append(k)
			_blade_base.append(c + Vector2(cos(a) * d, sin(a) * d * 0.62))
			_blade_tip.append(Vector2(sin(k * 3.1) * 8.0, -(38.0 + 22.0 * absf(sin(k * 1.7 + i)))))
		_blade_from.append(_blade_k.size())


## 영웅이 곁에 있는(덩이 반지름 + 30 안) 덩이 번호 모두 (draw_patch의 흔들림과 같은 조건).
func stirring(hero: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in data.patches.size():
		if beside(i, hero):
			out.append(i)
	return out


## 영웅이 덩이 i 곁(반지름 + 30 안)인지: 흔들림(draw_patch)·다시 그리기(stirring)·near_patch가 같은 조건을 쓴다.
func beside(i: int, hero: Vector2) -> bool:
	var pt := data.patches[i]
	return hero.distance_to(Vector2(pt.x, pt.y)) <= pt.z + 30.0


## 영웅이 곁에 있는(덩이 반지름 + 30 안) 덩이 번호, 없으면 -1 (그 덩이만 풀잎이 흔들린다).
func near_patch(hero: Vector2) -> int:
	for i in data.patches.size():
		if beside(i, hero):
			return i
	return -1
