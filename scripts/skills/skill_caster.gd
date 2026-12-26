class_name SkillCaster
extends Node2D
## 상황 반응형 단일 스킬 버튼 (무공 연계) — 영웅 공통.
## 어떤 기술을 쓸지는 플레이어 상태로 정하고, 기술 내용은 SkillKit(영웅 데이터)이 정한다.
##   대시 중 / 대시 직후 누름  → kit.dash   (누르는 즉시)
##   짧게 눌렀다 뗌            → kit.tap
##   길게 눌러 충전 후 뗌      → kit.charge (이동하며 충전 가능)
##   회피 성공 후 counter_window 안 누름 → kit.counter (최우선, 기획서 §6.3)
## 탭 연타 (kit.tap_combo, 한 손 제스처만): 제자리 탭 = 평타 한 타, combo_hits타 뒤 탭 = kit.tap 마무리 (TapCombo).
## 나눈 것: 진행 목록 SkillRuns, 한 손 제스처 SkillGesture, 탭 연타 TapChain, 누름·뗌·발동·매 프레임 SkillFlow (바깥에서 부르는 이름은 여기 그대로).

signal skill_cast(slot: Slot, hits: int)
## 누르는 순간 (여러 프레임 기술도 시작할 때 한 번): 영웅 시전 동작용. def = 실제로 쓰인 기술.
signal skill_started(slot: Slot, def: SkillDef)
## 손 연타가 이어진 타 수 (평타가 적에 닿을 때 1·2·3, 원거리 평타는 쏠 때, 마무리 = combo_hits + 1): 연타 글씨용.
signal combo_count(n: int)

enum Slot { NONE, TAP, DASH, CHARGE, COUNTER }

@export var player: Player
## 비어 있으면 player.hero.kit을 쓴다.
@export var kit: SkillKit
@export var projectile_scene: PackedScene
## 투사체·이펙트를 붙일 월드 노드. 비어 있으면 플레이어의 부모.
@export var world: Node
@export var fx: FxLayer
## 반격 등 강한 타격의 짧은 멈춤(히트스톱). 테스트에서 끌 수 있다.
@export var hit_stop_enabled: bool = true

var input := SkillInput.new()
## 4타 자동(AutoFinishData)을 쓰는지 (시험·견줌에서 끈다).
var auto_finish_on: bool = true
var _charge_marker: ChargeMarker
var finisher_cue := FinisherCue.new()  # 다음 탭이 마무리면 발밑 금빛 고리
## 충전 조준 (charge_aim 기술): 모으는 동안 잡은 방향과 바닥 길 표시.
var aim := ChargeAim.new()
## 적 목록 공급자. 테스트에서 교체할 수 있다.
var enemy_source: Callable = func() -> Array: return get_tree().get_nodes_in_group(Enemy.GROUP)

var _cd := {Slot.TAP: 0.0, Slot.DASH: 0.0, Slot.CHARGE: 0.0, Slot.COUNTER: 0.0}
## 회피 성공 후 남은 반격 가능 시간(초).
var _counter_left: float = 0.0
## 박자 띠가 다 찬 순간 단추 불빛이 끝나는 때 (Time ms, 그림만 — PilsalCounterAnswer, SkillButtonDrawer).
var counter_beat_until_ms: int = 0
## 이때까지 반격이 잠겨 있다 (EnemyAttack.now_sec). 시마즈 필살 돌진 예고 동안 창이 열릴 때까지 — 매 틱 조금씩 늘려 두니 부르는 쪽이 멎으면 저절로 풀린다.
var counter_shut_until: float = -INF
## 손이 마지막으로 친 때 (EnemyAttack.now_sec): 탭·기술 단추만. 저절로 나가는 평타·4타·내닫기 기술은 아니다 (cast_at은 그것까지 센다) — 시마즈 '서둘렀다'.
var hand_at: float = -INF
## 진행 중인 기술 (SkillRuns).
var runs := SkillRuns.new()
## 탭 연타 상태와 손 평타를 낼 자동 공격 (영웅의 AutoAttack).
var combo := TapCombo.new()
## 내닫아 치기: 내닫기가 적에 닿으면 둘째 기술 (kit.dash_auto).
var dash_auto := DashAutoSkill.new()
var _attack: AutoAttack
## 마지막으로 낸 충전 기술의 모은 정도 (0~1): 다 모아 맞히면 점수 (ScoreFeed).
var last_charge: float = 0.0
## 마지막으로 기술을 낸 판 시각 (EnemyAttack.now_sec, 무력화 체크 창이 낸 때로 맞음을 판단 — BossCheckWindows).
var cast_at: float = -INF
## 내닫기 뒤 자동 둘째 기술이 겨눌 쪽 (영웅 → 적 벡터, DashAutoSkill 대신 겨눔). 다음 DASH 발동 한 번에 쓰고 비운다.
var dash_aim := Vector2.ZERO
var scatter := ChargeScatter.new()  # 모으기가 안 나가고 사라질 때 깨진 고리·툭·진동·'흩어짐' (12-13)
var knock_release := KnockRelease.new()  # 날거나 쓰러진 동안 뗀 모으기: 일어나는 순간 낸다 (12-13)
## 이번 cast가 칼 박힘 마무리면 그 데이터 (TapChain이 cast 동안만 넣는다 → SkillContext·시전 흔들림).
var finisher_bite: BladeBiteData


const GROUP := &"skill_casters"


## 이 영웅의 캐스터가 멈춤을 껐는지 (영웅 자식이든 옆에 두든 player로 찾는다, 없으면 켬).
static func hit_stop_on_for(tree: SceneTree, who: Node) -> bool:
	for c in tree.get_nodes_in_group(GROUP):
		if (c as SkillCaster).player == who and not (c as SkillCaster).hit_stop_enabled:
			return false
	return true


func _ready() -> void:
	add_to_group(GROUP)
	show_behind_parent = true  # 충전 표시는 바닥 (영웅 그림 아래)
	if kit == null and player and player.hero:
		kit = player.hero.kit
	apply_kit(kit)
	if player and not player.evaded.is_connected(on_evade):
		player.evaded.connect(on_evade)


## 기술 구성을 바꾸거나 수치가 바뀐 뒤 부른다 (입력 판정 시간을 다시 읽는다. 런 성장 등).
func apply_kit(k: SkillKit) -> void:
	kit = k
	if kit:
		input.hold_threshold = kit.hold_threshold
		input.full_charge_time = kit.full_charge_time
		var sc := kit.charge.charge_scaling if kit.charge else null
		input.first_stage_time = sc.first_stage_time if sc else 0.0
		input.first_stage_ratio = 1.0 / maxi(sc.stages, 1) if sc and sc.stages > 1 else 0.0  # 마디 하나뿐이면 당기지 않는다


## 회피 성공 (Player.evaded). 반격 시간을 연다.
func on_evade() -> void:
	if player and player.last_evade_ranged:
		return  # 원거리 회피는 튕겨내기만 (ArrowDeflect) — 반격 시간·휘청은 근접 회피에만 (사용자 2026-12-05 '다')
	if kit and kit.counter:
		_counter_left = kit.counter_window
	var pd := ParryFeelData.get_default()  # 회피 성공 둘레 적 휘청 (전투 쪽이라 시뮬에도 들어감, 연출은 ParryFx)
	if player and pd.stagger_radius > 0.0 and pd.stagger_time > 0.0:
		EnemyHits.parry_near(enemy_source.call(), player.global_position, pd.stagger_radius, pd.stagger_time, pd.stagger_cooldown)


## 우두머리 카운터 신호 (BossCounter): 회피 없이도 seconds초 반격 시간을 연다.
func open_counter(seconds: float) -> void:
	if kit and kit.counter:
		_counter_left = maxf(_counter_left, seconds)


func counter_time_left() -> float:
	return _counter_left


func is_counter_open() -> bool:
	return _counter_left > 0.0 and is_ready(Slot.COUNTER) and not is_counter_shut()


func is_counter_shut() -> bool:
	return EnemyAttack.now_sec() < counter_shut_until


## 누르는 즉시 나가는 상황 기술: 반격 > 대시 연계. 없으면 NONE.
func _instant_slot() -> Slot:
	if is_counter_open():
		return Slot.COUNTER
	if _dash_link_casts() and is_ready(Slot.DASH):
		return Slot.DASH
	return Slot.NONE


func def_of(slot: Slot) -> SkillDef:
	if kit == null:
		return null
	match slot:
		Slot.TAP:
			return kit.tap
		Slot.DASH:
			return kit.dash
		Slot.CHARGE:
			return kit.charge
		Slot.COUNTER:
			return kit.counter
	return null


func display_name(slot: Slot) -> String:
	var d := def_of(slot)
	return d.display_name if d else ""


func is_ready(slot: Slot) -> bool:
	return def_of(slot) != null and float(_cd[slot]) <= 0.0


func cooldown_left(slot: Slot) -> float:
	return float(_cd[slot])


## 쿨타임을 바로 끝낸다 (조작 안내가 그 기술 단계를 열 때: 앞서 쓴 쿨타임에 막혀 기다리지 않게).
func reset_cooldown(slot: Slot) -> void:
	_cd[slot] = 0.0


## 0~1, 남은 쿨타임 비율.
func cooldown_ratio(slot: Slot) -> float:
	var d := def_of(slot)
	if d == null:
		return 0.0
	return clampf(float(_cd[slot]) / maxf(d.cooldown, 0.001), 0.0, 1.0)


func _dash_link() -> bool:
	return player != null and kit != null and player.in_dash_link(kit.dash_link_window)


## 내닫는 중·직후 입력이 둘째 기술이 되는지 (내닫아 치기를 켜면 아니다: 둘째 기술은 닿을 때 저절로).
func _dash_link_casts() -> bool:
	return _dash_link() and not kit.dash_auto


## 지금 버튼을 누르거나 떼면 발동할 기술 (버튼 표시용).
func preview_slot() -> Slot:
	if input.state == SkillInput.State.CHARGING:
		return Slot.CHARGE
	var instant := _instant_slot()
	return instant if instant != Slot.NONE else Slot.TAP


## 스킬 버튼 누름·뗌 (SkillFlow). 누름 반환: 이 터치를 스킬 손가락으로 받았으면 true.
func on_press(index: int, time: float) -> bool:
	hand_at = EnemyAttack.now_sec()
	return SkillFlow.on_press(self, index, time)


func on_release(index: int, time: float) -> Slot:
	hand_at = EnemyAttack.now_sec()
	return SkillFlow.on_release(self, index, time)


## quiet: 화면이 덮는 취소(cancel_all: 앱 전환·패·설정 화면)는 흩어짐 없이.
func cancel_input(quiet: bool = false) -> void:
	SkillFlow.cancel_input(self, quiet)


# --- 한 손 제스처 (이동 손가락, SkillGesture) ---

var gesture := SkillGesture.new()


func gesture_down(index: int, pos: Vector2, time: float) -> bool:
	return gesture.down(self, index, pos, time)


func gesture_move(index: int, pos: Vector2, time: float) -> void:
	gesture.move(self, index, pos, time)


func gesture_up(index: int, time: float) -> Slot:
	return gesture.up(self, index, time)


## 이동 손가락을 뗄 때 대시 중·직후면 dash 기술, 반격 시간이면 반격. 반환: 발동했으면 true.
func try_dash_release() -> bool:
	return gesture.dash_release(self)


## 플릭(대시) 등으로 이 제스처를 스킬 없이 끝낸다.
func gesture_cancel(index: int) -> void:
	gesture.cancel(self, index)


func is_gesture_charging() -> bool:
	return gesture.is_charging(self)


# --- 탭 연타 (A안) ---

## 제자리 탭 하나 (TapChain): 평타 한 타, 연계가 찼으면 tap 기술 마무리, 너무 빠르면 잠깐 기억.
func combo_tap() -> Slot:
	if player and player.hinder.struggle():
		return Slot.NONE
	hand_at = EnemyAttack.now_sec()
	return TapChain.tap(self)


## 손 평타 최소 간격(초) (TapChain).
func tap_gap() -> float:
	return TapChain.gap(self)


func auto_attack() -> AutoAttack:
	if _attack == null and player:
		_attack = player.get_node_or_null("AutoAttack") as AutoAttack
		if _attack:
			TapChain.wire(self, _attack)  # 자동 평타·손 평타·내닫기를 연타 수에 잇는다
	return _attack


## 쿨타임을 걸고 기술을 발동한다 (SkillFlow.cast). 반환: 진행 상태.
## damage_scale: 피해 배율 (탭 연타 마무리), cd: 0 이상이면 이 쿨타임.
func cast(slot: Slot, charge: float = 0.0, damage_scale: float = 1.0, cd: float = -1.0) -> SkillRun:
	cast_at = EnemyAttack.now_sec()
	if slot == Slot.COUNTER:
		var foes: Array = enemy_source.call() if enemy_source.is_valid() else []
		BossCounter.on_counter_cast(foes)  # 금빛 창 안의 반격 (우두머리 카운터 신호)
		PilsalCounterAnswer.on_counter_cast(foes)  # 시마즈 돌진 반격 (12-20)
	return SkillFlow.cast(self, slot, charge, damage_scale, cd)


## 매 프레임: 쿨타임·반격 시간·연타·선입력·진행 (SkillFlow.tick).
func tick(delta: float, time: float) -> void:
	SkillFlow.tick(self, delta, time)


func cancel_runs() -> void:  # 그만둘 수 있는 기술 진행만 그만둔다 (ZoneHop: 구역을 넘기 전)
	for slot in runs.cancel():  # 아직 하나도 안 친 기술은 안 나간 것: 쿨타임을 돌려준다 (18.2 보고)
		_cd[slot] = 0.0
	if is_inside_tree():
		get_tree().call_group(MeteorFalls.GROUP, &"cancel")  # 아직 출발 안 한 작은 별 그림


## 기술 밖(평타 3타 먹 웅덩이 등)에서 쓰는 같은 도구.
func context() -> SkillContext:
	return _context()


func _context() -> SkillContext:
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = world
	ctx.fx = fx
	ctx.projectile_scene = projectile_scene
	ctx.enemy_source = enemy_source
	ctx.hit_stop_enabled = hit_stop_enabled
	return ctx


## 충전 중인지 (영웅 모으는 자세용).
func is_charging() -> bool:
	return _is_charging_alive()


## 살아서 모으는 중인지 (죽으면 손을 떼기 전이라도 표시·입자·번쩍임 없음).
func is_charging_alive() -> bool:
	return _is_charging_alive()


func _is_charging_alive() -> bool:
	return input.state == SkillInput.State.CHARGING and player != null and not player.is_dead()


## 영웅별 충전 표시 (영웅이 바뀌면 다시 만든다).
func _marker() -> ChargeMarker:
	var d := player.hero.charge_marker if player and player.hero else null
	if _charge_marker == null or _charge_marker.data != d:
		var m := ChargeMarker.new(d)
		m.carry_from(_charge_marker)
		_charge_marker = m
	return _charge_marker


func _physics_process(delta: float) -> void:
	tick(delta, Time.get_ticks_usec() / 1_000_000.0)
	ChargeView.tick(self, delta)
	finisher_cue.tick(self, delta)
	queue_redraw()


func _draw() -> void:
	ChargeView.draw(self)  # 충전 중 표시: 플레이어 발밑 (show_behind_parent로 영웅 그림 아래)
	finisher_cue.draw(self)
