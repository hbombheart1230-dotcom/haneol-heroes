class_name ParryFx
extends RefCounted
## 회피 성공(튕김)·반격(한칼) 연출 (ParryFeelData): 흰 불꽃, 튕김 소리, 멈춤, 화면 번쩍, 칼자국.
## 둘레 적 휘청은 연출이 아니라 전투 쪽 (SkillCaster.on_evade → EnemyHits.parry_near): 시뮬에도 들어가고 우두머리·정예 규칙을 거친다.
## 피해·체력은 건드리지 않는다. 둘레 적 휘청은 여기가 아니라 전투 쪽 (EnemyHits.parry_near).
## 칼자국은 무기가 지나간 길로만 (12-26 사용자 "칼질하고 상관이 없다"): 칼끝 띠가 반격을 그리는 영웅은 그 띠가 칼자국이고 (광개토 금빛, 사임당 제 먹색),
## 띠가 없는 영웅(세종)은 영웅에게서 막아 낸 적까지 짧은 획 하나. 몸 그림도 막아 낸 적을 본다. 순신은 울돌목 그림만 (own_jet).

## 막아 낸 적 [instance id, 이 판 시각까지] (영웅에 붙는 표시). 노드 대신 번호: 풀린 적을 붙들지 않는다.
const FOE := &"parry_foe"
## 반격이 돌려 둔 몸 쪽 (영웅에 붙는 표시): 평타가 나가면 놓는다.
const LOOK := &"parry_look"
## 칼자국이 아주 짧아 안 보이지 않게 하는 길이(px): 막아 낸 적이 몸에 붙어 있어도 이만큼은 긋는다.
const MIN_LEN := 90.0


static func on_evade(fb: Feedback, d: ParryFeelData) -> void:
	if fb == null or d == null or fb.player == null:
		return
	var pos := fb.player.global_position
	_note_foe(fb, pos)
	for i in d.spark_count:
		var ang := TAU * (float(i) + VfxRng.f() * 0.5) / float(maxi(d.spark_count, 1))
		var dir := Vector2.from_angle(ang)
		var len := d.spark_len * VfxRng.range_f(0.6, 1.0)
		Feedback.vfx_stroke(pos + dir * 26.0, pos + dir * len, d.spark_width, d.spark_time, d.spark_color)
	if d.clang_sfx != &"":
		fb.play(d.clang_sfx, 0.0, d.clang_pitch)
	if d.evade_stop_time > 0.0 and stop_allowed(fb):
		GameTime.stop_world(fb.get_tree(), d.evade_stop_time, d.evade_stop_scale, 0.0, false, 0.0, &"evade")  # 피하기 = 기술 밖
	if d.screen_flash_alpha > 0.0 and not fb.player.late.hushed():  # 늦은 회피와 바로 뒤의 회피는 맞은 어두움에서 곧장 하얘지면 깜빡여 보인다
		flash(fb, d)


## 화면 번쩍: 바로 밝아져 머문 뒤 걷힌다 (보스 마무리와 같은 한지색 막, ImpactFx.flash가 트윈 하나를 맡는다).
static func flash(fb: Feedback, d: ParryFeelData) -> Tween:
	return ImpactFx.flash(fb, fb.feel.impact_data().finisher_flash_color, d.screen_flash_alpha, d.screen_flash_hold, d.screen_flash_fade, ImpactFx.FLASH_PARRY)


static func on_counter(fb: Feedback, d: ParryFeelData) -> void:
	if fb == null or d == null or fb.player == null:
		return
	var pos := fb.player.global_position
	if d.slash_len > 0.0 and not own_jet(fb):
		var to := reach(fb.player, foe_of(fb, pos), d.slash_len)
		var view := BodyMotion.view_of(fb.player)
		if view and fb.player.hero and fb.player.hero.attack:
			BodyMotion.look(view, to - pos, fb.player.hero.attack.skill_face_time)
			_hold_look(fb.player, view)
		var trail := BladeTrailFx.of(fb.player)
		if fb.fx and not (trail and trail.draws_counter()):  # 폭발 그림 위에 (FxLayer 획은 그 아래에 그려져 가려졌다)
			ParrySlash.spawn(fb.fx, pos, to, d.slash_width, d.slash_time, d.slash_color)
	fb.player.remove_meta(FOE)  # 한 번 받아치면 끝: 다음 반격(우두머리 받아치기 신호)이 옛 적을 가리키지 않게
	if d.counter_stop_time > 0.0 and stop_allowed(fb):
		GameTime.stop(fb.get_tree(), d.counter_stop_time, d.counter_stop_scale, 0.0, true, 0.0, &"counter")  # 반격 = 이름 붙은 순간


## 반격 때 돌려 둔 몸을 놓는다 (그 뒤 다른 기술이 돌린 몸은 두고).
static func _free_look(_dir: Vector2, player_id: int) -> void:
	var p := instance_from_id(player_id) as Player if is_instance_id_valid(player_id) else null
	if p == null or not p.has_meta(LOOK):
		return
	var view := BodyMotion.view_of(p)
	if view and view.body_look.is_equal_approx(p.get_meta(LOOK)):
		view.body_look_left = 0.0
	p.remove_meta(LOOK)


## 바로 평타가 나가면 몸은 평타 쪽: 돌린 쪽을 적어 두고 평타 신호(근접·원거리)에 한 번만 잇는다.
static func _hold_look(p: Player, view: PlayerView) -> void:
	p.set_meta(LOOK, view.body_look)
	var aa := p.get_node_or_null("AutoAttack") as AutoAttack
	if aa == null:
		return
	var free := _free_look.bind(p.get_instance_id())
	for sig: Signal in [aa.melee_windup, aa.ranged_windup]:
		if not sig.is_connected(free):
			sig.connect(free)


## 반격 기술이 제 물줄기 그림(jet_tex, 순신 울돌목 12-09 '금빛을 물총처럼')을 쏘면 공통 금빛 칼자국 대신 그것만.
static func own_jet(fb: Feedback) -> bool:
	var def := fb.skill_caster.def_of(SkillCaster.Slot.COUNTER) if fb.skill_caster else null
	return def != null and def.get("jet_tex") != null


## 멈춤을 걸어도 되나: 이 영웅의 SkillCaster.hit_stop_enabled (시뮬·같이 싸우기 도우미는 끔, FeedbackKill과 같은 규칙).
static func stop_allowed(fb: Feedback) -> bool:
	return fb == null or fb.player == null or fb.get_tree() == null or SkillCaster.hit_stop_on_for(fb.get_tree(), fb.player)


## 칼자국 끝: 막아 낸 적 자리, 멀면 longest까지만. 적이 없으면 몸이 보는 쪽.
static func reach(p: Player, foe: Node2D, longest: float) -> Vector2:
	var pos := p.global_position
	var way := foe.global_position - pos if foe else Vector2.ZERO
	var dir := way.normalized() if way.length_squared() > 1.0 else FaceTarget.shown_dir(p).normalized()
	if dir.length_squared() < 0.0001:
		dir = Vector2.RIGHT
	return pos + dir * clampf(way.length(), minf(MIN_LEN, longest), longest)


## 회피 성공 순간 지금 치고 있는 적(HitLog.cur)을 적어 둔다. 친 적이 안 적힌 공격은 공격 중인 가장 가까운 적, 그것도 없으면 옛 표시를 지운다.
## 화살 회피는 반격을 열지 않으므로 적지 않는다.
static func _note_foe(fb: Feedback, pos: Vector2) -> void:
	if fb.player.last_evade_ranged:
		return
	var foe := MetaRef.valid(HitLog.cur) as Enemy
	if foe == null:
		foe = _nearest(fb.get_tree(), pos, true)
	var kit := fb.skill_caster.kit if fb.skill_caster else null
	if foe == null:
		fb.player.remove_meta(FOE)
	else:
		fb.player.set_meta(FOE, [foe.get_instance_id(), EnemyAttack.now_sec() + (kit.counter_window if kit else 1.0)])


## 이 반격이 받아친 적: 회피로 적어 둔 적(반격 시간 안) → 공격 중인 가장 가까운 적(우두머리 받아치기 신호) → 가장 가까운 적.
static func foe_of(fb: Feedback, pos: Vector2) -> Enemy:
	var note: Array = fb.player.get_meta(FOE, [])
	if note.size() == 2 and EnemyAttack.now_sec() <= float(note[1]) and is_instance_id_valid(int(note[0])):
		var held := instance_from_id(int(note[0])) as Enemy
		if held and held.is_inside_tree():
			return held
	var busy := _nearest(fb.get_tree(), pos, true)
	return busy if busy else _nearest(fb.get_tree(), pos, false)


static func _nearest(tree: SceneTree, pos: Vector2, attacking: bool) -> Enemy:
	var best: Enemy = null
	var best_d := INF
	if tree:
		for node in tree.get_nodes_in_group(Enemy.GROUP):
			var e := node as Enemy
			if e and (not attacking or (e.attack and e.attack.is_busy())):
				var dd := e.global_position.distance_squared_to(pos)
				if dd < best_d:
					best_d = dd
					best = e
	return best
