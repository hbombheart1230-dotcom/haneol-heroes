class_name EnemyBars
extends Node2D
## 적 머리 위 체력 막대 (설정 "적 체력"). 다친 적만, 보스는 빼고 (보스는 HUD 위쪽 막대).
## 중장은 다치기 전부터 저마다 길고 굵은 막대 (사용자 12-24 "중장 셋이 뭉뚱그려져 타게팅이 어렵네"): 여럿이면 겨눈 것만 밝은 금빛 테,
## 나머지는 옅게. 이름표가 서로 겹치면 겨눈 것의 이름만 또렷하게 (EnemyNameTag가 읽는 DIM).
## 적 스크립트를 건드리지 않고 한 노드에서 모두 그린다.

@export var width: float = 64.0

const PAD := 3.0
## 중장 막대: 정예 막대의 몇 배 (길이, 굵기).
const MID := Vector2(1.8, 1.45)
## 여럿일 때 겨누지 않은 중장: 막대·겹친 이름의 진하기.
const FADED := 0.7
const NAME_FADED := 0.3
const RIM := Color(1.0, 0.86, 0.42)
## 막대 아랫변과 그림 머리 사이 (px), 그림 칸 위 끝 → 진짜 머리 (3D 그림 칸은 머리 위가 비어 있다).
const HEAD_GAP := 4.0
const HEAD_K := 0.76
## 화면 위 이 몫은 HUD (체력 띠·물결 줄): 이름이 그 아래에 남게. 이름 줄 높이와 겹친 막대 사이 (px).
const HUD_FRAC := 0.132
const NAME_ROOM := 40.0
const STEP := 12.0
## 적에게 다는 표: 이름표 진하기 (없으면 1).
const DIM := &"name_dim"

var _aimed: Enemy
var _mids: Array[Enemy] = []

## 겹(밑칠·바탕·찬 획)마다 그림 한 장이라 모아서 한 번씩: 막대마다 세 번이던 그리기 호출이 통틀어 세 번 (적이 많을 때 끊김).
var _batch := InkBatch.new()


func _ready() -> void:
	z_index = 5


func _process(_delta: float) -> void:
	queue_redraw()


## 그릴 막대들: [위치, 비율, 정예인지, 중장인지, 겨눈 중장인지].
func bars() -> Array:
	var out: Array = []
	_mids.clear()
	if not GameSettings.enemy_hp_bars or not is_inside_tree():
		_drop_seats()
		return out
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
			continue
		if e.data and (e.data.is_boss or e.data.hide_hp_bar):  # 화면 위 띠가 있다 / 지형처럼 읽히는 것 (목책)
			continue
		var r := float(e.health.current) / maxf(float(e.health.max), 1.0)
		var mid := BossBarOwner.is_mid(e)
		if mid and not EnemyLeap.is_hidden(e):
			_mids.append(e)
		if r >= 1.0 and not mid:
			continue
		if mid and EnemyLeap.is_hidden(e):
			continue
		out.append([e.global_position, r, e.data != null and e.data.is_elite, mid, e])
	_aim()
	for b: Array in out:
		b[0] += Vector2(0, EnemyNameTag.base_y(b[4]))
		b[4] = is_same(b[4], _aimed)
	return out


## 중장들의 막대·이름 자리: 그림 머리 위, 화면 위 칸(HUD) 아래. 뭉쳐서 막대가 겹치면 층층이 — 겨눈 것이 맨 위 (이름이 남의 막대에 안 가림).
## 위로 쌓을 자리가 없으면 겨눈 것부터 아래로 쌓는다.
func _seat_all() -> void:
	var h := InkUiStyle.default().enemy_bar_height * MID.y
	var w := width * 1.4 * MID.x
	var vp := get_viewport()
	var ct := vp.get_canvas_transform() if vp else Transform2D.IDENTITY
	var top := ((vp.get_visible_rect().size.y * HUD_FRAC if vp else 0.0) - ct.origin.y) / maxf(ct.get_scale().y, 0.01) + NAME_ROOM  # 이름까지 위 칸 아래로
	var order := _mids.duplicate()
	order.sort_custom(func(x: Enemy, y: Enemy) -> bool:
		return is_same(y, _aimed) if (is_same(x, _aimed) or is_same(y, _aimed)) else x.global_position.y > y.global_position.y)
	var at := _stack(order, Vector2(w, h), top, -1.0)
	if at.values().min() < top - 0.5:
		order.reverse()
		at = _stack(order, Vector2(w, h), top, 1.0)
	for e: Enemy in at:
		var y: float = at[e] - e.global_position.y
		if absf(float(e.get_meta(EnemyNameTag.TAG_Y, INF)) - y) > 5.0:
			e.set_meta(EnemyNameTag.TAG_Y, y)
			e.queue_redraw()


## order 차례로 놓고, 앞에 놓은 것과 겹치면 dir쪽(-1 위, 1 아래)으로 비킨다. 적 → 막대 윗변 (월드 y).
static func _stack(order: Array, bar: Vector2, top: float, dir: float) -> Dictionary:
	var out := {}
	var used: Array[Rect2] = []
	for e: Enemy in order:
		var y := maxf(e.global_position.y + GuardIcon.head_top(e, GuardIconData.get_default()) * HEAD_K - bar.y - HEAD_GAP, top)
		var r := Rect2(Vector2(e.global_position.x - bar.x * 0.5, y), bar).grow(STEP * 0.5)
		for k in used.size():
			for u in used:
				if r.intersects(u):
					r.position.y = u.position.y - r.size.y - 0.5 if dir < 0.0 else u.end.y + 0.5
		used.append(r)
		out[e] = r.position.y + STEP * 0.5
	return out


## 겨눈 중장과, 이름표가 겹칠 때 누구의 이름을 옅게 할지.
func _aim() -> void:
	if _mids.is_empty():
		_aimed = null
		return
	var p := MetaRef.valid(_mids[0].target) as Player
	_aimed = BossBarOwner.mid(_mids, BossBarOwner.struck_by(p) if p else null, _aimed if is_instance_valid(_aimed) else null,
		p.global_position if p else Vector2.ZERO)
	_seat_all()
	for e in _mids:
		var dim := 1.0
		if e != _aimed:
			for o in _mids:
				if o != e and EnemyNameTag.rect(e).grow(6.0).intersects(EnemyNameTag.rect(o)):
					dim = NAME_FADED
					break
		if float(e.get_meta(DIM, 1.0)) != dim:
			e.set_meta(DIM, dim)


func _draw() -> void:
	var st := InkUiStyle.default()
	var list := bars()
	if list.is_empty():
		return
	var rects: Array[Rect2] = []
	var many := _mids.size() > 1
	for b in list:
		var w := width * (1.4 if b[2] else 1.0) * (MID.x if b[3] else 1.0)
		rects.append(Rect2(b[0] - Vector2(w * 0.5, 0), Vector2(w, st.enemy_bar_height * (MID.y if b[3] else 1.0))))
	# InkPaint.bar와 같은 크기·색·차례 (밑칠 → 바탕 → 찬 획)
	if st.bar_under.a > 0.0:
		for i in rects.size():
			var r := rects[i]
			_add(r.grow_individual(PAD * InkPaint.UNDER_GROW, PAD * 1.6, PAD * InkPaint.UNDER_GROW, PAD * 1.6), st.bar_under)
			if many and list[i][4]:  # 겨눈 중장: 바탕 획 밖으로 도는 밝은 금빛 (같은 밑칠 묶음, 그리기 수 그대로)
				for k in 2:
					_add(r.grow_individual(PAD * 3.6, PAD * 2.8, PAD * 3.6, PAD * 2.8), RIM)
		_batch.flush(self, InkPaint.WASH_RECT)
	for i in rects.size():
		var r := rects[i]
		_add(r.grow_individual(PAD * 2.0, PAD, PAD * 2.0, PAD), Color(st.bar_back, 1.0) if list[i][3] else st.bar_back)
	_batch.flush(self, InkPaint.BAR_BACK)
	for i in rects.size():
		var ratio := clampf(list[i][1], 0.0, 1.0)
		if ratio > 0.0:
			var r := rects[i]
			_add(Rect2(r.position, Vector2(maxf(r.size.x * ratio, r.size.y * 0.8), r.size.y)), _faded(st.elite_fill if list[i][2] else st.enemy_fill, _fade(list[i], many)))
	_batch.flush(self, InkPaint.BAR_FILL)
	for e in _mids:  # 중장 이름은 여기서 (적 몸 그림 위로): 겨눈 것을 맨 나중에
		if e != _aimed:
			EnemyNameTag.draw_name(self, e, e.global_position, float(e.get_meta(DIM, 1.0)))
	if _aimed and _mids.has(_aimed):
		EnemyNameTag.draw_name(self, _aimed, _aimed.global_position, 1.0)


## 막대를 끈 설정: 이름은 다시 적이 스스로 그린다.
func _drop_seats() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		if n is Enemy and n.has_meta(EnemyNameTag.TAG_Y):
			n.remove_meta(EnemyNameTag.TAG_Y)
			(n as Enemy).queue_redraw()


static func _fade(b: Array, many: bool) -> float:
	return FADED if many and b[3] and not b[4] else 1.0


static func _faded(c: Color, a: float) -> Color:
	return Color(c, c.a * a)


func _add(r: Rect2, color: Color) -> void:
	_batch.tex_quad(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([color, color, color, color]),
		PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))
