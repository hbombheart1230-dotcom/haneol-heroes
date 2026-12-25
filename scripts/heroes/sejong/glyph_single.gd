class_name GlyphSingle
extends RefCounted
## 정음진은 겹치지 않는다 (사용자 12-24 "걸린 애 이중으로 안 걸리게 해. 정신없고 너무 과해"). 고른 세종과 함께 싸우는 세종의 고리를 같이 본다.
##  - 이미 걸린 적에게 또 쓰면: 새로 그리지 않고 있던 고리를 이어 준다 (renew: 지속만 새로, 글자가 한 번 또렷해짐).
##  - 보이는 글자 고리끼리 겹치면 (바깥 줄까지, drawn_edge): 앞 고리가 FADE초 안에 스러진다 (고리가 적을 따라가다 만나도).
##  - 고리 둘이 닿는 자리의 적: 어느 고리든 hit_interval에 한 번만 맞는다 (busy).

const FADE := 0.15
## 걸린 적이 없는 고리(빈 자리)끼리는 가운데가 반지름의 이만큼 안이면 같은 자리로 본다.
const SAME_SPOT := 0.25

static var _born := 0


static func next_born() -> int:
	_born += 1
	return _born


## 살아 있는 판정 고리 (보이기만 하는 줄·스러지는 고리는 빼고).
static func live(tree: SceneTree) -> Array[OrbitGlyphs]:
	var out: Array[OrbitGlyphs] = []
	for n in tree.get_nodes_in_group(OrbitGlyphs.GROUP):
		var o := MetaRef.valid(n) as OrbitGlyphs
		if o and o.single and not o.fading and not o.is_queued_for_deletion():
			out.append(o)
	return out


## 다시 이어 줄 고리: 같은 적에게 걸려 있고 크기·글자가 지금 기술보다 작지 않은 것. 없으면 null (작으면 새 고리가 자리를 잇는다).
static func same(rings: Array[OrbitGlyphs], s: JeongeumSkill, foe: Node2D, at: Vector2) -> OrbitGlyphs:
	for o in rings:
		if o.outer or o.radius < s.radius * 0.99 or o.hit_count < s.glyphs.length() and o.hit_count > 0:
			continue
		if s.outer_radius > 0.0 and not is_instance_valid(o.partner):  # 두 겹 고리를 막 골랐다: 새로 두 겹을
			continue
		var on: Node2D = o.follow if is_instance_valid(o.follow) else null
		if (foe and on == foe) or (foe == null and on == null and o.global_position.distance_to(at) < s.radius * SAME_SPOT):
			return o
	return null


## 있던 고리를 이어 준다. 다른 세종의 고리면 센 쪽의 피해로 (약한 세종이 이어도 약해지지 않게).
static func renew(o: OrbitGlyphs, s: JeongeumSkill, ctx: SkillContext) -> void:
	var both: Array[OrbitGlyphs] = [o]
	if is_instance_valid(o.partner):
		both.append(o.partner)
	for r in both:
		if s.damage >= r.damage or not is_instance_valid(r.ctx.player):
			r.damage = s.damage
			r.ctx = ctx
			r.owner_node = ctx.player
		r.hit_interval = minf(r.hit_interval, s.hit_interval)
		r.renew(s.duration)
		r.open_at = r._age  # 쓸 때마다 안쪽을 한 번 (GlyphOpen)
		r.opened.clear()
		r.open_paid = false
	GlyphRows.refresh(o, s, ctx)
	if JeongForms.has_finish(s):  # 고리가 도는 동안 고른 패도 이번부터
		o.finale = func(at: Vector2) -> void: JeongForms.finish(s, ctx, at)
	o.fire_finale(false)  # 스물여덟 자는 쓸 때마다 나간다 (예전에는 앞 고리가 지워지며 나갔다)


## 새 고리 o가 생겼다: 너무 가까운 앞 고리는 스러지고, 그 고리가 방금 친 적은 이어서 센다 (바뀌는 순간 두 번 맞지 않게).
static func settle(o: OrbitGlyphs) -> void:
	for x in live(o.get_tree()):
		if x == o or x.born >= o.born or x == o.partner or not near(x, o):
			continue
		inherit(o, x)
		x.fade_out(FADE)
		if is_instance_valid(x.partner) and not x.partner.fading:  # 두 겹 고리는 짝도 같이
			inherit(o, x.partner)
			x.partner.fade_out(FADE)


## 스러지는 고리 x가 방금 친 때를 o가 이어서 센다.
static func inherit(o: OrbitGlyphs, x: OrbitGlyphs) -> void:
	for id: int in x._last_hit:
		o._last_hit[id] = maxf(float(o._last_hit.get(id, -INF)), float(x._last_hit[id]) - x._age + o._age)


static func near(a: OrbitGlyphs, b: OrbitGlyphs) -> bool:
	return a.global_position.distance_to(b.global_position) < drawn_edge(a) + drawn_edge(b)


## 화면에 보이는 고리의 끝(px): 가장 바깥 줄 + 글자 반. 가운데 판정 고리만 보면 바깥 줄끼리 겹쳐 보인다 (전후 화면 12-24).
static func drawn_edge(o: OrbitGlyphs) -> float:
	var r := o.radius + o.draw_offset
	for e in o.echoes:
		if is_instance_valid(e):
			r = maxf(r, e.radius + (e.draw_offset if e.wave_r <= 0.0 and e.draw_offset > 0.0 else 0.0))
	return r + OrbitGlyphs.GLYPH_PX * o.glyph_scale * 0.5


## 다른 고리가 이 적을 방금(hit_interval 안에) 쳤나.
static func busy(o: OrbitGlyphs, id: int) -> bool:
	for x in live(o.get_tree()):
		if x != o and not (o.pair_free and x == o.partner) and x._age - float(x._last_hit.get(id, -INF)) < o.hit_interval - 0.001:
			return true
	return false
