class_name ChainRun
extends RefCounted
## 구루시마 사슬 답 한 판 (12-22 큰 밀기): 진짜 main 장면에서 첫 큰 필살을 게임 길 그대로 걸고, 사람 같은 봇이 사슬로 달려가 친다.
## 갈고리가 박히고 react초 뒤에야 움직이고(반응), 내닫기는 dashes번까지, 닿으면 탭 연타(taps) 또는 자동 평타만. 영웅은 피해 무적 (마지막 칼만 맞음).
## 재기(chain_reach.gd)와 영상(chain_run_clip.gd)이 같이 쓴다. 예전 가지에서도 돌게 새 클래스 이름은 쓰지 않는다 (메타 이름만).

const OPEN := &"pilsal_hinder_open"

var hero := &"yi_sun_sin"
var mode := 0  # 0 보통 · 1 어려움 · 2 지옥
var spot := Vector2(0, 230)  # 대장에서 본 영웅 자리
var react := 0.35
var dashes := 0
var taps := true
var window := 0.0  # 0보다 크면 답 창을 이 길이로 (걸린 시간을 끝까지 재려고)
var after := 0.0  # 끝난 뒤 더 도는 초 (영상)

var main: Node
var p: Player
var e: Enemy
var t := -1.0  # 답 창 열림 뒤 초 (싸움 시계)
var result := ""  # ok · fail
var end_t := -1.0
var bite_t := -1.0
var first_hit := -1.0
var hits := 0
var far := 0.0  # 박힌 뒤 1초 안 사슬에서 가장 멀었던 거리
var room := -1.0  # 밀 때 잰 갈 수 있는 거리
var where := ""
var pushed := 0.0  # 박힌 뒤 0.45초 동안 밀린 거리
var _hp := -1
var _used := 0
var _at_bite := Vector2.ZERO


func open(tree: SceneTree) -> bool:
	SkillGrowthData.mode = mode
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	main = await ShotStage.open(tree, &"myeongnyang_1597", hero)
	for i in 240:
		await tree.process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	_only(sp, null)
	sp.boss_data = load("res://data/enemies/myeongnyang_kurushima.tres") as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	e = sp.spawn_boss()
	e.difficulty_mode = mode
	e.attack.hold(9999.0)
	for i in 150:
		await tree.process_frame
	sp.active = false
	_only(sp, e)
	var at := e.global_position + spot
	var bn := main.get_node_or_null("HUD/BossBanner") as BossBanner
	for i in 420:
		if bn == null or (bn.mood <= 0.0 and bn._pulse_t >= bn.pulse_time and not bn.banner_visible()):
			break
		p.global_position = at
		await tree.process_frame
	var bb := BossBigBeat.of(e)
	if bb == null or bb.clock == null:
		return false
	if window > 0.0:
		BossPilsalAnswer.data_of(e).time = window
		BossPilsalAnswer.data_of(e).time_by_level = PackedFloat32Array()
	bb.clock.pending = true
	bb.left = 0.0
	e.attack.hold_left = 0.0
	for i in 60 * 14:
		if BossPilsalAnswer.answering(e):
			return true
		p.global_position = at
		p.set_move_input(Vector2.ZERO)
		await tree.process_frame
	return false


func _only(sp: EnemySpawner, keep: Enemy) -> void:
	for c in sp.get_children():
		if c is Enemy and c != keep:
			c.free()


func chain() -> Enemy:
	for w: Variant in e.get_meta(BossPilsalAnswer.TARGETS, []):
		if is_instance_valid(w) and not (w as Enemy).health.is_dead():
			return w as Enemy
	return null


## 화면 프레임마다 한 번 (봇 판단). 다 끝났으면 false.
func step() -> bool:
	if not is_instance_valid(e) or not is_instance_valid(p):
		return false
	var now := EnemyAttack.now_sec()
	if e.has_meta(OPEN):
		t = now - float(e.get_meta(OPEN))
	elif t >= 0.0 and end_t < 0.0:
		t += 1.0 / 60.0
	if result == "":
		if int(e.get_meta(BossPilsalAnswer.OK, 0)) > 0:
			result = "ok"
			end_t = t
		elif int(e.get_meta(BossPilsalAnswer.FAIL, 0)) > 0:
			result = "fail"
			end_t = t
	if result != "":
		p.set_move_input(Vector2.ZERO)
		after -= 1.0 / 60.0
		return after > 0.0
	var w := chain()
	if w == null:
		p.set_move_input(Vector2.ZERO)
		return true
	var off := w.global_position - p.global_position
	if bite_t < 0.0:
		bite_t = t
		_at_bite = p.global_position
		_hp = w.health.current
		room = float(e.get_meta(&"pilsal_hinder_room", -1.0))
		where = "boss %s hero %s chain %s" % [Vector2i(e.global_position), Vector2i(p.global_position), Vector2i(w.global_position)]
		where = where.replace(", ", "_")
	if t - bite_t <= 0.45:
		pushed = p.global_position.distance_to(_at_bite)
	if t - bite_t <= 1.0:
		far = maxf(far, off.length())
	if w.health.current < _hp:
		hits += 1
		first_hit = t if first_hit < 0.0 else first_hit
		_hp = w.health.current
	if t - bite_t < react:
		p.set_move_input(Vector2.ZERO)
		return true
	var aa := p.get_node("AutoAttack") as AutoAttack
	var melee := aa.stats().use_melee
	var reach := aa.stats().melee_range if melee else 70.0
	p.set_move_input(off.normalized() if off.length() > reach * 0.75 else Vector2.ZERO)
	if _used < dashes and off.length() > reach + 120.0 and not p.is_dashing() and not p.hinder.walk_blocked() and p.request_dash(off.normalized()):
		_used += 1
	if taps and (off.length() <= reach if melee else RangedAim.target(aa, aa.enemies()) == w):
		TapChain.tap(p.get_node("SkillCaster") as SkillCaster)
	return true


func close(tree: SceneTree) -> void:
	main.queue_free()
	for i in 5:
		await tree.process_frame
