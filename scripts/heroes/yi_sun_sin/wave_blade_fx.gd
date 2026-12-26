class_name WaveBladeFx
extends Node2D
## 물결을 타고 나가는 큰 초승달 하나 (32, WaveBladeData): 칼바람과 같은 파도 붓 한 획(YiArcStroke)이 길을 미끄러진다. 더하는 층은 없다
## (물보라·부서지는 조각은 뺐다, 사용자 12-26 "무작정 뭘 더 추가한다고 멋있는게 아니다"). 날이 몸에 닿는 틀에 맞는다 (적마다 한 번).

var ctx: SkillContext
var d: WaveBladeData
var dir := Vector2.RIGHT
var damage := 0
var last := false
var across := 100.0
var length := 340.0
## 물결 끝: 여기 맺혀 있다 떨어져 나간다.
var lift := 0.0
## 맞힌 수를 세는 곳 (초승달은 먼저 사라진다).
var run: SkillRun
## 길 끝에 닿았다 (더 치지 않는다).
var done := false
var _t := 0.0
var _seen := {}
var _touched := false  # 첫 닿음 (묵직한 멈춤은 초승달마다 한 번)
var _blade: Node2D
var _at0 := Vector2.ZERO  # 물결 끝에 맺힌 자리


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
	_blade = _cut(global_position + dir * lift, true)  # 셋 다 같은 쪽: 반대로 그으면 물결 그림이 뒤집혀 흰 물마루가 안쪽으로 간다
	if _blade:
		_blade.reparent(self)  # 길을 따라 같이 간다
		_blade.z_as_relative = false  # 맺혀 있는 동안은 붓 띠 층(몸 아래), 떨어져 나가면 몸 위 (_step)
		_at0 = _blade.position
	if i == 0:
		_crest()
	_step()


## 파도격과 같은 물결 한 획이 영웅 앞에서 초승달 밑까지 밀려 와, 첫 초승달을 떼어 보내고 꼬리부터 마른다.
func _crest() -> void:
	var tex: Texture2D = ctx.skill.vfx_impact.strip if ctx.skill and ctx.skill.vfx_impact else null
	if tex:
		YiSwingStroke.strip(ctx, tex, global_position - dir * 30.0, global_position + dir * lift, across * d.crest_w, d.crest_time, 0.05, 1.0, d.peel)


## 앞날이 at에 닿는 초승달 한 획. 칼바람과 같은 파도 붓 (YiArcStroke): 맺히는 동안 그어지고, 가는 동안 그대로, 길 끝에서 마른다.
func _cut(at: Vector2, flip: bool) -> Node2D:
	var bend := across * d.bend_k
	var side := dir.orthogonal() * across * 0.5 * (1.0 if flip else -1.0)
	var go := (length - lift) / d.speed
	var b := YiCrescentFx.brush()
	if b.is_empty():  # 붓이 없는 판·시험: 예전 벤 자국 부품
		var c := d.storm.cut.duplicate() as BladeCutData
		c.draw = d.peel
		c.hold = go
		c.dry = d.end_dry
		var old := at - dir * bend * 0.5
		return BladeCutFx.play(ctx.world, c, old - side, old + side, bend, dir)
	var sw := YiArcStroke.timed(b[1], d.peel, d.end_dry).duplicate() as SwingStripData
	sw.hold = go
	sw.swell.y = 1.0  # 가는 동안 가늘어지지 않는다
	var w := bend * d.storm.brush_w * d.thick_k
	var mid := at - dir * (bend + w * sw.width_k) * 0.5  # 길 가운데 줄에서 앞날까지 = 휨의 반 + 굵기의 반
	var wave: Texture2D = ctx.skill.vfx_impact.strip if d.wave_art and ctx.skill and ctx.skill.vfx_impact else null
	var out := YiArcStroke.cut(ctx, wave if wave else b[0], sw, mid - side, mid + side, bend, dir, w, Color.WHITE if wave else d.storm.brush_ink)
	if out:
		out.bow = d.thin
		out.fold = d.fold if wave else 0.0
	return out


## 날이 간 거리 (순수).
func front() -> float:
	return minf(lift + maxf(_t - d.peel, 0.0) * d.speed, length)


## 옆으로 off만큼 비킨 자리의 날은 가운데보다 이만큼 뒤에 있다 (순수, BladeCutFx.edge와 같은 휨).
func lag(off: float) -> float:
	var u := clampf(off / (across * 0.5), -1.0, 1.0)
	return across * d.bend_k * d.storm.cut.bow * u * u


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
				_land()
	if _t >= d.peel + (length - lift) / d.speed + d.end_dry + 0.1:
		queue_free()


func _process(_delta: float) -> void:
	_step()


func _step() -> void:
	if is_instance_valid(_blade):
		_blade.position = _at0 + Vector2(front() - lift, 0.0)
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
			if run:
				run.hits += 1
			_touched = true


## 셋째가 길 끝에 닿았다: 흔들림과 물소리만 (피해는 날이 이미 넣었다).
func _land() -> void:
	ctx.shake(d.end_shake)
	if d.end_sfx != &"" and Feedback.instance:
		Feedback.instance.play(d.end_sfx, 0.0)
