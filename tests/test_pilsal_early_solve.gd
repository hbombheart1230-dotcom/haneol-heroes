extends GdUnitTestSuite
## 필살 답을 창이 열리자마자 풀어도 그로기가 끝나면 대장이 곧 다시 싸운다 (Codex 23 중간 1: 답 창 7초만큼 걸어 둔 멈춤이 남아 몇 초 멍하던 것).
## 필살 답이 있는 모든 우두머리 자료를 훑는다 — 새 답이 생겨도 저절로 들어온다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const SOON := 1.0  # 멍해도 되는 초

var player: Player
var sp: EnemySpawner
var now := 100.0
var _held := 0.0


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(player)
	player.set_physics_process(false)
	player.health.max = 100000
	player.health.current = 100000
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


## 답이 있는 우두머리 자료들.
func _bosses() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + f) as EnemyData
		if d and d.is_boss and d.boss_feel and d.boss_feel.big_beat and d.boss_feel.frame and d.boss_feel.frame.pilsal_answer:
			out.append(d)
	return out


## 지금 도는 답을 게임이 세는 길 그대로 푼 것으로 만든다. 그런 길이 없는 답(날아올 것을 기다림 등)은 풀림을 바로 부른다.
func _solve(b: Enemy) -> void:
	for key: StringName in [&"pilsal_lob", &"pilsal_stamp", &"pilsal_lure"]:
		if b.has_meta(key):
			(b.get_meta(key) as RefCounted).set(&"won", true)
			return
	if not _kill_targets(b):
		b.remove_meta(BossPilsalAnswer.UNTIL)
		BossPilsalAnswer.break_now(b)


## 서 있는 답 물체를 모두 쓰러뜨린다. 하나라도 있었으면 true.
func _kill_targets(b: Enemy) -> bool:
	var any := false
	for w: Variant in b.get_meta(BossPilsalAnswer.TARGETS, []):
		if is_instance_valid(w) and not (w as Enemy).health.is_dead():
			(w as Enemy).health.kill()
			any = true
	return any


## 대장과 남은 것을 바로 치운다 (다음 대장이 빈 전장에서 시작하게 — 갈다합은 둘레가 조용해야 필살을 건다).
func _drop(_b: Enemy) -> void:
	for c in sp.get_children():
		if c is Enemy or c is EnemyArrow or c is BossMark or c is FuseBlast:
			c.free()
	EnemyAttack.active_windups = 0


func _step(b: Enemy, bb: BossBigBeat) -> void:
	b._physics_process(DT)
	BossBreak.tick(b, DT)
	bb.tick(DT)
	b.health.current = maxi(b.health.current, roundi(b.health.max * 0.9))
	now += DT


## 창이 열리자마자 풀고, 그로기와 끝 밀쳐내기 뒤 평소 쉬는 시간을 넘겨 멍하니 있은 초 (-1 = 답 창이 안 열림, 99 = 10초 안에 안 침).
func _gap(d: EnemyData) -> float:
	var b: Enemy = sp.spawn_at(d, Vector2.ZERO)
	b.set_physics_process(false)
	player.global_position = Vector2(0, 110)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	var bb := BossBigBeat.attach(b, d.boss_feel.big_beat)
	bb.clock.pending = true
	bb.left = 0.0
	for i in 60:  # 걸릴 때까지 (갈다합은 조용해지기를 잠깐 기다릴 수 있음)
		bb.tick(DT)
		now += DT
		if BossPilsalAnswer.answering(b):
			break
	if not BossPilsalAnswer.answering(b):
		_drop(b)
		return -1.0
	_solve(b)
	var t := 0.0
	while t < 4.0 and not b.has_meta(BossFrame.GROGGY):
		_step(b, bb)
		if BossPilsalAnswer.answering(b):  # 하나씩 솟는 답 (모용희 도장)은 다음 것도
			_kill_targets(b)
		t += DT
	assert_bool(b.has_meta(BossFrame.GROGGY)).override_failure_message("%s 그로기가 안 열림" % d.id).is_true()
	while t < 12.0 and (b.has_meta(BossFrame.GROGGY) or b.is_stunned()):
		_step(b, bb)
		t += DT
	_held = b.attack.hold_left  # 그로기 뒤에 남은 멈춤
	# 그로기 끝 밀쳐내기(BossGroggyBurst)는 멈춤을 무시하고 바로 나간다 → 그것이 끝난 뒤부터 잰다
	while t < 16.0 and (b.attack.state != EnemyAttack.State.READY or b.has_meta(BossGroggyBurst.PENDING)):
		_step(b, bb)
		t += DT
	var cool := b.attack._cooldown  # 평소 쉬는 시간은 그대로 (그것까지는 멍한 것이 아님)
	var gap := 0.0
	while gap < 10.0 and b.attack.state != EnemyAttack.State.WINDUP:
		_step(b, bb)
		gap += DT
	_drop(b)
	return maxf(gap - cool, 0.0) if gap < 10.0 else 99.0


func test_boss_fights_again_soon_after_an_early_solve() -> void:
	var seen := 0
	var late := PackedStringArray()
	var skipped := PackedStringArray()
	for d in _bosses():
		var g := _gap(d)
		print("[early-solve] %s 답 %d 창 %.1f초: 그로기 뒤 남은 멈춤 %.2f · 밀쳐내기 뒤 멍 %.2f초" % [d.id, d.boss_feel.frame.pilsal_answer.kind, d.boss_feel.frame.pilsal_answer.time, _held, g])
		if g < 0.0:
			skipped.append(String(d.id))
			continue
		seen += 1
		if g > SOON or _held > 0.1:
			late.append("%s 멈춤 %.2f 멍 %.2f초" % [d.id, _held, g])
	assert_int(seen).is_greater_equal(6)  # 실제로 훑었는지
	assert_array(skipped).override_failure_message("답 창이 안 열려 못 잰 대장: %s" % ", ".join(skipped)).is_empty()
	assert_array(late).override_failure_message("그로기 뒤 멍한 대장: %s" % ", ".join(late)).is_empty()


## 광폭 외침·단계 전환이 걸어 둔 멈춤은 답을 풀어도 그대로.
func test_break_keeps_a_phase_hold() -> void:
	var b: Enemy = sp.spawn_at(load("res://data/enemies/mukpodo_squirrel.tres"), Vector2.ZERO)
	b.set_physics_process(false)
	b.attack.hold_left = 5.0
	b.phase_invuln = 2.0
	BossPilsalAnswer.break_now(b)
	assert_float(b.attack.hold_left).is_equal_approx(5.0, 0.001)
