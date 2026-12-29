extends SetPiecePainter
## 초충도 나비 떼 그리기 (33): 자리는 ButterflyFlock, 그리기는 SetPieceCrowd (층마다 한 번).
## 그림자·먹 번짐과 영웅·중장·대장 둘레, 붉은 예고 위의 나비는 몸 아래 층, 나머지는 위 층. 예고 위에서는 작아진다 (SetPieceReds). 쓰러진 벌레 자리에는 나비가 지나간 쪽으로 붓 획이 튄다.

const BODY_CLEAR := 95.0
const LOOK_TURNS := 4  # 적을 비킬 거리는 나비마다 네 번에 한 번 다시 잰다 (S20)
const MID := Vector2(0, -45)  # 발에서 졸병 몸 가운데까지

var d: ButterflySceneData
var flock: ButterflyFlock
var _crowd: SetPieceCrowd
var _pose: Array[Transform2D] = []
var _under := PackedByteArray()
var _small := PackedFloat32Array()  # 붉은 예고 위에서 줄어드는 몫
var _push := PackedVector2Array()  # 적을 비켜 난 거리
var _want := PackedVector2Array()
var _look := 0
var _posed_at := INF
var _foes: Dictionary = {}  # 졸병 instance id → 마지막 자리
var _ink: Array = []  # [자리, 튄 때, 나비가 지나간 쪽]


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as ButterflySceneData
	flock = ButterflyFlock.new(d)
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_pose.resize(d.crowd.count)
	_under.resize(d.crowd.count)
	_small.resize(d.crowd.count)
	_push.resize(d.crowd.count)
	_want.resize(d.crowd.count)


func begin() -> void:
	super()
	_posed_at = INF
	_push.fill(Vector2.ZERO)
	_want.fill(Vector2.ZERO)
	_foes.clear()
	_ink.clear()


func paint(part: int) -> void:
	if show.u >= maxf(d.fade.y, 0.05 + d.ink_life):  # 다 사라졌다
		return
	reds.look()
	_place()
	if part != AllyShow.Part.FIRE:
		_blots()
		_flush(true, true)
		_flush(false, true)
	if reds.tops(part):
		_flush(false, false)


## 이 때의 자리를 한 번만 잰다 (층마다 부른다).
func _place() -> void:
	var u: float = show.u
	if _posed_at == u:
		return
	var ease := 1.0 - exp(-clampf(u - _posed_at, 0.0, 0.1) * 12.0) if _posed_at != INF else 0.0
	_posed_at = u
	_look += 1
	var v := view()
	_watch(u, v)
	var mids := PackedVector2Array()
	for id: int in _foes:
		mids.append(_foes[id] + MID)
	var bodies := leads()
	var s := sweep().strokes[0]
	var hero: Node2D = show.ev.host.player if show.ev.host else null
	for i in d.crowd.count:
		var p := flock.pose(i, u, s, v.size)
		p.origin = p.origin + v.position
		if flock.dodges(i):
			if (i + _look) % LOOK_TURNS == 0:
				_want[i] = ButterflyFlock.aside(p.origin, mids, d.foe_room, d.foe_push)
			_push[i] = _push[i].lerp(_want[i], ease)
			p.origin += _push[i]
		if hero:  # 날개 끝까지 비도록 제 폭의 절반을 더한다
			p.origin = ButterflyFlock.around(p.origin, hero.global_position, d.hero_room + flock.width[i] * 0.5)
		_pose[i] = p
		_small[i] = reds.squat(i, p.origin, flock.width[i] * 0.5)
		_under[i] = 1 if reds.is_low(i) or near_lead(p.origin, bodies, BODY_CLEAR) else 0


## 화면 안 졸병이 쓰러지면 그 자리에 붓 획 하나.
func _watch(u: float, v: Rect2) -> void:
	var now := {}
	for n in show.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e and e.data and not e.data.is_boss and not CommanderBrain.is_commander(e) and e.health and e.health.is_alive():
			now[e.get_instance_id()] = e.global_position
	if u <= 0.05:
		for id: int in _foes:
			if not now.has(id) and v.has_point(_foes[id]):
				_ink.append([_foes[id], u, _along(_foes[id] - v.position, v.size)])
	_foes = now


## 화면 자리 p 곁을 지나는 떼의 길이 향한 쪽.
func _along(p: Vector2, size: Vector2) -> Vector2:
	var c := sweep().strokes[0].curve(size)
	var off := c.get_closest_offset(p)
	return (c.sample_baked(off + 20.0) - c.sample_baked(off - 20.0)).normalized()


## 쓰러진 자리마다 나비가 지나간 쪽으로 튀는 붓 획 하나: 확 뻗고, 떠난 쪽부터 마른다 (모두 모아 그리기 한 번).
func _blots() -> void:
	if d.ink_tex == null or _ink.is_empty():
		return
	var brush := SaBrushBatch.new()
	for k in _ink.size():
		var t: float = (show.u - _ink[k][1]) / d.ink_life
		if t < 0.0 or t >= 1.0:
			continue
		var g := fposmod(k * 0.618034, 1.0)
		var way: Vector2 = _ink[k][2].rotated((g - 0.5) * 0.9) * d.ink_size.x * (0.75 + 0.5 * g)
		var at: Vector2 = _ink[k][0] + MID * 0.5
		brush.gone = clampf((t - 0.3) / 0.7, 0.0, 1.0)
		brush.ribbon(SaBrushBatch.arc(at - way * 0.4, at + way * 0.6, (g - 0.5) * 0.5, 8), d.ink_size.y * (0.8 + 0.4 * fposmod(k * 0.754878, 1.0)) * (1.0 if k % 2 == 0 else -1.0), d.ink_colors[k % d.ink_colors.size()], 0.0, clampf(t / 0.16, 0.0, 1.0))
	brush.flush(show._cv, d.ink_tex)
	show.stamps += 1


## 나비를 한 묶음으로: shadow = 바닥 그림자 모두, 아니면 under 층에 드는 나비만.
func _flush(shadow: bool, under: bool) -> void:
	var u: float = show.u
	var a := 1.0 - smoothstep(d.fade.x, d.fade.y, u)
	if a <= 0.0:
		return
	var box := view().grow(d.big.y)
	var col := Color(d.shadow_color, d.shadow_color.a * a)
	var mid := d.body_part
	_crowd.open()
	for i in flock.order:
		var p := _pose[i]
		if not box.has_point(p.origin) or (not shadow and (_under[i] == 1) != under):
			continue
		if shadow:
			p.origin.y += d.shadow_drop
		var wing := flock.wings(i, u)
		var w: float = flock.width[i] * _small[i]
		var h: float = w * d.crowd.size.y / d.crowd.size.x
		var top := -h * d.crowd.foot.y
		var hue := d.tones[flock.kind[i]]
		for side: float in [-1.0, 1.0]:  # 몸 축에서 접히는 날개 한 쪽씩
			var f := wing.x if side < 0.0 else wing.y
			var fold := p * Transform2D(Vector2(f, d.lift * (1.0 - f) * side), Vector2(0, 1), Vector2.ZERO)
			var lit: float = flock.light[i] * (1.0 - d.fold_shade * (1.0 - f))
			_crowd.quad(flock.kind[i], fold, Rect2(-w * 0.5 if side < 0.0 else 0.0, top, w * 0.5, h), col if shadow else Color(hue.r * lit, hue.g * lit, hue.b * lit, a), Rect2(0.0 if side < 0.0 else 0.5, 0, 0.5, 1))
		if not shadow:  # 몸통은 접히지 않는다
			_crowd.quad(flock.kind[i], p, Rect2(-w * mid * 0.5, top, w * mid, h), Color(hue, a), Rect2(0.5 - mid * 0.5, 0, mid, 1))
	show.stamps += _crowd.flush(show._cv)
