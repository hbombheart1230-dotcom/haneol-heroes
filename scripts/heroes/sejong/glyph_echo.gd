class_name GlyphEcho
extends Node2D
## 정음진 큰 변형 '되울림' (패 v4, 12-24): 글자에 맞은 자리에 조금 뒤 같은 글자의 획이 한 번 더 그어져 다시 친다. 졸병은 세종 반대쪽으로 밀린다.
## 예전 갈래 규칙(BranchRuleEcho)의 박자·자리 규칙 그대로: 한 자리에 하나, 같은 적은 enemy_gap초마다, 기다리는 것은 max_pending개까지.
## 새 그림 없음: 글자는 정음진과 같은 붓 획(SjBand)·같은 크기, 닿는 끝도 도는 글자와 같다 (따로 그리던 호 셋은 뺐다).

const LIFE := 0.45  # 획이 써지고 마르는 시간(초)
const SLOTS := 12

var ctx: SkillContext
var skill: JeongeumSkill
## 이 되울림을 부르는 고리. 대장·중장이 고리를 떨쳐 낸 때를 읽기만 한다 (적으면 고리의 첫 타를 잃는다).
var ring: OrbitGlyphs:
	set(v):
		ring = v
		_timed = v != null
		_born = v.born if v else 0
var pending: Array[Dictionary] = []  # {at, pos}
## 친 수 (시험·기록).
var hits := 0
var _gate := {}  # 적 → 마지막으로 되울린 때
var _band: SjBand
var _slot := 0
var _age := 0.0
var _last := -INF  # 마지막으로 쓴 때
var _left := 0  # 아직 안 친 되울림
var _over := false  # 고리가 끝남: 남은 것만 울리고 지운다
var _timed := false  # 고리가 부른 되울림: 대장·중장은 shake_delay초까지만
var _born := 0
var _seen := {}  # 대장·중장 → 처음 맞은 때 (_age): 고리가 안 건드린 적과, 고리가 끝난 뒤


static func make(p_ctx: SkillContext, s: JeongeumSkill) -> GlyphEcho:
	var g := GlyphEcho.new()
	g.ctx = p_ctx
	g.skill = s
	if s.over_z >= 0:
		g.z_as_relative = false
		g.z_index = s.over_z
	p_ctx.add_to_world(g, Vector2.ZERO)
	return g


## 도는 글자 ch가 en을 쳤다: echo_wait초 뒤 그 자리에서 다시 (피해라 TickDelay로 — 빠른 시뮬에서도 돈다).
func note(en: Enemy, ch: String) -> void:
	var now := EnemyAttack.now_sec()
	pending = pending.filter(func(p: Dictionary) -> bool: return float(p["at"]) > now)
	var id := en.get_instance_id()
	if pending.size() >= skill.echo_max or now - float(_gate.get(id, -INF)) < skill.echo_enemy_gap:
		return
	var at := en.global_position
	for p in pending:
		if float(p["at"]) - now > skill.echo_wait - 0.15 and (p["pos"] as Vector2).distance_to(at) < skill.glyph_hit_radius * 0.8:
			return
	_gate[id] = now
	pending.append({"at": now + skill.echo_wait, "pos": at})
	var gen := CastLife.zone_of(ctx)  # 글자가 맞은 구역: 도는 고리는 영웅을 따라 넘어와 새 구역에서도 되울린다
	for i in skill.echo_hits:
		_left += 1
		TickDelay.after(self, skill.echo_wait * (i + 1), func() -> void:
			if CastLife.over(ctx, gen):
				_left -= 1
			else:
				_strike(at, ch))


func close() -> void:
	_over = true
	if not is_instance_valid(ring):
		return
	_timed = _timed and not (is_instance_valid(ring.follow) and ring.follow is Player)
	var touched: Dictionary = ring.get_meta(BossShake.SPENT, {})
	for id in touched:  # 고리가 재던 시간을 이어 잰다
		if int(touched[id][0]) == ring.born:
			_seen[id] = _age - (ring._age - float(touched[id][1]))


## 대장·중장이 이 고리를 떨쳐 냈나 (BossShake.spent와 같은 규칙): 옆 졸병이 맞은 자리의 되울림에도 처음 맞은 지 shake_delay초 뒤부터 안 맞는다 (38).
func shaken(en: Enemy) -> bool:
	var d := BossShake.DATA
	if not _timed or not d.enabled or d.shake_delay < 0.0 or not CritterSwat.is_boss_tier(en) or BossBreak.broken(en):
		return false
	var id := en.get_instance_id()
	if not _over and is_instance_valid(ring):
		if is_instance_valid(ring.follow) and (ring.follow == en or ring.follow is Player):
			return false
		if ring.born != _born:  # 이어 준 고리는 새로 센다
			_born = ring.born
			_seen.clear()
		var was: Array = (ring.get_meta(BossShake.SPENT, {}) as Dictionary).get(id, [])
		if not was.is_empty() and int(was[0]) == ring.born:
			return ring._age - float(was[1]) >= d.shake_delay
	if not _seen.has(id):
		_seen[id] = _age
		return false
	return _age - float(_seen[id]) >= d.shake_delay


func _physics_process(delta: float) -> void:
	_age += delta
	if _band:
		(_band.material as ShaderMaterial).set_shader_parameter("age", _age)
	if _over and _left <= 0 and _age - _last > LIFE:
		queue_free()


func _strike(at: Vector2, ch: String) -> void:
	_left -= 1
	if ctx == null or ctx.player == null or not is_instance_valid(ctx.player):
		return
	var dmg := maxi(roundi(skill.damage * skill.echo_frac), 1)
	for en in ctx.enemies_in_radius(at, skill.glyph_hit_radius):
		if not en.health.is_alive() or shaken(en):
			continue
		var big := BranchRule.commander(en) or BranchRule.boss(en)
		en.soft_hit = big  # 큰 적은 피해만 (도는 글자의 boss_soft와 같게)
		var ok := ctx.tick_hit(en, dmg, false)
		en.soft_hit = false
		if not ok:
			continue
		hits += 1
		if not big and en.health.is_alive() and en.launch and not en.launch.active():
			var way := en.global_position - ctx.player.global_position
			ComboSteps.launch(en, way.normalized() if way.length_squared() > 0.01 else Vector2.UP, skill.echo_push)
	_write(ch, at)


## 정음진과 같은 붓 획으로 그 글자를 한 번 더 (SjBand, 칸을 돌려 쓴다 — 되울림이 몇이든 그리기 한 번).
func _write(ch: String, at: Vector2) -> void:
	if skill.letters == null:
		return
	if _band == null:
		_band = SjBand.make(self, skill.letters, "ㄱ".repeat(SLOTS), OrbitGlyphs.GLYPH_PX * skill.glyph_scale, 0.0, LIFE * 0.3, 1.0, skill.glyphs)
		(_band.material as ShaderMaterial).set_shader_parameter("life", LIFE)
		for i in SLOTS:
			_band.multimesh.set_instance_transform_2d(i, Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO))
	_band.put(_slot, ch, at, _age)
	_slot = (_slot + 1) % SLOTS
	_last = _age
