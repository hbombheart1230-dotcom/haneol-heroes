class_name EnemyFling
extends Node2D
## 영웅의 센 타격에 졸병이 가끔 날아간다 (EnemyFlingData, 메인 12-08 조각 4). 날리는 것은 EnemyLaunch(정해진 곡선)가 하고,
## 이 노드는 날아가는 동안 따라 보며 길의 다른 적을 한 번씩 치고 (영웅 공격), 벽에 박히면 기절·먹 튐, 먹 자취를 그린다.
## 날아가기가 끝나고 자국이 다 마르면 스스로 사라진다. 적 쪽 파일(enemy.gd)은 고치지 않는다.

const META_CAST := &"fling_done"

static var _last := -1000.0
## 마지막으로 띄운 날림 (blast 직후 부르는 쪽이 on_bump를 단다).
static var last: EnemyFling
## 지금 날아가는 처치 몸 수 (kill_max_live).
static var kill_live := 0
## 날리기 주사위는 따로 (전역 난수를 당기지 않아 시뮬 짝 비교가 덜 흔들리게, 독립 검토).
static var _rng := _new_rng()

var en: Enemy
var player: Player
var dmg := 0
var data: EnemyFlingData
var _dir := Vector2.ZERO
## 길에서 다른 적을 친 뒤 (o: Enemy, dir: Vector2) — 갈래 규칙 물살의 연쇄·부딪혀 비틀거림. 비면 없음.
var on_bump: Callable
var _prev := Vector2.ZERO
var _prev_cov := 0.0
var _hit := {}
var _walled := false
var _done := false
var _last_stamp := Vector2.INF
## [자리, 각, 나이, 종류(0 자취·1 튐)]
var _marks: Array = []
## 처치 날림: 죽은 몸이 날아간다 (끝나면 몸을 지운다).
var dead := false
var _age := 0.0
var _ghost_n := 0


## 기술 명중(ctx.hit, 한 번에 끊어 치는 명중)이 졸병 en에게 dmg를 줬다: 조건이 맞으면 날린다. 날렸으면 true.
static func maybe(ctx: Object, en: Enemy, amount: int, p: Player, d: EnemyFlingData = null, roll: float = -1.0) -> bool:
	if d == null:
		d = EnemyFlingData.get_default()
	if d.chance <= 0.0 or en == null or not is_instance_valid(en) or p == null or amount < d.min_damage:
		return false
	if en.health == null or en.health.is_dead() or (en.data and en.data.is_boss) \
			or (en.reaction and en.reaction.tier != HitReaction.Tier.TRASH) or EnemyLeap.is_hidden(en):
		return false
	if ctx and ctx.has_meta(META_CAST):  # 기술 한 번에 하나
		return false
	var now := EnemyAttack.now_sec()
	if now < _last:
		_last = -1000.0  # 새 판: 시계가 처음부터
	if now - _last < d.gap:
		return false
	if (_rng.randf() if roll < 0.0 else roll) >= d.chance:
		return false
	var k := _weight(en)
	if k < 0.3:  # 무거운 졸병은 안 날아간다
		return false
	var dir: Vector2 = en.global_position - ((ctx as SkillContext).from_pos() if ctx is SkillContext and (ctx as SkillContext).player else p.global_position)
	dir = dir.normalized() if dir.length_squared() > 0.01 else p.facing
	_last = now
	if ctx:
		ctx.set_meta(META_CAST, true)
	_launch(en, dir, amount, p, d, k, d.alive_px_mult)
	return true


## 폭발(화약통 등)이 졸병 en을 from에서 바깥으로 날린다: 주사위·간격·기술당 하나 규칙 없이, 날릴 수 있는 졸병이면 늘.
## dist_mult = fling_px 배율. 날렸으면 true (우두머리·정예·무거운 졸병·숨은 적은 false — 부르는 쪽이 넉백으로 대신).
static func blast(en: Enemy, from: Vector2, amount: int, p: Player, dist_mult: float = 1.0, d: EnemyFlingData = null) -> bool:
	if d == null:
		d = EnemyFlingData.get_default()
	if en == null or not is_instance_valid(en) or en.health == null or en.health.is_dead() or (en.data and en.data.is_boss) \
			or (en.reaction and en.reaction.tier != HitReaction.Tier.TRASH) or EnemyLeap.is_hidden(en):
		return false
	var k := _weight(en)
	if k < 0.3:
		return false
	var dir := en.global_position - from
	dir = dir.normalized() if dir.length_squared() > 0.01 else Vector2.DOWN
	_launch(en, dir, amount, p, d, k, dist_mult)
	return true


## 처치 날림 (Enemy._on_died): 센 타격에 죽은, 쓰러지는 동작이 있는 졸병이면 몸을 날리고 true (부른 쪽은 몸을 남긴다).
static func kill(en: Enemy, d: EnemyFlingData = null) -> bool:
	if d == null:
		d = EnemyFlingData.get_default()
	if not d.kill_fling or en == null or en.launch == null or en.hit_power == HitReaction.Power.LIGHT or kill_live >= d.kill_max_live:
		return false
	if en.data == null or en.data.is_boss or en.data.is_elite or en.data.boss_feel or EnemyDeathPose.hold_time(en.data) <= 0.0 			or (en.reaction and en.reaction.tier != HitReaction.Tier.TRASH) or EnemyLeap.is_hidden(en) or en.get_parent() == null:
		return false
	var k := _weight(en)
	if k < 0.3:
		return false
	var p := MetaRef.valid(en.target) as Player
	var dir := en.last_hit_dir()
	if dir.length_squared() < 0.01 and p:
		dir = en.global_position - p.global_position
	dir = dir.normalized() if dir.length_squared() > 0.01 else Vector2.DOWN
	_launch(en, dir, en._last_damage, p, d, k, 1.0)
	en.set_physics_process(false)  # 죽은 몸은 이 노드가 옮긴다 (게임·손으로 굴리는 시뮬 같게)
	en.collision_layer = 0  # 죽은 몸은 아무것도 막지 않고 맞지도 않는다 (벽에 멈추는 mask는 그대로, 독립 검토 12-13: 탄을 삼키던 것)
	for n in en.find_children("*", "Area2D", true, false):
		(n as Area2D).set_deferred("monitoring", false)
		(n as Area2D).set_deferred("monitorable", false)
	en.z_index = d.kill_z  # 날아가는 몸이 번개·먼지·숫자 효과에 묻히지 않게 위로 (12-09 Codex: 몸 윤곽 먼저)
	AfterImage.outline(en, d.outline_color(), d.kill_outline, d.fling_hold + d.fling_time + 0.1)  # 뒤에 굵은 테두리(먹 회색, 시험 스위치로 검정): 파란 타격 효과 한가운데서도 윤곽이 먼저
	return true


static func _weight(en: Enemy) -> float:
	return (en.data.knockback_scale if en.data else 1.0) * (en.poise.knockback_mult() if en.poise else 1.0)


static func _launch(en: Enemy, dir: Vector2, amount: int, p: Player, d: EnemyFlingData, k: float, dist_mult: float) -> void:
	en.launch.start(dir, d.fling_px * minf(k, 1.0) * dist_mult, d.fling_hold, d.fling_time, 0.04, d.fling_lift)
	var f := EnemyFling.new()
	f.en = en
	f.player = p
	f.dmg = amount
	f.data = d
	f._dir = dir
	f._prev = en.global_position
	f._prev_cov = en.launch.covered()
	last = f
	f.dead = en.health != null and en.health.is_dead()
	if f.dead:
		kill_live += 1
	var parent := en.get_parent()
	if parent:
		parent.add_child(f)


static func _new_rng() -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = 1209  # 정해진 씨앗: 시뮬 씨앗마다 같은 흐름
	return r


static func reset() -> void:
	_last = -1000.0
	kill_live = 0
	_rng.seed = 1209


func _ready() -> void:
	top_level = true  # 자국은 땅에 남는다
	z_index = -1


func _physics_process(delta: float) -> void:
	if _done:
		return
	_age += delta
	if dead and _age > data.fling_hold + data.fling_time + 0.6:  # 넘어짐·멈춤으로 곡선이 안 흘러도 몸은 사라진다
		_finish()
		return
	if dead and en and is_instance_valid(en) and en.launch.active():  # 죽은 몸: 곡선대로 옮기고(벽에 막힘) 날아가는 그림
		en.velocity = en.launch.tick(delta)
		en.move_and_slide()
		WalkArea.keep_enemy(en)
		if en.sprite:
			EnemySprite.tick(en, false)
			en.sprite.modulate = Color(data.kill_bright, data.kill_bright, data.kill_bright)  # 효과 사이에서 몸이 먼저
			en.sprite.scale *= data.kill_scale
			_ghost_n += 1
			if data.ghost_every() > 0 and _ghost_n % data.ghost_every() == 0:
				AfterImage.spawn(en, data.ghost_color(), 0.25)
	if en == null or not is_instance_valid(en) or en.health == null or (en.health.is_dead() and not dead) or not en.launch.active():
		_finish()
		return
	var moved := en.global_position - _prev
	_prev = en.global_position
	var cov := en.launch.covered()
	var want := cov - _prev_cov  # 이번 프레임 곡선이 가려던 거리 (얼음·기절·멈춤이면 작다)
	_prev_cov = cov
	_dir = en.launch.dir()  # 기술이 제 밀림으로 다시 날리면 그 쪽
	var u := en.launch.progress()
	if u >= data.wall_from and u <= data.wall_to and want > data.wall_min_px and moved.length() < want * data.wall_ratio:
		_wall()
		return
	if (_last_stamp == Vector2.INF or en.global_position.distance_to(_last_stamp) >= data.trail_gap):
		_last_stamp = en.global_position
		_add(en.global_position, _dir.angle(), 0)
	path_hits(en.get_tree().get_nodes_in_group(Enemy.GROUP) if en.is_inside_tree() else [])


func _wall() -> void:
	_walled = true
	en.launch.stop()
	if not dead:
		en.stun(data.wall_stun)
	_add(en.global_position + _dir * en.body_radius * en.size_mult, _dir.angle(), 1)
	Feedback.shake(data.wall_shake)
	_finish()  # 박힌 뒤엔 길 치기도 끝 (가만히 선 몸에 다가온 적이 맞지 않게, 독립 검토)


## 날아가기 끝: 처치 몸이면 그 자리에서 군대별 죽음 모양으로 사라진다.
func _finish() -> void:
	if _done:
		return
	_done = true
	if dead:
		kill_live = maxi(kill_live - 1, 0)
		if en and is_instance_valid(en):
			Feedback.enemy_dissolved(en)
			en.queue_free()


## 날아가는 적 둘레에 닿은 다른 적을 한 번씩 친다 (영웅 공격). 반환: 이번에 친 수.
## 화면 밖 적도 맞는다: 영웅의 공격은 화면 밖에도 닿게 사용자가 정했다 (빠뜨린 것이 아님).
func path_hits(enemies: Array) -> int:
	var n := 0
	var hurt := maxi(roundi(dmg * data.path_damage_mult), 1)
	for e in enemies:
		var o := e as Enemy
		if o == null or o == en or not is_instance_valid(o) or o.health == null or o.health.is_dead() or EnemyLeap.is_hidden(o) or (o.data and not o.data.auto_target):  # 숨은 적·목책 같은 세움 것은 안 침
			continue
		var id := o.get_instance_id()
		if _hit.has(id):
			continue
		var off := o.global_position - en.global_position
		if off.length() > en.body_radius * en.size_mult + o.body_radius * o.size_mult + data.path_pad:
			continue
		_hit[id] = true
		o.hit_power = HitReaction.Power.HEAVY
		var by_was := DealtBy.enter(null, DealtBy.FLING)
		o.health.damage(maxi(roundi(hurt * data.path_commander_k), 1) if data.path_commander_k != 1.0 and (BranchRule.boss(o) or BranchRule.commander(o)) else hurt)
		DealtBy.leave(by_was)
		o.hit_power = HitReaction.Power.LIGHT
		var side := _dir.orthogonal()
		if off.dot(side) < 0.0:
			side = -side
		o.apply_knockback((side * 0.7 + _dir * 0.5).normalized() * data.path_knock)
		HitImpact.on_enemy(o, en.global_position, 3, Color(1, 1, 1, 0.9))
		if on_bump.is_valid():
			on_bump.call(o, _dir)
		n += 1
	return n


func walled() -> bool:
	return _walled


func _add(at: Vector2, ang: float, kind: int) -> void:
	_marks.append([at, ang, 0.0, kind])


func _exit_tree() -> void:
	if dead and not _done:  # 판이 끝나 함께 지워짐
		_done = true
		kill_live = maxi(kill_live - 1, 0)


func _process(delta: float) -> void:
	var keep: Array = []
	for m in _marks:
		m[2] += delta
		if m[2] < (data.trail_life if int(m[3]) == 0 else data.splat_life):
			keep.append(m)
	_marks = keep
	queue_redraw()
	if _done and _marks.is_empty():
		queue_free()


func _draw() -> void:
	for m in _marks:
		var kind := int(m[3])
		var life := data.trail_life if kind == 0 else data.splat_life
		var tex: Texture2D = data.trail_tex if kind == 0 else data.splat_tex
		if tex == null:
			continue
		var col := data.ink
		col.a *= 1.0 - clampf(float(m[2]) / maxf(life, 0.001), 0.0, 1.0)
		var w := data.trail_gap * 1.5 if kind == 0 else data.splat_size
		var h := data.trail_width if kind == 0 else data.splat_size
		draw_set_transform(m[0] as Vector2, float(m[1]))
		draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false, col)
	draw_set_transform(Vector2.ZERO)
