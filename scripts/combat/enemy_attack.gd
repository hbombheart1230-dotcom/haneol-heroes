class_name EnemyAttack
extends RefCounted
## 적의 예고 공격 상태 머신 (순수 로직). 대기 → 예고 → 타격 → 경직 → 대기. 예고 시작·타격 넘김은 EnemyAttackPhase.
## 회피 성공(회피 반격의 시작점):
## - 예고 중 대시로 예고 영역 밖으로 나가는 그 순간 즉시 (무적·반격이 바로 시작, 실기기 피드백)
## - 또는 타격 순간 대시 무적으로 영역 안에서 버텼을 때
## 영역 모양·맞힘·회피 판정은 EnemyAttackHit.
## patterns가 있으면 공격마다 다음 패턴으로 바꾼다 (보스).

enum State { READY, WINDUP, RECOVER }
enum Result { NONE, HIT, EVADED, MISSED, FIRED, LAUNCHED }  # LAUNCHED = 돌진 몸이 달리기 시작 (ChargeRun)

## 동시에 예고 중인 공격 수 제한 (적 30마리가 한꺼번에 예고하지 않게).
static var active_windups: int = 0
static var max_concurrent: int = 4
## 그 가운데 한 묶음 일제(북 박자 덤빔·volley 사격)로 시작한 수 — 일제는 통째로 한 자리로 센다 (K5, 12-13).
static var volley_windups: int = 0
## 대시로 원에서 빠져나간 것을 회피로 인정하는 시간(초).
static var escape_window: float = 0.3
## 이 예고가 일제 한 묶음의 한 사람인가 (mark_volley).
var in_volley: bool = false
## 이 적의 난이도 (Enemy._melee_context가 넣는다): 예고 보이기(TellShowData)가 본다.
## 마지막 돌진이 벽·장애물에 막혀 짧게 끝났나 (EnemyActions가 넣음, 이어 달리는 돌진의 꺾임 제한을 푼다).
var last_charge_clipped: bool = false
var tell_level: int = 0
var data: EnemyAttackData
## 무리 공통 규칙 (일제 사격 박자). 없으면 박자 없이 바로 쏜다.
var ai: EnemyAIData
## 순환할 공격 패턴들 (비어 있으면 data 하나만).
var patterns: Array = []
var _pattern_index: int = 0
## 처음 받은 공격 (묶음이 없는 적의 chain_restart가 돌아갈 곳), 이 사슬에서 chain_restart 고리를 지났는지.
var root_data: EnemyAttackData
var _restart_chain: bool = false
var state: State = State.READY
var target_point: Vector2 = Vector2.ZERO
## 사격(SHOOT) 조준 방향과 출발점.
## 빠져나가도 회피가 아닌 자리 (pos) -> bool: 함께 깔린 빠질 길 막기 띠 (BossMark.spawn이 넣는다). 비면 없음.
var escape_blocked: Callable
var aim_dir: Vector2 = Vector2.RIGHT
var aim_origin: Vector2 = Vector2.ZERO
var _timer: float = 0.0
## 이번 회복 전체 길이 (빗나간 돌진은 더 길다).
var _recover_total: float = 0.0
var _cooldown: float = 0.0
var _since_strike: float = 0.0  # 마지막 공격(또는 처음) 뒤 지난 시간: 맞아서 대기를 다시 셀 때의 상한 기준
## 공격마다 마지막으로 친 때 (age 기준, EnemyAttackData.reuse_after → BossPatternPicker.fresh).
var used_at: Dictionary = {}
var strikes: int = 0  # 친 횟수 (공격이 나갈 때마다 1): '그 뒤에 쳤나'를 시계와 무관하게 (BossFrame 그로기 뒤 쉼)
## 시계 (비면 실제 시간): 헤드리스 시뮬레이션이 고정 틱 시간을 넣는다 (실행마다 결과가 바뀌지 않게).
static var clock: Callable
## 예고를 시작할 때마다 1씩 (적마다·모든 예고 합계 — 우두머리 쫓아 내닫기도 더함, BehindTell이 새 예고를 가린다). 판정에는 안 쓴다.
var windup_serial: int = 0
static var windups_started: int = 0
## 이번 예고에서 이미 회피 처리됐는지 (타격 때 다시 처리하지 않음).
var _evaded: bool = false
## 이번 타가 맞아서 '피했을 때만 이어 치기'를 건너뛴다 (EnemyAttackData.follow_if_evaded).
var _skip_follow: bool = false
var _was_inside: bool = false
## 끊긴 뒤 다음 예고가 끊기지 않는 남은 시간 (B1).
var _armor_left: float = 0.0
## 다음 예고를 끊기지 않게 (ImpactFeelData.interrupt_guard_next): 예고를 시작할 때 그 예고 동안 갑옷.
var guard_next: bool = false
## 보스: 켜면 다음 공격을 BossPatternPicker로 고른다 (끄면 차례대로).
var pick_by_range: bool = false
## 보스: 비어 있지 않으면 이 함수(자기 위치) → true일 때만 예고를 시작한다 (화면 안에서만).
var start_check: Callable
## 참이면 지금은 스스로 예고를 시작하지 않는다 (박자 맞춰 쏘는 정예: 북잡이가 북 치는 동안, DrumVolley.strike가 겨눔을 연다; start_check와 따로,
## 중간 우두머리 무리는 BossStaging이 start_check를 쓴다). 이어치기 다음 타(_chained)는 붙잡지 않는다 (철포 대장 3연발, 메인 결정 2026-12-01).
var beat_hold: Callable
## 참이면 새 예고를 시작하지 않는다 (우두머리 큰 한 방 동안, BossHush). 이어치기 다음 타는 붙잡지 않는다 (이미 시작한 묶음).
var hush_hold: Callable
var area_mult: float = 1.0  ## 공격 넓이 배율 (EnemyData.attack_area, AttackArea)
## 참이면 사격이 다 찬 예고에서 쏘지 않고 기다린다 (보스 틀 큰 수 예고 동안, BossFairGate.fire_held). 사격만 본다.
var fire_hold: Callable
## 이 공격이 틱을 돈 판 시간 합 (초, 멈춤·느린 프레임에도 틱 delta만큼만 감, BossHush 미루기 시계).
var age: float = 0.0
## 참이면 큰 한 방 예고를 잠깐 미룬다 (우두머리: 다른 적 예고가 떠 있는 동안 최대 BossHushData.defer_max, BossHush.defer).
var big_defer: Callable
## 비어 있지 않으면 (공격 데이터, 영웅) → 줄 피해 (큰 한 방 BigHit, EnemySetup이 우두머리·중간 우두머리·정예에 건다).
var hit_damage: Callable
## 이 시간(초) 동안은 새 예고를 시작하지 않는다 (등장·단계 전환).
var hold_left: float = 0.0
var _rest_hold := 0.0  # hold_left 가운데 필살 모으기 아닌 몫 (단계 전환·광폭 외침·등장 등)
var _cue_held := false
var _chained: bool = false  # 이어치기 대기 중 (거리 검사 없이 나간다)
## 바로 전에 실제로 친 공격 종류 (-1 = 아직 없음, 끊긴 예고는 세지 않음)와 그 공격 (친 직후 Brace.on_strike가 data를 되돌려도 남는다, 시뮬 기록).
var last_kind: int = -1
var last_struck: EnemyAttackData
## 바로 전 타가 영웅에게 맞았나 · 대장 평타 차례 (CommanderBasic, 없으면 null = 기술만).
var last_hit: bool = false
var hit_kept_follow := false  # 맞혀서만 피한 자리 이어치기를 쉬는 중 (늦은 회피로 봐주면 다시 잇는다, EnemyAttackPhase.forgive)
var basic: CommanderBasic
## 마지막 틱의 영웅 거리 (끊길 때 다음 공격 고르기에 쓴다).
var _last_dist: float = INF
## 우두머리 뽑기 기술(BossDraw)을 처음 쓸 때: 아직 안 쓴 draw_name → 더할 예고(초). on_first_use(data)가 이름을 외친다.
var first_use: Dictionary = {}
var on_first_use: Callable
## 이번 예고 전체 길이 (처음 쓰는 뽑기 기술은 더 길다).
var _windup_total: float = 0.0
## 앞질러 조준 (EnemyAIData.lead_aim_*): Enemy가 매 틱 정한다. 0이면 지금 영웅 자리 그대로.
var lead_k: float = 0.0
var lead_max: float = 0.0
## 이 예고 길이(초)보다 짧은 공격에는 앞질러 조준을 걸지 않는다 (0 = 모두, EnemyAIData.lead_aim_min_windup).
var lead_min_windup: float = 0.0
## 앞질러 쏘기 (성질 LEAD_SHOT, SmartMoves가 정한다): 사격 예고 줄을 영웅이 가던 쪽 앞에. 0이면 지금 자리.
var shot_lead_k: float = 0.0
var shot_lead_max: float = 0.0
## 부채 화살 (성질 FAN_SHOT, SmartMoves가 정한다): 이어 쏘기 마지막 발을 fan_count발 ±fan_deg도로 (SmartMoves.shot_dirs). 1이면 한 발.
var fan_count: int = 1
var fan_deg: float = 0.0
## 접근 중 공격 준비 (EnemyAIData.walkup_*): 사거리 밖 이만큼(px)까지 걸으며 예고를 시작할 수 있다. 0 = 끔.
var walkup_bonus: float = 0.0
var walkup_slam: bool = false
## 내려치기 뛰어들기 대상 (졸병 SLAM, Enemy._melee_context가 넣는다 — EnemySteer.slam_leap).
var slam_leap: bool = false
## 이번 예고 동안 다가갈 거리(px): 예고 시간 동안 같은 속도로 걷는다 (EnemySteer.busy).
var walkup_px: float = 0.0
## 나온 뒤 첫 예고는 일제 사격 박자를 기다리지 않는다 (EnemyAIData.volley_first_free). 한 번 쓰면 꺼진다.
var first_shot_free: bool = false
## 늦게 치기 (성질 LATE_STRIKE, GrowthCounters가 넣는다): 예고가 다 찬 뒤 이만큼(초) 숨을 고르고 친다. 0 = 바로.
var late_hold: float = 0.0
## 물러나며 쏘기 (성질 KITE): 겨누는 동안 이 배율로 뒷걸음 (데이터 kite_while_aiming이 크면 그쪽).
var kite_extra: float = 0.0
var _holding: bool = false
## 비어 있지 않으면 (선 자리) → 예고를 시작해도 되는지 (PocketGuard.shot_ok: 사격은 주머니·가림·화면 밖, 그 밖은 화면 밖 금지).
var shot_gate: Callable
## 이번 예고가 이어치기 다음 타인지 (늦게 치기는 첫 타에만).
var _chain_hit: bool = false


func _init(p_data: EnemyAttackData, initial_cooldown: float = 0.0) -> void:
	data = p_data
	root_data = p_data
	_cooldown = initial_cooldown


## 이어치기 다음 타 차례인지 (READY여도 조합이 안 끝났다 — BossFrenzy가 공격 목록 갈아 끼우기를 기다린다).
func is_chaining() -> bool:
	return _chained


## 지금 예고가 이어치기 뒤따르는 타인지 (begin이 _chained에서 적음; 시뮬 BossMoveTally가 읽는다).
func is_chain_hit() -> bool:
	return _chain_hit


## 마지막 타(예고 끝) 뒤 지난 초 (DrumVolley: 박자를 놓친 철포 대장이 혼자 쏠 때).
func since_strike() -> float:
	return _since_strike


func set_patterns(p_patterns: Array) -> void:
	patterns = AttackArea.sized(self, p_patterns)
	_pattern_index = 0
	_chained = false
	_restart_chain = false
	_skip_follow = false
	if not patterns.is_empty():
		data = patterns[0]
		if pick_by_range:
			data = pick_next(INF)


## seconds초 동안 새 예고를 시작하지 않는다 (더 긴 쪽 유지).
func hold(seconds: float) -> void:
	hold_left = maxf(hold_left, seconds)
	_rest_hold = maxf(_rest_hold, seconds)


## 필살 모으기·답 창(BossBigBeat)이 거는 멈춤. 다른 까닭의 멈춤과 갈라 두어, 창이 닫히면 release_cue가 이 몫만 푼다.
func hold_cue(seconds: float) -> void:
	if not _cue_held:
		_rest_hold = hold_left
		_cue_held = true
	hold_left = maxf(hold_left, seconds)


## 창이 닫혔다 (풀림·실패·단계 전환·광폭·접힘, BossBigBeat._finish·_abort): 모으기 몫을 풀고 다른 멈춤만 남긴다.
func release_cue() -> void:
	if _cue_held:
		_cue_held = false
		hold_left = minf(hold_left, _rest_hold)


func is_shoot() -> bool:
	return data.kind == EnemyAttackData.Kind.SHOOT


## 쉬는 중이면 남은 쉬는 시간을 wait초로 줄인다 (노려 쏘기, GrowthCounters).
func hurry(wait: float) -> void:
	if state == State.READY and _cooldown > wait:
		_cooldown = wait


## 다음 공격까지 남은 대기(쿨다운·멈춤) 초.
func cooldown_left() -> float:
	return maxf(_cooldown, hold_left)


func is_busy() -> bool:
	return state != State.READY


## 0~1 회복 진행률 (회복 중이 아니면 0). 공격 동작의 맞닿은 뒤 프레임을 고른다.
func recover_ratio() -> float:
	return clampf(1.0 - _timer / maxf(_recover_total, 0.001), 0.0, 1.0) if state == State.RECOVER else 0.0


## 이 공격에 쓰는 접근 거리(px): 사격은 없고, 땅 내려치기(SLAM)는 walkup_slam이 켜졌을 때만.
func _walkup() -> float:
	if is_shoot() or (data.kind == EnemyAttackData.Kind.SLAM and not walkup_slam):
		return 0.0
	return walkup_bonus


## 예고가 끝나기까지 남은 시간(초, 예고 중이 아니면 INF).
func windup_left() -> float:
	return _timer if state == State.WINDUP else INF


## 진짜 칠 때까지 남은 초 (늦게 치기 한 박자 포함, 예고 중이 아니면 INF).
func strike_left() -> float:
	return windup_left() + (late_hold if late_hold > 0.0 and not _holding and not _chain_hit and not is_shoot() else 0.0)


## 마지막 번쩍임 구간인지 (맞기 flash_time초 전부터). 지옥은 번쩍임이 때를 아는 하나뿐인 신호라, 늦게 치는 공격도 진짜 치기 전에 한 번만 (12-25).
func is_flashing(flash_time: float) -> bool:
	return (strike_left() if TellShowData.get_default().no_floor(tell_level) else windup_left()) <= flash_time


## 0~1 실제로 칠 때까지의 진행 (늦게 치기 한 박자 포함): 예고가 다 차도 한 박자 남았으면 1이 아니다 (떨어지는 추, SlamWeight).
func strike_progress() -> float:
	var total := _windup_total + (late_hold if late_hold > 0.0 and not _chain_hit and not is_shoot() else 0.0)
	return clampf(1.0 - strike_left() / maxf(total, 0.001), 0.0, 1.0) if state == State.WINDUP else 0.0


## 0~1 예고 진행률 (예고 중이 아니면 0).
func windup_ratio() -> float:
	if state == State.WINDUP and (_holding or LateStop.on(self)):  # 지옥 늦춤: 차다가 멎음
		return LateStop.ratio(self) if LateStop.on(self) else 1.0
	return clampf(1.0 - _timer / maxf(_windup_total, 0.001), 0.0, 1.0) if state == State.WINDUP else 0.0


## 겨눔(예고) 시작. 준비(READY)일 때만 (대형 FormationBrain은 거리·쿨다운·동시 상한을 보지 않고 모두 같은 순간 부른다, EnemyAttackPhase.begin).
func begin_windup(self_pos: Vector2, player: Player) -> bool:
	return EnemyAttackPhase.begin(self, self_pos, player)


## 반환: 이번 틱의 결과 (타격이 일어난 틱에만 NONE 이외).
func tick(delta: float, self_pos: Vector2, player: Player) -> Result:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_since_strike += delta
	age += delta
	_armor_left = maxf(_armor_left - delta, 0.0)
	hold_left = maxf(hold_left - delta, 0.0)
	_rest_hold = maxf(_rest_hold - delta, 0.0)
	if player:
		_last_dist = self_pos.distance_to(player.global_position)
	match state:
		State.READY:
			if basic:
				basic.wait_tick(_last_dist)
			if EnemyAttackPhase.may_start(self, self_pos, player):
				begin_windup(self_pos, player)
		State.WINDUP:
			return EnemyAttackPhase.windup_tick(self, delta, self_pos, player)
		State.RECOVER:
			_timer -= delta
			if _timer <= 0.0:
				state = State.READY
				_next_pattern(self_pos.distance_to(player.global_position) if player else INF)
	return Result.NONE


## 다음 공격: 이어치기가 있으면 그것(chain), 아니면 고르기(보스) 또는 차례.
func _next_pattern(dist: float, chain: bool = true) -> void:
	if basic and basic.take(chain and data.follow_up != null and not _skip_follow, chain):
		_chained = false
		_skip_follow = false
		return
	if data.chain_restart:
		_restart_chain = true
	_chained = chain and data.follow_up != null and not _skip_follow
	_skip_follow = false
	if _chained:
		data = data.follow_up
	elif _restart_chain:  # 사슬 끝: 묶음 처음(여럿이면 다음 것)으로 (EnemyAttackData.chain_restart)
		_restart_chain = false
		data = ChainRestart.next(self, dist)
	elif pick_by_range and not patterns.is_empty():
		data = pick_next(dist)
	elif patterns.size() > 1:
		_pattern_index = (_pattern_index + 1) % patterns.size()
		data = patterns[_pattern_index]
	if basic:
		basic.after_pick()


## 고르기 (BossPatternPicker.pick + 다시 쓰기 기다림 used_at).
func pick_next(dist: float) -> EnemyAttackData:
	return BossPatternPicker.next_of(self, dist, FightRng.f())


## 예고 중 원 밖으로 대시해 나가는 순간 바로 회피 처리 (판정은 EnemyAttackHit).
func _check_escape(player: Player) -> void:
	EnemyAttackHit.check_escape(self, player)


## 지금 공격이 큰 한 방인지 (큰 한 방이 걸리는 적의 큰 공격). 피하면 Player.register_evade(true).
func is_big_hit() -> bool:
	return hit_damage.is_valid() and BigHit.is_big(data)


## 지금 공격이 영웅에게 줄 피해 (큰 한 방이면 최대 체력 대비, BigHit — 떨어진 자리 BossMark도 같은 값).
func damage_for(player: Player) -> int:
	return int(hit_damage.call(data, player)) if hit_damage.is_valid() else data.damage


## 타격 판정. 이미 대시로 빠져나갔거나, 대시 무적으로 원 안에서 버텼으면 회피 (EnemyAttackHit).
func strike(player: Player) -> Result:
	return EnemyAttackHit.strike(self, player)


## 빠질 길 막기 표시 안으로 내닫았는지 (EnemyAttackHit.into_block).
func _into_block(player: Player) -> bool:
	return EnemyAttackHit.into_block(self, player)


## 예고 영역 안인지 (모양별, EnemyAttackHit.contains).
func contains(pos: Vector2) -> bool:
	return EnemyAttackHit.contains(self, pos)


## 돌진(CHARGE) 끝 지점.
func charge_end() -> Vector2:
	return aim_origin + aim_dir * data.length


## 맞아서 예고가 끊길 수 있는지 (예고 중이고, 막 끊긴 뒤가 아님).
func can_interrupt() -> bool:
	return state == State.WINDUP and _armor_left <= 0.0


## 잡몹이 맞아 예고가 끊김 (B1): 예고를 버리고 cooldown초 쉬고, 다음 rearm초 동안은 끊기지 않는다.
func interrupt(cooldown: float, rearm: float, p_guard_next: bool = false) -> void:
	cancel()
	_cooldown = maxf(_cooldown, cooldown)
	_armor_left = rearm
	guard_next = guard_next or p_guard_next


## 지금 싸움 시각(초): 게임은 멈춤·백그라운드를 뺀 FightClock, 시뮬레이션·테스트는 clock으로 고정 틱 시간을 넣는다.
static func now_sec() -> float:
	return float(clock.call()) if clock.is_valid() else FightClock.now()


## 맞아서 공격 대기를 처음부터 (디아1·Flare식, 기다리는 중일 때만). 마지막 공격 뒤 cooldown × max_gap_mult
## 안에는 다시 준비된다 (연타로 붙잡아도 공격이 영영 안 나오지 않게).
func restart_wait(max_gap_mult: float) -> void:
	if state != State.READY:
		return
	var room := maxf(data.cooldown * max_gap_mult - _since_strike, 0.0)
	_cooldown = maxf(_cooldown, minf(data.cooldown, room))


## 적이 죽거나 사라질 때 예고 슬롯을 돌려준다. 고르는 보스가 회복 중 끊기면(휘청) 이어치기 없이 다음 공격을 고른다
## (이미 친 공격을 다시 내지 않게).
func cancel() -> void:
	var was_recover := state == State.RECOVER
	_end_windup()
	state = State.READY
	if was_recover and pick_by_range:
		_next_pattern(_last_dist, false)


## 일제(한 묶음)의 한 사람으로 센다 (EnemyAttackPhase.begin — volley, DrumVolley.strike).
func mark_volley() -> void:
	if state == State.WINDUP and not in_volley:
		in_volley = true
		volley_windups += 1


## 따로 예고 중인 수 (일제 빼고).
static func solo_windups() -> int:
	return maxi(active_windups - volley_windups, 0)


## 일제를 새로 시작할 자리: 따로 예고 + 예약 + 일제 한 자리 ≤ 상한 (북 일제가 상한 4를 건너뛰던 것, K5).
static func volley_room() -> bool:
	return solo_windups() + WindupReserve.slots() < max_concurrent


func _end_windup() -> void:
	_holding = false
	if in_volley:
		in_volley = false
		volley_windups = maxi(volley_windups - 1, 0)
	if state == State.WINDUP:
		active_windups = maxi(active_windups - 1, 0)
