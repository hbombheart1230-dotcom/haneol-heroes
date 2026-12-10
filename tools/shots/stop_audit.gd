extends SceneTree
## 멈춤 점검 (시험판 9 "와장창 끊김 살짝 여전 — 연출인지 끊김인지 헷갈림"): 영웅 하나로 한산에서 20초 싸우며
## GameTime.stop이 걸린 곳·길이·배율을 모두 적는다 (GameTime.tracing). 시뮬은 멈춤을 끄니 실제 판(main)으로 돈다.
## 싸움: 1.5초마다 둘레 병사 넷, 가까운 적에게 걸어가 탭 연타, 3초마다 회피 성공 → 8프레임 뒤 반격,
## 2.5초마다 가까운 적에게 내닫기, 6초마다 4번 다 모아 쏘기. 시계는 프레임 수 (기계 속도와 상관없이 같은 판).
## godot --headless --path . --fixed-fps 60 -s res://tools/shots/stop_audit.gd -- <영웅 id> [초] [묶기 초] [늘 거는 멈춤 길이 초]
## 출력: [stop] 줄(한 번 멈춤마다) + [stop-sum] 부른 곳별 횟수·멈춘 시간 합 + 이어 붙은 멈춤(앞 멈춤이 끝나고 0.15초 안) 수.

const DT := 1.0 / 60.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := StringName(args[0]) if args.size() > 0 else &"yi_sun_sin"
	var secs := float(args[1]) if args.size() > 1 else 20.0
	var merge := float(args[2]) if args.size() > 2 else -1.0
	var keep := float(args[3]) if args.size() > 3 else -1.0
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var frame := [0]
	GameTime.clock = func() -> int: return int(frame[0] * 1000.0 / 60.0)
	var main: Node = await ShotStage.open(self, &"hansan_1592", hero)
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var grunt := load("res://data/enemies/waegun_soldier.tres") as EnemyData
	if merge >= 0.0:
		GameTime.merge_gap_ms = int(merge * 1000.0)  # 비교: 이 판에서만 묶기 값
	if keep >= 0.0:
		GameTime.merge_keep_s = keep  # 이보다 긴 멈춤은 늘 건다
	GameTime.trace.clear()
	GameTime.tracing = true
	var n := int(secs * 60.0)
	var tap := 0.0
	for i in n:
		frame[0] += 1
		var t := i * DT
		if i % 90 == 0:
			for k in 4:
				sp.spawn_at(grunt, player.global_position + Vector2.from_angle(TAU * k / 4.0 + t) * 130.0)
		var near := _nearest(get_nodes_in_group(Enemy.GROUP), player.global_position)
		if near:
			var to := near.global_position - player.global_position
			player.set_move_input(to.normalized() if to.length() > 110.0 else Vector2.ZERO)
			player.facing = to.normalized()
			tap -= DT
			if tap <= 0.0 and to.length() <= 180.0:
				tap = 0.2
				caster.combo_tap()
			if i % 150 == 75 and to.length() > 140.0:
				player.request_dash(to.normalized())
		if i % 180 == 30:
			player.register_evade()
		if i % 180 == 38:
			caster.cast(SkillCaster.Slot.COUNTER)
		if i % 360 == 200 and caster.is_ready(SkillCaster.Slot.CHARGE):
			caster.cast(SkillCaster.Slot.CHARGE, 1.0)
		await process_frame
	GameTime.tracing = false
	var by := {}
	var chained := 0
	var last_end := -1000
	var stalled := 0.0
	var skipped := 0
	for e in GameTime.trace:
		if e.size() > 4 and e[4]:
			skipped += 1
			print("[stop] %s t %.2f dur %.3f MERGED from %s" % [hero, e[0] / 1000.0, e[1], e[3]])
			continue
		var at: int = e[0]
		var dur: float = e[1]
		var sc: float = e[2]
		var src: String = e[3]
		print("[stop] %s t %.2f dur %.3f scale %.2f from %s" % [hero, at / 1000.0, dur, sc, src])
		var row: Array = by.get_or_add(src, [0, 0.0])
		row[0] += 1
		row[1] += dur * (1.0 - sc)
		stalled += dur * (1.0 - sc)
		if at - last_end >= 0 and at - last_end <= 150:
			chained += 1
		last_end = maxi(last_end, at + int(dur * 1000.0))
	for src in by:
		print("[stop-sum] %s from %s: %d times, stalled %.2fs" % [hero, src, by[src][0], by[src][1]])
	print("[stop-total] %s %.0fs merge %.2f keep %.3f: %d stops (%d merged away), stalled %.2fs (%.1f%%), chained %d" % [hero, secs, GameTime.merge_gap_ms / 1000.0, GameTime.merge_keep_s, GameTime.trace.size() - skipped, skipped, stalled, stalled / secs * 100.0, chained])
	GameTime.clock = Callable()  # 정적 변수에 람다를 남긴 채 끝내면 double free (134)
	quit()


func _nearest(list: Array, at: Vector2) -> Enemy:
	var best: Enemy = null
	for x in list:
		var e := x as Enemy
		if e and is_instance_valid(e) and not e.health.is_dead() and (best == null or e.global_position.distance_squared_to(at) < best.global_position.distance_squared_to(at)):
			best = e
	return best
