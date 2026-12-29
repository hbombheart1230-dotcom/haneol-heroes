class_name BossStaging
extends Node
## 보스전 박자·연출 진행 (EnemyData.boss_feel이 있는 보스만, 수치는 BossFeelData).
## 보스가 나오면 EnemySpawner 아래에 붙는다 (보스가 죽어도 처치 연출을 끝까지 하려고 보스 밖에 둔다).
##   등장: intro_hold 동안 치지 않음, 보스 공격은 화면 안에서만 시작, 다음 공격은 거리·직전 종류로 고른다.
##   단계 전환(BossPhases.enter가 부름): 보스·영웅 모두 transition_hold 동안 치지도 맞지도 않음 →
##     pick_delay 뒤 강화 고르기 → summon_delay 뒤 부하 (보스 뒤, 최대 max_minions).
##   처치(Main이 BossStaging.finish로 부름): 남은 부하 흩어짐, 영웅 무적, 느린 시간·확대·한지 번짐, finale_time 뒤 승리.
##   중간 보스(boss_feel이 있는 정예, is_boss 아님): 죽으면 스스로 짧은 처치 연출 — 남은 부하·나타나는 중인 자리를 지워
##     물결이 끝나게 하고, 생성기는 멈추지 않는다 (승리 아님).

const META := &"boss_staging"

var feel: BossFeelData
var boss: Enemy
var spawner: EnemySpawner
## 예약된 일 [남은 시간(초, 게임 시간), Callable]. 단계 전환 때만 생긴다.
var _events: Array = []
## 주기 소환까지 남은 시간 (BossFeelData.summon_every, 꺼져 있으면 INF).
var _summon_left: float = INF
## 따라붙는 내닫기 (feel.chase_dash가 있을 때).
var chase: BossChaseDash
## 큰 박자 (feel.big_beat가 있을 때).
var big_beat: BossBigBeat
## 고정 거대형 (feel.fixed_giant가 있을 때).
var giant: FixedGiant


## 보스에 붙인다 (boss_feel이 없으면 아무것도 하지 않음).
static func attach(sp: EnemySpawner, e: Enemy) -> BossStaging:
	if e == null or e.data == null or e.data.boss_feel == null:
		return null
	var s := BossStaging.new()
	s.name = "BossStaging"
	s.feel = e.data.boss_feel
	s.boss = e
	s.spawner = sp
	sp.add_child(s)
	e.set_meta(META, s)
	s.chase = BossChaseDash.attach(e, sp, s.feel.chase_dash)
	s.big_beat = BossBigBeat.attach(e, s.feel.big_beat)
	if s.big_beat and s.chase:
		s.big_beat.chase_busy = s.chase.busy
	s.giant = FixedGiant.attach(e, sp, s.feel.fixed_giant)
	GiantFrame.attach(e)  # 거인 화면 맞추기 (카메라만, 12-17)
	s._setup_attack()
	if s.feel.summon_every > 0.0:
		s._summon_left = s.feel.summon_first if s.feel.summon_first >= 0.0 else s.feel.summon_every
	if s.feel.chase_speed > 0.0:
		e.move_speed = s.feel.chase_speed  # 쉬지 않고 쫓아오는 우두머리
	if not e.data.is_boss:
		e.killed.connect(s._on_mid_killed, CONNECT_ONE_SHOT)
	return s


## 중간 우두머리가 죽었다: 무리(다른 중간 우두머리)가 아직 살아 있으면 조용히 빠지고, 마지막이면 처치 연출로 물결을 끝낸다.
func _on_mid_killed(_e: Enemy) -> void:
	if not group().is_empty() or (is_instance_valid(boss) and boss.has_meta(BossFrenzyRoar.SUMMONED)):  # 광폭이 부른 정예: 조용히 빠진다 (우두머리 싸움은 계속)
		_events.clear()
		queue_free()
		return
	play_finale(Callable(), false)


## 같은 생성기 아래 살아 있는 다른 중간 우두머리 (BossStaging이 붙은 정예).
func group() -> Array:
	var out: Array = []
	for c in spawner.get_children():
		var o := c as Enemy
		if o and o != boss and not o.health.is_dead() and o.data and not o.data.is_boss and of(o) != null:
			out.append(o)
	return out


## 같은 물리 틀 안에서 무리 목록을 한 번만 (중간 우두머리마다 생성기 자식 전체를 도는 n×n, 대장전 S20 걸음 비용 12-29).
## 목록은 BossStaging이 붙은 살아 있는 비우두머리 전부, 각자는 제 몸만 뺀다 — group()과 같은 결과.
static var _staged_frame := -1
static var _staged_n := -1
static var _staged_by := 0
static var _staged_roster := -1
static var _staged: Array = []


func group_cached() -> Array:
	var f := Engine.get_physics_frames()
	var n := spawner.get_child_count()
	var by := spawner.get_instance_id()
	if f != _staged_frame or n != _staged_n or by != _staged_by or EnemySteer.roster != _staged_roster:
		_staged_frame = f
		_staged_n = n
		_staged_by = by
		_staged_roster = EnemySteer.roster
		_staged = []
		for c in spawner.get_children():
			var o := c as Enemy
			if o and not o.health.is_dead() and o.data and not o.data.is_boss and of(o) != null:
				_staged.append(o)
	var out: Array = []
	for o in _staged:
		if o != boss and is_instance_valid(o) and not o.health.is_dead():
			out.append(o)
	return out


static func of(e: Enemy) -> BossStaging:
	if e == null or not is_instance_valid(e) or not e.has_meta(META):  # get_meta(기본값)는 없으면 오류를 찍는다
		return null
	var raw: Variant = e.get_meta(META)  # 스스로 사라진 뒤일 수 있다: 풀린 객체를 as로 바꾸면 출시 엔진이 죽는다
	return raw if is_instance_valid(raw) else null


## 보스 처치 뒤 승리 (done). 연출이 있는 보스면 finale_time 뒤, 없으면 바로.
static func finish(e: Enemy, done: Callable) -> void:
	var s := of(e)
	if s and is_instance_valid(s) and s.is_inside_tree():
		s.play_finale(done)
	else:
		done.call()


func _setup_attack() -> void:
	var a := boss.attack
	if a == null:
		return
	a.pick_by_range = feel.pick_by_range
	if not boss.data.is_boss:  # 중장: 바로 앞 공격의 첫 타도 되풀이하지 않는다 (대장은 이미 0%라 그대로)
		a.set_meta(BossPatternPicker.FRESH_HEAD, boss.data.preferred_range)
	if feel.onscreen_margin >= 0.0 or feel.group_windup_cap > 0 or _big_one() or chase:
		a.start_check = can_start
	if a.pick_by_range and not a.patterns.is_empty():
		a.set_patterns(a.patterns)
	for d: EnemyAttackData in BossDraw.picks_of(boss.data):  # 이 판에 뽑힌 기술: 처음 쓸 때 외침 + 예고 더 길게
		a.first_use[d.draw_name] = feel.draw_pool.first_windup_extra if feel.draw_pool else 0.3
	a.on_first_use = BossDraw.announce.bind(boss)
	DrawnMoveDue.setup(boss)
	a.hold(feel.intro_hold)


## 공격을 시작해도 되는지: 화면 안이고, 무리 가운데 예고 중인 수가 group_windup_cap 아래.
func can_start(pos: Vector2) -> bool:
	if chase and chase.busy():  # 따라붙는 예고·내닫기 중엔 치지 않는다
		return false
	if feel.onscreen_margin >= 0.0 and not on_screen(pos) and not offscreen_ok(boss.attack.data):
		return false
	if feel.group_windup_cap > 0:
		var busy := 0
		for o: Enemy in group():
			if o.attack and o.attack.state == EnemyAttack.State.WINDUP:
				busy += 1
		if busy >= feel.group_windup_cap:
			return false
	if _big_one() and is_group_big(boss.attack.data):
		for o: Enemy in group():
			if o.attack and o.attack.state == EnemyAttack.State.WINDUP and is_group_big(o.attack.data):
				return false  # 무리 큰 수는 한 번에 하나 (K3). data = 고른 다음 공격 (회복 끝에 고름), 예고는 begin에서 곧장 WINDUP이라 같은 틱 뒤 중장도 봄
	return true


## 화면 밖에서도 시작해도 되는 수인가 (BossFeelData.onscreen_free).
func offscreen_ok(d: EnemyAttackData) -> bool:
	return d != null and not feel.onscreen_free.is_empty() and feel.onscreen_free.has(String(d.resource_name))


## 무리 큰 수 하나 규칙을 쓰나: 중장(대장 아님)만 — 대장 싸움은 그대로.
func _big_one() -> bool:
	return feel.group_big_one and boss.data and not boss.data.is_boss


## 무리 큰 수: 데이터 표시(group_big) 또는 뽑기 기술 (K3).
static func is_group_big(d: EnemyAttackData) -> bool:
	return d != null and (d.group_big or d.draw_name != "")


## 보스가 화면 안(가장자리에서 onscreen_margin 안쪽)인지. 카메라가 없으면(테스트) 늘 true.
func on_screen(pos: Vector2) -> bool:
	var half := spawner.view_half() if spawner and spawner.is_inside_tree() else Vector2.INF
	var p := MetaRef.valid(spawner.target if spawner else null) as Node2D
	if half == Vector2.INF or p == null:
		return true
	var off := (pos - p.global_position).abs()
	var m := feel.onscreen_margin * BossHush.hold_scale(boss)  # 보스 틀: 화면 가장자리 문턱도 붙잡기 배율만큼 (BossFrameData.hold_scale)
	return off.x <= half.x - m and off.y <= half.y - m


## 단계 전환: 치지도 맞지도 않는 한 박자 → 강화 → 부하.
func on_phase(ph: BossPhaseData) -> void:
	var f := BossFrame.of(boss)
	var hold := f.frenzy_transition_hold if f and f.frenzy_transition_hold >= 0.0 and BossFrenzy.on(boss) else feel.transition_hold  # 광폭 안 단계 넘김은 짧게 (12-22)
	if boss.attack:
		boss.attack.hold(hold)
	if feel.phase_anim != &"":
		EnemySprite.show_pose(boss, feel.phase_anim, hold)  # 군령 외침
	boss.phase_invuln = maxf(boss.phase_invuln, ph.invuln_time)
	var p := MetaRef.valid(spawner.target) as Player
	if p:
		p.grant_invulnerability(hold)
	if feel.phase_pick:
		_events.append([feel.pick_delay, func() -> void: spawner.breather.emit(false)])
	_events.append([feel.summon_delay, summon.bind(ph.summon)])


## 부하 부르기: 보스 뒤(영웅 반대편) 부채꼴에, 이미 있는 부하·예고와 합쳐 max_minions까지.
func summon(list: Array) -> void:
	if not is_instance_valid(boss) or boss.health.is_dead():  # 보스 틀도 단계 부르기 (12-11, 60d6b7fa 되돌림)
		return
	list = FoeHuntOnly.kept(list)
	var room := feel.max_minions - minion_count()
	var n := mini(list.size(), maxi(room, 0))
	var p := MetaRef.valid(spawner.target) as Node2D
	var back := (boss.global_position - p.global_position).normalized() if p else Vector2.UP
	if back == Vector2.ZERO:
		back = Vector2.UP
	var spread := deg_to_rad(feel.summon_spread_deg)
	for i in n:
		var a := 0.0 if n == 1 else lerpf(-spread * 0.5, spread * 0.5, float(i) / (n - 1))
		var at := boss.global_position + back.rotated(a) * feel.summon_distance
		var r := feel.summon_distance
		spawner.warn_spawn(list[i], spawner.safe_point(at, boss.global_position, r * 0.7, r + 80.0), false, i * spawner.group_spread)  # 한 프레임에 몰리지 않게


## 살아 있는 부하 + 나타나는 중인 자리.
func minion_count() -> int:
	var n := maxi(spawner.alive_count() - (1 if is_instance_valid(boss) and not boss.health.is_dead() else 0), 0) + spawner._warnings
	if not feel.cap_counts_group:  # 무리(다른 중간 우두머리)는 빼고 부른 부하만
		n -= group().size()
	return maxi(n, 0)


func _physics_process(delta: float) -> void:
	if is_instance_valid(boss):  # 처치 연출 동안 연출이 우두머리보다 오래 남는다
		BossPhases.tick(boss)  # 미룬 단계 넘김 (예고 중이었으면 READY에서) — 박자 부르기보다 먼저 (단계 부르기와 겹치지 않게), 광폭보다 먼저
		BossFrenzy.tick(boss)  # 광폭이 켜질 때 예고·회복 중이었으면 READY에서 공격 목록 갈아 끼우기
		BossFrenzySkill.tick(boss, delta)  # 광폭 새 기술: 포효 뒤 첫 공격, 그 뒤 몇 초마다 (밀고 당기기보다 먼저)
		BossFarWind.tick(boss, delta)  # 멀리 있는 영웅을 끌어당기는 바람 (12-25)
		BossFrenzyShove.tick(boss, MetaRef.valid(spawner.target) as Node2D)  # 광폭 밀고 당기기 (BossFrenzyData.shove_every, 0이면 안 함)
		FrenzySummons.tick(boss, spawner, delta)  # 광폭 중 무작위 무리·대형 (BossFrenzyData.summon_every)
		BossFrenzyRoar.tick(boss, delta)  # 광폭 채우기 외침·정예 부르기
		GiantForm.tick(boss, delta)  # 거인 변신 (광폭 외침과 같이: 조짐 → 변신 → 충격파)
		GiantOpening.tick(boss, delta)  # 발 구르기 뒤 빈틈 줄이기
		FrenzyCry.tick(boss, delta)  # 광폭 중 공격 사이 가끔 외침 (소리만, 게임 장면에서만)
	if is_instance_valid(boss):
		BossBreak.tick(boss, delta)  # 무력화 게이지 다시 차기·끝
		BossCounter.tick(boss, spawner)  # 카운터 신호 금빛 창
		BossEscort.tick(boss, spawner)  # 호위: 어려움 빈틈 메우기 · 지옥 정해진 겹침
		BossShake.tick(boss)  # 몸에 걸린 글자 고리·풀벌레 떨쳐내기
	if big_beat:
		big_beat.tick(delta)
	if giant:
		giant.tick(delta)  # 큰 박자 뒤 (물때 시작을 같은 틱에 본다)
	_tick_rhythm(delta)
	if is_instance_valid(boss) and boss.data and not boss.data.is_boss:  # 중간 우두머리 무리: 졸병에게서 예고 자리를 비워 둔다
		if EnemyThink.stage_fresh(self):  # 늦은 틀의 둘째 걸음부터는 앞 값 그대로 (WindupReserve._by에 남아 있다)
			WindupReserve.note(self, WindupReserve.for_group([boss] + group_cached(), feel.group_windup_cap))
	else:
		WindupReserve.note(self, 0)
	if chase and is_instance_valid(chase):
		chase.tick(delta)
	var i := 0
	while i < _events.size():
		_events[i][0] -= delta
		if _events[i][0] <= 0.0:
			var f: Callable = _events[i][1]
			_events.remove_at(i)
			f.call()
		else:
			i += 1


## 처치 연출 (실제 시간): 남은 부하·화살 정리, 영웅 무적, 느린 시간·확대·한지 번짐, finale_time 뒤 done.
## final = false(중간 보스)면 생성기를 멈추지 않고, 나타나는 중인 자리만 지운다. 승리 연출도 없다 (부하 정리·무적·물결 붙잡기만).
func play_finale(done: Callable, final: bool = true) -> void:
	_events.clear()
	var p := MetaRef.valid(spawner.target) as Player
	if p:
		p.grant_invulnerability(feel.finale_time + (1.0 if final else 0.0))
	if final:
		spawner.active = false  # 나타나는 중인 부하는 나오지 않는다
	else:
		var wait := maxf(feel.finale_time, EnemyDeathPose.total_time(boss.data) if is_instance_valid(boss) else 0.0)  # 쓰러진 몸이 다 사라질 때까지
		spawner.finale_until_ms = maxi(spawner.finale_until_ms, GameTime.now_ms() + int(wait * 1000.0))  # 연출 동안 물결이 끝나지 않는다
	for c in spawner.get_children():
		if c is SpawnWarning and not final:
			spawner._warnings = maxi(spawner._warnings - 1, 0)
			c.queue_free()
		elif c is Enemy and c != boss and not (c as Enemy).health.is_dead() and (final or not ((c as Enemy).data and (c as Enemy).data.is_boss)):
			c.set_meta(BossFlag.NO_CREDIT, true)  # 정리로 쓰러진 군기는 꺾기 몫 없음
			PilsalChainGauge.before_cleanup(c as Enemy)
			(c as Enemy).health.kill()  # 중간 우두머리 연출은 무대 우두머리를 쓰러뜨리지 않는다
		elif c is EnemyArrow:
			c.queue_free()
	var tree := get_tree()
	if final:  # 승리 연출(느린 시간·확대·번쩍·북·먹·붓글씨 '승리')은 마지막 우두머리만 (사용자 2026-11-30: 중간 우두머리는 빼)
		if BossFall.on(boss):  # 쓰러지는 몸이 보이는 대장: 숨 한 번 멈추고 제 빠르기로 (12-24)
			var bd := BossFallData.get_default()
			GameTime.stop_world(tree, bd.hush + bd.hush_back, bd.hush_scale, bd.hush_back, true, 0.0, &"boss_finale")
		else:
			GameTime.stop_world(tree, feel.finale_slow_time + feel.finale_slow_back, feel.finale_slow_scale, feel.finale_slow_back, true, 0.0, &"boss_finale")
		BossFinaleFx.play(Feedback.instance, feel)
	tree.create_timer(feel.finale_time, false, false, true).timeout.connect(func() -> void:
		if done.is_valid():
			done.call()
		queue_free())


## 주기 소환 (BossFeelData.summon_every): 우두머리가 새 공격을 시작할 수 있을 때 외침 한 박자 → 부하.
func _tick_rhythm(delta: float) -> void:
	if _summon_left == INF or not is_instance_valid(boss) or boss.health.is_dead():  # 보스 틀도 주기 부르기 (12-11, 60d6b7fa 되돌림)
		return
	_summon_left -= delta
	if _summon_left > 0.0 or (boss.attack and boss.attack.state != EnemyAttack.State.READY) or (chase and chase.busy()) or BossBigBeat.active(boss) or BossFrenzySkill.alone(boss) or BossFarWind.blowing(boss):
		return  # 공격·따라붙는 내닫기 중엔 끝날 때까지 미룬다
	_summon_left = feel.summon_every
	var list := rhythm_list(boss)
	if list.is_empty() or minion_count() >= feel.max_minions:
		return
	if boss.attack:
		boss.attack.hold(feel.summon_cue)
	if feel.phase_anim != &"":
		EnemySprite.show_pose(boss, feel.phase_anim, feel.summon_cue)
	_events.append([feel.summon_cue * 0.5, summon.bind(list)])


## 주기 소환에 부를 부하: 지금 단계의 summon (1단계면 첫 단계 전환의 것), 없으면 빈 배열.
static func rhythm_list(e: Enemy) -> Array:
	if e == null or e.data == null or e.data.phases.is_empty():
		return []
	var ph: BossPhaseData = e.data.phases[clampi(e.phase_index - 1, 0, e.data.phases.size() - 1)]
	return FoeHuntOnly.kept(ph.summon)  # 적장 사냥: 부를 졸병이 없으면 외침 박자도 없이 바로 공격
