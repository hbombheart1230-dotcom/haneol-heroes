class_name AllyHero
extends Node2D
## 불려 온 주인 영웅 (HomeSummonButton, 사용자 2026-11-26 "기술 한 방이 끝이라 짧다. 같이 싸우는 게 좋겠다"):
## 원정 온 영웅 옆에 나타나 HomeSummonData.ally_time초 동안 같이 싸우다 물러간다.
## 몸은 플레이어와 같은 부품을 그대로 쓴다 (Player·PlayerView(3D 자동)·Health·AutoAttack·SkillCaster — 새 전투 코드 없음),
## 영웅 자료도 고른 영웅과 같은 길 (RunBuild 사본 + 판 밖 성장 GrowthApply.apply_hero, 기술은 SkillFlow.cast_def — 사용자 12-10 '옛날 판'),
## 손 대신 이 노드가 움직임·탭을 넣는다: 가장 가까운 적(우두머리 먼저)에 붙어 탭 연타 (4타 마무리 포함, TapChain 그대로),
## ally_skill_times초에 부르기 기술 (HomeSummonCast). 맞지 않고(무적, 접촉 감지 없음) 적의 겨냥 대상도 아니다 (적은 spawner.target만 본다).
## 이름 띠는 머리 위에 작게 (이 노드가 그린다).

const BODY_SCRIPT := preload("res://scripts/player/player.gd")
const VIEW_SCRIPT := preload("res://scripts/player/player_view.gd")
## 판에 있는 동료 무리 (HeroCues.ally_present: 요동 성벽 명궁).
const GROUP := &"ally_heroes"

var data: HomeSummonData
var hero: HeroData
var body: Player
var caster: SkillCaster
var attack: AutoAttack
var rules: HomeSummonRules
## 이 영웅의 판 사본 (고른 영웅의 Main.build와 같은 길, 판 상태는 건드리지 않음).
var build := RunBuild.new()
var _left: float = 0.0
var _age: float = 0.0
var _tap_t: float = 0.0
var _skills_done: int = 0
var _leaving := false
var _me: Player
var _exit_t := -1.0
var _exit_dir := Vector2.ZERO
## 시뮬레이션(tests/ally_boss_sim.gd): 부품의 물리 틱을 끄고 step()으로 손으로 굴린다 (BossSim과 같은 판 시각).
var manual := false
## 나타남·물러감 모습 시험 (12-16, AllyHeroLook — data.ally_look이 켜졌을 때만, 끄면 null이라 예전 그대로).
var _look: AllyHeroLook


## 주인 영웅을 main 옆에 세운다. main.player·FxLayer·투사체 장면을 빌린다. 만들었으면 그 노드.
static func spawn(main: Node, p_rules: HomeSummonRules) -> AllyHero:
	return spawn_into(main, main.player, p_rules)


## world 아래, me(고른 영웅) 옆에. p_manual이면 시뮬레이션이 step()으로 굴린다.
static func spawn_into(world: Node, me: Player, p_rules: HomeSummonRules, p_manual: bool = false) -> AllyHero:
	if me == null or p_rules == null or p_rules.home == null:
		return null
	var a := AllyHero.new()
	a.name = "AllyHero"
	a.rules = p_rules
	a.data = p_rules.data
	a.hero = p_rules.home
	a.manual = p_manual
	a._left = a.data.ally_time
	a.z_index = 30  # 이름 띠: 기술 그림 위
	a.add_to_group(GROUP)  # 원정 동료가 판에 있음 (요동 성벽 명궁, HeroCues.ally_present)
	world.add_child(a)
	a._build(world, me)
	if not p_manual:
		a._follow_zones(world)
		if AllyLook.on(a.data.ally_look):
			a._look = AllyHeroLook.new(a, a.data.ally_look)
			a._look.on_spawn()
	if p_manual:
		for n: Node in [a, a.body, a.attack, a.caster]:
			n.set_physics_process(false)
	return a


func _build(main: Node, me: Player) -> void:
	_me = me
	var my_atk := me.get_node_or_null("AutoAttack") as AutoAttack
	var my_caster := me.get_node_or_null("SkillCaster") as SkillCaster
	body = BODY_SCRIPT.new()
	body.set_meta(&"ally_hero", true)  # 동료 몸: 큰 기술 계기(HeroCues)에서 뺀다
	body.name = "Ally_%s" % hero.id
	body.collision_mask = me.collision_mask
	body.motion_mode = me.motion_mode
	body.arena_rect = me.arena_rect
	body.walk_area = me.walk_area  # 걸을 수 있는 곳 (#216)
	var shape := me.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape:
		body.add_child(shape.duplicate())
	var view := Node2D.new()
	view.name = "PlayerView"
	view.set_script(VIEW_SCRIPT)  # Live3DSwitch가 3D로 바꾼다 (트리에 들어올 때)
	view.set("player", body)
	body.add_child(view)
	var h := Health.new()
	h.name = "Health"
	body.add_child(h)
	attack = AutoAttack.new()
	attack.name = "AutoAttack"
	attack.player = body
	attack.projectile_scene = my_atk.projectile_scene if my_atk else null
	attack.projectile_parent = main
	body.add_child(attack)
	caster = SkillCaster.new()
	caster.name = "SkillCaster"
	caster.auto_finish_on = false  # 4타 자동은 고른 영웅만
	caster.player = body
	caster.projectile_scene = my_caster.projectile_scene if my_caster else null
	caster.world = main
	caster.fx = my_caster.fx if my_caster else null
	caster.hit_stop_enabled = false  # 판 전체를 멈추는 기술 멈춤은 고른 영웅 것만
	if my_caster:
		caster.enemy_source = my_caster.enemy_source
	body.add_child(caster)
	body.hero = scaled_hero(hero, data.ally_hit_scale)  # 능력치·기술 묶음·그림 (Player가 AutoAttack·SkillCaster에 나눠 준다)
	body.global_position = me.global_position + data.ally_offset
	main.add_child(body)
	build.begin(body, caster, attack, false)  # 고른 영웅과 같은 사본 길 (Main._begin_build)
	if not manual:  # 시뮬은 성장 0 기준 그대로 (GrowthApply 머리말, 검토 12-10)
		GrowthApply.apply_hero(build, HeroGrowth.points(GameSettings.hero_cleared, hero.id))  # 그 영웅 자신이 깬 만큼
	body.grant_invulnerability(data.ally_time + 1.0)
	_ink(body.global_position, true)


## 배 건너뛰기 (한산 ZoneHop.entered, 우두머리 세션 feat/hansan-ships): 화면이 먹으로 가려진 사이 영웅은 새 배로 옮겨진다.
## 같이 싸우는 영웅도 그 배 입구 옆으로 옮기고 걸을 곳을 다시 빌린다 (옛 배에 남지 않게). 구역이 없는 무대는 신호가 없다.
func _follow_zones(main: Node) -> void:
	for n in main.get_children():
		var sc: Script = n.get_script()
		if sc and sc.get_global_name() == &"ZoneHop" and n.has_signal(&"entered"):
			n.connect(&"entered", _on_zone_entered)


func _on_zone_entered(z: Resource) -> void:
	if not is_instance_valid(body) or not is_instance_valid(_me):
		return
	body.walk_area = _me.walk_area
	body.arena_rect = _me.arena_rect
	var entry: Variant = z.get("entry") if z else null
	body.global_position = (entry as Vector2 if entry is Vector2 else _me.global_position) + data.ally_offset
	body.velocity = Vector2.ZERO


## 평타·기술 묶음의 피해만 mult배 한 사본 (그림·움직임·이름은 그대로). 1이면 원본.
static func scaled_hero(h: HeroData, mult: float) -> HeroData:
	if h == null or is_equal_approx(mult, 1.0):
		return h
	var c := h.duplicate() as HeroData
	if h.attack:
		c.attack = _scaled(h.attack, mult)
	if h.kit:
		c.kit = h.kit.duplicate() as SkillKit
		for slot: StringName in [&"tap", &"dash", &"charge", &"counter"]:
			var d := c.kit.get(slot) as SkillDef
			if d:
				c.kit.set(slot, TapCombo.scaled_def(d, mult))
	return c


## 이름에 damage가 든 수치(배율·비율 제외)만 mult배 (TapCombo.scaled_def와 같은 규칙).
static func _scaled(r: Resource, mult: float) -> Resource:
	var c := r.duplicate()
	for p in c.get_property_list():
		var n := String(p["name"])
		if not n.contains("damage") or n.contains("mult") or n.contains("ratio"):
			continue
		var v: Variant = c.get(n)
		if typeof(v) == TYPE_INT:
			if int(v) > 0:  # 0 = 꺼진 효과는 그대로 (TapCombo.scaled_def와 같은 규칙)
				c.set(n, maxi(roundi(v * mult), 1))
		elif typeof(v) == TYPE_FLOAT:
			c.set(n, v * mult)
	return c


## 머리 위 이름 띠 위치 (월드).
func label_pos() -> Vector2:
	return body.global_position + Vector2(0, -data.ally_name_lift) if is_instance_valid(body) else global_position


func active() -> bool:
	return is_instance_valid(body) and not _leaving


func _physics_process(delta: float) -> void:
	_brain(delta)


## 시뮬레이션 한 틱: 머리 + 몸·평타·기술 (BossSim이 고른 영웅을 굴리는 순서와 같게).
func step(delta: float, t: float, list: Array) -> void:
	_brain(delta)
	if not active():
		return
	body._physics_process(delta)
	caster.tick(delta, t)
	attack.tick(delta, list)


func _brain(delta: float) -> void:
	if not is_instance_valid(body):
		queue_free()
		return
	if _exit_t >= 0.0:
		_exiting(delta)
		return
	_age += delta
	_left -= delta
	if _left <= 0.0:
		_leave()
		return
	body.grant_invulnerability(maxf(_left, 0.1))
	_skills(delta)
	_fight(delta)


## 가장 가까운 적에 붙어 연타. 사거리 안이면 서서 탭, 밖이면 걸어간다.
func _fight(delta: float) -> void:
	var foe := _foe()
	if _guarding() and is_instance_valid(_me) and body.global_position.distance_to(_me.global_position) > data.ally_leash:
		body.set_move_input((_me.global_position - body.global_position).normalized())  # 너무 멀다: 곁으로
		return
	if foe == null:
		body.set_move_input(Vector2.ZERO)
		return
	var to := foe.global_position - body.global_position
	var reach := attack.stats().melee_range * data.ally_reach_mult if attack.stats().use_melee \
		else attack.stats().ranged_range * data.ally_reach_mult
	if to.length() > reach:
		body.set_move_input(to.normalized())
		return
	body.set_move_input(Vector2.ZERO)
	body.facing = to.normalized()
	_tap_t -= delta
	if _tap_t <= 0.0:
		_tap_t = data.ally_tap_gap
		caster.combo_tap()


## 곁을 지키는 중인지: guard, 또는 guard_boss인데 우두머리·중간 우두머리가 없을 때.
func _guarding() -> bool:
	if data.ally_focus != &"guard_boss":
		return guards(data.ally_focus, null)
	return guards(data.ally_focus, HomeSummonCast.target(caster._context()))


## 순수 규칙: focus와 지금 가장 높은 대상(HomeSummonCast.target)으로 곁을 지키는지.
static func guards(focus: StringName, top: Enemy) -> bool:
	if focus == &"guard":
		return true
	if focus != &"guard_boss":
		return false
	return top == null or top.data == null or not (top.data.is_boss or top.data.boss_feel)


## 붙을 적 (data.ally_focus).
func _foe() -> Enemy:
	if _guarding() and is_instance_valid(_me):
		var best: Enemy = null
		var best_d := data.ally_guard_radius
		for e in caster._context().enemies():
			var en := e as Enemy
			if en == null or not is_instance_valid(en) or en.health == null or en.health.is_dead():
				continue
			var d := _me.global_position.distance_to(en.global_position)
			if d < best_d:
				best = en
				best_d = d
		if best:
			return best
	return HomeSummonCast.target(caster._context())


## 부르기 기술: ally_skill_times초마다 한 번씩 (등장 때 0초 = 지금까지의 한 방).
func _skills(_delta: float) -> void:
	if _skills_done >= data.ally_skill_times.size() or _age < data.ally_skill_times[_skills_done]:
		return
	_skills_done += 1
	var foe := HomeSummonCast.target(caster._context())
	var k := rules.damage_scale_for(foe.data if foe else null) * data.ally_skill_scale
	HomeSummonCast.cast(caster, hero, rules.skill(), data.charge, k, rules.entry.slot)  # 진행은 caster가 굴린다 (고른 영웅과 같게)


func _leave() -> void:
	if _leaving or _exit_t >= 0.0:
		return
	if data.ally_exit == &"dash" and not manual and is_instance_valid(body) and is_instance_valid(_me):
		_exit_t = 0.0  # 내달려 물러감 (시뮬레이션은 바로 사라짐: 피해 없음)
		var away := body.global_position - _me.global_position
		_exit_dir = away.normalized() if away.length() > 1.0 else Vector2.LEFT
		body.set_move_input(Vector2.ZERO)
		if _look:
			_look.on_exit(_exit_dir)
		return
	_leaving = true
	if is_instance_valid(body):
		_ink(body.global_position)
		body.queue_free()
	queue_free()


## 내달려 물러가는 중: 공격 없이 미끄러지며 흐려진다.
func _exiting(delta: float) -> void:
	_exit_t += delta
	var k := clampf(_exit_t / maxf(data.ally_exit_time, 0.01), 0.0, 1.0)
	body.global_position += _exit_dir * data.ally_exit_px * delta / maxf(data.ally_exit_time, 0.01)
	if _look:  # 시험: 같은 길을 달리는 동작으로 (흐려짐 대신 마름, AllyHeroLook)
		_look.running(_exit_dir)
	else:
		body.modulate.a = 1.0 - k
	if k >= 1.0:
		_exit_t = -1.0
		_leaving = false
		_left = 0.0
		_ink_then_free()


func _ink_then_free() -> void:
	_leaving = true
	if is_instance_valid(body):
		_ink(body.global_position)
		body.queue_free()
	queue_free()


func _ink(at: Vector2, arriving: bool = false) -> void:
	if AllyArrivalFx.play(at, hero, arriving):  # 영웅 색 붓 고리 + 빛 (시험 스위치 '아군 효과' 새로)
		return
	if Feedback.instance and Feedback.instance.kill_fx:
		Feedback.instance.kill_fx.death_burst(at, data.ally_ink_style, true)  # 먹 번짐 (나타남·물러감)


func _process(_delta: float) -> void:
	if _look:
		_look.tick(_age, clampf(_exit_t / maxf(data.ally_exit_time, 0.01), 0.0, 1.0) if _exit_t >= 0.0 else -1.0)
	queue_redraw()


func _draw() -> void:
	if not active():
		return
	if _look:
		_look.draw()
	var p := label_pos() - global_position
	var a := clampf(minf(_age, _left) / 0.3, 0.0, 1.0)  # 나타날 때·물러갈 때 흐려짐
	UiStyle.text(self, UiStyle.TITLE_FONT, p + Vector2(-90, 0), Loc.t(hero.display_name), data.ally_name_px,
		Color(UiStyle.GOLD, a), 180.0, Color(UiStyle.INK, 0.85 * a), 5)
