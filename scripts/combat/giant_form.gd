class_name GiantForm
extends RefCounted
## 거인 변신 진행 (GiantFormData, BossFeelData.giant_form): 광폭 외침(BossFrenzy._roar)이 start, BossStaging이 매 물리 틱 tick.
## 조짐 → 변신(그림·몸 판정이 커짐) → 충격파 (영웅·졸병 밀어냄, 땅 갈라짐, 둘레 장판). 커진 뒤로는 공격 넓이·예고가 거인 값 (reach_list).
## 시뮬(GameTime.clock)에서도 크기·밀어냄·장판은 같고, 그림·흔들림만 건너뛴다.

const META := &"giant_form"
## 조짐 그림 간격 (초).
const OMEN_EVERY := 0.35

var data: GiantFormData
var boss: Enemy
## 외침부터 지난 시간 (초).
var t: float = 0.0
## 0 = 조짐 전, 1 = 조짐, 2 = 변신, 3 = 끝 (충격파 뒤).
var stage: int = 0
var _art0: float = 1.0
var _size0: float = 1.0
var _omen_wait: float = 0.0


static func of(e: Enemy) -> GiantForm:
	if e == null or not is_instance_valid(e) or not e.has_meta(META):
		return null
	return e.get_meta(META) as GiantForm


static func data_of(e: Enemy) -> GiantFormData:
	var feel := e.data.boss_feel if e and e.data else null
	return feel.giant_form if feel else null


## 변신이 시작됐나 (커지는 중 포함 — 공격 목록은 이때부터 거인 값).
static func on(e: Enemy) -> bool:
	return of(e) != null


## 다 커졌나 (맞음 번쩍을 초거대 값으로).
static func grown(e: Enemy) -> bool:
	var g := of(e)
	return g != null and g.stage >= 3


## 변신 모습 정도 (0 = 아직, 커지는 동안 0~1, 다 크면 1): 변신 뒤 몸 재질(Live3DStateLook)이 쓴다.
static func progress(e: Enemy) -> float:
	var g := of(e)
	if g == null or g.stage < 2:
		return 0.0
	if g.stage >= 3:
		return 1.0
	var grow_at := g.data.omen_delay + g.data.omen_time
	return clampf((g.t - grow_at) / maxf(g.data.grow_time, 0.01), 0.0, 1.0)


## 광폭 외침 (BossFrenzy._roar): 자료가 있고 아직이면 변신을 건다.
static func start(e: Enemy) -> void:
	var d := data_of(e)
	if d == null or on(e):
		return
	var g := GiantForm.new()
	g.data = d
	g.boss = e
	g._art0 = e.art_mult
	g._size0 = e.size_mult
	e.set_meta(META, g)


## 매 물리 틱 (BossStaging._physics_process).
static func tick(e: Enemy, delta: float) -> void:
	var g := of(e)
	if g and g.stage < 3:
		g._step(delta)


func _step(delta: float) -> void:
	if boss.health == null or boss.health.is_dead():
		_set_size(1.0)  # 쓰러지면 바로 다 큰 모습 (처치 연출 크기가 중간에 멈추지 않게)
		stage = 3
		return
	if stage == 0 and boss.has_meta(BossFrenzy.PENDING):
		return  # 광폭 외침이 미뤄졌으면(예고·회복 중) 외침과 같이 시작
	t += delta
	var omen_at := data.omen_delay
	var grow_at := omen_at + data.omen_time
	var shock_at := grow_at + data.grow_time
	if stage == 0 and t >= omen_at:
		stage = 1
		_omen_wait = 0.0
	if stage == 1:
		_omen_wait -= delta
		if _omen_wait <= 0.0:
			_omen_wait = OMEN_EVERY
			_omen()
		if t >= grow_at:
			stage = 2
			if _live() and data.grow_vfx:
				Feedback.vfx_burst(data.grow_vfx, boss.global_position, Vector2.UP)
	if stage == 2:
		_set_size(clampf((t - grow_at) / maxf(data.grow_time, 0.01), 0.0, 1.0))
		if t >= shock_at:
			_set_size(1.0)
			stage = 3
			_shock()


## 커진 정도 k (0~1, 부드러운 곡선)로 그림·몸 판정 배율.
func _set_size(k: float) -> void:
	var s := smoothstep(0.0, 1.0, k)
	boss.art_mult = _art0 * lerpf(1.0, data.look_mult, s)
	boss.size_mult = _size0 * lerpf(1.0, data.body_mult, s)
	BossInk.fit_giant(boss)  # 커지는 만큼 테두리는 얇게 (화면 두께 그대로, 12-20)
	Live3DStateLook.reveal(boss, k)  # 몸이 발끝부터 얼음으로 번져 오름 (12-20 모용희 얼음 거인)


func _live() -> bool:
	return not GameTime.clock.is_valid() and boss.is_inside_tree()


func _omen() -> void:
	if not _live():
		return
	if data.omen_vfx:
		var r := boss.body_radius * EnemySprite.look(boss)
		var at := boss.global_position + Vector2.from_angle(VfxRng.f() * TAU) * r * VfxRng.range_f(0.4, 1.1)
		Feedback.vfx_burst(data.omen_vfx, at, Vector2.UP)
	if data.omen_shake > 0.0:
		Feedback.shake(data.omen_shake)


## 충격파: 둘레 영웅·졸병 밀어냄, 땅 갈라짐, 둘레 장판, 글씨.
func _shock() -> void:
	var c := boss.global_position
	var reach := boss.body_radius * boss.size_mult + data.shock_radius
	var sp := boss.get_parent() as EnemySpawner
	var p := MetaRef.valid(sp.target if sp else boss.target) as Player
	if p and data.shock_push > 0.0 and p.global_position.distance_to(c) <= reach:
		var dir := (p.global_position - c).normalized()
		p.apply_control(boss, (dir if dir != Vector2.ZERO else Vector2.DOWN) * data.shock_push, data.shock_push_time)
	if sp and data.shock_grunt_push > 0.0:
		for n in sp.get_children():
			var en := n as Enemy
			if en == null or en == boss or en.health == null or not en.health.is_alive() or en.data == null or en.data.is_boss:
				continue
			if en.global_position.distance_to(c) <= reach:
				SetPieceReact.knock(en, 1.0 if en.data.boss_feel == null and not en.data.is_elite else 0.5, c, data.shock_grunt_push)
	if data.patch and boss.get_parent():
		for i in maxi(data.patch_count, 0):
			var at := c + Vector2.from_angle(TAU * (float(i) + 0.5) / maxf(data.patch_count, 1)) * data.patch_spread
			if p and p.walk_area.size() >= 3:
				at = WalkArea.clamp_point(p.walk_area, at)
			GroundPatch.lay(boss.get_parent(), data.patch, at, p, self)  # 주인 = 변신 (필살 얼음 판 상한과 따로)
	if not _live():
		return
	if data.shock_vfx:
		Feedback.vfx_burst(data.shock_vfx, c, Vector2.UP)
	if data.crack_scale > 0.0:
		CrackMark.spawn(boss.get_parent(), c, boss.body_radius * boss.size_mult * data.crack_scale, 1.6)
	if data.shock_shake > 0.0:
		Feedback.shake(data.shock_shake)
	var fb := Feedback.instance
	if fb:
		fb.play(&"e_heavy", 0.0, 0.7, 0.6)
		if fb.fx and data.label != "":
			fb.fx.add_label(c + Vector2(0, -boss.body_radius * EnemySprite.look(boss) * 2.4), data.label, Ink.SEAL)


## 공격 목록 사본 (BossFrenzy.tuned_for): 변신이 시작됐으면 넓이 × reach_mult, 예고 + windup_add, 거인 공격을 붙인다.
static func reach_list(e: Enemy, list: Array) -> Array:
	var d := data_of(e)
	if d == null or not on(e):
		return list
	var out: Array = []
	for x in list:
		out.append(scaled(x as EnemyAttackData, d.reach_mult, d.windup_add))
	if d.stomp and not out.any(func(a: EnemyAttackData) -> bool: return a != null and a.resource_name == d.stomp.resource_name):
		out.append(d.stomp)
	return out


## 순수 로직: 공격 사본 — 반지름·안쪽 고리·길이·폭·시작 거리·끌기·밀기 × k, 예고 + add (이어치기까지). 부르기 공격(반지름 0)은 그대로.
static func scaled(src: EnemyAttackData, k: float, add: float) -> EnemyAttackData:
	if src == null:
		return null
	var a := src.duplicate() as EnemyAttackData
	a.radius = src.radius * k
	a.ring_inner = src.ring_inner * k
	a.length = src.length * k
	a.width = src.width * k
	a.band_ahead = src.band_ahead * k  # 비스듬한 띠: 자리·틈·물러섬도 같은 비 (안 줄이면 작은 몸이 제 앞 먼 곳만 벤다)
	a.line_gap = src.line_gap * k
	a.band_give = src.band_give * k
	a.give_in = src.give_in * k
	a.trigger_range = src.trigger_range * k
	a.min_range = src.min_range * k
	a.pull_distance = src.pull_distance * k
	a.push_distance = src.push_distance * k
	a.windup = src.windup + add
	if src.follow_up and src.follow_up != src:
		a.follow_up = scaled(src.follow_up, k, add)
	return a
