class_name BossCalls
extends RefCounted
## 우두머리·중간 우두머리가 그 전장의 원거리 대형을 부른다 (WaveSetData.call_formation, 막판 긴장감; 신호는 외침·북·흔들림 + 들어오는 쪽 가장자리 인주 CallEdge):
## 우두머리는 체력 boss_call_hp 문턱마다 boss_call_count 묶음 (한 번에 여러 문턱을 넘으면 넘은 문턱 몫을 모두),
## 중간 우두머리 셋은 하나가 쓰러질 때마다 (남은 셋이 있으면) mid_calls까지.
## 부르기는 판이 돌고 있고·처치 연출이 아니고·강화 고르기 중이 아니고·부른 쪽이 살아 있고 (우두머리는 단계 전환 무적이 아닐 때) 나온다.
## 동시 상한은 보지 않는다 (사용자 2026-12-01 시험판 9 "대형은 다 나오게": 자리가 없어 다시 시도하다 버려지던 부르기가 많았다 —
## 화면이 붐벼도 대형은 선다). 잠깐 막히면 call_retry초 뒤 다시 (call_tries번까지, 매번 다시 확인).


## 맞은 뒤 (Enemy, 살아 있을 때): 우두머리 체력 문턱을 넘었으면 부른다.
static func on_damaged(e: Enemy) -> void:
	if e.data == null or not e.data.is_boss:  # 보스 틀(와키자카)도 다시 부름 (12-11 사용자 "사이드 몹이 쏟아졌는데 왜 없냐", 60d6b7fa 되돌림)
		return
	var sp := e.get_parent() as EnemySpawner
	var ws := _waves_of(sp)
	if ws == null or ws.call_formation == null:
		return
	var frac := float(e.health.current) / maxf(e.health.max, 1)
	var done := int(e.get_meta(&"boss_calls", 0))
	var n := 0
	while done < ws.boss_call_hp.size() and frac <= ws.boss_call_hp[done]:
		n += ws.boss_call_count[done] if done < ws.boss_call_count.size() else 1  # 여러 문턱을 한 번에 넘으면 넘은 몫을 모두
		done += 1
	e.set_meta(&"boss_calls", done)
	if n > 0:
		call_out(sp, ws, n, func() -> Enemy: return e if is_instance_valid(e) and not e.health.is_dead() else null, "boss")


## 적이 쓰러짐 (생성기): 중간 우두머리 셋 가운데 하나면 (남은 셋이 있을 때) 한 번.
static func on_killed(e: Enemy, sp: EnemySpawner) -> void:
	if e.data == null or e.data.is_boss or e.data.boss_feel == null or e.has_meta(BossFrenzyRoar.SUMMONED):  # 광폭이 부른 정예는 중간 우두머리 셋 부르기와 무관
		return
	var ws := _waves_of(sp)
	if ws == null or ws.call_formation == null:
		return
	var done := int(sp.get_meta(&"mid_calls", 0))
	if done >= ws.mid_calls or _mid_alive(sp) == null:
		return
	sp.set_meta(&"mid_calls", done + 1)
	call_out(sp, ws, 1, func() -> Enemy: return _mid_alive(sp), "mid")  # 다시 시도 때도 남은 중간 우두머리가 있어야


## 대형 n묶음을 부른다: caller()가 살아 있는 부른 이를 돌려줄 때만. 첫 묶음이 나올 때 외침·북·흔들림.
## kind: 기록 칸 (EnemySpawner.formation_counts "boss"·"mid").
static func call_out(sp: EnemySpawner, ws: WaveSetData, n: int, caller: Callable, kind: String = "boss") -> void:
	var state := {"shouted": false, "kind": kind, "gen": sp.zone_gen}
	for k in n:
		_try(sp, ws, caller, state, ws.call_tries)


static func _try(sp: EnemySpawner, ws: WaveSetData, caller: Callable, state: Dictionary, left: int) -> void:
	if not is_instance_valid(sp) or not sp.is_inside_tree():
		return
	var who: Enemy = caller.call()
	if who == null or not sp.active or _player_down(sp) or sp.zone_gen != int(state.get("gen", sp.zone_gen)):  # 부른 이가 없거나 판이 끝났거나 구역을 넘겼으면 대기 부르기도 버린다
		sp.formation_counts["dropped"] += 1
		return
	if who.phase_invuln <= 0.0 and not sp.finale_playing() and not _choosing(sp):
		if not state.shouted:
			state.shouted = true
			BossChaseDash.interrupt(who)  # 부르는 외침: 따라붙는 내닫기는 그만둔다
			_shout(ws, who)
		var q := CallQueue.of(sp)
		var held := q.resting_for_formation()  # 대형 간격 때문에 밀린 묶음은 기다리는 사이 부른 이가 쓰러져도 선다 (수는 그대로)
		q.push(func() -> bool: return _spawn_now(sp, ws, caller, state, held))  # 대형은 한 순간 하나, 나머지는 줄 (CallQueue)
	elif left > 1:
		sp.formation_counts["retry"] += 1
		var ref: WeakRef = weakref(sp)  # 다시 하기로 생성기가 먼저 사라질 수 있다
		sp.get_tree().create_timer(ws.call_retry, false).timeout.connect(func() -> void: _try(ref.get_ref() as EnemySpawner, ws, caller, state, left - 1))
	else:
		sp.formation_counts["dropped"] += 1


## 줄 차례가 온 묶음: 부른 이·판·구역이 그대로면 세운다 (아니면 버림). 단계 전환 무적·처치 연출·강화 고르기 중이면
## 차례를 미룬다 (false, 줄 앞에 그대로 — Codex 2026-12-01). 반환: 끝났으면(섰거나 버림) true.
static func _spawn_now(sp: EnemySpawner, ws: WaveSetData, caller: Callable, state: Dictionary, held: bool = false) -> bool:
	if not is_instance_valid(sp) or not sp.is_inside_tree():
		return true
	var who: Enemy = caller.call()
	if (who == null and not held) or not sp.active or _player_down(sp) or sp.zone_gen != int(state.get("gen", sp.zone_gen)):
		sp.formation_counts["dropped"] += 1
		return true
	if (who != null and (who.phase_invuln > 0.0 or BossBigBeat.active(who))) or sp.finale_playing() or _choosing(sp):
		return false  # 큰 박자 동안도 차례를 미룬다
	var b := FormationSpawn.spawn(sp, ws.call_formation)
	if b:
		CallQueue.of(sp).formation_stood()
	sp.formation_counts[state.get("kind", "boss") if b else "dropped"] += 1
	if b and is_instance_valid(sp.target):
		CallEdge.flash(sp, b.anchor - sp.target.global_position)  # 들어오는 쪽 가장자리 붉은 인주
	return true


static func _shout(ws: WaveSetData, who: Enemy) -> void:
	var fb := Feedback.instance
	if fb == null:
		return
	fb.play(&"gugak_kill", 0.0)  # 북 (파일이 있을 때만)
	fb.add_trauma(fb.feel.poise_trauma * 0.6)
	if fb.fx and ws.call_label != "":
		fb.fx.add_label(who.global_position + Vector2(0, -who.body_radius * EnemySprite.look(who) * 2.4), ws.call_label, Ink.SEAL)


static func _mid_alive(sp: EnemySpawner) -> Enemy:
	if not is_instance_valid(sp):
		return null
	for n in sp.get_children():
		var m := n as Enemy
		if m and m.data and m.data.boss_feel != null and not m.data.is_boss and m.health and not m.health.is_dead():
			return m
	return null


static func _player_down(sp: EnemySpawner) -> bool:
	var t := MetaRef.valid(sp.target)
	return t == null or (t is Player and (t as Player).is_dead())


## 강화 고르기 중인가 (부르기를 미룰 때, 다른 부르기 파일도 쓴다).
static func choosing(sp: EnemySpawner) -> bool:
	return _choosing(sp)


static func _choosing(sp: EnemySpawner) -> bool:
	var main := sp.get_parent()
	return main != null and main.has_method("is_choosing") and main.is_choosing()


static func _waves_of(sp: EnemySpawner) -> WaveSetData:
	return sp.waves.data if sp and sp.waves else null
