class_name BossBinds
extends RefCounted
## 우두머리마다 고유한 묶기 (사용자 고른 안, boss_identity_options.md §1 — "광개토 보스는 밀어내고, 세종 보스는 막아 두고"):
##  - 만주 밀어내기 (wall_slam_root): 밀친 영웅이 벽·장애물에 막혀 덜 밀렸으면 그 자리에 짧게 묶인다 ("꽝").
##  - 경복궁 막아 두기 (path_walls): 돌진이 지나간 길 양옆에 목책이 잠깐 선다. 예고 동안 그 자리에 먹 그림자.
##  - 초충도 늪 (patch_at_mouth): 혀로 끌어온 자리(입 앞)에 진흙 늪.
## 값은 EnemyAttackData "묶기" 칸. EnemyActions가 부른다.


## 밀친 뒤 (EnemyActions.control): 밀림이 끝날 때 덜 밀렸으면 (벽·장애물) 묶고 흔든다.
static func wall_slam(e: Enemy, d: EnemyAttackData, p: Player) -> void:
	if d.wall_slam_root <= 0.0 or d.push_distance <= 0.0 or not p.is_inside_tree():
		return
	var from := p.global_position
	var want := d.push_distance * p.cc_taken_scale()  # 실제로 민 거리 (광개토 가 버티기면 줄어든 만큼 — 빈 땅에서 '덜 밀림'으로 묶지 않게, 검토 12-08)
	var ref: WeakRef = weakref(e)  # 밀친 적이 먼저 지워질 수 있다
	TickDelay.after(p, d.pull_time + 0.05, func() -> void:  # 물리 틱으로 (SceneTree 타이머는 시뮬에서 안 돎, sim_parity #5)
		if not is_instance_valid(p) or p.is_dead():
			return
		if p.global_position.distance_to(from) < want * 0.6:  # 벽에 막혀 덜 밀림
			var by := ref.get_ref() as Node2D
			if not p.cc_guard.finish_root(by if by else p, d.wall_slam_root, 0.0):
				return  # 묶이지 않으면 꽝 연출도 없음
			var fb := Feedback.instance
			if fb:
				fb.add_trauma(fb.feel.poise_trauma)
				fb.play(&"thud", 0.0)
				if fb.fx:
					fb.fx.add_label(p.global_position + Vector2(0, -80), "꽝", Ink.INK, 44))


## 돌진 길 양옆 벽 자리 (aim_origin → 돌진 끝, 양쪽).
## reach ≥ 0이면 돌진이 실제로 멈출 거리(벽·걸을 수 있는 곳 끝에 잘림)까지만 늘어놓는다 (전체 길이로 놓으면 잘린 끝에 몰려 쌓임, 독립 검토).
static func wall_spots(a: EnemyAttack, d: EnemyAttackData, reach: float = -1.0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := maxi(d.path_wall_count, 1)
	var side := a.aim_dir.orthogonal() * (d.width * 0.5 + d.path_wall_side)
	var length := d.length if reach < 0.0 else minf(d.length, reach)
	for i in n:
		var at := a.aim_origin + a.aim_dir * length * (float(i) + 0.5) / n
		out.append(at + side)
		out.append(at - side)
	return out


## 돌진이 실제로 멈출 거리 (EnemyActions.charge_stop: 걸을 수 있는 곳·장애물에 잘림). 예고 그림자와 벽이 같은 자리를 쓴다.
static func wall_reach(e: Enemy, d: EnemyAttackData) -> float:
	var a := e.attack
	return a.aim_origin.distance_to(EnemyActions.charge_stop(e, a.aim_origin + a.aim_dir * d.length))


## 예고 시작 (EnemyActions.on_windup): 벽이 설 자리에 먹 그림자 (예고가 끝나면 스스로 사라짐).
static func tell(e: Enemy) -> void:
	var d := e.attack.data if e.attack else null
	var sp := e.get_parent() as EnemySpawner
	if d == null or d.path_walls == null or sp == null:
		return
	var t := PathWallTell.new()
	t.enemy = e
	t.attack_data = d
	sp.add_child(t)


## 돌진이 끝남 (EnemyActions.on_attack_result): 길 양옆에 벽을 세운다 (그 벽 전체 수 path_wall_cap까지).
static func raise_walls(e: Enemy, d: EnemyAttackData) -> void:
	var sp := e.get_parent() as EnemySpawner
	if d.path_walls == null or sp == null:
		return
	var alive := 0
	for c in sp.get_children():
		if c is Enemy and (c as Enemy).data == d.path_walls and not (c as Enemy).health.is_dead():
			alive += 1
	var spots := wall_spots(e.attack, d, wall_reach(e, d))
	spots.append_array(screen_spots(e, d, e.attack.charge_end()))  # 어려움+: 멀리 선 원거리 영웅 앞 가리개
	for at in spots:
		if alive >= d.path_wall_cap:
			break
		var w := sp.spawn_at(d.path_walls, at)
		if w:
			alive += 1
			Lifetime.attach(sp, w, d.path_wall_life)


## 가리개 자리 (path_wall_screen_*): 돌진 끝(from)에서 영웅이 path_wall_screen_min보다 멀면, 둘 사이 영웅 쪽에 가로로 n개.
## n은 우두머리 고유 수단 단계(EnemySpawner.boss_level — 보통에서도 장을 따름)로 고른다.
static func screen_spots(e: Enemy, d: EnemyAttackData, from: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var p := MetaRef.valid(e.target) as Node2D
	if d.path_wall_screen_by_level.is_empty() or p == null:
		return out
	var sp := e.get_parent() as EnemySpawner
	var lv := sp.boss_level if sp else e.difficulty_level  # 우두머리 고유 수단 단계 (보통에서도 장, 메인 12-08)
	var n := d.path_wall_screen_by_level[clampi(lv, 0, d.path_wall_screen_by_level.size() - 1)]
	var to := p.global_position - from
	if n <= 0 or to.length() < d.path_wall_screen_min:
		return out
	var mid := from + to * d.path_wall_screen_at
	var side := to.normalized().orthogonal()
	for i in n:
		out.append(mid + side * (float(i) - (n - 1) * 0.5) * d.path_wall_screen_gap)
	return out


## 늪·장판 자리: patch_at_mouth면 적 입 앞 (영웅 쪽), 아니면 예고 자리.
static func patch_point(e: Enemy, d: EnemyAttackData) -> Vector2:
	if not d.patch_at_mouth:
		return e.attack.target_point
	var p := MetaRef.valid(e.target) as Node2D
	var dir := (p.global_position - e.global_position).normalized() if p else Vector2.DOWN
	return e.global_position + dir * (e.body_radius * e.size_mult + 50.0)
