class_name PilsalWindowRig
extends GdUnitTestSuite
## 필살 답 창 시험 공용 (test_pilsal_window_phase · test_frenzy_climax_once): 답이 있는 모든 우두머리를 게임 길(BossStaging 틱)로 세우고 굴린다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var player: Player
var sp: EnemySpawner
var now := 100.0
var _lent: PilsalAnswerData  # 광폭 절정에만 답이 있는 대장(소다): 창 시험 동안 첫 필살도 큰 것으로 빌림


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
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func after_test() -> void:
	_give_back_first()
	FrenzyRoll.override = null
	EnemyAttack.active_windups = 0
	EnemyAttack.clock = Callable()


func _bosses() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if d and d.is_boss and d.boss_feel and d.boss_feel.big_beat and d.boss_feel.frame and d.boss_feel.frame.pilsal_answer:
			out.append(d)
	out.append(BossModePick.with_mode(load("res://data/enemies/noryang_shimazu.tres"), load("res://data/enemies/boss_modes/noryang_shimazu_counter.tres")))
	return out


## 게임처럼 세운다 (BossStaging까지). 필살을 걸어 답을 기다리는 데까지.
func _open(d: EnemyData, flag := false, arm := true) -> Enemy:
	sp = EnemySpawner.new()
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	sp.boss_data = d
	var b := sp.spawn_boss()
	b.set_physics_process(false)
	b.global_position = Vector2.ZERO
	player.global_position = Vector2(0, 110)
	b.phase_invuln = 0.0
	b.attack.state = EnemyAttack.State.READY
	b.attack.hold_left = 0.0
	b.attack._cooldown = 0.0
	if flag:  # 와키 필살은 군기가 서 있어야
		var f := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres"), Vector2(200, 0))
		f.set_physics_process(false)
		b.set_meta(BossFrame.PLANTS, [weakref(f)])
	if arm:
		var ad := BossPilsalAnswer.data_of(b)
		if ad and not ad.big_first:
			_lent = ad
			ad.big_first = true
		_arm(b)
	return b


func _arm(b: Enemy) -> void:
	var bb := BossBigBeat.of(b)
	bb.state = BossBigBeat.State.WAIT
	bb.clock.pending = true
	bb.clock.gap_left = 0.0  # 필살 사이 쉼(pilsal_min_gap)은 여기서 안 본다
	bb.left = 0.0
	for i in 90:
		bb.tick(DT)
		now += DT
		if BossPilsalAnswer.answering(b) or PilsalCounterAnswer.on(b):
			return


func _waiting(b: Enemy) -> bool:
	return not b.has_meta(BossPilsalAnswer.SMALL) and (BossPilsalAnswer.answering(b) or PilsalCounterAnswer.on(b))


func _step(b: Enemy, n: int = 1) -> void:
	for i in n:
		b._physics_process(DT)
		BossStaging.of(b)._physics_process(DT)
		now += DT


func _hurt_to(b: Enemy, frac: float) -> void:
	b.health.current = maxi(floori(b.health.max * frac), 1)
	BossPhases.on_damaged(b)


func _solve(b: Enemy) -> void:
	for key: StringName in [&"pilsal_lob", &"pilsal_vine", &"pilsal_lure", &"pilsal_trap"]:
		if b.has_meta(key):
			(b.get_meta(key) as RefCounted).set(&"won", true)
			return
	if PilsalCounterAnswer.on(b):
		PilsalCounterAnswer.blocked(b, BossPilsalAnswer.data_of(b))
		return
	b.remove_meta(BossPilsalAnswer.UNTIL)
	BossPilsalAnswer.break_now(b)


func _give_back_first() -> void:
	if _lent:
		_lent.big_first = false
	_lent = null


func _drop() -> void:
	_give_back_first()
	sp.free()
	EnemyAttack.active_windups = 0
