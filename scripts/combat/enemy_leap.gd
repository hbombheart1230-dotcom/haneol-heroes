class_name EnemyLeap
extends Node2D
## 솟기·뛰기 한 동작 (EnemyAttackData.leap, boss_identity_options.md — 초충도 개구리 땅굴 솟기·사마귀 굴착·한산 정예 뱃전 뛰어들기):
## 예고가 시작되면 몸이 사라지고 (뛰어오름 JUMP / 땅에 숨음 BURROW) 먹 그림자만 남아 영웅을 leap_follow_speed로 따라간다.
## 끝 leap_lock초는 그 자리에 멈추고 (피할 틈), 예고가 끝나면 그 자리에 몸이 다시 나타나며 내려친다 (SLAM 반경 그대로).
## 그동안 몸은 맞지 않는다 (Health.damageable 끔). 예고가 끊기거나 죽으면 바로 원래대로. 그림자는 먹 (빨강은 예고 고리에만).
## 이 노드가 그림자이자 상태다 (적의 자식, 예고 동안만).

const NODE := &"EnemyLeap"
const PATH := ^"EnemyLeap"  ## of()가 매 걸음 부른다 (NodePath를 새로 만들지 않게)
## 숨기지 않는 자식 (예고 고리 테두리).
const KEEP := [&"TelegraphRim"]

var enemy: Enemy
var style: int = 0
var color: Color = Color(0.05, 0.04, 0.06, 0.55)
var radius: float = 60.0
var _hidden: Array[CanvasItem] = []
var _was_damageable := true
var _t := 0.0
var _counted := false
## 땅굴 자취: [세계 자리, 방향, 나이] (LeapFeelData 자취 값).
var _trail_on := false
## 땅굴 들어간 자리 (긴 금의 시작).
var _dig_from := Vector2.INF
## 땅속에서 나아가는 쪽 (갈라지는 획의 방향)과 지난 자리.
var _way := Vector2.DOWN
var _last := Vector2.INF

## 지금 숨어 있는(뛰기·땅굴 예고 중인) 적 수 — 위험 예고 상한 LeapFeelData.max_at_once.
static var live: int = 0


## 판 시작·시뮬 (main.gd, BossSim.reset_globals): 앞 판에서 _exit_tree를 못 타고 남은 셈을 비운다 (통합 18.8 Codex).
static func reset() -> void:
	live = 0


## 있으면 그림자가 영웅 대신 이 자리로 간다 (EnemyAttackData.land_behind — on_windup이 넣고, 몸이 나타나면 지움).
const LEAP_GOAL := &"leap_goal"
## 무리 뛰기 표시 (공격 자료 meta, GroupCharge가 단다): 동시 상한을 한 사건으로 센다.
const GROUP := &"leap_group"


static func of(e: Enemy) -> EnemyLeap:
	return e.get_node_or_null(PATH) as EnemyLeap if e else null


static func is_hidden(e: Enemy) -> bool:
	return of(e) != null


## 예고 시작 (EnemyActions.on_windup): 이 공격이 솟기·뛰기면 몸을 숨기고 그림자를 깐다.
static func start(e: Enemy) -> void:
	var d := e.attack.data if e.attack else null
	if d == null or not d.leap or of(e) != null:
		return
	var s := EnemyLeap.new()
	s.name = String(NODE)
	s.enemy = e
	s.style = d.leap_style
	s.color = d.leap_shadow_color
	s.radius = e.body_radius * EnemySprite.look(e) * 1.3
	s.show_behind_parent = true  # 몸 뒤, 바닥 위 (z -1은 바닥 아래로 들어가 금·둔덕이 안 보였다, 12-09)
	var show_body := s.style == EnemyAttackData.LeapStyle.JUMP and LeapFeelData.default().jump_show_body  # 뛰기는 몸이 보이게 떠오름 (lift), 땅굴만 숨김
	for c in e.get_children():
		if show_body and c == e.sprite:
			continue
		if c is UnderBody or c is BossHitFx:  # 자리가 전장 좌표인 그림 (앞 기술의 획·튀는 조각)은 몸이 숨어도 마저 산다
			continue
		if c is CanvasItem and (c as CanvasItem).visible and not KEEP.has(StringName(c.name)):
			(c as CanvasItem).visible = false
			s._hidden.append(c)
	s._trail_on = s.style == EnemyAttackData.LeapStyle.BURROW  # 땅굴: 지나온 자리 금 (12-09)
	if s._trail_on:
		s._dig_from = e.global_position
		s._last = e.global_position
		s._way = _toward(e)
	mark(e, d)  # 재주 하나에 모양 하나 (Codex 12-09): 그림자 걸음 = 검은 잔상, 땅굴 = 땅 갈라짐
	puff(e)  # 사라지는(뛰어오르는) 자리에 연기·흙 (smoke_vfx 있을 때만)
	if e.health:
		s._was_damageable = e.health.damageable
		e.health.damageable = false  # 숨은 동안은 맞지 않는다
	e.add_child(s)
	live += 1
	s._counted = true


## 뛰기·땅굴 예고를 지금 시작해도 되나 (EnemyAttack 시작 조건): 동시에 LeapFeelData.max_at_once까지.
static func can_start(d: EnemyAttackData) -> bool:
	var cap := LeapFeelData.default().max_at_once
	if d != null and d.has_meta(GROUP):  # 무리 뛰기(GroupCharge)는 한 사건 = 위험 예고 한 종류로 셈 (사용자 12-08 '물결마다 함께 뛰는 사건')
		return true
	return d == null or not d.leap or cap <= 0 or live < cap


## 크게 뛰는 공격(JUMP)의 예고 중인가.
static func jumping(e: Enemy) -> bool:
	if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.data == null or not e.attack.data.leap:
		return false
	var s := of(e)
	return s != null and s.style == EnemyAttackData.LeapStyle.JUMP


## 뛰기 몸이 떠 있는 높이(px, EnemySprite가 그림을 올린다): 따라가는 동안 jump_rise 몫에 꼭대기까지 오르고, 끝 멈춤(leap_lock) 동안 떨어진다.
static func lift(e: Enemy) -> float:
	if e and e.has_meta(PilsalHop.LIFT):
		return float(e.get_meta(PilsalHop.LIFT))
	if not jumping(e):
		return 0.0
	var a := e.attack
	var f := LeapFeelData.default()
	var left := LateStop.left(a)  # 지옥 늦춤: 꼭대기에서 멎었다 떨어짐
	var lock := maxf(a.data.leap_lock, 0.01)
	if left <= lock:
		return f.jump_height * pow(left / lock, 2.0)  # 떨어짐 (끝에 빨라짐)
	var total := maxf(a._windup_total, a.data.windup)  # 처음 쓰는 기술의 늘어난 예고까지 (독립 검토)
	var follow := maxf(total - lock, 0.01)
	var u := clampf((total - left) / (follow * maxf(f.jump_rise, 0.01)), 0.0, 1.0)
	return f.jump_height * (1.0 - pow(1.0 - u, 2.0))  # 솟음 (처음 빠름)


## 그림자 크기 몫: 높이 떠 있으면 작고, 내려앉을수록 제 크기 — 떨어지는 자리를 읽게. 공격이 정한 몫(leap_shadow_grow)이 없으면 공통 값.
static func grow_k(e: Enemy) -> float:
	var g := e.attack.data.leap_shadow_grow if e and e.attack and e.attack.data else 0.0
	var k := JumpLook.rise(lift(e))
	return lerpf(1.0, g, k) if g > 0.0 else JumpLook.shadow(k).x


## 땅굴이 따라가는 동안 예고 채움·테두리를 숨기나 (EnemyArt.telegraph_part): 흙 둔덕 자취만 보이다 내려치기 burrow_tell_show초 전부터 빨강.
static func tell_hidden(e: Enemy) -> bool:
	var s := of(e)
	if s == null or s.style != EnemyAttackData.LeapStyle.BURROW or e.attack == null:
		return false
	var f := LeapFeelData.default()
	if f.burrow_tell_show <= 0.0 or (e.data and e.data.is_boss and not f.burrow_tell_late_boss):
		return false
	return e.attack.windup_left() > maxf(f.burrow_tell_show, e.attack.data.leap_lock)


## 매 프레임 (Enemy, 공격 틱 앞): 예고 중이면 그림자(=몸 자리)가 영웅을 따라가고, 끝 leap_lock초는 멈춘다. 예고가 아니면 원래대로.
static func tick(e: Enemy, delta: float) -> void:
	var s := of(e)
	if s == null:
		return
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or e.health == null or e.health.is_dead():
		s._restore()
		return
	var p := MetaRef.valid(e.target) as Node2D
	if a.windup_left() > a.data.leap_lock:  # 따라가는 동안
		if p and e._stun_left <= 0.0 and not e.is_frozen():  # 기절·멈춤 중엔 그림자도 멈춤 (예고 시간도 멈추니, 독립 검토 40dc9dbb)
			if a.data.leap_behind_px > 0.0 and p is Player:  # 그림자 걸음: 영웅 등 뒤 (돌면 따라 돈다)
				e.set_meta(LEAP_GOAL, behind_goal(p as Player, a.data.leap_behind_px))
			var goal: Vector2 = e.get_meta(LEAP_GOAL) if e.has_meta(LEAP_GOAL) else p.global_position  # 정해 둔 착지 자리 (창 개구리: 영웅 뒤)
			var next := e.global_position.move_toward(goal, a.data.leap_follow_speed * delta)
			e.global_position = EnemyActions.charge_stop(e, next) if e.data and e.data.boss_feel else next  # 벽·장애물 앞에서 멈춤
		a._evaded = false  # 피하기는 멈춘 뒤(leap_lock)부터: 일찍 빠져나가 '피함'이 굳던 것 (독립 검토 40dc9dbb)
		a._was_inside = false
	a.target_point = e.global_position  # 내려칠 자리 = 그림자 자리 (예고 고리도 따라감)
	a.aim_origin = e.global_position


## 내려침 (EnemyActions.on_attack_result): 몸이 다시 나타난다.
static func land(e: Enemy) -> void:
	var s := of(e)
	if s:
		var f := LeapFeelData.default()
		if s.style == EnemyAttackData.LeapStyle.JUMP and f.land_vfx:  # 착지 먹 먼지
			Feedback.vfx_burst(f.land_vfx, e.global_position, Vector2.UP)
		var d := e.attack.data if e.attack else null
		if s.style == EnemyAttackData.LeapStyle.JUMP and d and d.leap_land_vfx:  # 제 착지 그림 (오이당 진흙 튐)
			var fx: EnemyFxSet = e.data.attack_fx if e.data else null  # 원소 새로면 원소 그림으로 바꿔 붓으로 그어짐
			if not BossHitFx.instead(fx, d.leap_land_vfx, e.global_position, d.radius, e):
				Feedback.vfx_burst(BossBrush.adopt(BossElementFx.swap_any(fx, d.leap_land_vfx), fx), e.global_position, Vector2.UP)
		s._restore(true)


## 처음 나아가는 쪽 = 영웅 쪽.
static func _toward(e: Enemy) -> Vector2:
	var p := MetaRef.valid(e.target) as Node2D
	var to := p.global_position - e.global_position if p else Vector2.DOWN
	return to.normalized() if to != Vector2.ZERO else Vector2.DOWN


func _uncount() -> void:
	if _counted:
		live = maxi(live - 1, 0)
		_counted = false


func _exit_tree() -> void:
	_uncount()


## 영웅 등 뒤 gap 자리 (영웅이 보는 쪽 반대, 걸을 수 있는 곳 안).
static func behind_goal(p: Player, gap: float) -> Vector2:
	var goal := ReadMoves.back_spot(p.global_position, ReadMoves.hero_look(p), gap)
	return WalkArea.clamp_point(p.walk_area, goal) if p.walk_area.size() >= 3 else goal


## 재주 표시: 그림자 걸음(뒤로 돌아 나타남)은 검은 잔상, 땅굴은 땅 갈라짐. 뛰기는 없음 (착지 먼지가 따로).
static func mark(e: Enemy, d: EnemyAttackData) -> void:
	if d == null:
		return
	if d.leap_style == EnemyAttackData.LeapStyle.BURROW:
		CrackMark.spawn(e.get_parent(), e.global_position, e.body_radius * EnemySprite.look(e) * 3.6, 1.2)
	elif d.leap_behind_px > 0.0:
		AfterImage.spawn(e, AfterImage.BLACK)


## 그림자 걸음 연기 (공격의 smoke_vfx, 없으면 없음).
static func puff(e: Enemy) -> void:
	var d := e.attack.data if e.attack else null
	if d and d.smoke_vfx:
		Feedback.vfx_burst(d.smoke_vfx, e.global_position, Vector2.UP)


## landed = 내려쳤다 (아니면 예고가 끊김).
func _restore(landed: bool = false) -> void:
	_uncount()
	if is_instance_valid(enemy):
		enemy.remove_meta(LEAP_GOAL)
		if enemy.attack and enemy.attack.data and (style != EnemyAttackData.LeapStyle.JUMP or enemy.attack.data.leap_behind_px > 0.0):
			puff(enemy)  # 나타나는 자리에 연기 (그림자 걸음)·흙 터짐 (땅굴). 뛰기는 착지 먼지가 따로
			var own := landed and BossHitFx.found(enemy.data.attack_fx if enemy.data else null, BossElementFx.move_id(enemy.attack.data)) != null or landed and EliteBrush.slams(enemy, enemy.attack.data)  # 제 맞는 순간 그림이 있으면 솟은 자리·지나온 길의 검은 금은 뺌 (묵포공 착지 30: 나뭇가지처럼 남던 것)
			if not own:
				mark(enemy, enemy.attack.data)
			if not own and _dig_from != Vector2.INF and enemy.get_parent():
				CrackMark.line(enemy.get_parent(), _dig_from, enemy.global_position)  # 지나간 길 긴 금이 잠깐 남는다
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_hidden.clear()
	if is_instance_valid(enemy) and enemy.health:
		enemy.health.damageable = _was_damageable
	queue_free()
	name = String(NODE) + "_done"  # 같은 프레임에 다시 찾지 않게


func _process(delta: float) -> void:
	_t += delta
	if _last != Vector2.INF and _last.distance_squared_to(global_position) > 0.25:
		_way = _way.lerp((global_position - _last).normalized(), minf(delta * 12.0, 1.0)).normalized()
	_last = global_position
	queue_redraw()


## 바닥 예고 없는 판(지옥)의 뛰기 그림자 [크기 몫, 진하기] (순수): since = 굳은 지 몇 초 (음수 = 따라오는 중), fall = 떨어진 몫 0~1.
static func hell_shadow(since: float, fall: float, air: float) -> Vector2:
	var f := LeapFeelData.default()
	var loose := Vector2(lerpf(1.0, f.hell_air_scale, air), f.hell_air_alpha)  # 짙음 = 굳음 하나뿐 (뛰어오를 때도 옅게)
	if since < 0.0:
		return loose
	var tight := Vector2(lerpf(f.hell_lock_scale, f.hell_land_scale, fall * fall), f.hell_lock_alpha)
	return loose.lerp(tight, clampf(since / (LockCue.SNAP * 0.5), 0.0, 1.0))


## 바닥 예고 없는 판에서 땅 그림자가 떨어질 자리를 말하는 뛰기인가 (다치지 않는 걸음은 예전 그림자).
static func hell_told(e: Enemy) -> bool:
	return jumping(e) and LockCue.lock_of(e.attack.data) > 0.0 and TellShowData.get_default().no_floor(e.attack.tell_level)


## 가장자리는 부드러운 먹 그늘 (Ink.pool), 속은 굳은 뒤에만 한 겹 더: 영웅 발밑, 몸 아래.
func _draw_hell_shadow() -> void:
	var a := enemy.attack
	var since := LockCue.since(enemy)
	var lock := maxf(a.data.leap_lock, 0.01)
	var k := hell_shadow(since, 1.0 - clampf(a.strike_left() / lock, 0.0, 1.0), JumpLook.rise(lift(enemy)))  # 늦게 치는 공격도 진짜 치기까지 한 번만 커진다
	draw_set_transform(Vector2(0.0, enemy.body_radius * 0.7) if a.data.leap_shadow_grow <= 0.0 else Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	var f := LeapFeelData.default()
	var r := maxf(radius, f.hell_min_radius) * k.x
	if since >= 0.0:
		Ink.pool(self, r * f.hell_rim_scale, Color(Ink.PAPER, f.hell_rim_alpha))
	Ink.pool(self, r, Color(Ink.INK, k.y))
	if since >= 0.0:
		Ink.pool(self, r * 0.7, Color(Ink.INK, k.y * 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	if hell_told(enemy):
		_draw_hell_shadow()
		return
	if _trail_on and _dig_from != Vector2.INF:  # 들어간 자리부터 지금 자리까지 긴 금 한 줄 (12-09 Codex: 작은 표시 말고 길)
		CrackMark.draw_line_on(self, to_local(_dig_from), Vector2.ZERO, CrackMark.COLOR.a, 0)
	var jump := style == EnemyAttackData.LeapStyle.JUMP
	var k := 1.0 if jump else 0.5 + 0.5 * sin(_t * TAU * 2.2)  # 뛴 몸의 그림자는 높이만 따라 바뀐다
	var r := radius * (0.9 + 0.12 * k) * grow_k(enemy)
	draw_set_transform(Vector2(0.0, enemy.body_radius * 0.7) if jump and enemy.attack.data.leap_shadow_grow <= 0.0 else Vector2.ZERO, 0.0, Vector2(1.0, 0.55))  # 납작한 그림자 (붓 그림만, 기본 도형 금지 12-02)
	InkPaint.wash(self, Vector2.ZERO, r, Color(color, color.a * (0.7 + 0.3 * k) * (JumpLook.shadow(JumpLook.rise(lift(enemy))).y if jump else 1.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if style == EnemyAttackData.LeapStyle.BURROW and LeapWake.draw(self, EliteBrush.of(enemy), _way, r, _t):
		return
	if style == EnemyAttackData.LeapStyle.BURROW:  # 땅 밑: 솟은 흙 둔덕 — 끊긴 붓 획 셋 (온 고리는 매끈한 원으로 읽힘, 그림 검사 46850370632)
		for i in 3:
			var a0 := _t * 0.6 + i * TAU / 3.0 + 0.35 * sin(_t * 1.7 + i)
			var rr := r * (0.82 + 0.1 * i)
			var pts := PackedVector2Array()
			for j in 7:
				var a := a0 + TAU * 0.22 * j / 6.0
				pts.append(Vector2(cos(a) * rr, sin(a) * rr * 0.55))  # 그림자처럼 납작하게
			var th := 7.0 - i
			var col := Color(color, color.a * (0.95 - 0.15 * i))
			for j in range(1, pts.size()):  # 마디마다 붓 결 그림 (InkPaint.EDGE)
				var d := pts[j] - pts[j - 1]
				var w := th * (1.0 - 0.5 * float(j) / pts.size())  # 끝으로 갈수록 가늘게
				draw_set_transform(pts[j - 1], d.angle(), Vector2.ONE)
				draw_texture_rect(InkPaint.EDGE, Rect2(-d.length() * 0.12, -w * 0.5, d.length() * 1.24, w), false, col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
