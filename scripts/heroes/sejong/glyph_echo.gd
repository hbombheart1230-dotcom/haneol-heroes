class_name GlyphEcho
extends Node2D
## 정음진 큰 변형 '되울림' (패 v4, 12-24): 글자에 맞은 자리에 조금 뒤 같은 글자의 획이 한 번 더 그어져 다시 친다. 졸병은 세종 반대쪽으로 밀린다.
## 예전 갈래 규칙(BranchRuleEcho)의 박자·자리 규칙 그대로: 한 자리에 하나, 같은 적은 enemy_gap초마다, 기다리는 것은 max_pending개까지.
## 새 그림 없음: 글자는 정음진과 같은 붓 획(GlyphInk)·같은 크기, 닿는 끝도 도는 글자와 같다 (따로 그리던 호 셋은 뺐다).

const LIFE := 0.45  # 획이 써지고 옅어지는 시간(초)

var ctx: SkillContext
var skill: JeongeumSkill
var pending: Array[Dictionary] = []  # {at, pos}
## 친 수 (시험·기록).
var hits := 0
var _gate := {}  # 적 → 마지막으로 되울린 때
var _shown: Array[Dictionary] = []  # {core, under, age}
var _left := 0  # 아직 안 친 되울림
var _over := false  # 고리가 끝남: 남은 것만 울리고 지운다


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
	for i in skill.echo_hits:
		_left += 1
		TickDelay.after(self, skill.echo_wait * (i + 1), _strike.bind(at, ch))


func close() -> void:
	_over = true


func _physics_process(delta: float) -> void:
	_draw_letters(delta)
	if _over and _left <= 0 and _shown.is_empty():
		queue_free()


func _strike(at: Vector2, ch: String) -> void:
	_left -= 1
	if ctx == null or ctx.player == null or not is_instance_valid(ctx.player):
		return
	var dmg := maxi(roundi(skill.damage * skill.echo_frac), 1)
	for en in ctx.enemies_in_radius(at, skill.glyph_hit_radius):
		if not en.health.is_alive():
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
	var d := skill.stroke_write
	if d and d.dot_tex:
		var px := OrbitGlyphs.GLYPH_PX * skill.glyph_scale
		_shown.append({"under": GlyphInk.make(self, ch, px, d, GlyphInk.Kind.UNDER), "core": GlyphInk.make(self, ch, px, d, GlyphInk.Kind.CORE),
			"at": at, "age": 0.0})


func _draw_letters(delta: float) -> void:
	var d := skill.stroke_write
	for s in _shown.duplicate():
		s["age"] = float(s["age"]) + delta
		var k := float(s["age"]) / LIFE
		if k >= 1.0:
			(s["under"] as Node).queue_free()
			(s["core"] as Node).queue_free()
			_shown.erase(s)
			continue
		var w := clampf(k / 0.3, 0.0, 1.0)
		var a := 1.0 - clampf((k - 0.5) / 0.5, 0.0, 1.0)
		(s["under"] as GlyphInk).show_at(s["at"], w, Color(d.ink, d.ink.a * a))
		(s["core"] as GlyphInk).show_at(s["at"], w, Color(skill.glyph_color, a))
