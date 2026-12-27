class_name DrumVolley
extends Node
## 북 박자 맞춰 일제히 치기 (DrumVolleyData): 북잡이 중간 우두머리의 자식 노드 — 북잡이와 함께 지워진다.
## 박자마다 북소리 + 머리 위 표시가 커짐 (BufferMark), 마지막 박자에 둘레 잡몹이 한꺼번에 겨눔을 시작한다
## (대형 FormationBrain과 같은 EnemyAttack.begin_windup — 몹마다 제 예고가 그대로 보인다). 닿지 않는 몹은 영웅 쪽으로 뛰어든다.

const GROUP := &"drum_volleys"
## 맞아 멈춤(짧은 얼음)으로는 북이 끊기지 않는다. 이보다 길게 얼면 끊김(초).
const FREEZE_CUT := 0.3
var data: DrumVolleyData
var drummer: Enemy
var _wait := 0.0
var _beat := 0  # 이번 묶음에서 친 박자 수 (0 = 쉬는 중)
## 북이 끊겼다 (북잡이 휘청·얼음): 다음 마지막 박자까지는 박자 맞춰 쏘는 정예를 붙잡지 않는다 — 끊긴 북을 기다리느라
## 철포 대장이 solo_after(8초)까지 서 있던 것 (한산 셋 세종 막힘 9.55초, 2026-12-03 탐침). 북을 끊으면 대장은 혼자 쏜다.
var broken := false
## 이번 묶음 첫 박자·마지막 박자를 친 시각 (북 맞춤 줄 FormationDrum이 본다).
var first_at := -INF
var struck_at := -INF
var _posed := false


static func attach(e: Enemy, d: DrumVolleyData) -> DrumVolley:
	var v := DrumVolley.new()
	v.name = "DrumVolley"
	v.data = d
	v.drummer = e
	v._wait = d.first_delay
	v.add_to_group(GROUP)
	e.add_child(v)
	return v


## 북이 끊기는 때: 북잡이가 기절했거나 길게 얼었다. 북·북 맞춤 줄(FormationDrum)·박자 정예가 모두 이 하나를 본다 (Codex 12-23: 짧은 멈춤에
## 북만 처음으로 되돌아가 북소리와 발사가 어긋나던 것).
static func is_cut(e: Enemy) -> bool:
	return e.is_stunned() or e._freeze_left > FREEZE_CUT


## 다음 첫 박자까지 남은 초 (묶음 도중이면 0).
func until_first() -> float:
	return maxf(_wait, 0.0) if _beat == 0 else 0.0


## e 둘레(그 북의 radius 안)에서 살아 있는 북잡이가 북을 치고 있는지 (EnemyData.fire_on_beat).
## 박자를 놓쳐 마지막으로 친 뒤 solo_after초가 지났으면 그 북은 붙잡지 않는다 (혼자 쏨 — 박자에 맞춰 쏘는 모습은 그대로, 놓쳤을 때만 받침).
## 북이 끊겼거나(broken — 북잡이가 휘청·긴 얼음이면 쉬는 동안이라도, 다음 마지막 박자까지) 북잡이가 지금 휘청·긴 얼음이어도 붙잡지 않는다.
static func drumming_near(e: Enemy) -> bool:
	if e == null or not e.is_inside_tree():
		return false
	var since := e.attack.since_strike() if e.attack else 0.0
	for n in e.get_tree().get_nodes_in_group(GROUP):
		var v := n as DrumVolley
		if v and v.data and is_instance_valid(v.drummer) and not v.drummer.health.is_dead() \
				and v.drummer.global_position.distance_to(e.global_position) <= v.data.radius \
				and not v.broken and not is_cut(v.drummer) \
				and not (v.data.solo_after > 0.0 and since >= v.data.solo_after):
			return true
	return false


func _physics_process(delta: float) -> void:
	tick(delta)


## 한 틱 (시험에서 직접 부른다). 친 박자 번호(1부터)를 돌려준다, 없으면 0.
func tick(delta: float) -> int:
	if data == null or drummer == null or drummer.health.is_dead():
		return 0
	if is_cut(drummer):
		if drummer.is_stunned():
			BufferMark.snap(drummer)  # 기절 = 북이 끊김 (다시 치면 새로 뜸)
		_beat = 0  # 끊기면 처음부터 (반쯤 친 박자로 덤비지 않게)
		broken = true  # 다음 마지막 박자까지 박자 정예는 혼자 쏜다
		_wait = maxf(_wait, data.beat_gap)
		return 0
	_wait -= delta
	if not _posed and _wait <= TroopLink.data().pose_lead:  # 북채가 내려오는 때가 박자에 맞게 먼저
		_posed = true
		TroopLink.pose(drummer)
	if _wait > 0.0:
		return 0
	if _beat + 1 >= data.beats and not EnemyAttack.volley_room():  # 마지막 박자는 상한에 자리가 날 때까지 미룸 (K5: 중장 예고 둘 + 일제 = 5~7개 보이던 것). 오래 차 있으면 박자 정예는 solo_after 뒤 혼자 쏨 (북이 끊긴 때와 같은 받침)
		_wait = data.cap_retry
		return 0
	_beat += 1
	_posed = false
	if _beat == 1:
		first_at = EnemyAttack.now_sec()
	BufferMark.beat(drummer)
	var fb := Feedback.instance
	if fb:
		fb.play(data.sfx, 0.0, 1.0 + 0.08 * (_beat - 1))
	var hit := _beat
	if _beat >= data.beats:
		strike()
		_beat = 0
		_wait = maxf(data.every - data.beat_gap * (data.beats - 1), data.beat_gap)
	else:
		_wait = data.beat_gap
		if _beat == data.beats - 1:
			_crouch()
	return hit


## 마지막 박자에 덤빌 수 있는 몹인가 (살아 있는 둘레 잡몹 또는 박자 정예, 대형은 대형 박자(FormationBrain 일제 사격)를 따른다).
func _may_join(o: Enemy, on_beat: bool) -> bool:
	if o != null and o.reaction != null and o.reaction.is_down():
		return false  # 넘어지거나 주저앉은 몸은 끌려오지 않는다
	if o == null or o == drummer or o.health.is_dead() or o.data == null or ((o.data.is_elite or o.data.is_boss) and not on_beat):
		return false
	return o.formation == null and o.global_position.distance_to(drummer.global_position) <= data.radius and not o.is_stunned() and o.attack != null


## 마지막 박자 바로 앞 박: 닿지 않아 뛰어들 잡몹이 함께 몸을 낮춘다 (뛰어들기는 예고가 없어 갑자기 튀어나오던 것, 메인 12-22). 그림만.
func _crouch() -> void:
	var p := MetaRef.valid(drummer.target) as Player
	if p == null or p.is_dead():
		return
	var now := FightSense.now()
	var n := 0
	for node in drummer.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := node as Enemy
		if n >= data.max_joiners:
			return
		if o == null or o.data == null or o.data.fire_on_beat or not _may_join(o, false):
			continue
		n += 1
		if o.global_position.distance_to(p.global_position) > o.attack.data.trigger_range and o.attack.state == EnemyAttack.State.READY:
			o.set_meta(CommanderMoves.TELL_FROM, now)
			o.set_meta(CommanderMoves.TELL_UNTIL, now + data.beat_gap)


## 마지막 박자: 둘레 잡몹이 함께 덤빈다. 덤빈 몹 수.
func strike() -> int:
	struck_at = EnemyAttack.now_sec()
	broken = false  # 북이 다시 끝까지 쳤다: 다음부터 박자 정예는 다시 박자를 기다린다
	var p := MetaRef.valid(drummer.target) as Player
	if p == null or p.is_dead():
		return 0
	var n := 0
	for node in drummer.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := node as Enemy
		var on_beat := o != null and o.data != null and o.data.fire_on_beat  # 박자 맞춰 쏘는 정예 (철포 대장): 잡몹 수에 안 셈
		if n >= data.max_joiners and not on_beat:
			continue
		if not _may_join(o, on_beat):
			continue
		var reach := o.global_position.distance_to(p.global_position) <= o.attack.data.trigger_range
		if reach:
			if BossHush.holds(o):
				continue  # 우두머리 큰 한 방 동안 (BossHushData)
			if not o.attack.begin_windup(o.global_position, p):
				continue  # 이미 치는 중
			o.attack.mark_volley()  # 덤비는 몹 모두 = 일제 한 자리 (K5)
			EnemyActions.on_windup(o)  # 예고 소리·함께 터질 표시·예고 자리 옮기기 (tick 밖에서 시작해 Enemy가 못 본다 — 독립 검토 88207363)
		elif on_beat:
			continue  # 박자 맞춰 쏘는 정예는 닿지 않으면 뛰어들지 않는다 (다음 박자에)
		elif BossHush.holds(o):
			continue  # 멈춘 적은 뛰어들지도 않는다 (몸이 닿아 접촉 피해, 독립 검토)
		else:
			o.apply_knockback((p.global_position - o.global_position).normalized() * data.pounce_impulse)
		n += 0 if on_beat else 1
	return n
