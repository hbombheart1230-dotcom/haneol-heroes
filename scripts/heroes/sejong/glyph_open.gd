class_name GlyphOpen
extends RefCounted
## 정음진 넓게 (메인 12-25, 30): 고리가 넓어지면 가운데 빈자리에 든 적 (대장 포함)이 글자에 한 번도 안 닿아, 넓게를 고를수록 대장 피해가 0이 됐다.
## 펼치는 때 글자가 안쪽에서 바깥으로 지나가며 안의 적을 한 번 친다 (첫 타와 같은 세기, 쓸 때마다 한 번).
## 떼 피해가 튀지 않게 (메인 "+10%까지"): 안쪽에서 치는 졸병 수만큼, 글자 줄에 선 졸병은 첫 타를 쉰다 (대장급은 안 쉰다).
## 고리가 방금 친 적은 넘어간다 (간격은 고리와 같이 센다). 대장이 고리를 떨쳐 깨는 0.25초보다 빨리 끝난다. 그림은 그대로.


## 고리 o의 한 틱. 반환: 친 수 (시험).
static func tick(o: OrbitGlyphs) -> int:
	if o.open_time <= 0.0:
		return 0
	if o.open_at < 0.0:
		return _inside_boss(o)
	var k := clampf((o._age - o.open_at) / o.open_time, 0.0, 1.0)
	if o.opened.is_empty() and not o.open_paid:
		_pay(o)
	var n := 0
	for en in o.ctx.enemies_in_radius(o.global_position, o.radius * k):
		var id := en.get_instance_id()
		if o.opened.has(id) or not en.health.is_alive() or o.ctx.out_of_sight(en):
			continue
		o.opened[id] = true
		if o._age - float(o._last_hit.get(id, -INF)) < o.hit_interval or (o.single and GlyphSingle.busy(o, id)):
			continue
		o._last_hit[id] = o._age
		if o._hit(en, o._age):
			o.hits += 1
			n += 1
			o._note_echo(en, id)
	if k >= 1.0:
		o.open_at = -1.0
		o.opened.clear()
		o.open_paid = false
	return n


## 펼친 뒤: 고리가 옆 졸병에 걸려도 안쪽에 갇힌 대장급은 씌운 적(hit_core)처럼 hit_interval마다 맞는다. 0장은 좁아서 글자가 곧바로 대장에 닿지만
## 4장은 빈 속에 대장이 들어 쓸 때마다 한 번뿐이었다 (대장이 쓰러져 고리가 옆에 걸릴 때 26 → 6, 31). 졸병은 그대로라 떼 피해는 안 는다. 반환: 친 수.
static func _inside_boss(o: OrbitGlyphs) -> int:
	if o.outer or not o.hit_core:
		return 0
	var n := 0
	for en in o.ctx.enemies_in_radius(o.global_position, o.radius):
		var id := en.get_instance_id()
		if en == o.follow or not en.health.is_alive() or not CritterSwat.is_boss_tier(en) or o.ctx.out_of_sight(en):
			continue
		if o._age - float(o._last_hit.get(id, -INF)) < o.hit_interval or (o.single and GlyphSingle.busy(o, id)):
			continue
		if is_instance_valid(o.partner) and o.partner._age - float(o.partner._last_hit.get(id, -INF)) < o.hit_interval:
			continue  # 두 겹 고리: 짝이 방금 쳤으면 쉰다 (안쪽 몫이 두 배가 되지 않게)
		o._last_hit[id] = o._age
		if o._hit(en, o._age):
			o.hits += 1
			n += 1
			o._note_echo(en, id)
	return n


## 글자 줄에 선 졸병이 첫 타를 쉰다: 안쪽 졸병 수만큼. 반환: 쉬게 한 수 (시험).
static func _pay(o: OrbitGlyphs) -> int:
	o.open_paid = true
	var inside := 0
	var on_row: Array[Enemy] = []
	for en in o.ctx.enemies_in_radius(o.global_position, o.radius + o.glyph_radius):
		if not en.health.is_alive() or o.ctx.out_of_sight(en) or en == o.follow or CritterSwat.is_boss_tier(en):
			continue
		if en.global_position.distance_to(o.global_position) + SkillContext.edge_of(en) < o.radius - o.glyph_radius:
			inside += 1
		else:
			on_row.append(en)
	var n := mini(inside, on_row.size())
	for i in n:
		var id := on_row[i].get_instance_id()
		o.opened[id] = true
		o._last_hit[id] = o._age
	return n
