class_name WaveBladeFx
extends Node2D
## 물결을 타고 나가는 큰 초승달 하나 (32, WaveBladeData). 초승달 = 칼바람과 같은 한 획(BladeCutFx)이 길을 미끄러지고, 이 노드는 지나간 자리에
## 갈라지는 흰 물보라를 그린다. 그리기 둘 (날은 몸 위, 물보라는 몸 아래). 날이 몸 가운데에 닿는 틀에 맞는다 (적마다 한 번). 고리·띠 없음.

const SHADER := preload("res://shaders/wave_blade.gdshader")

var ctx: SkillContext
var d: WaveBladeData
var dir := Vector2.RIGHT
var damage := 0
var last := false
var across := 100.0
var length := 340.0
## 물결 끝: 여기 맺혀 있다 떨어져 나간다.
var lift := 0.0
var hits := 0
## 길 끝에 닿았다 (더 치지 않는다).
var done := false
var _t := 0.0
var _seen := {}
var _touched := false  # 첫 닿음 (묵직한 멈춤은 초승달마다 한 번)
var _blade: BladeCutFx


static func launch(p_ctx: SkillContext, p_d: WaveBladeData, from: Vector2, p_dir: Vector2, i: int, dmg: int, is_last: bool) -> WaveBladeFx:
	var fx := WaveBladeFx.new()
	fx.ctx = p_ctx
	fx.d = p_d
	fx.dir = p_dir
	fx.damage = dmg
	fx.last = is_last
	fx.across = p_d.across[i]
	p_ctx.add_to_world(fx, from)
	fx.length = fx._way(from)
	fx.lift = minf(p_d.lift[i], fx.length)
	fx._dress(i)
	return fx


## 길이: 파도격의 길 · 영웅에서 reach · 화면 안, 가운데 가장 짧은 것.
func _way(from: Vector2) -> float:
	var out := d.reach
	var s := ctx.skill as PadoSkill
	if s:
		out = minf(out, s.length)
	var view := get_viewport()
	if view == null:
		return out
	var inv := view.get_canvas_transform().affine_inverse()
	var r := view.get_visible_rect().grow(-d.edge_margin)
	var box := Rect2(inv * r.position, Vector2.ZERO).expand(inv * r.end)
	if box.has_point(from):
		for ax in 2:
			if absf(dir[ax]) > 0.0001:
				out = minf(out, ((box.end[ax] if dir[ax] > 0.0 else box.position[ax]) - from[ax]) / dir[ax])
	return maxf(out, 1.0)


func _dress(i: int) -> void:
	rotation = dir.angle()
	SjBrushMesh.under(self)  # 물보라는 몸 아래, 날만 몸 위로 스친다
	var m := d.cut.palette.material(SHADER)
	m.set_shader_parameter("half_w", across * 0.5)
	m.set_shader_parameter("lag", across * d.bend_k * d.cut.bow)
	for k: String in ["speed", "spray_dry", "spray_open", "spray_a"]:
		m.set_shader_parameter(k, d.get(k))
	material = m
	var c := d.cut.duplicate() as BladeCutData
	c.draw = d.peel  # 맺히는 동안 한 끝에서 다른 끝으로 그어진다
	c.hold = (length - lift) / d.speed
	_blade = _cut(self, c, global_position, i % 2 == 0)
	_blade.z_index = z_index  # 맺혀 있는 동안은 몸 아래, 떨어져 나가면 몸 위 (_step)
	_blade.rotation -= rotation  # 획은 세계 각으로 놓이는데 이 노드가 이미 길 쪽으로 돌아 있다
	if i == 0:
		_crest()
	_step()


## 파도격과 같은 물결 한 획이 영웅 앞에서 초승달 밑까지 밀려 와, 첫 초승달을 떼어 보내고 꼬리부터 마른다.
func _crest() -> void:
	var tex: Texture2D = ctx.skill.vfx_impact.strip if ctx.skill and ctx.skill.vfx_impact else null
	if tex:
		YiSwingStroke.strip(ctx, tex, global_position - dir * 30.0, global_position + dir * lift, across * d.crest_w, d.crest_time, 0.05, 1.0, d.peel)


## 날이 at에 닿는 초승달 한 획, 번갈아 반대 끝에서 긋는다.
func _cut(parent: Node, c: BladeCutData, at: Vector2, flip: bool) -> BladeCutFx:
	var bend := across * d.bend_k
	var side := dir.orthogonal() * across * 0.5 * (1.0 if flip else -1.0)
	var mid := at - dir * bend * 0.5
	var cut := BladeCutFx.play(parent, c, mid - side, mid + side, bend, dir)
	return cut


## 날이 간 거리 (순수).
func front() -> float:
	return minf(lift + maxf(_t - d.peel, 0.0) * d.speed, length)


## 옆으로 off만큼 비킨 자리의 날은 가운데보다 이만큼 뒤에 있다 (순수, BladeCutFx.edge와 같은 휨).
func lag(off: float) -> float:
	var u := clampf(off / (across * 0.5), -1.0, 1.0)
	return across * d.bend_k * d.cut.bow * u * u


func _physics_process(delta: float) -> void:
	_t += delta
	if ctx.player == null or not is_instance_valid(ctx.player):
		queue_free()
		return
	if not done:
		if _t >= d.peel:  # 떨어져 나가는 때부터 벤다
			_strike()
		if _t >= d.peel and front() >= length:
			done = true
			if last:
				_crash()
	if _t >= d.peel + (length - lift) / d.speed + d.spray_dry + 0.1:
		queue_free()


func _process(_delta: float) -> void:
	_step()


func _step() -> void:
	(material as ShaderMaterial).set_shader_parameter("gone", lift + maxf(_t - d.peel, 0.0) * d.speed)
	if is_instance_valid(_blade):
		_blade.position.x = front() - across * d.bend_k * 0.5
		if _t >= d.peel:
			_blade.z_index = d.blade_z


## 지금 날이 이 자리(길 기준)의 몸에 닿았나 (순수). body = 몸 반경의 몫: 졸병은 몸 가운데까지, 큰 대장은 몸 가장자리까지 (눈앞에서 베이는데 안 맞지 않게).
func reaches(off: Vector2, body: float) -> bool:
	return absf(off.y) <= across * 0.5 * d.hit_k + body and off.x >= -d.back - body \
		and off.x - body <= length and off.x - body <= front() - lag(off.y)


func _strike() -> void:
	var near := ctx.enemies_near_segment(global_position - dir * d.back, global_position + dir * length, across * 0.5)
	for en in StrongestFoe.fair(near, global_position):  # 나간 자리에서 340 안, 화면 안의 적만
		var id := en.get_instance_id()
		var off := (en.global_position - global_position).rotated(-dir.angle())
		if _seen.has(id) or not reaches(off, SkillContext.edge_of(en) if CritterSwat.is_boss_tier(en) else 0.0):
			continue
		_seen[id] = true
		var big := CritterSwat.is_boss_tier(en)
		if ctx.hit(en, damage if big else roundi(damage * d.crowd_k), last and not _touched, HitReaction.Power.BIG if last and big else HitReaction.Power.LIGHT):
			hits += 1
			_touched = true


## 셋째: 길 끝에서 초승달이 물방울로 부서진다 (그림·흔들림·소리만, 피해는 날이 이미 넣었다).
func _crash() -> void:
	if is_instance_valid(_blade):
		_blade.queue_free()
	_cut(get_parent(), d.crash, global_position + dir * length, true).z_index = d.blade_z
	ctx.shake(d.crash_shake)
	if d.crash_sfx != &"" and Feedback.instance:
		Feedback.instance.play(d.crash_sfx, 0.0)


func _draw() -> void:
	var h := across * 0.5
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]),
		PackedVector2Array([Vector2(0, -h), Vector2(length, -h), Vector2(length, h), Vector2(0, h)]),
		PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]),
		PackedVector2Array([Vector2(0, -h), Vector2(length, -h), Vector2(length, h), Vector2(0, h)]))
