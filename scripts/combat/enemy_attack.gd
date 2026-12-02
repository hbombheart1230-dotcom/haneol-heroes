class_name EnemyAttack
extends RefCounted
## 적의 예고 공격 상태 머신 (순수 로직). 대기 → 예고 → 타격 → 경직 → 대기.
## 회피 성공(회피 반격의 시작점):
## - 예고 중 대시로 예고 영역 밖으로 나가는 그 순간 즉시 (무적·반격이 바로 시작, 실기기 피드백)
## - 또는 타격 순간 대시 무적으로 영역 안에서 버텼을 때
## 영역 모양: 원(SLAM: 플레이어 위치 / SHOCKWAVE: 자기 위치), 부채꼴(CONE), 직사각형(CHARGE).
## patterns가 있으면 공격마다 다음 패턴으로 바꾼다 (보스).

enum State { READY, WINDUP, RECOVER }
enum Result { NONE, HIT, EVADED, MISSED, FIRED }

## 동시에 예고 중인 공격 수 제한 (적 30마리가 한꺼번에 예고하지 않게).
static var active_windups: int = 0
static var max_concurrent: int = 4
## 대시로 원에서 빠져나간 것을 회피로 인정하는 시간(초).
static var escape_window: float = 0.3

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
## 마지막 공격(또는 처음) 뒤 지난 시간: 맞아서 대기를 다시 셀 때의 상한 기준.
var _since_strike: float = 0.0
## 시계 (비면 실제 시간): 헤드리스 시뮬레이션이 고정 틱 시간을 넣는다 (실행마다 결과가 바뀌지 않게).
static var clock: Callable
## 이번 예고에서 이미 회피 처리됐는지 (타격 때 다시 처리하지 않음).
var _evaded: bool = false
var _was_inside: bool = false
## 끊긴 뒤 다음 예고가 끊기지 않는 남은 시간 (B1).
var _armor_left: float = 0.0
## 다음 예고를 끊기지 않게 (ImpactFeelData.interrupt_guard_next): 예고를 시작할 때 그 예고 동안 갑옷.
var guard_next: bool = false
## 보스: 켜면 다음 공격을 BossPatternPicker로 고른다 (끄면 차례대로).
var pick_by_range: bool = false
## 보스: 비어 있지 않으면 이 함수(자기 위치) → true일 때만 예고를 시작한다 (화면 안에서만).
var start_check: Callable
## 참이면 지금은 스스로 예고를 시작하지 않는다 (박자 맞춰 쏘는 정예: 북잡이가 북 치는 동안, DrumVolley.strike가 겨눔을 연다).
## start_check와 따로 둔다 (중간 우두머리 무리는 BossStaging이 start_check를 쓴다).
## 이어치기 다음 타(_chained)는 붙잡지 않는다: 박자 한 번에 묶음 전체 (철포 대장 3연발, 메인 결정 2026-12-01).
var beat_hold: Callable
## 참이면 새 예고를 시작하지 않는다 (우두머리 큰 한 방 동안, BossHush). 이어치기 다음 타는 붙잡지 않는다 (이미 시작한 묶음).
var hush_hold: Callable
## 이 공격이 틱을 돈 판 시간 합 (초, 멈춤·느린 프레임에도 틱 delta만큼만 감, BossHush 미루기 시계).
var age: float = 0.0
## 참이면 큰 한 방 예고를 잠깐 미룬다 (우두머리: 다른 적 예고가 떠 있는 동안 최대 BossHushData.defer_max, BossHush.defer).
var big_defer: Callable
## 비어 있지 않으면 (공격 데이터, 영웅) → 줄 피해 (큰 한 방 BigHit, EnemySetup이 우두머리·중간 우두머리·정예에 건다).
var hit_damage: Callable
## 이 시간(초) 동안은 새 예고를 시작하지 않는다 (등장·단계 전환).
var hold_left: float = 0.0
## 이어치기 대기 중 (거리 검사 없이 나간다).
var _chained: bool = false
## 바로 전에 실제로 친 공격 종류 (-1 = 아직 없음, 끊긴 예고는 세지 않음).
var last_kind: int = -1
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
## 접근 중 공격 준비 (EnemyAIData.walkup_*): 사거리 밖 이만큼(px)까지 걸으며 예고를 시작할 수 있다. 0 = 끔.
var walkup_bonus: float = 0.0
var walkup_slam: bool = false
## 이번 예고 동안 다가갈 거리(px): 예고 시간 동안 같은 속도로 걷는다 (EnemySteer.busy).
var walkup_px: float = 0.0
## 나온 뒤 첫 예고는 일제 사격 박자를 기다리지 않는다 (EnemyAIData.volley_first_free). 한 번 쓰면 꺼진다.
var first_shot_free: bool = false
## 늦게 치기 (성질 LATE_STRIKE, GrowthCounters가 넣는다): 예고가 다 찬 뒤 이만큼(초) 숨을 고르고 친다. 0 = 바로.
var late_hold: float = 0.0
## 물러나며 쏘기 (성질 KITE): 겨누는 동안 이 배율로 뒷걸음 (데이터 kite_while_aiming이 크면 그쪽).
var kite_extra: float = 0.0
var _holding: bool = false
## 이번 예고가 이어치기 다음 타인지 (늦게 치기는 첫 타에만).
var _chain_hit: bool = false


func _init(p_data: EnemyAttackData, initial_cooldown: float = 0.0) -> void:
	data = p_data
	_cooldown = initial_cooldown


## 이어치기 다음 타 차례인지 (READY여도 조합이 안 끝났다 — BossFrenzy가 공격 목록 갈아 끼우기를 기다린다).
func is_chaining() -> bool:
	return _chained


## 마지막 타(예고 끝) 뒤 지난 초 (DrumVolley: 박자를 놓친 철포 대장이 혼자 쏠 때).
func since_strike() -> float:
	return _since_strike


func set_patterns(p_patterns: Array) -> void:
	patterns = p_patterns
	_pattern_index = 0
	_chained = false
	if not patterns.is_empty():
		data = patterns[0]
		if pick_by_range:
			data = BossPatternPicker.pick(patterns, last_kind, INF, randf())


## seconds초 동안 새 예고를 시작하지 않는다 (더 긴 쪽 유지).
func hold(seconds: float) -> void:
	hold_left = maxf(hold_left, seconds)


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


## 마지막 번쩍임 구간인지 (공통 예고 규칙: 맞기 flash_time초 전부터).
func is_flashing(flash_time: float) -> bool:
	return windup_left() <= flash_time


## 0~1 예고 진행률 (예고 중이 아니면 0).
func windup_ratio() -> float:
	if state == State.WINDUP and _holding:
		return 1.0
	return clampf(1.0 - _timer / maxf(_windup_total, 0.001), 0.0, 1.0) if state == State.WINDUP else 0.0


## 겨눔(예고) 시작. 준비(READY)일 때만 (대형 FormationBrain은 거리·쿨다운·동시 상한을 보지 않고 모두 같은 순간 부른다).
func begin_windup(self_pos: Vector2, player: Player) -> bool:
	if state != State.READY or player == null:
		return false
	# 이어 달리는 돌진: 앞 방향에서 꺾을 수 있는 만큼만. 앞 돌진이 벽에 막혔으면 제한 없이 (벽 쪽으로만 겨눠 제자리에 서던 것, 독립 검토 ef91c1f8)
	var turn_from := aim_dir if _chained and data.chain_turn_max_deg > 0.0 and not last_charge_clipped else Vector2.ZERO
	state = State.WINDUP
	_chain_hit = _chained
	_chained = false
	first_shot_free = false  # 첫 예고에만 박자를 건너뛴다
	if guard_next:
		_armor_left = maxf(_armor_left, data.windup + 0.05)
		guard_next = false
	active_windups += 1
	var w := TellShowData.get_default().windup_for(data, tell_level)  # 난이도별 예고 보이기 (나: 짧게, 기본은 data.windup 그대로)
	_timer = w
	if data.draw_name != "" and first_use.has(data.draw_name):  # 처음 쓰는 뽑기 기술: 외침 + 예고 더 길게
		_timer += float(first_use[data.draw_name])
		first_use.erase(data.draw_name)
		if on_first_use.is_valid():
			on_first_use.call(data)
	_windup_total = _timer
	escape_blocked = Callable()  # 새 예고: 함께 깔릴 표시가 다시 넣는다
	target_point = player.global_position
	if lead_k > 0.0 and not is_shoot() and w >= lead_min_windup:  # 영웅이 가던 쪽 앞을 겨눈다 (예고 그림도 그 자리, 실제 예고 길이로)
		target_point += (player.velocity * w * lead_k).limit_length(lead_max)
	aim_origin = self_pos
	walkup_px = clampf(self_pos.distance_to(player.global_position) - data.trigger_range, 0.0, _walkup())
	if walkup_px > 0.0 and ai:  # 걸어서 시작했으면 한 걸음 더 들어가 친다 (영웅이 예고 끝이 아니라 안쪽에)
		walkup_px += ai.walkup_depth
	var to_p := target_point - self_pos
	aim_dir = to_p.normalized() if to_p.length_squared() > 0.01 else Vector2.DOWN
	if turn_from != Vector2.ZERO:  # 만주 말 돌진: 영웅 쪽으로 chain_turn_max_deg까지만 꺾는다
		var lim := deg_to_rad(data.chain_turn_max_deg)
		aim_dir = turn_from.rotated(clampf(turn_from.angle_to(aim_dir), -lim, lim))
	aim_origin += aim_dir * walkup_px  # 걸어 도착할 자리부터 예고가 뜬다
	_evaded = false
	_was_inside = contains(player.global_position)
	return true


## 반환: 이번 틱의 결과 (타격이 일어난 틱에만 NONE 이외).
func tick(delta: float, self_pos: Vector2, player: Player) -> Result:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_since_strike += delta
	age += delta
	_armor_left = maxf(_armor_left - delta, 0.0)
	hold_left = maxf(hold_left - delta, 0.0)
	if player:
		_last_dist = self_pos.distance_to(player.global_position)
	match state:
		State.READY:
			if player and not player.is_dead() and _cooldown <= 0.0 and hold_left <= 0.0 \
					and (_chained or self_pos.distance_to(player.global_position) <= data.trigger_range + _walkup()) \
					and (not start_check.is_valid() or bool(start_check.call(self_pos))) \
					and (_chained or not beat_hold.is_valid() or not bool(beat_hold.call())) \
					and (data.bypass_cap or data.volley or active_windups < max_concurrent) 					and (not data.volley or first_shot_free or EnemyBrain.volley_open(ai, now_sec())) \
					and (_chained or not hush_hold.is_valid() or not bool(hush_hold.call())) 					and (_chained or not big_defer.is_valid() or not bool(big_defer.call())):
				begin_windup(self_pos, player)
		State.WINDUP:
			# 사격·충격파는 예고 중에도 자기 위치를 따라간다 (밀려나도 원이 몸을 따라감, Codex c1b3e34 지적).
			if is_shoot() or data.kind == EnemyAttackData.Kind.SHOCKWAVE:
				aim_origin = self_pos
			if not is_shoot():
				_check_escape(player)
			_timer -= delta
			if _timer <= 0.0 and late_hold > 0.0 and not _holding and not _chain_hit and not is_shoot():  # 늦게 치기: 고리가 다 찬 채 한 박자 (끝 번쩍임이 한 번 더)
				_holding = true
				_timer = late_hold
				return Result.NONE
			if _timer <= 0.0:
				var r := Result.FIRED if is_shoot() else strike(player)
				_end_windup()
				state = State.RECOVER
				_timer = data.recovery
				if r != Result.HIT and data.miss_recovery > 0.0:  # 빗나간 돌진: 크게 미끄러져 빈틈
					_timer = data.miss_recovery
				_recover_total = _timer
				_cooldown = data.follow_gap if data.follow_up else data.cooldown
				_since_strike = 0.0
				last_kind = int(data.kind)
				return r
		State.RECOVER:
			_timer -= delta
			if _timer <= 0.0:
				state = State.READY
				_next_pattern(self_pos.distance_to(player.global_position) if player else INF)
	return Result.NONE


## 다음 공격: 이어치기가 있으면 그것(chain), 아니면 고르기(보스) 또는 차례.
func _next_pattern(dist: float, chain: bool = true) -> void:
	_chained = chain and data.follow_up != null
	if _chained:
		data = data.follow_up
	elif pick_by_range and not patterns.is_empty():
		data = BossPatternPicker.pick(patterns, last_kind, dist, randf())
	elif patterns.size() > 1:
		_pattern_index = (_pattern_index + 1) % patterns.size()
		data = patterns[_pattern_index]


## 예고 중 원 밖으로 대시해 나가는 순간 바로 회피 처리.
func _check_escape(player: Player) -> void:
	if _evaded or player == null or player.is_dead():
		return
	var inside := contains(player.global_position)
	if _was_inside and not inside and (player.is_dashing() or (player.dashed_within(escape_window) and contains(player.dash_start_position()))) 			and not _into_block(player):
		_evaded = true
		player.register_evade(is_big_hit())
	_was_inside = inside


## 지금 공격이 큰 한 방인지 (큰 한 방이 걸리는 적의 큰 공격). 피하면 Player.register_evade(true).
func is_big_hit() -> bool:
	return hit_damage.is_valid() and BigHit.is_big(data)


## 지금 공격이 영웅에게 줄 피해 (큰 한 방이면 최대 체력 대비, BigHit — 떨어진 자리 BossMark도 같은 값).
func damage_for(player: Player) -> int:
	return int(hit_damage.call(data, player)) if hit_damage.is_valid() else data.damage


## 타격 판정. 이미 대시로 빠져나갔거나, 대시 무적으로 원 안에서 버텼으면 회피.
func strike(player: Player) -> Result:
	if player == null or player.is_dead():
		return Result.MISSED
	if _evaded:
		return Result.EVADED
	var inside := contains(player.global_position)
	if inside and player.is_dashing():
		player.register_evade(is_big_hit())
		return Result.EVADED
	if not inside and player.dashed_within(escape_window) and contains(player.dash_start_position()) and not _into_block(player):
		player.register_evade(is_big_hit())
		return Result.EVADED
	if inside:
		return Result.HIT if player.apply_hit(damage_for(player)) else Result.MISSED
	return Result.MISSED


## 이 예고와 함께 깔린 다른 예고(빠질 길 막기 BossMark) 안으로 내닫았는지: 그러면 빠져나간 것이 아니다 (회피·회피 무적 없음).
## escape_blocked는 표시를 깐 쪽이 넣는다 (BossMark.spawn), 내닫기가 내려앉을 자리로 본다.
func _into_block(player: Player) -> bool:
	if not escape_blocked.is_valid():
		return false
	var land := player.dash_start_position() + player.get_dash_direction() * PlayerDash.reach_now(player)  # 끝 미끄러짐·뒤로 빠지기 배수까지
	return bool(escape_blocked.call(land))


## 예고 영역 안인지 (모양별).
func contains(pos: Vector2) -> bool:
	match data.kind:
		EnemyAttackData.Kind.SHOCKWAVE:
			return pos.distance_to(aim_origin) <= data.radius
		EnemyAttackData.Kind.CONE:
			var off := pos - aim_origin
			var d := off.length()
			if d > data.radius:
				return false
			return d < 1.0 or aim_dir.dot(off / d) >= cos(deg_to_rad(data.angle_degrees * 0.5))
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST:
			var off := pos - aim_origin
			var along := off.dot(aim_dir)
			var side := absf(off.dot(aim_dir.orthogonal()))
			return along >= -data.width * 0.5 and along <= data.length and side <= data.width * 0.5
	return pos.distance_to(target_point) <= data.radius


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


## 등장 뒤 첫 공격 대기 (기본 0.3~1.5초 무작위, 원거리는 EnemyAIData.ranged_first_wait_*). seed_id가 0 이상이면 그 씨앗으로 (헤드리스 시뮬레이션이 실행마다 같게).
static func first_wait(seed_id: int, ai_data: EnemyAIData = null, shooter: bool = false) -> float:
	var lo := 0.3
	var hi := 1.5
	if shooter and ai_data:  # 원거리는 나오자마자 쏘게 값으로 줄인다 (예고는 그대로 거친다)
		lo = ai_data.ranged_first_wait_min
		hi = maxf(ai_data.ranged_first_wait_max, lo)
	var r := RandomNumberGenerator.new()  # 적 자신의 난수: 전역 줄(randf)을 쓰지 않는다 (게임 로직 난수가 그림·다른 적과 엉키지 않게)
	if seed_id < 0:
		r.randomize()  # 씨앗 없는 적 (보통 게임): 제 난수를 섞어서
	else:
		r.seed = seed_id
	return r.randf_range(lo, hi)


## 지금 시각(초): 보통은 실제 시간, 시뮬레이션·테스트는 clock으로 고정 틱 시간을 넣는다.
static func now_sec() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0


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


func _end_windup() -> void:
	_holding = false
	if state == State.WINDUP:
		active_windups = maxi(active_windups - 1, 0)
