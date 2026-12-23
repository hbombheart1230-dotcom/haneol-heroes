extends SceneTree
## 광폭 새 기술 영상 (12-23): 포효가 끝나는 순간부터 8초. 영웅은 예고를 보고 0.35초 뒤 걸어서만 비킨다 (내닫기·무적 없음) — 맞으면 줄에 남는다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/frenzy_skill_clip.gd -- <out> <전장 id> <영웅 id> [난이도 0|1|2] [old]
## eat = 비키지 않고 맞음 · eatdash = 맞고 0.25초 뒤 대장 쪽으로 내달음 (배 튕기기 27) · bare = 깔린 바닥 그림을 숨김 (그리기 전/후 견주기)
## old = 새 붓 획 없이 (그 대장의 지금 그림, 그리기 호출 견주기). f_000.png + times.txt, 친 뒤 .10초 원본 z_*.png. 줄: FSKILL

const SECS := 8.0
const REACT := 0.35

var _out := ""
var _n := 0
var _draws: Array[int] = []
var _since := 99.0
var _hot: Array[int] = []


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out + "/f")
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	VfxRng.seed_for_test(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	FrenzyRoll.override = FrenzyRoll.legacy()
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 200:
		await process_frame
	var mode := int(a[3]) if a.size() > 3 else 0
	SkillGrowthData.mode = mode
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	for c in main.get_children():
		if c is ZoneHop:
			(c as ZoneHop).jump_last()  # 우두머리 구역 바닥에서 (27)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	e.difficulty_mode = mode
	var data := BossFrenzySkill.data_of(e)
	if a.size() > 4 and a[4] == "old":
		data.line = null
		data.fan = null
		data.slam = null
		data.ring = null
	if e.data.boss_feel.fixed_giant == null:  # 고정 거대형은 제자리에
		e.global_position = Vector2(0, -90)
	p.global_position = e.global_position + Vector2(0, 180)
	for i in 240:
		await _idle(e, p)
	e.phase_index = e.data.phases.size()
	e.attack.cancel()
	e.attack._chained = false
	e.attack.hold_left = 0.0
	e.health.current = int(e.health.max * 0.5)
	BossFrenzy.check(e, 0.5)
	for i in 1500:
		if e.data.boss_feel.fixed_giant == null:  # 물러서다 전장 끝까지 가면 화면 끝에 잘린다
			e.global_position = Vector2(0, -90)
		p.global_position = e.global_position + Vector2(0, 330 if e.data.boss_feel.fixed_giant else 170)
		await _idle(e, p)
		if e.has_meta(BossFrame.RETURNED):
			break
	await _film(e, p)
	quit()


func _idle(e: Enemy, p: Player) -> void:
	p.health.current = p.health.max
	p.grant_invulnerability(0.05)
	e.health.current = maxi(e.health.current, int(e.health.max * 0.5))
	await process_frame


func _film(e: Enemy, p: Player) -> void:
	var a := e.attack
	var times := FileAccess.open(_out + "/f/times.txt", FileAccess.WRITE)
	var serial := a.windup_serial - 1  # 첫 예고는 포효가 끝나는 틱에 이미 떴다
	var strikes := a.strikes
	var told := 0.0
	var way := Vector2.ZERO
	var at := 0.0
	for i in int(SECS * 60.0):
		var hp := p.health.current
		if a.windup_serial != serial:  # 새 예고: 가장 짧게 나가는 쪽을 정하고 반응 시간만큼 서 있는다
			serial = a.windup_serial
			told = 0.0
			way = _exit_dir(a, p.global_position)
			print("FSKILL %.2f초 예고 '%s' %.2f 새 기술 %s 거리 %.0f" % [at, a.data.move_name, a._windup_total, BossFrenzySkill.is_move(a.data), e.global_position.distance_to(p.global_position)])
		told += 1.0 / 60.0
		var how := OS.get_cmdline_user_args()[-1]
		var fling := BossDebuff.of(e) as BossFling
		if how == "eatdash" and fling and fling.gone >= 0.25 and not p.is_dashing():
			p.request_dash((e.global_position - p.global_position).normalized())
		if how.ends_with("bare"):  # bare · eatbare: 바닥·디버프 그림만 숨김
			for n: Node in [BossDebuff.floor_of(e), MetaRef.live(e, BossDebuff.VIEW)]:
				if n is CanvasItem:
					(n as CanvasItem).hide()
		if fling or not BossFrenzySkill.is_move(a.data):
			how = ""
		var out := not how.begins_with("eat") and a.state == EnemyAttack.State.WINDUP and told >= REACT and a.contains(p.global_position)
		var wet := BossDebuff.floor_of(e)
		p.set_move_input(way if out else (_on_wet(wet, p) if wet else Vector2.ZERO))
		_wet = _wet + 1.0 / 60.0 if wet else 0.0
		_since += 1.0 / 60.0
		if a.strikes != strikes:
			strikes = a.strikes
			_since = 0.0
			print("FSKILL %.2f초 침 '%s' 맞음 %s" % [at, a.last_struck.move_name, a.last_hit])
		await RenderingServer.frame_post_draw
		at += 1.0 / 60.0
		var img := root.get_texture().get_image()
		if i % 2 == 0:  # 30장/초 (60장이면 gif가 100MB를 넘었다)
			img.save_png("%s/f/f_%03d.png" % [_out, _n])
			times.store_line("%d f" % roundi(i * 1000.0 / 60.0))
			_n += 1
		if _since >= 0.1 and _since < 0.1 + 1.0 / 60.0 and a.last_struck and BossFrenzySkill.is_move(a.last_struck):
			img.save_png("%s/z_%03d.png" % [_out, _n])
		var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		_draws.append(calls)
		if _since < 0.7:
			_hot.append(calls)
		if p.health.current < hp:
			print("FSKILL %.2f초 영웅 체력 -%d" % [at, hp - p.health.current])
		p.health.current = p.health.max
		e.health.current = maxi(e.health.current, int(e.health.max * 0.45))
	times.close()
	_draws.sort()
	_hot.sort()
	print("FSKILL 그리기 %s 중간 %d 최대 %d · 친 뒤 .7초 중간 %d 최대 %d" % [e.data.id, _draws[_draws.size() / 2], _draws[-1], _hot[_hot.size() / 2] if _hot else 0, _hot[-1] if _hot else 0])


var _wet := 0.0


## 미끄러운 바닥 (27): 반 초 서 있다가 0.7초 가로질러 걷고, 손을 떼 밀려가고, 그다음 가장 가까운 마른 자리로 내닫는다.
func _on_wet(f: SlipField, p: Player) -> Vector2:
	if f is Whiteout:  # 눈보라: 1초 대장을 보고 서 있다가 바람을 등지고 걷는다
		return f.dir * 0.6 if _wet > 1.1 and _wet < 2.0 else Vector2.ZERO
	if f is VenomGrass:  # 독풀: 0.9초 풀 속으로 걸어 들어가 서 있다가 대장 쪽으로 베며 걷는다
		var to := (f.boss.global_position - p.global_position).normalized()
		if _wet < 0.9:
			return (f.global_position - p.global_position).normalized() if p.global_position.distance_to(f.global_position) > 60.0 else Vector2.ZERO
		if fmod(_wet, 0.28) < 1.0 / 60.0:
			(p.get_node(^"SkillCaster") as SkillCaster).combo_tap()
		return to if p.global_position.distance_to(f.boss.global_position) > 130.0 else Vector2.ZERO
	if _wet < 0.5:
		return Vector2.ZERO
	var s := signf((p.global_position - f.global_position).dot(f.dir.orthogonal()))
	if _wet < 1.1:
		return -f.dir.orthogonal() * (s if s != 0.0 else 1.0)
	if _wet > 1.6 and f is IceSheet and not p.is_dashing() and f.covers(p.global_position):
		p.request_dash((p.global_position - f.global_position).normalized())
	if _wet > 1.6 and f is WetDeck and not p.is_dashing():
		var to := (f as WetDeck).nearest_dry(p.global_position)
		if to != Vector2.INF and to.distance_to(p.global_position) > 70.0:
			p.request_dash((to - p.global_position).normalized())
	return Vector2.ZERO


## 걸어서 가장 빨리 나가는 방향 (16방향, 8px씩).
func _exit_dir(a: EnemyAttack, from: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var near := INF
	for i in 16:
		var d := Vector2.from_angle(TAU * i / 16.0)
		var s := 0.0
		while s < 400.0 and s < near and a.contains(from + d * s):
			s += 8.0
		if s < near:
			near = s
			best = d
	return best
