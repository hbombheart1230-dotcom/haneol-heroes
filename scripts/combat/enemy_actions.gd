class_name EnemyActions
extends RefCounted
## 적 공격 결과 처리 (enemy.gd가 400줄을 넘지 않게 나눔): 화살 발사, 돌진(빗나가면 더 미끄러짐), 혀로 끌어당기기·밀쳐내기, 남는 장판.


static func on_attack_result(e: Enemy, r: EnemyAttack.Result) -> void:
	var d := e.attack.data
	play_sfx(d, false, e.formation != null)  # 휘두름·내려침·발사 소리 (E1)
	if r == EnemyAttack.Result.FIRED:
		fire_arrow(e)
	elif d.kind == EnemyAttackData.Kind.CHARGE:
		var extra := d.miss_overshoot if r != EnemyAttack.Result.HIT else 0.0
		var end := e.attack.charge_end() + e.attack.aim_dir * extra
		e._charge_to(charge_stop(e, end) if e.data and e.data.boss_feel else end)
	if d.spawn_on_strike:
		plant(e, d)
	if d.fence and e.get_parent():
		VineFence.raise_between(e.get_parent(), d.fence, e.global_position, e.attack.target_point, e.target as Player)
	if d.patch and e.get_parent():
		GroundPatch.lay(e.get_parent(), d.patch, e.attack.target_point, e.target as Player, e)
	if r == EnemyAttack.Result.HIT and e.target is Player:
		control(e, d, e.target as Player)


## 맞은 영웅 제어: 당기기(PULL)·밀치기(push_distance). 버팀(CcGuard) 중 다른 적이면 안 걸린다.
static func control(e: Enemy, d: EnemyAttackData, p: Player) -> void:
	var to_me := e.global_position - p.global_position
	var dir := to_me.normalized() if to_me.length_squared() > 0.01 else Vector2.UP
	if d.kind == EnemyAttackData.Kind.PULL and d.pull_distance > 0.0:
		var dist := minf(d.pull_distance, maxf(to_me.length() - e.body_radius - p.body_radius, 0.0))
		p.apply_control(e, dir * dist, d.pull_time)
	elif d.push_distance > 0.0:
		p.apply_control(e, -dir * d.push_distance, d.pull_time)
	if d.root_time > 0.0:
		p.apply_root(e, d.root_time)


## 예고 자리(target_point)에 적을 세운다 (깃발 꽂기). 같은 적이 spawn_cap 이상 살아 있으면 세우지 않는다.
static func plant(e: Enemy, d: EnemyAttackData) -> void:
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return
	var n := 0
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).data == d.spawn_on_strike and not (c as Enemy).health.is_dead():
			n += 1
	for i in mini(d.spawn_count, d.spawn_cap - n):
		var ring := Vector2.from_angle(TAU * float(i) / maxf(d.spawn_count, 1.0)) * (50.0 if d.spawn_count > 1 else 0.0)
		sp.spawn_at(d.spawn_on_strike, sp.safe_point(e.attack.target_point + ring, e.global_position, 60.0, 200.0))


## 돌진 끝을 벽·장애물·전장 끝 앞에서 멈춘다 (보스: 돌진이 벽을 뚫고 지나가지 않게). 길을 CHARGE_STEP px씩 짚는다.
const CHARGE_STEP := 20.0


static func charge_stop(e: Enemy, end: Vector2) -> Vector2:
	var sp := e.get_parent() as EnemySpawner
	if sp == null:
		return end
	var from := e.global_position
	var n := maxi(ceili(from.distance_to(end) / CHARGE_STEP), 1)
	var last := from
	var room := e.body_radius * e.size_mult
	var r := sp.arena_rect.grow(-room) if sp.arena_rect.has_area() else Rect2()
	# 걸을 수 있는 곳(#216)이 있으면 그것이 전장 끝이다 (사각보다 넓은 무대에서 돌진이 제자리에 멈추지 않게): 몸 앞끝까지 안이어야
	var poly := sp.walk_area
	var ahead := (end - from).normalized() * room
	for i in range(1, n + 1):
		var p := from.lerp(end, float(i) / n)
		var outside := (not WalkArea.contains(poly, p) or not WalkArea.contains(poly, p + ahead)) if poly.size() >= 3 				else (r.has_area() and not r.has_point(p))
		if outside or (sp.blocked_check.is_valid() and bool(sp.blocked_check.call(p, room * 0.6))):
			return last
		last = p
	return end


## 화살·조총 탄은 무기 끝(맞닿는 프레임의 활·총구)에서 나가고, 조총은 거기서 불꽃이 터진다 (T2).
static func fire_arrow(e: Enemy) -> void:
	var d := e.attack.data
	var tip := EnemySprite.weapon_tip(e, String(d.anim), e.attack.aim_dir)
	var a := EnemyArrow.new()
	a.direction = e.attack.aim_dir
	a.setup(e.target as Player, tip, d)
	a.volley_key = VolleyBeat.key_for(e)
	e.get_parent().add_child(a)
	if d.fire_vfx:
		Feedback.vfx_burst(d.fire_vfx, tip, e.attack.aim_dir)
	if d.smoke_vfx:  # 흰 화약 연기 (일제 사격이면 횡대 앞 연기 줄)
		Feedback.vfx_burst(d.smoke_vfx, tip, e.attack.aim_dir)


## 공격 소리: 데이터에 적힌 것, 없으면 종류별 기본값 (EnemyAIData.attack_sfx).
static func sfx_for(d: EnemyAttackData, windup: bool) -> StringName:
	var own := d.windup_sfx if windup else d.strike_sfx
	if own != &"":
		return own
	var pair: Array = Enemy.ai_data().attack_sfx.get(int(d.kind), [])
	return pair[0 if windup else 1] if pair.size() == 2 else &""


## volley = 대형의 일제 사격 (대형 밖 철포병은 예전 그대로): 같은 소리를 VolleyFeelData.sfx_gap 안에 한 번만 (8발이 한 묶음).
static func play_sfx(d: EnemyAttackData, windup: bool, volley: bool = false) -> void:
	var k := sfx_for(d, windup)
	if k != &"" and Feedback.instance:
		Feedback.instance.play(k, VolleyFeelData.default().sfx_gap if volley else 0.06)  # 일제 사격은 한 묶음 소리
