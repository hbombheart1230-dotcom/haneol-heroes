class_name Player
extends CharacterBody2D
## 플레이어 영웅 (공통). 이동, 대시(무영보, 충전식), 접촉 피해.
## 영웅별 수치는 hero(HeroData)에서 읽는다. 그리기는 PlayerView가 맡는다.

signal dash_started(direction: Vector2)
signal dash_ended
## 칸이 비어 내닫기가 안 나갔다 (튕긴 쪽, DashEmptyCue가 그림·소리로 알린다). 판정엔 닿지 않는다.
signal dash_blocked(direction: Vector2)
## 적 공격을 대시로 피했을 때 (회피 반격의 시작점).
signal evaded
## 실제로 피해를 받았을 때 (붉은 가장자리 등).
signal hurt(amount: int)
## 가벼운 맞음 (불길·독 늪, PlayerHurt.light): 무적·밀쳐내기 없는 바닥 지속 피해의 알림용.
signal light_hurt(amount: int)
## 지금 열린 반격이 큰 한 방 대상 공격을 피해 열렸나 (register_evade가 켜고, 반격 시간이 닫히거나 매화가 채우면 꺼진다). 반격(사임당 매화)은 그 회피가 연 반격 시간 안에만 나가므로 이것만 보면 된다
## (시간으로 재면 회피 느린 시간·멈춤 동안 실제 시간이 흘러 반격 시간보다 먼저 끝났다 — 독립 검토 cec53764).
var last_evade_big: bool = false
## 방금 회피가 원거리 탄이었나 (EnemyArrow): 반격 시간·둘레 휘청을 열지 않는다 (SkillCaster.on_evade).
var last_evade_ranged: bool = false
var hit_log := HitLog.new()  # 이 판에 무엇에 맞았나 (쓰러짐 화면 한 줄용)
var hurt_beat := HurtBeat.new()  # 맞는 순간 멈춤·밀림·움찔 차례 (HurtFeelData)
var knock := HeroKnock.new()  # 우두머리 강타에 날아감·뜸·쓰러짐 (HeroKnockData)
var contact_src: Enemy = null  # 이번 프레임 가장 아프게 닿은 적 (맞은 기록용)

## 지정하면 _ready에서 아래 수치를 이 데이터로 덮어쓴다.
@export var hero: HeroData
@export var move_speed: float = 340.0
## 대시 1회 이동 거리(px)와 지속 시간(초).
@export var dash_distance: float = 260.0
@export var dash_duration: float = 0.12
@export var max_dash_charges: int = 2
@export var dash_recharge_time: float = 1.2
## 피격 후 무적 시간(초).
@export var hurt_invuln_time: float = 0.6
## 적 공격을 대시로 피한(예고 원을 벗어난) 순간부터 무적 시간(초). 12-14부터 0 (시험판 기본 0을 출시까지 통일).
@export var evade_invuln_time: float = 0.0
## 플레이어가 벗어날 수 없는 영역 (월드 좌표). 크기가 0이면 제한 없음.
@export var arena_rect: Rect2 = Rect2()
## 걸을 수 있는 곳 (StageTheme.walk_area, WalkArea). 비면 arena_rect만.
var walk_area: PackedVector2Array = PackedVector2Array()
@export var body_radius: float = 26.0
## 접촉 판정용 Area2D (적 몸체 레이어를 감지). 없으면 접촉 피해 없음.
@export var contact_sensor: Area2D

var move_input: Vector2 = Vector2.ZERO
## 기술을 모으는 동안 걷지 않는다 (SkillCaster.tick이 매 틱 정함, 사용자 2026-11-24: 모으는 중 걸음이 나와 애매하게 취소됨). 이동 입력은 조준(ChargeAim)에만 쓴다.
var walk_locked: bool = false
## 기술이 세운 제자리 시간 (해일검기 칼바람: 칼질 동안 걷지 않음). SkillFlow.tick이 줄이고 walk_locked에 더한다.
var stand_left: float = 0.0
## 기술 단추를 누른 첫 순간(탭인지 모으기인지 갈리기 전) 걷기 배율 (SkillFlow.tick이 매 틱 정함, 사용자 12-10 C안).
var press_walk_mult: float = 1.0
var _swing_left: float = 0.0
var _swing_mult: float = 1.0
## 남은 시간 동안 facing을 걷는 쪽으로 바꾸지 않는다 (ThrowHold.face: 던지는 순간 몸을 탄 쪽으로).
var _face_hold: float = 0.0
var facing: Vector2 = Vector2.DOWN
## 그림만 보는 쪽 (FaceTarget: 칠 때 적 쪽). look_hold초 동안 PlayerView가 facing 대신 이쪽을 그린다 — 판정·겨눔·내닫기는 facing 그대로.
var look_dir: Vector2 = Vector2.ZERO
var look_hold: float = 0.0
var dash: DashCharges
## health_hitbox_hurtbox 애드온의 Health. 씬에서 자식 "Health"로 둔다.
var health: Health

var _hurt_cd: float = 0.0
## 이번 피격 무적의 전체 길이 (피해에 비례, HurtResponse).
var _hurt_total: float = 0.0
## 회피 성공 등으로 얻은 추가 무적 남은 시간(초).
var _skill_invuln: float = 0.0
## 제자리 기술(칼바람)이 선 동안만 주는 무적: 떠나면 이것만 끝난다 (YiStormRun.leave).
var stand_invuln: float = 0.0
## 잠깐 단단해짐 (받는 피해 배율, 광개토 벽력돌파 끌어모으기 뒤).
var brace := HeroBrace.new()
## 되찾기 (HeroData.rally, 광개토 G안 12-13): 맞은 몫 일부를 때려서 되찾는다.
var rally := HeroRally.new()
var _dash_dir: Vector2 = Vector2.ZERO
## 대시 끝 미끄러짐: 대시가 끝날 때 속도를 이어받아 이 시간(초) 동안 감속 (대시 사이를 매끄럽게).
@export var dash_glide_time: float = 0.1
## 미끄러짐 시작 속도 = 대시 속도 × 이 값.
@export var dash_glide_ratio: float = 0.4
var _glide_vel: Vector2 = Vector2.ZERO
## 걷기 속도 (가속·감속을 거친 실제 값).
var _walk_vel: Vector2 = Vector2.ZERO
## 멈춤 → 최고 속도 / 최고 속도 → 멈춤 시간(초). 0이면 즉시.
var move_accel_time: float = 0.0
var move_decel_time: float = 0.0
## 근접 적중 반동: 남은 이동량(px/s)과 남은 시간.
var _recoil_vel: Vector2 = Vector2.ZERO
var _recoil_left: float = 0.0
## 지금 반동이 맞는 순간 작은 밀림인지 (HurtBeat): 끌림·밀침·묶임이 오거나 내닫기를 시작하면 버린다.
var _recoil_hurt: bool = false
## 영웅별 회피 이펙트·도착 효과 (hero.dash_style이 있을 때).
var dash_runner: DashStyleRunner
var _arrive_pending: bool = false
var _glide_left: float = 0.0
var _dash_time_left: float = 0.0
## 이번 내닫기의 거리·시간 배율 (백스텝 DashDirData.backstep_*, 평소 1).
## 손 평타로 마지막에 겨눈 적과 그 뒤 흐른 시간 (백스텝 기준, DashDirection.reference).
var strike_target: Enemy
var since_strike: float = INF
var _dash_dk: float = 1.0
var _dash_tk: float = 1.0
## 마지막 대시가 끝난 뒤 지난 시간(초). 대시 직후 연계 입력 판정용.
var _since_dash_end: float = INF
## 마지막 대시 시작 후 지난 시간(초)과 시작 위치 (회피 판정용).
var _since_dash_start: float = INF
var _dash_start_pos: Vector2 = Vector2.ZERO
## 이번 대시에 이미 밀쳐 낸 적 (한 번씩만).
var _shoved: Dictionary = {}
## 접점 시각 (그림 쪽이 넣는다: 2D SheetContact, 3D 칼끝 뼈)과 칼이 박혀 멈춘 상태 (BladeBite, 두 그림이 같이 읽는다).
var contact: HeroContact
var bite := BladeBite.new()
## 제어 뒤 버팀 (CcGuard): 당기기·밀치기 뒤 다른 적의 제어가 바로 겹치지 않게.
var cc_guard := CcGuard.new()
var hinder := HeroHinder.new()  # 대장 필살 원소 길막기 (걷기 막기·바람 밀림·내닫기 배, 저절로 풀림)
## 대시 방향 나누기 (DashDirection): 이번 대시 종류, 돌진 타격을 하는지, 이번 대시에 이미 친 적.
var dash_kind: int = 0
var dash_strikes: bool = false
var dash_struck: Dictionary = {}


func _init() -> void:
	dash = DashCharges.new(max_dash_charges, dash_recharge_time)
	bite.released.connect(func() -> void: BladeBite.on_release(self))
	dash_ended.connect(func() -> void: DashDirection.end(self))


func _ready() -> void:
	health = get_node_or_null("Health") as Health
	if hero:
		apply_hero(hero)
	# 인스펙터 값이 _init 이후에 적용되므로 다시 생성한다.
	dash = DashCharges.new(max_dash_charges, dash_recharge_time)


## 판 시작 전 영웅 바꾸기 (고르기 화면). 대시 충전도 새로 만든다.
func change_hero(h: HeroData) -> void:
	apply_hero(h)
	dash = DashCharges.new(max_dash_charges, dash_recharge_time)
	var view := get_node_or_null("PlayerView") as PlayerView
	if view:
		view.refresh()


func apply_hero(h: HeroData) -> void:
	PlayerStats.apply(self, h)


## 대시 돌격: 경로 옆 적을 대시 방향의 옆으로 밀쳐 낸다. 밀친 적 수를 돌려준다.
func shove_enemies(list: Array) -> int:
	return PlayerDash.shove(self, list)


## 성장으로 hero 수치가 바뀐 뒤 다시 읽는다 (체력은 늘어난 만큼 회복, 대시 충전은 늘어난 만큼 채움).
func refresh_stats(old_max_hp: int) -> void:
	PlayerStats.refresh(self, old_max_hp)


## 적 제어(당기기·밀치기)로 offset(px)만큼 seconds초 밀린다. 버팀 중 다른 적이면 안 걸리고 false (CcGuard).
func apply_control(src: Object, offset: Vector2, seconds: float) -> bool:
	if not cc_guard.take(src, seconds, Feedback.feel_data().cc_guard_time):
		return false
	cc_guard.pull(offset * cc_taken_scale(), seconds)  # 영웅 공격 반동과 다른 칸 (공격해도 끌림이 이어진다)
	return true


## 적 제어(발 묶는 화살)로 seconds초 mult배 느리게. 버팀 중 다른 적이면 안 걸리고 false (CcGuard).
func apply_slow_control(src: Object, seconds: float, mult: float) -> bool:
	if not cc_guard.take(src, seconds, Feedback.feel_data().cc_guard_time):
		return false
	slow_for(seconds, mult)
	return true


## 근접 적중 반동: offset(px)만큼 seconds초(기본 = CombatFeelData.recoil_time) 동안 밀린다 (적 끌기·밀치기는 CcGuard.pull).
func apply_recoil(offset: Vector2, seconds: float = -1.0) -> void:
	var t := maxf(seconds if seconds > 0.0 else Feedback.feel_data().recoil_time, 0.001)
	_recoil_vel = offset / t
	_recoil_left = t
	_recoil_hurt = false


## 이번 프레임 걷기 속도: 목표 속도로 가속·감속 (영웅별 무게감, PlayerMove).
func _walk_velocity(delta: float) -> Vector2:
	return PlayerMove.walk(self, delta)


func walk_velocity() -> Vector2:
	return _walk_vel


func is_dashing() -> bool:
	return _dash_time_left > 0.0


## 대시 중, 피격 직후, 회피 무적 중이면 피해를 받지 않는다.
func is_invulnerable() -> bool:
	return is_dashing() or _hurt_cd > 0.0 or skill_invuln_left() > 0.0 or knock.invulnerable() or hinder.locked()


## 추가 무적 부여 (더 긴 쪽 유지).
func grant_invulnerability(seconds: float) -> void:
	_skill_invuln = maxf(_skill_invuln, seconds)


func skill_invuln_left() -> float:
	return maxf(_skill_invuln, stand_invuln)


func hurt_time_left() -> float:
	return _hurt_cd


## 마지막 피격 뒤 흐른 시간 (무적 중일 때만 의미 있음).
func hurt_elapsed() -> float:
	return _hurt_total - _hurt_cd


func is_dead() -> bool:
	return health != null and health.is_dead()


## 접촉 피해 처리. amount는 이번 프레임 닿아 있는 적들 중 최대 피해량(없으면 0).
## 반환: 실제로 피해를 받았으면 true.
func apply_contact_damage(delta: float, amount: int, cause: StringName = &"contact") -> bool:
	return PlayerHurt.contact(self, delta, amount, cause)


## 피해 공통: 무적 + 주변 적 밀어내기 + 연출. cause = 맞은 원인(HitLog). 막기로 막았으면 false (빗나감, 제어 없음).
func _take_hit(amount: int, cause: StringName = &"attack") -> bool:
	return PlayerHurt.take(self, amount, cause)


## 적 공격 타격. 무적이면 무시. 반환: 실제로 피해를 받았으면 true.
func apply_hit(amount: int, cause: StringName = &"attack") -> bool:
	return PlayerHurt.hit(self, amount, cause)


## within초 안에 시작한 대시가 원(center, radius) 안에서 출발했으면 true (원 밖으로 빠져나간 회피).
func dashed_out_of(center: Vector2, radius: float, within: float) -> bool:
	return _since_dash_start <= within and _dash_start_pos.distance_to(center) <= radius


## 마지막 대시 시작 위치와, 그 대시가 within초 안에 시작됐는지 (모양이 다른 예고 영역의 회피 판정용).
func dash_start_position() -> Vector2:
	return _dash_start_pos


func dashed_within(within: float) -> bool:
	return _since_dash_start <= within


## 회피 성공: 즉시 무적 + evaded 신호 (반격 시간 시작). big = 큰 한 방 대상 공격을 피함 (사임당 매화 회복이 본다).
func register_evade(big: bool = false, ranged: bool = false) -> void:
	last_evade_ranged = ranged
	last_evade_big = last_evade_big or big  # 같은 내닫기에서 화살·작은 공격을 함께 피해도 지우지 않는다 (반격 시간이 끝나면 SkillFlow가 지움, 독립 검토 8cd7cd3f)
	grant_invulnerability(evade_invuln_time)  # 12-14부터 0 (사용자 '추천', 시험판·출시 같게)
	evaded.emit()

func _touching_damage() -> int:
	if contact_sensor == null:
		return 0
	var best := 0
	contact_src = null
	for b in contact_sensor.get_overlapping_bodies():
		if b is Enemy:
			var dmg := ContactRule.damage(b as Enemy)
			if dmg > best:
				contact_src = b as Enemy  # 맞은 기록: 가장 아프게 닿은 적
			best = maxi(best, dmg)  # 대장은 공격 중에만 (EnemyData.contact_only_attacking)
	return best


func get_dash_direction() -> Vector2:
	return _dash_dir


## 대시 중이거나, 대시가 끝난 지 window초 이내면 true.
func in_dash_link(window: float) -> bool:
	return is_dashing() or _since_dash_end <= window


func set_move_input(v: Vector2) -> void:
	move_input = v.limit_length(1.0)
	if move_input.length_squared() > 0.0001 and not is_dashing() and _face_hold <= 0.0:
		facing = move_input.normalized()


## 방향이 0이면 현재 이동 방향, 그것도 없으면 바라보는 방향으로 대시한다.
## 반환: 대시가 시작되면 true.
func request_dash(direction: Vector2 = Vector2.ZERO) -> bool:
	return PlayerDash.request(self, direction)


## 이번 물리 프레임의 속도를 계산하고 대시·충전 타이머를 진행한다.
## 손 평타 휘두르는 동안 걷기 속도 배율 (AutoAttack.manual_strike, M1).
## 나중 것이 배율을 정한다 (예전 그대로: 군기·장판은 매 틱 다시 건다). 던지기만 더 센 느려짐을 약하게 하지 않는다 (RangedAim.on_throw).
func slow_for(seconds: float, mult: float) -> void:
	_swing_left = maxf(_swing_left, seconds)
	_swing_mult = mult


func slowed_below(mult: float) -> bool:
	return _swing_left > 0.0 and _swing_mult < mult


func compute_velocity(delta: float) -> Vector2:
	dash.update(delta)
	bite.tick(delta)
	cc_guard.tick(delta)
	hinder.tick(delta)
	_since_dash_start += delta
	since_strike += delta
	_skill_invuln = maxf(_skill_invuln - delta, 0.0)
	stand_invuln = maxf(stand_invuln - delta, 0.0)
	_face_hold = maxf(_face_hold - delta, 0.0)
	look_hold = maxf(look_hold - delta, 0.0)
	brace.tick(delta)
	rally.tick(hero.rally if hero else null, delta)
	if hinder.locked():  # 삼켜짐: 손을 못 쓰고 입 쪽으로만 (12-23)
		return hinder.carry
	if knock.active() or knock.invulnerable():
		var kv := knock.step(delta)  # 날기·쓰러짐 동안은 걷기·내닫기 없음 (일어난 뒤 무적만 흐름)
		if knock.active():
			return kv
	if not is_dashing():
		return PlayerMove.step(self, delta)  # 걷기·느려짐·반동·끌림·미끄러짐
	cc_guard.free_root()  # 내닫기로 묶기가 풀린다
	cc_guard.break_push()  # 큰 한 방 밀림도 내닫기로 끊긴다 (영웅 제어 B1)
	if _recoil_hurt:
		_recoil_left = 0.0  # 맞는 순간 작은 밀림도 (내닫기 뒤에 남은 밀림이 다시 흐르지 않게)
	return PlayerDash.step(self, delta)


## 움직임을 멈춘다: 속도·내닫기 끝 미끄러짐·되튐을 지운다 (구역 건너뛰기 착지 뒤 남은 미끄러짐이 끌고 가지 않게).
func halt() -> void:
	velocity = Vector2.ZERO
	_glide_left = 0.0
	_recoil_left = 0.0
	cc_guard.stop_pull()
	knock.stop()
	hinder.blast.stop()
	ThrowHold.clear(self)  # 구역 넘기: 던질 때 돌린 몸·느려짐도 새 구역으로 가져가지 않는다
	_walk_vel = Vector2.ZERO  # 걷던 속도도: 몸무게 그림(MoveBody)·걸음 먼지가 새 자리로 이어지지 않게
	var view := get_node_or_null("PlayerView") as PlayerView
	if view:
		PlayerPose.body_of(view).reset()


## 대시 도착: 영웅별 도착 이펙트·효과 (트리 밖 테스트에서는 이펙트만).
## 레벨업 인장을 고르는 느린 시간(GameTime.base < 1)에는 걸지 않는다.
func _dash_arrived() -> void:
	_arrive_pending = false
	if dash_runner and not is_dead() and GameTime.base >= 1.0:
		dash_runner.on_end(global_position, get_tree().get_nodes_in_group(Enemy.GROUP) if is_inside_tree() else [])


func _physics_process(delta: float) -> void:
	if is_dead():
		velocity = Vector2.ZERO
		return
	# 마지막 대시 프레임도 대시: compute_velocity가 남은 시간만큼 마지막 걸음을 주면서 대시를 끝내므로 그 전에 잡아 둔다
	# (그 걸음의 돌진 타격·밀쳐내기·대시 틱, 그 프레임 무적 — 외부 감사 84b0930).
	var dash_frame := is_dashing()
	var struck_before := dash_struck.size()
	velocity = compute_velocity(delta)
	if dash_frame:
		PlayerDash.frame(self, delta, struck_before)
		contact_src = null  # _touching_damage를 건너뛰므로 내닫기 전 적이 남지 않게 (맞은 기록)
	apply_contact_damage(delta, 0 if dash_frame else _touching_damage())  # 대시 프레임은 끝 프레임까지 무적
	var before := global_position
	var want := velocity * delta  # move_and_slide가 부딪히면 velocity를 바꾸므로 앞에서 (벽 판정, 독립 검토)
	move_and_slide()
	if walk_area.size() >= 3:  # 무대의 걸을 수 있는 곳이 사각 경계를 대신한다 (배 밖·지붕 위로 나가지 않게, 경계를 따라 미끄러짐)
		global_position = WalkArea.clamp_point(walk_area, global_position)
	elif arena_rect.has_area():
		global_position = global_position.clamp(arena_rect.position, arena_rect.end)
	HeroKnockRun.after_move(self, global_position - before, want)  # 날아가다 벽·길의 적
	hinder.blast.after_move(global_position - before, want)
	if _arrive_pending:
		_dash_arrived()


## 휘두르는 동안 버티는 중 (HeroData.swing_guard, ComboSteps.swinging).
func swing_guarded() -> bool:
	if hero == null or hero.swing_guard == null:
		return false
	return ComboSteps.swinging(get_node_or_null("AutoAttack") as AutoAttack, hero.swing_guard.tail)


## 휘두르며 버티는 중 (피해·밀림 줄임): swing_guarded + only_dash_out이면 내닫기 남은 횟수 0일 때만 (광개토 가 버티기).
func swing_braced() -> bool:
	return swing_guarded() and not is_dashing() and not (hero.swing_guard.only_dash_out and dash != null and dash.can_consume())


## 지금 끌기·밀치기 거리 배율 (버티는 중이면 SwingGuardData.cc_taken_mult).
func cc_taken_scale() -> float:
	return hero.swing_guard.cc_taken_mult if swing_braced() else 1.0
