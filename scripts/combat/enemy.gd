class_name Enemy
extends CharacterBody2D
## 추적형 적. 플레이어를 향해 직선 추적, 주변 적과 간단히 분리.
## 종류별 수치는 data(EnemyData)에서 읽는다. 체력·피격은 health_hitbox_hurtbox 애드온.

signal killed(enemy: Enemy)

const GROUP := "enemies"
const BOSS_GROUP := "boss"
const AI := preload("res://data/enemies/enemy_ai.tres")

## 지정하면 _ready에서 아래 수치와 체력을 이 데이터로 덮어쓴다.
@export var data: EnemyData
@export var move_speed: float = 120.0
## 플레이어 접촉 시 피해량.
@export var contact_damage: int = 10
## 이 거리 안의 다른 적에게서 밀려난다 (뭉침 방지).
@export var separation_radius: float = 40.0
@export var separation_strength: float = 0.6
@export var body_radius: float = 20.0

## 0 이상이면 AI 버릇(우회 방향·뜀 등)의 씨앗 (보통 -1 = 인스턴스 id).
var ai_seed: int = -1
var target: Node2D
## 이 판의 난이도 단계 (스포너가 넣는다): 켜진 성질(EnemyData.active_traits)을 가른다. 0 = 보통.
var difficulty_level: int = 0
## 고른 난이도 (0 보통·1 어려움·2 지옥, 스포너가 넣는다): 지옥 전용 성질(EnemyTraitData.min_mode 2)과 예고 보이기(TellShowData)를 본다.
## 예고 보이기는 똑똑함 단계(difficulty_level = 지도 걸음 + 난이도 덤)가 아니라 고른 난이도로 (검토 3af79dbd).
var difficulty_mode: int = 0:
	set(v):
		difficulty_mode = v
		if attack:
			attack.tell_level = v  # 첫 예고부터 그 난이도의 예고 보이기 (검토 aacdbaf5)
## 이 전장이 이 적에게 더 붙인 성질 (StageTheme.grunt_traits 중 for_ids에 든 것, 스포너가 넣는다). 켬 규칙은 active_traits와 같다.
var stage_traits: Array[EnemyTraitData] = []
var trait_cache: Array = []  # EnemyTraits.active가 담아 둔 켜진 성질 (조건이 같으면 다시 씀)
## 나온 물결 번호 (1부터, 스포너가 넣는다): 보통 후반 성질(EnemyTraitData.normal_from_wave)을 가른다. 0 = 모름.
var wave_number: int = 0
@onready var health: Health = $Health

var _flash: float = 0.0
var sprite_lively: bool = true  # 처음 걸음은 늘 고른다. 지난 걸음에 그림을 매 걸음 골라야 했나 (EnemySprite.tick)
var sprite_state: int = 0  # 그림을 마지막으로 고른 때의 공격 상태
var sprite_anim := ""  # 마지막으로 고른 동작·방향과 그 그림 이름 (EnemySprite.update: 같으면 이름을 다시 만들지 않음)
var sprite_dir := -1
var sprite_name: StringName = &""
## 구워진 스프라이트 (data.sprite_sheet가 있을 때).
var sprite: AnimatedSprite2D
## 예고 공격 (data.attack이 있을 때만).
var attack: EnemyAttack
## 넉백 속도 (매 프레임 감쇠).
var knockback: Vector2 = Vector2.ZERO
## 얼음 위 지난 틱 쫓는 속도 (IceSlide).
var _ice_chase: Vector2 = Vector2.ZERO
var launch := EnemyLaunch.new()  # 큰 기술의 크게 날리기 (정해진 곡선)
var unstick := EnemyUnstick.new()  # 영웅이 못 닿는 주머니·구석에 갇히면 영웅 가까이 다시 솟음
var _stun_left: float = 0.0
## 장애물 돌아가기: 남은 시간, 부딪힌 면의 법선, 정면일 때 도는 쪽 (적마다 고정).
var _detour_left: float = 0.0
var _detour_normal: Vector2 = Vector2.ZERO
var _detour_side: float = 1.0
## 느려짐: 이동 속도 배율과 남은 시간 (해시계 멈춤·발묵).
var _slow_factor: float = 1.0
var _slow_left: float = 0.0
var _slow_total: float = 0.0
var _boost: float = 1.0
var _boost_left: float = 0.0
## 개별 멈춤(맞은 적만 잠깐 멈춤) 남은 시간과 떨림 기준 위치.
var _freeze_left: float = 0.0
var _freeze_total: float = 0.0
var _bite_px: float = 0.0
## 멈추지 않는 떨림 (우두머리 예고 중 맞음, EnemyHalt.keeps_going): 남은 시간·처음 길이.
var _shake_left: float = 0.0
var _shake_total: float = 0.0
## 맞는 반응 (맞는 동작·잡몹 경직·그림 움찔·흰 번쩍임).
var reaction: HitReaction
## 무게 등급 (정예 갑옷·보스 경직 게이지).
var poise: EnemyPoise
## 돌진 이동 (맞아 경직·기절하면 멈춘다).
var _charge_tw: Tween
## 마지막으로 맞은 방향과 피해 (처치 날림용).
var _last_hit_dir: Vector2 = Vector2.ZERO
var _last_damage: int = 0
## 움직임 판단 (공격권·둘레 돌기·뛰기·매복·휩쓸기·정면 막기).
var brain: EnemyBrain
## 대형 구성원이면 그 머리와 자리 번호 (FormationBrain: 자리로 걷고, 겨눔은 대형이 같은 순간 시작).
var formation: FormationBrain
var formation_slot: int = -1
## 정예 변종 (없으면 null)과 무리 이벤트 배율 (떼: 작고 빠르고 약하게).
var affix: EliteAffixData
var size_mult: float = 1.0
var art_mult: float = 1.0  ## 그림만의 배율 (크기 기준표, EnemyData.art_scale): 그림 크기 = size_mult × art_mult (EnemySprite.look)
var speed_mult: float = 1.0
var hp_mult: float = 1.0
var _damage_mult: float = 1.0
## 지금 맞으면 반격·뒤치기인지 (HitBonus 깃발, 피해 배율과 같은 값으로 글자를 띄운다).
var _bonus: int = 0
## 영웅 3타째 강타가 이번 피해인지 (AutoAttack이 피해 직전에 켜고 바로 끈다).
var heavy_pending: bool = false
## 보스 단계 (BossPhases): 들어간 단계 수, 단계가 바뀐 순간 무적 남은 시간.
var phase_index: int = 0
var phase_invuln: float = 0.0
## 지금 맞는 타격이 한 번에 맞힌 적 수 (AutoAttack이 피해 직전에 넣고 뒤에 1로, HitReaction 경직 배율).
var hit_crowd: int = 1
## 이번 피해의 타 세기 (HitReaction.Power): 때린 쪽이 피해 직전에 넣고 바로 되돌린다 (heavy_pending과 같은 방식).
var hit_power: int = 0
## 다음 피해 하나는 피해·게이지만 (멈춤·움찔·예고 끊김 없음): 풀벌레 사이 물기 (CritterSkill.flinch).
var soft_hit: bool = false
## 넉백 감쇠율(초당). 클수록 빨리 멈춘다.
@export var knockback_damping: float = 8.0
## 비교용 반응 안 (EnemyReactData, 도구가 켠다). 비어 있으면 지금 값 그대로.
static var react: EnemyReactData


static func ai_data() -> EnemyAIData:
	return AI


## AI 버릇 씨앗: ai_seed(0 이상)이 있으면 그것, 없으면 인스턴스 id (헤드리스 시뮬레이션이 실행마다 같게).
func _seed_id() -> int:
	return ai_seed if ai_seed >= 0 else get_instance_id()


func apply_knockback(impulse: Vector2) -> void:
	knockback += impulse * (react.knock_mult if react else 1.0) * (data.knockback_scale if data else 1.0) * (poise.knockback_mult() if poise else 1.0) \
		* (data.hit_weight.knockback_mult if data and data.hit_weight else 1.0)
	PushReturn.note(self)  # 크게 밀렸으면 적어 둔다 (명량 삿갓 낭인 '되밀려 오기')


## 밀쳐내기 (영웅 숨 돌릴 틈): 넉백 + 잡몹은 잠깐 경직 (쫓아오며 넉백을 지우지 않게).
func shove(impulse: Vector2) -> void:
	apply_knockback(impulse)
	if reaction:
		reaction.on_shove()
		if reaction.is_staggered():
			_stop_charge()


## 기절 (EnemyStatus.stun): 그동안 움직이지도 공격하지도 않는다.
func stun(seconds: float) -> void:
	EnemyStatus.stun(self, seconds)


func is_stunned() -> bool:
	return _stun_left > 0.0 or AirJuggle.flying(self)  # 띄워진 몸도 묶인 것 (북 일제·돌격·박자가 공중 몸에 예고를 걸지 않게)


## 느리게 (EnemyStatus.slow): factor(0~1)배 속도로 seconds초.
func slow(factor: float, seconds: float) -> void:
	EnemyStatus.slow(self, factor, seconds)


func speed_scale() -> float:
	return (_slow_factor if _slow_left > 0.0 else 1.0) * (_boost if _boost_left > 0.0 else 1.0)


## 잠깐 빠르게 (EnemyAura: 깃발·북 둘레). 더 센 쪽이 이긴다.
func boost(mult: float, seconds: float) -> void:
	if mult > _boost or _boost_left <= 0.0:
		_boost = mult
	_boost_left = maxf(_boost_left, seconds)


func _ready() -> void:
	_detour_side = 1.0 if _seed_id() % 2 == 0 else -1.0
	var rim := TelegraphRim.new()  # 예고 테두리는 기술 효과 위 층 (색 규칙 B)
	rim.enemy = self
	add_child(rim)
	EnemySetup.apply(self)  # 데이터로 수치·체력·예고 공격·움직임 판단·그림·맞는 반응·무게 등급
	add_to_group(GROUP)
	EnemySteer.roster += 1  # 같이 쓰는 적 목록을 새로 (EnemySteer.peers)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)


## 근접 똑똑하게 (EnemyAIData ㉮㉯㉰): 난이도·남은 쿨다운·영웅 속도를 두뇌·공격에 알린다.
func _melee_context() -> void:
	var p := MetaRef.valid(target) as Player
	if brain:
		brain.level = difficulty_level
		brain.ready_in = attack.cooldown_left() if attack else 0.0
		brain.hero_vel = p.velocity if p else Vector2.ZERO
		EnemySteer.sense(self)
	if attack:
		attack.tell_level = difficulty_mode
		var light := plain_melee() and (data == null or data.max_hp <= AI.lead_aim_max_hp)  # 가벼운 근접 잡몹 (앞질러 조준·접근 중 공격 준비 대상)
		var ts := TellShowData.get_default()
		var on := EnemyAIData.on(AI.lead_aim_level, difficulty_level) and light and not (ts.no_lead_aim and ts.no_floor(difficulty_mode))  # ① 가에선 앞질러 겨누지 않음
		attack.lead_k = AI.lead_aim_k if on else 0.0
		attack.walkup_slam = AI.walkup_slam
		attack.slam_leap = AI.slam_leap and attack.data.kind == EnemyAttackData.Kind.SLAM and plain_melee() \
			and not (data and (data.is_elite or data.is_boss))  # 내려치기 졸병: 예고 끝에 원 가장자리로 뛰어듦 (EnemySteer.slam_leap)
		attack.walkup_bonus = AI.walkup_bonus if EnemyAIData.on(AI.walkup_level, difficulty_level) and light else 0.0
		attack.lead_max = AI.lead_aim_max
		attack.lead_min_windup = AI.lead_aim_min_windup


## 가벼운 근접 잡몹인지: 두뇌가 근접이고, 대형 구성원(줄을 지킨다)·중장병·슈퍼아머가 아님 (앞질러 조준은 이들에게만).
func plain_melee() -> bool:
	return brain != null and brain.melee and formation == null and not EnemyHits.is_armored(self)


## 이번 프레임 이동 속도. neighbors는 분리 계산용 주변 적 목록 (EnemySteer).
func compute_velocity(neighbors: Array) -> Vector2:
	return EnemySteer.chase(self, neighbors)


## 맞은 적만 seconds초 멈추고 떨린다 (Smash식 개별 히트스톱). 더 긴 쪽 유지.
func freeze(seconds: float) -> void:
	if EnemyHalt.keeps_going(self):  # 우두머리 예고 중: 멈추지 않고 떨림만
		EnemyHalt.shake(self, seconds)
		return
	var k := EnemyHalt.freeze_scale(self)  # 우두머리 0 (떨림만), 중간 우두머리 짧게
	if k <= 0.0:
		EnemyHalt.shake(self, seconds)
		return
	seconds *= k
	if seconds > _freeze_left:
		_freeze_total = seconds
	_freeze_left = maxf(_freeze_left, seconds)


## 칼이 박힌 멈춤 (BladeBite): 적어도 seconds초 멈추고 (피해 멈춤이 더 길면 그쪽: 짧게 덮으면 정예가 일찍 풀려 다시 밀고 온다,
## 한산 seed 11 접촉 패배) px만큼 고르게 떨다가, 풀리면 넉백·날리기가 이어진다.
func bite(seconds: float, px: float) -> void:
	freeze(seconds)
	if _freeze_left > 0.0:
		_bite_px = px


## 기술이 거는 붙잡기 (광개토 내려앉기 등): 잡몹은 멈춤 그대로, 우두머리급은 기절 규칙으로 (EnemyStatus: 짧게·점점 짧게·휘청 게이지).
func hold(seconds: float) -> void:
	if CritterSwat.is_boss_tier(self) or (data and data.is_elite):
		EnemyStatus.stun(self, seconds)
	else:
		freeze(seconds)


func is_frozen() -> bool:
	return _freeze_left > 0.0


func last_hit_dir() -> Vector2:
	return _last_hit_dir


func _physics_process(delta: float) -> void:
	if SpawnEntry.tick_rise(self, delta):  # 솟아오르는 중: 움직이지도 치지도 않음 (SpawnEntry)
		return
	EnemyLeap.tick(self, delta); LockCue.tick(self)  # 따라오던 공격이 굳는 순간의 딱 · 솟기·뛰기: 숨은 몸(그림자)이 영웅을 따라감, 예고가 끝나면 원래대로
	if _freeze_left > 0.0:
		EnemyHalt.tick_freeze(self, delta)  # 멈춤 떨림
		return
	var busy := false
	_shake_left = maxf(_shake_left - delta, 0.0)
	_slow_left = maxf(_slow_left - delta, 0.0)
	_boost_left = maxf(_boost_left - delta, 0.0)
	phase_invuln = maxf(phase_invuln - delta, 0.0)
	if reaction:
		reaction.tick(delta)
	if poise and poise.immune_left > 0.0:
		poise.tick(delta)  # 격노 휘청 면역이 풀려 간다
	elif poise and poise.armor_max > 0.0 and not poise.is_armored():
		poise.tick(delta)
		queue_redraw()  # 깨진 갑옷이 다시 차는 막대 (그 밖엔 맞을 때만 다시 그린다)
	if data and data.aura:
		EnemyAura.tick(self)  # 깃발·북잡이: 둘레 아군 빠르게, 먹물 장판
	if AirJuggle.tick(self, delta) or _stun_left > 0.0 or (reaction and reaction.is_down()):  # 띄워진 공중(AirJuggle, 먼저 굴림)·기절·넘어짐 (B8)
		_stun_left = maxf(_stun_left - delta, 0.0)
		EnemyHalt.drift(self, delta)
		_ice_chase = Vector2.ZERO  # 깨어나면 멈춘 데서 (얼음)
		return
	CritterSwat.tick(self)  # 우두머리급: 몸에 붙은 풀벌레를 간격마다 털기
	if brain and brain.beh and brain.beh.has_answers():
		MidAnswers.tick(self, delta)  # 노량·요동·신라 중간: 영웅 기술 꼴·동료에 답하는 공격
	if attack:
		if brain and brain.is_hopping() and attack.state == EnemyAttack.State.READY:
			attack.hold(0.05)  # 뛰는 중엔 겨누지 않는다 — 예고 선이 몸 따라 옆으로 미끄러지던 것 (방아깨비, 16.1)
		var was_ready := attack.state == EnemyAttack.State.READY
		HitLog.cur = self  # 맞은 기록: 이 공격이 맞히면 친 적 (동작 같음)
		var r := attack.tick(delta, global_position, MetaRef.valid(target) as Player)
		HitLog.cur = null
		if was_ready and attack.state == EnemyAttack.State.WINDUP:
			EnemyActions.on_windup(self)  # 예고 소리 (E1) + 함께 터질 표시 (BossMark) + 지옥 늦춤·틀기 차례
		if r != EnemyAttack.Result.NONE:
			EnemyActions.on_attack_result(self, r)
		busy = attack.is_busy()
		if busy:
			queue_redraw()
			if data and data.is_boss:
				BossHell.windup_tick(self)  # 지옥 방향 틀기 (정해 둔 차례만)
			if brain:
				brain.revealed = true  # 숨은 채로 치지 않는다 (예고는 늘 보이게, Codex de7556d)
	_melee_context()
	var chase := EnemySteer.busy(self) if busy else compute_velocity(EnemySteer.peers(get_tree()))
	if brain:
		brain.tick_sweep(delta)
		var hop_to := Vector2.ZERO  # 뛰는 꼴만 방향을 셈 (대형 자리 셈이 무거움, tick_hop은 다른 꼴이면 보지 않음)
		if brain.style() == EnemyBehaviourData.Style.HOP:
			hop_to = formation.hop_dir(self) if formation else EnemySteer.hop_dir(self)
		var hop := brain.tick_hop(delta, hop_to, busy)
		if hop != Vector2.ZERO:
			chase = hop
		ShieldGrunt.tick(self, delta, EnemyAttack.now_sec())  # 방패병: 천천히 도는 앞면·내닫기 막기 (없으면 아무것도 안 함)
		_update_damage_mult()
	if not busy:
		chase = EnemyTraits.adjust(self, chase)  # 난이도가 켠 성질 (흩어짐·방패막이), 없으면 그대로
	var want := chase  # 장애물 따라 돌기 전 가려던 쪽 (EnemyUnstick: 돌린 뒤는 옆걸음이라 '다가가려 함'으로 안 보인다, 검토)
	if _detour_left > 0.0:
		_detour_left -= delta
		chase = Obstacles.steer_around(chase, _detour_normal, _detour_side)
	if (reaction and reaction.is_staggered()) or launch.active() or (not busy and (has_meta(BossPilsalAnswer.STAND) or PilsalQuiet.quiet(self) or BossFlagFar.posing(self))):  # 필살 답 창: 제자리
		chase = Vector2.ZERO  # 잡몹 경직·날아가는 중: 밀림만 (공격 예고는 그대로 흘러 공격권을 붙잡지 않는다)
		want = Vector2.ZERO
	var ice := IceSlide.floor_of(self)  # 얼음 구역 (ZoneData.ice): 적만 미끄러짐, 없으면 그대로
	var own := busy or (brain and brain.is_hopping()) or (reaction and reaction.is_staggered()) or launch.active()  # 공격·뛰기·경직·날아감은 제 속도 그대로 (검토 edf16d86)
	chase = IceSlide.chase(ice, _ice_chase, chase, data.move_speed if data else 0.0, delta, own)
	_ice_chase = chase
	velocity = chase + knockback + launch.tick(delta)
	if sprite:
		EnemySpriteFrame.step(self, busy)  # 잡몹은 그리기 프레임당 한 번
	knockback = knockback.move_toward(Vector2.ZERO, knockback.length() * knockback_damping * (react.knock_damping_mult if react else 1.0) * IceSlide.knock_damping(ice) * delta + 1.0)
	move_and_slide()
	WalkArea.keep_enemy(self)  # 밀려나도 걸을 수 있는 곳 안
	EnemySteer.note_obstacle(self)
	unstick.tick(self, delta, want)
	if _flash > 0.0:
		_flash = maxf(_flash - delta, 0.0)
		queue_redraw()


func _on_damaged(_entity: Node, _type: HealthActionType.Enum, _amount: int, _inc: int, _mul: float, applied: int) -> void:
	EnemyDamage.on_damaged(self, applied)


## 받는 피해 배율 (EnemyDamage.update_mult): 움직임 판단·경직·반격이 바뀌는 때마다.
func _update_damage_mult() -> void:
	EnemyDamage.update_mult(self)


func damage_mult() -> float:
	return _damage_mult


func _charge_to(end: Vector2, seconds: float = 0.15) -> void:
	_stop_charge()
	_charge_tw = create_tween()
	_charge_tw.tween_property(self, "global_position", end, maxf(seconds, 0.01)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _stop_charge() -> void:
	if _charge_tw and _charge_tw.is_valid():
		_charge_tw.kill()
	_charge_tw = null


func is_charging() -> bool:
	return _charge_tw != null and _charge_tw.is_valid() and _charge_tw.is_running()


func _exit_tree() -> void:
	EnemySteer.roster += 1  # 나무에서 빠짐 = 무리에서도 빠짐
	if attack:
		attack.cancel()
	if brain:
		brain.forget()


func _on_died(_entity: Node) -> void:
	if data and data.voice and not data.defeat_retreat:  # 우두머리 기합: 쓰러짐 (물러나는 장수는 죽는 소리 없음)
		data.voice.say(self, &"death")
	if attack:
		attack.cancel()
	if brain:
		brain.forget()
	remove_from_group(GROUP)
	EnemySteer.roster += 1
	remove_from_group(BOSS_GROUP)
	ReviveSwirl.on_died(self)  # 신라 무당 둘레면 넋 소용돌이
	BeatBuff.cut(self); TroopFlinch.on_died(self)  # 끊김이 보이게: 받던 힘을 거두고 둘레 졸병이 움찔
	AuraTricks.on_owner_died(self)  # 몰이꾼이면 흩어 둔 간격 되돌림
	launch.drop_lift(true); AirJuggle.on_died(self)  # 끌려·띄워져 뜬 채 죽으면 바로 내려앉는다 (죽은 몸은 물리가 멈춰 떨어지지 못함, Codex e4ada372)
	var posed := BossFall.start(self) or EnemyRetreat.begin(self) or EnemyFling.kill(self) or EnemyDeathPose.begin(self)  # 살아남은 장수는 물러나 흩어짐, 죽는 동작이 있으면 쓰러졌다 사라진다
	Feedback.enemy_died(self, _last_hit_dir, _last_damage, posed)
	killed.emit(self)
	if not posed:
		queue_free()


func _draw() -> void:
	if has_meta(EnemyDeathPose.META):
		return  # 쓰러진 몸: 이름표·막대·예고 없이 그림만
	EnemyArt.draw(self)
	if EnemyLeap.is_hidden(self):
		return  # 숨은 몸: 이름·막대도 안 그림
	EnemyNameTag.draw(self)  # 네임드 이름·변종 이름
	EnemyStatusArt.draw(self, _slow_left > 0.0, _stun_left > 0.0, 1.0 - _slow_factor, _slow_left / maxf(_slow_total, 0.01))  # 느려짐·기절 고리, 갑옷·경직 막대


func flash_left() -> float:
	return BossFlash.left(self, _flash)  # 대장급은 실제 시각으로 (BossFlash)
