extends RefCounted
## 영웅 화력 재기 틀의 세계 한 틱 (tests/hero_dps_rig.gd에서 나눔): 손으로 굴리는 동안 엔진이 돌리지 않는 것들을 돌리고, 피해 출처를 단다.
##  - 기술이 시험 노드 아래 붙인 노드: 스크립트의 _physics_process·_process (WaveRake·OrbitGlyphs·SummonCritter·EnemyFling·장판 등)
##  - TickDelay ('몇 초 뒤 한 번', 영웅 밑에도 붙는다 — 광개토 벼락·순신 해룡 뒤따름·반격 용 등): 무리 GROUP을 틱마다 (SimWorld.tick_world와 같은 길)
##  - 트윈: 프레임 끝처럼 한 걸음 (SimWorld.flush와 같은 길). SceneTree 타이머(create_timer)는 손으로 못 돌린다 — 피해에는 안 쓴다 (12-22 확인).
## 출처: 기술 진행(SkillRun)은 진행마다 그 칸 이름으로 돌린다 (AttribRuns). TickDelay는 붙는 순간의 출처로 done을 감싼다.

## 진행마다 출처를 달아 돌리는 SkillRuns (SkillRuns.tick과 같은 몸, 출처만 더함).
class AttribRuns extends SkillRuns:
	var rig  # HeroDpsRig (출처 src, slot_label)

	func tick(delta: float, on_done: Callable) -> void:
		for entry in list.duplicate():
			var run: SkillRun = entry[1]
			rig.src = rig.slot_label(int(entry[0]))
			var done := run.tick(delta)
			if run.announce_early and run.announce_hits < 0 and not run.cancelled:
				run.announce_hits = run.hits
				on_done.call(entry[0], run.hits)
			if done:
				list.erase(entry)
				if run.freeze_token:
					CastFreeze.end(run.freeze_token, GameTime.now_ms(), CastFreezeData.get_default())
				if run.announce_hits < 0 and not run.cancelled:
					on_done.call(entry[0], run.hits)


## 시전기의 진행 목록을 출처 다는 것으로 바꾼다 (진행이 없을 때, setup 직후).
static func attribute_runs(rig, caster: SkillCaster) -> void:
	var r := AttribRuns.new()
	r.rig = rig
	r.list = caster.runs.list
	caster.runs = r


## 새로 붙는 노드에 출처를 단다. TickDelay면 done을 감싸 부를 때 그 출처로 (누가 돌리든).
static func tag(rig, n: Node) -> void:
	if n.has_meta(&"dps_src"):
		return
	var label: String = rig.src
	n.set_meta(&"dps_src", label)
	if n is TickDelay and rig.wrap_delays:
		var d := n as TickDelay
		var inner := d.done
		d.done = func() -> void:
			var was: String = rig.src
			rig.src = label
			if inner.is_valid():
				inner.call()
			rig.src = was


## 시험 노드 아래 영웅·적·시전기·생성기·처음부터 있던 것 밖의 노드 한 틱. 투사체는 맞힘까지 손으로 (list = 적).
static func tick_children(rig, suite: Node, skip: Dictionary, list: Array, dt: float) -> void:
	for c in suite.get_children():
		if not is_instance_valid(c) or c.is_queued_for_deletion() or skip.has(c) or c is Enemy or c is TickDelay or c is EnemySpawner:
			continue
		rig.src = String(c.get_meta(&"dps_src", "기타"))
		if c is Projectile:
			tick_projectile(c as Projectile, list, dt)
			continue
		var m := script_methods(rig.methods, c)
		if m[0] and c.is_physics_processing():
			c.call(&"_physics_process", dt)
		if m[1] and is_instance_valid(c) and not c.is_queued_for_deletion() and c.is_processing():
			c.call(&"_process", dt)


## TickDelay 무리 한 틱 (출처는 tag가 감싼 done이 단다).
static func tick_delays(tree: SceneTree, dt: float) -> void:
	for d in tree.get_nodes_in_group(TickDelay.GROUP):
		if is_instance_valid(d) and not d.is_queued_for_deletion():
			(d as TickDelay).tick(dt)


## 트윈 한 걸음 (프레임 끝 흉내).
static func step_tweens(tree: SceneTree, dt: float) -> void:
	for tw in tree.get_processed_tweens():
		if tw.is_valid() and tw.is_running():
			tw.custom_step(dt)


static func tick_projectile(pr: Projectile, list: Array, dt: float) -> void:
	pr._physics_process(dt)
	if pr.is_queued_for_deletion() or pr.ignore_collisions:
		return
	for e in list:
		if is_instance_valid(e) and not e.health.is_dead() and not pr.has_meta(&"hit_%d" % e.get_instance_id()) \
				and pr.hit_reach(e.global_position) <= BossSim.HURT_R:
			pr.set_meta(&"hit_%d" % e.get_instance_id(), true)
			pr._on_area_entered(e.get_node("HurtBox2D"))
			if pr.ignore_collisions:
				break


## 노드 스크립트(와 그 부모 스크립트)가 [_physics_process, _process]를 정의하는지 (스크립트마다 한 번 본다).
static func script_methods(cache: Dictionary, c: Node) -> Array:
	var s: Script = c.get_script()
	if s == null:
		return [false, false]
	if not cache.has(s):
		var names := {}
		for m in s.get_script_method_list():
			names[m["name"]] = true
		cache[s] = [names.has("_physics_process"), names.has("_process")]
	return cache[s]


## 물리 프레임 문 (12-22 실제 판 견주기에서 찾음): 순신 해룡참 '한 마무리에 한 번' 문은 Engine.get_physics_frames 차이로 연다
## (haeryong_skill.gd:60 storm_blades·:80 counter_follow, FOLLOW_GAP_FRAMES). 손 틀은 판 내내 엔진 프레임이 안 늘어 문이 한 번만 열렸다
## (실제 판 대비 순신 −39%). 손 틀 프레임으로 FOLLOW_GAP_FRAMES가 지나면 표시를 지워 게임처럼 다시 열리게 한다.
const FRAME_GATES := [&"yi_follow_frame", &"yi_storm_frame"]


static func frame_gates(rig, p: Node) -> void:
	rig.frame += 1
	for k: StringName in FRAME_GATES:
		if not p.has_meta(k):
			rig.gates.erase(k)
		elif not rig.gates.has(k):
			rig.gates[k] = rig.frame
		elif rig.frame - int(rig.gates[k]) >= HaeryongSkill.FOLLOW_GAP_FRAMES:
			p.remove_meta(k)
			rig.gates.erase(k)
