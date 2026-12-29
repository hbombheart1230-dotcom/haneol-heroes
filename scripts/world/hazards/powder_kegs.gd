class_name PowderKegs
extends Node2D
## 화약통들 (PowderKegData, 대마도부터 — 양날 장치). 누가 치든 (영웅 기본 공격·기술·탄·내닫기, 적 탄, 다른 통 폭발) 심지가 붙고
## fuse_time 뒤 터져 둘레의 적과 영웅을 모두 날린다. 계산은 KegPlan, 졸병 날리기는 EnemyFling.blast (타격감 세션 것).
## 기술이 닿았는지는 ElementEvents로 듣는다 (SkillContext가 판정 원·선을 &"strike"로 알린다 — 기술 파일은 통을 모른다).

const STRIKE := SkillContext.STRIKE

var data: PowderKegData
var host: StageHazards
var plan := KegPlan.new()
var rng := RandomNumberGenerator.new()
## 시뮬·시험 기록.
var blasts: int = 0
var chained: int = 0
var enemy_hits: int = 0
var hero_hits: int = 0
var _placed := false
var _shots: Array = []
var _flash := {}
var rim := Node2D.new()
var _pace: RedrawPace


func _init(d: PowderKegData) -> void:
	data = d
	_pace = RedrawPace.new(d.idle_redraw_hz)
	rng.seed = 1419
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # 통 그림(밉맵)을 크게 줄여 그려도 매끈하게
	rim.name = "KegRim"
	rim.z_as_relative = false
	rim.z_index = Enemy.ai_data().telegraph_rim_z
	rim.draw.connect(_draw_rim)
	add_child(rim)


func _ready() -> void:
	ElementEvents.listen(_on_element)
	get_tree().node_added.connect(_on_node_added)
	_hook_melee()


## 기본 근접 휘두름을 듣는다. 게임은 무대를 연 뒤(hazards.setup)에 host.player를 넣으므로 첫 프레임에도 다시 본다 (독립 검토).
func _hook_melee() -> void:
	var atk := _auto_attack()
	if atk and not atk.melee_swung.is_connected(_on_melee):
		atk.melee_swung.connect(_on_melee)


func _exit_tree() -> void:
	ElementEvents.unlisten(_on_element)
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func report() -> Dictionary:
	return {"keg_blasts": blasts, "keg_chained": chained, "keg_enemy_hits": enemy_hits, "keg_hero_hits": hero_hits}


## 통 i를 바로 붙인다 (시험·도구).
func light(i: int, t: float = -1.0) -> void:
	if i >= 0 and i < plan.at.size() and plan.alive(i) and plan.fuse[i] < 0.0:
		plan.fuse[i] = data.fuse_time if t < 0.0 else t
		_flash[i] = true
		_lit_fx(plan.at[i])


## 붙은 통의 폭발 둘레 안(여유 30px)에 선 p가 비킬 방향 (안전하면 ZERO) — 시뮬 봇이 본다 (StageSim._dodge_hazard).
func flee_dir(p: Vector2, r: float) -> Vector2:
	for i in plan.at.size():
		if plan.lit(i) and p.distance_to(plan.at[i]) <= data.blast_radius + r + 30.0:
			var v := p - plan.at[i]
			return v.normalized() if v.length_squared() > 1.0 else Vector2.DOWN
	return Vector2.ZERO


func _auto_attack() -> AutoAttack:
	if host == null or host.player == null:
		return null
	for c in host.player.get_children():
		if c is AutoAttack:
			return c
	return null


func _on_node_added(n: Node) -> void:
	if n is EnemyArrow or n is Projectile:
		_shots.append(n)


func _on_element(_element: StringName, pos: Vector2, radius: float) -> void:
	_light_circle(pos, maxf(radius, 24.0))


func _on_melee(direction: Vector2, _hits: int) -> void:
	var atk := _auto_attack()
	if atk == null or host == null or host.player == null:
		return
	var s := atk.stats()
	var n := plan.light_arc(host.player.global_position, direction, s.melee_range, deg_to_rad(s.melee_arc_degrees) * 0.5,
		data.body_radius, data.fuse_time)
	if n > 0:
		_after_light()


func _light_circle(c: Vector2, r: float) -> void:
	if plan.light_in(c, r, data.body_radius, data.fuse_time) > 0:
		_after_light()


func _after_light() -> void:
	for i in plan.at.size():
		if plan.lit(i) and not _flash.has(i):
			_lit_fx(plan.at[i])
			_flash[i] = true
	queue_redraw()
	rim.queue_redraw()


func _lit_fx(at: Vector2) -> void:
	if data.fuse_sfx != &"" and Feedback.instance:
		Feedback.instance.play(data.fuse_sfx, 0.05, 1.4)
	Feedback.vfx_burst(data.smoke_vfx, at, Vector2.UP, 0)


func _physics_process(delta: float) -> void:
	if host == null or host.player == null:
		return
	if not _placed:
		_hook_melee()
		_place_all()
	_scan_shots()
	var p := host.player
	if p.is_dashing() and plan.light_in(p.global_position, p.body_radius, data.body_radius, data.fuse_time) > 0:
		_after_light()  # 내닫기로 지나가도 붙는다 (사용자 12-08: 세종은 기본 공격이 적에게만 쏘는 탄이라 통을 칠 길이 없었다)
	var any_lit := false
	for i in plan.at.size():
		any_lit = any_lit or plan.lit(i)
	for i in plan.tick(delta, data.respawn_time):
		_blast(i)
	for i in plan.tick_respawn(delta):
		plan.at[i] = _spot(i)
		queue_redraw()
	if any_lit:
		queue_redraw()
		rim.queue_redraw()
	elif _pace.due(delta):
		queue_redraw()  # 쉬는 통: 불꽃 깜박임만 낮은 횟수로


## 날아가는 탄(영웅·적)이 통에 닿으면 붙는다 (탄은 그대로 간다).
func _scan_shots() -> void:
	for j in range(_shots.size() - 1, -1, -1):
		var v: Variant = _shots[j]
		if not is_instance_valid(v) or (v as Node2D).is_queued_for_deletion() or not (v as Node2D).is_inside_tree():
			_shots.remove_at(j)
			continue
		var s := v as Node2D
		var r := (s as EnemyArrow).radius if s is EnemyArrow else 12.0 * (s as Projectile).size_scale
		if plan.light_in(s.global_position, r, data.body_radius, data.fuse_time) > 0:
			_after_light()


func _blast(i: int) -> void:
	var c := plan.at[i]
	blasts += 1
	_flash.erase(i)
	var p := host.player
	for e in host.enemies():
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive():
			continue
		if en.global_position.distance_to(c) > data.blast_radius + en.body_radius * en.size_mult:
			continue
		enemy_hits += 1
		en.health.damage(data.enemy_damage)
		if not EnemyFling.blast(en, c, data.enemy_damage, p, data.fling_mult):
			var dir := en.global_position - c
			en.apply_knockback((dir.normalized() if dir.length_squared() > 1.0 else Vector2.DOWN) * data.enemy_push)
	if p and is_instance_valid(p) and p.global_position.distance_to(c) <= data.blast_radius + p.body_radius:
		if p.apply_hit(data.hero_damage, &"keg"):
			hero_hits += 1
			var dir := p.global_position - c
			p.cc_guard.push((dir.normalized() if dir.length_squared() > 1.0 else Vector2.DOWN) * data.hero_push, data.hero_push_time)
	var before := 0
	for k in plan.at.size():
		before += 1 if plan.lit(k) else 0
	plan.light_in(c, data.blast_radius, data.body_radius, data.chain_fuse)
	var after := 0
	for k in plan.at.size():
		after += 1 if plan.lit(k) else 0
	chained += maxi(after - before, 0)
	_after_light()
	if data.blast:
		StageBlastFx.play(data.blast, c, data.blast_radius, data.staves)
	else:
		Feedback.vfx_burst(data.blast_vfx, c, Vector2.UP, 1, data.blast_radius)
	if Feedback.instance:
		Feedback.instance.play(SoundSlots.pick(SoundSlots.BLAST, data.blast_sfx), 0.03, data.blast_pitch)
		Feedback.instance.add_trauma(data.shake, Vector2.UP)
	queue_redraw()


func _place_all() -> void:
	_placed = true
	for i in data.count:
		plan.add(Vector2.ZERO)
		plan.at[i] = _spot(i)
	queue_redraw()


## 새 자리: 걸을 곳(영웅 walk_area, 없으면 화면) 안, 막힘 밖, 영웅·다른 통에서 떨어진 곳.
func _spot(i: int) -> Vector2:
	var p := host.player
	var poly := p.walk_area if p else PackedVector2Array()
	var rect := _bounds(poly) if poly.size() >= 3 else host.view_rect()
	var hero := p.global_position if p else rect.get_center()
	var others := PackedVector2Array()
	for k in plan.at.size():
		if k != i and plan.alive(k):
			others.append(plan.at[k])
	var obs := host.obstacles
	var r := data.body_radius
	var ok := func(q: Vector2) -> bool:
		return (poly.size() < 3 or WalkArea.contains(poly, q)) and (obs == null or not obs.blocks(q, r))
	return KegPlan.pick(rng, rect.grow(-r), others, hero, data.min_gap, data.clear_radius, ok)


static func _bounds(poly: PackedVector2Array) -> Rect2:
	var r := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		r = r.expand(q)
	return r


## 통 그림: 그을린 통 + 꼰 심지 + 금빛 불꽃 (KegDraw).
func _draw() -> void:
	KegDraw.draw(self, data, plan, EnemyAttack.now_sec())


## 붙은 통의 폭발 둘레 (붉은 고리 + 먹 번짐, 심지가 탈수록 짙게) — 양날: 속이 먹 (끌어들여 써먹는 전장의 것), 테가 붉다 (나도 맞는다).
func _draw_rim() -> void:
	var red := TelegraphStyleData.default().seal_dull
	for i in plan.at.size():
		if not plan.lit(i):
			continue
		var k := 1.0 - clampf(plan.fuse[i] / maxf(data.fuse_time, 0.001), 0.0, 1.0)
		InkPaint.wash(rim, plan.at[i], data.blast_radius, Color(data.ring_color, 0.12 + 0.18 * k))
		for s in 3:  # 끊긴 붓 호 셋 (매끈한 원 대신, 그림 검사 12-08): 심지가 탈수록 짙고 굵게
			var a0 := float(i) * 1.3 + TAU * s / 3.0
			InkPaint.arc(rim, plan.at[i], data.blast_radius, a0, a0 + TAU / 3.0 - 0.35, 12.0 + 8.0 * k, Color(red, 0.55 + 0.4 * k), 10)
