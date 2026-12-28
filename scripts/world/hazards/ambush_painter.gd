extends SetPiecePainter
## 4군 숲 매복 (33, AmbushSceneData): 나오기 직전 화면 아래 가장자리 나뭇잎이 먼저 흔들리고, 세 무리가 시차로 위로 달려 나와 엇갈려 지나간다.
## 군사 한 명씩 달리는 칸·크기·빠르기·간격이 다르고 발마다 눈이 튄다. 그리기: 군사 한 번(SetPieceCrowd), 눈·잎 따로 한 번씩.

var d: AmbushSceneData
var _crowd: SetPieceCrowd
var _snow := SetPieceBatch.new()
var _leaf := SetPieceBatch.new()
var _out := PackedInt32Array()  ## 이미 흔든 무리 (shake 한 번씩)


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as AmbushSceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)


func begin() -> void:
	super()
	_out.clear()


func paint(_part: int) -> void:
	var u: float = show.u
	var v := view()
	var g_n := sweep().strokes.size()
	if _out.size() != g_n:
		_out.resize(g_n)
		_out.fill(0)
	_leaves(u, v)
	_snow.open()
	_crowd.open()
	for i in mini(d.crowd.count, AmbushPlan.total(d)):
		var s := sweep().strokes[AmbushPlan.group_of(d, i)]
		if u < s.from_u - 0.05:
			continue
		_shake_once(AmbushPlan.group_of(d, i), u)
		var at := _around_hero(_foot(i, s, u, v), i)
		if at.y < v.position.y - 280.0 or at.y > v.end.y + 260.0 or at.x < v.position.x - 200.0 or at.x > v.end.x + 200.0:
			continue
		var sc: float = _crowd.scale[i]
		if d.shadow:
			show._cv.draw_texture_rect(d.shadow, Rect2(at - d.shadow_size * sc * 0.5 + Vector2(0, 4), d.shadow_size * sc), false, d.shadow_color)
		var cs: Vector2 = _crowd.d.size * sc
		_crowd.quad(_cell(i, s, u), Transform2D(0.0, at), Rect2(-_crowd.d.foot * cs, cs), d.body_tint)
		_puffs(i, s, u, v, sc)
	_snow.flush(show._cv, d.snow_tex)  # 눈은 군사 뒤(발 쪽)에 깔려야 몸을 덮지 않는다
	_crowd.flush(show._cv)


func _foot(i: int, s: SetPieceStroke, u: float, v: Rect2) -> Vector2:
	# 빠르기가 저마다 달라 (±15%) 앞장선 몇이 먼저 튀어 나가고 뒤가 따라붙는다: 군사 몫의 때는 출발부터 제 빠르기만큼 흐른다
	var ue := s.from_u + (u - s.from_u) * _crowd.speed[i]
	var h := AmbushPlan.head(d, s, ue, v.size)
	var slot := AmbushPlan.slot(d, AmbushPlan.index_in_group(d, i))
	var dir := AmbushPlan.dir_of(s, v.size)
	var side := dir.orthogonal()
	var back := slot.y + (_crowd.speed[i] - 1.0) * d.strag * 0.0
	var at := v.position + h + side * slot.x * v.size.x - dir * back * v.size.y + _crowd.shift[i]
	return at


## 영웅 둘레는 비우고: 안에 든 군사는 옆으로 비켜 지나간다 (신라 보병 벽과 같은 방법).
func _around_hero(at: Vector2, i: int) -> Vector2:
	var hero := _hero()
	var dx := at.x - hero.x
	var dist := Vector2(dx * 0.8, (at.y - hero.y) * 0.9).length()
	var inside := dist < d.hero_clear
	var side := dodge_side(i, 1.0 if (dx > 0.0 or (absf(dx) < 1.0 and i % 2 == 0)) else -1.0, inside)
	at.x += dodge_ease(i, Vector2(side * (d.hero_clear - dist) * 1.3 if inside else 0.0, 0.0)).x
	return at


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center()


func _cell(i: int, s: SetPieceStroke, u: float) -> int:
	var ue := s.from_u + (u - s.from_u) * _crowd.speed[i]
	var p := clampf((ue - s.from_u) / maxf(s.to_u - s.from_u, 0.001), 0.0, 1.0 + d.over_run)
	return _crowd.d.first_cell + posmod(floori(_crowd.phase[i] + p * d.cycles * _crowd.d.frames * _crowd.pace[i]), _crowd.d.frames)


## 발 뒤로 눈이 튀어 흩어짐: 조금 앞서 있던 자리에 옅게.
func _puffs(i: int, s: SetPieceStroke, u: float, v: Rect2, sc: float) -> void:
	if d.snow_tex == null:
		return
	for k in d.snow_puffs:
		var lag := 0.05 * (k + 1)
		var p := _foot(i, s, u - lag, v)
		var a := d.snow_color.a * (1.0 - float(k) / float(d.snow_puffs + 1))
		_snow.quad(p + Vector2(0.0, -6.0), Vector2.ONE * d.snow_size * sc * (0.8 + 0.4 * k), float(i * 3 + k), Color(d.snow_color.r, d.snow_color.g, d.snow_color.b, a))


func _shake_once(g: int, u: float) -> void:
	var s := sweep().strokes[g]
	if _out[g] == 0 and u >= s.from_u + 0.15:
		_out[g] = 1
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake, Vector2.UP)


## 무리가 나오기 직전 화면 아래 가장자리 (무리 시작 자리)의 나뭇잎이 먼저 흔들림.
func _leaves(u: float, v: Rect2) -> void:
	if d.leaf_tex == null:
		return
	_leaf.open()
	for g in sweep().strokes.size():
		var s := sweep().strokes[g]
		var t := u - (s.from_u - d.leaf_lead)  # 0 → 흔들림 시작
		if t < 0.0 or t > d.leaf_lead + 0.45:
			continue
		var fade := clampf(t / 0.15, 0.0, 1.0) * clampf((d.leaf_lead + 0.45 - t) / 0.3, 0.0, 1.0)
		var base := v.position + s.at(0.0, v.size)
		base.x = clampf(base.x, v.position.x + v.size.x * (d.leaf_spread * 0.6), v.end.x - v.size.x * (d.leaf_spread * 0.6))
		for k in d.leaf_count:
			var r := float(k) / float(d.leaf_count - 1) - 0.5
			var sway := sin(t * 22.0 + k * 1.9 + g * 2.3) * 0.5
			var at := Vector2(base.x + r * d.leaf_spread * v.size.x, v.end.y - 28.0 - float((k * 7 + g * 3) % 5) * 14.0)
			at += Vector2(sway * 12.0, absf(sway) * -8.0)
			_leaf.quad(at, d.leaf_size * (0.8 + 0.1 * float((k + g) % 4)), -0.7 + float(k % 3) * 0.6 + sway * 0.5, Color(d.leaf_color.r, d.leaf_color.g, d.leaf_color.b, d.leaf_color.a * fade), k % 2 == 0)
	_leaf.flush(show._cv, d.leaf_tex)
