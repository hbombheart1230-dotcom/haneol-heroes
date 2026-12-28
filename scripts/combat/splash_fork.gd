class_name SplashFork
extends RefCounted
## 세종 문자탄 갈래 (사용자 14.1 "스플래쉬를 티가 나게 쪼개져서 한 명씩 더 때린다던가"): 맞은 적에서 붓 획이 갈라져
## 가까운 적 forks명에게 차례로(gap초씩) 튄다. 갈래마다 맞은 적→다음 적 붓 획·작은 별빛·오르는 글자 소리·피해.
## 대상 고르기(pick)는 순수 계산이라 따로 시험한다. 튀는 순간 적이 사라졌으면 그 갈래는 건너뛴다.


## 맞은 자리 at에서 반경 radius 안 살아 있는 적 중 가까운 순 forks명 (맞은 적 hit·자동 과녁 아닌 적 빼고).
static func pick(tree: SceneTree, hit: Enemy, at: Vector2, radius: float, forks: int, min_dist: float = 0.0) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if tree == null or forks <= 0 or radius <= 0.0:
		return out
	var cand: Array = []
	for e in tree.get_nodes_in_group(Enemy.GROUP):
		var en := e as Enemy
		if en == null or en == hit or not is_instance_valid(en) or en.is_queued_for_deletion():
			continue
		if en.data and en.data.get("auto_target") == false:
			continue  # 목책처럼 자동 공격이 고르지 않는 적은 갈래도 안 튄다 (Projectile.splash와 같음; get = 칸 없는 가지에서도 돎)
		var h := en.get_node_or_null("Health") as Health
		var d := en.global_position.distance_to(at)
		if h == null or not h.is_alive() or d > radius or d <= min_dist:  # min_dist 안 = 둘레 번짐이 이미 맞힘
			continue
		if not StrongestFoe.seen(en):
			continue  # 튈 적을 고르는 것이니 화면에 보이는 적만
		cand.append([d, en])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in mini(forks, cand.size()):
		out.append(cand[i][1])
	return out


## 갈래를 차례로 튀긴다 (가까운 적부터, i번째는 gap*(i+1)초 뒤; gap 0이면 바로). 반환: 고른 적 수.
static func run(tree: SceneTree, hit: Enemy, at: Vector2, d: BasicAttackData, dmg: int, radius: float, min_dist: float = 0.0) -> int:
	var targets := pick(tree, hit, at, radius, d.ranged_splash_forks, min_dist)
	var host: Node = hit.get_parent() if is_instance_valid(hit) and hit.get_parent() else tree.current_scene  # 적 무리 (판 동안 남음)
	var from := at
	for i in targets.size():
		var to_ref: WeakRef = weakref(targets[i])
		var src := from
		var k := i
		var fire := func() -> void: _strike(to_ref, src, d, dmg, k)
		if d.ranged_splash_fork_gap <= 0.0:
			fire.call()
		else:
			TickDelay.after(host, d.ranged_splash_fork_gap * (i + 1), fire)  # 피해라 물리 틱으로 (SceneTree 타이머는 시뮬에서 안 돎)
		from = targets[i].global_position  # 사슬처럼: 다음 갈래는 앞 적에서 (한 명씩 더 때림이 보이게)
	return targets.size()


static func _strike(to_ref: WeakRef, from: Vector2, d: BasicAttackData, dmg: int, k: int) -> void:
	var o: Object = to_ref.get_ref()
	if o == null or not is_instance_valid(o) or not (o is Enemy):
		return
	var en: Enemy = o
	if en.is_queued_for_deletion():
		return
	var h := en.get_node_or_null("Health") as Health
	if h == null or not h.is_alive():
		return
	var to := en.global_position
	var fb := Feedback.instance
	var more := d.ranged_splash_fork_base > 0 and k >= d.ranged_splash_fork_base  # 패로 늘어난 갈래
	if fb and fb.fx:
		if more:
			fb.fx.add_slash(from, to, d.ranged_splash_fork_width * d.ranged_splash_fork_more_width, d.ranged_splash_fork_time, d.ranged_splash_fork_ink)
		fb.fx.add_slash(from, to, d.ranged_splash_fork_width, d.ranged_splash_fork_time, d.ranged_splash_fork_color)
	h.damage(dmg)
	Feedback.vfx_burst(d.ranged_splash_vfx, to, (to - from).normalized(), 0, d.ranged_splash_fork_mark * (d.ranged_splash_fork_more_mark if more else 1.0))
	if fb and d.ranged_splash_fork_sfx != &"":
		fb.play(d.ranged_splash_fork_sfx, 0.02, 1.0 + 0.12 * k)
