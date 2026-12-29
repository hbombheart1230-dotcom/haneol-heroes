class_name BossMark
extends Node2D
## 우두머리 공격 예고와 같은 시각에 다른 자리에서 터지는 표시 (BossMarkData, EnemyAttackData.marks): 예고 동안 붉은 인주
## 원·띠가 차오르고, 그 공격이 칠 때 (EnemyActions.on_attack_result → fire) 영웅이 안에 있으면 같은 피해
## (대시 중이거나 대시로 빠져나갔으면 회피). 주인이 죽거나·기절하거나·예고가 끊기면 치지 않고 사라진다. 화약 단지·불배.
## 생성기 앞쪽 자식으로 둔다 (무대 바닥 위, 적 몸 아래 — 출현 예고와 같은 자리).

var data: BossMarkData
## 이 표시를 놓은 적 (그 적의 예고가 이어지는 동안만 남는다).
var source: Enemy
var damage: int = 0
## 큰 한 방 표시인지 (주인 공격이 큰 한 방, 피하면 Player.register_evade(true)).
var big: bool = false
var player: Player
## 띠 방향 (BAND, 긴 쪽).
var dir: Vector2 = Vector2.RIGHT
## 띠 길이(px, 0이면 data.band_length) — FLANKS는 줄 길이에서 정한다.
var length: float = 0.0
## 터졌나, 영웅이 맞았나 (시험·보고).
var struck: bool = false
var hit: bool = false
var _was_inside: bool = false
var _evaded: bool = false
var _seed: float = 0.0
## 늦게 터질 남은 초 (strike_delay, 음수면 아직 주 공격 전). 그동안 꽉 찬 번쩍임으로 그린다.
var _fire_left: float = -1.0
## 줄보다 이만큼(초) 늦춘 양옆 띠 (FlankWait, 0 = data.strike_delay 그대로)와 깔 때의 예고 길이.
var wait: float = 0.0
var lead: float = 0.0
## 주 공격 없이 혼자 떨어지는 표시 (drop): 그 예고 길이. 0이면 아님.
var _fuse: float = 0.0
## 테 층 (TelegraphTop, 영웅 기술 효과 위). 채움은 이 노드(바닥)에.
var _top: Node2D
## 주인 공격이 답 못 한 '반드시 맞는' 마지막 칼이라 감춘 표시 (PilsalThreat.hides_tell): 그림도 피해도 없음 — 주 공격이 반드시 맞으니
## 보이지 않는 띠가 따로 깎지 않게 (메인 12-17 '피할 모양이 거짓말하지 않게'). 그 공격 meta는 칠 때 지워져 예고 중 붙잡아 둔다.
var _must_hidden: bool = false
var paper: FoldPaper  # 접히는 종이 폭 (fold_paper)
var acorns: AcornFall  # 떨어지는 도토리 (fall)
var jaws: TrapSnapFx  # 맞물리는 쇠덫 (jaws)
## 양옆 띠: 줄 시작에서 잰 자리 (줄을 따라, 옆으로) — 겨눔이 돌거나 몸이 내딛으면 이 자리 그대로 함께 간다 (follow). 짝 = 함께 깔린 두 띠.
var _lane := Vector2.ZERO
var _mates: Array[BossMark] = []
var _settled := false


## 공격 예고 시작 때 (EnemyActions.on_windup): 그 공격의 marks대로 표시들을 놓는다. 남은 예고 시간에 함께 터진다.
static func spawn(e: Enemy) -> Array[BossMark]:
	var out: Array[BossMark] = []
	var a := e.attack
	var d := marks_for(e)
	var parent := e.get_parent() as Node2D
	if d == null or parent == null:
		return out
	var at := a.target_point
	var aim := a.aim_dir if a.aim_dir.length_squared() > 0.01 else Vector2.DOWN
	var spots: Array[Vector2] = []
	var along := false
	var blen := 0.0
	if d.place == BossMarkData.Place.FLANKS:  # 줄 양옆 (줄과 나란히)
		along = true
		blen = a.data.length * (d.flank_to - d.flank_from)
		var mid := a.aim_origin + aim * a.data.length * (d.flank_from + d.flank_to) * 0.5
		var side := aim.orthogonal() * (a.data.width * 0.5 + d.flank_gap + d.band_width * 0.5)
		spots.append(mid + side)
		spots.append(mid - side)
	elif d.place == BossMarkData.Place.ACROSS:
		spots.append(at - aim * d.across_offset)  # 접기: 접힌 선(띠 가운데)을 영웅보다 보스 쪽에
	elif d.place == BossMarkData.Place.STUCK:
		spots = StuckBlade.arm(e, a._windup_total)  # 실제 예고 길이 (난이도·처음 쓰기 덤 포함)
	elif d.place == BossMarkData.Place.PATH:  # 영웅이 방금 친 줄을 따라 (MidAnswers가 적에 넘겨 둔 줄)
		var ln: Array = e.get_meta(MidAnswers.LINE, [])
		if ln.size() >= 2:
			along = true
			aim = ((ln[1] as Vector2) - (ln[0] as Vector2)).normalized()
			blen = (ln[0] as Vector2).distance_to(ln[1]) + d.path_pad * 2.0
			spots.append(((ln[0] as Vector2) + (ln[1] as Vector2)) * 0.5)
	else:
		for i in d.count:  # 예고 자리 둘레에 고르게 (보스 쪽 반대부터 비껴서: 첫 자리가 보스와 영웅 사이를 막지 않게)
			spots.append(at + Vector2.from_angle(aim.angle() + TAU * (i + 0.5) / maxi(d.count, 1)) * d.spread)
	for p in spots:
		var m: BossMark = LogRollMark.new() if d.roll else BossMark.new()
		m.data = d
		m.source = e
		m.damage = a.damage_for(MetaRef.valid(e.target) as Player)  # 큰 한 방 (BigHit)
		m.big = a.is_big_hit()
		m.player = MetaRef.valid(e.target) as Player
		m.dir = aim if along else aim.orthogonal()
		m.length = blen
		m._seed = p.x * 0.013 + p.y * 0.007
		FlankWait.lay(m, e)
		parent.add_child(m)
		parent.move_child(m, 0)
		m.global_position = p
		if d.fold_paper:
			m.paper = FoldPaper.attach(m)
		if d.fall:
			m.acorns = AcornFall.attach(m)
		if d.roll:
			LogRollFx.attach(m as LogRollMark)
		if d.jaws:
			var ref: WeakRef = weakref(m)
			m.jaws = TrapSnapFx.lay(parent, p, d.radius, func() -> bool: return ref.get_ref() != null and not (ref.get_ref() as BossMark).struck)
		m._was_inside = m.player != null and m.contains(m.player.global_position)
		out.append(m)
	if d.jaws:
		TrapSnapFx.lay_center(e, a.data.radius)
	if d.place == BossMarkData.Place.AROUND and not out.is_empty() and (a.data.kind != EnemyAttackData.Kind.SLAM or a.data.radius > 0.0):
		a.set_meta(TellShowData.RINGED, a.data)  # 가운데도 처음부터 보이게
	if d.place == BossMarkData.Place.FLANKS and not leaves_way(a, out, MetaRef.valid(e.target) as Player, parent as EnemySpawner):
		for m in out:  # 벽·가장자리·바위 때문에 빠질 길이 하나도 없으면 띠를 깔지 않는다 (줄 공격만, Codex 9bacc8ea)
			m.struck = true
			m.queue_free()
		out.clear()
		return out
	for m in out if d.place == BossMarkData.Place.FLANKS else ([] as Array[BossMark]):
		var off := m.global_position - a.aim_origin
		m._lane = Vector2(off.dot(aim), off.dot(aim.orthogonal()))
		m._mates = out
	if d.place == BossMarkData.Place.FLANKS:  # 줄에서 옆 띠로 내닫으면 줄 회피가 아니다 (회피 무적 1초가 옆 띠를 덮지 않게)
		var marks := out.duplicate()
		a.escape_blocked = func(pos: Vector2) -> bool:
			for m: Variant in marks:  # 거둔 띠(_settle)는 이미 지워졌을 수 있다: 꼴을 정하지 않고 돌아야 한다
				if is_instance_valid(m) and not (m as BossMark).struck and (m as BossMark).contains(pos):
					return true
			return false
	return out


## 공격 예고와 상관없이 at에 표시 하나를 떨어뜨린다: secs초 차오른 뒤 터진다 (필살 뒤따르는 포격, PilsalMix). 주인이 쓰러지면 사라진다.
static func drop(e: Enemy, d: BossMarkData, at: Vector2, secs: float, dmg: int) -> BossMark:
	var m := BossMark.new()
	m.data = d
	m.source = e
	m.damage = dmg
	m.player = MetaRef.valid(e.target) as Player
	m._fuse = maxf(secs, 0.05)
	m._fire_left = m._fuse
	m._seed = at.x * 0.013 + at.y * 0.007
	e.get_parent().add_child(m)
	e.get_parent().move_child(m, 0)
	m.global_position = at
	m._was_inside = m.player != null and m.contains(m.player.global_position)
	return m


## 영웅 자리에서 내닫기 한 번(24방향, 끝 미끄러짐까지 PlayerDash.reach)으로 닿는 곳 가운데, 걸을 수 있고(생성기 걸을 수 있는 곳·
## 전장 안·막는 것 밖) 위험하지 않은(이 줄·띠, 다른 표시, 다른 적의 예고, 무대 장치 StepGuard — 한산 포격선·만주 들불) 곳이
## 하나라도 있는가. 영웅이 없으면 true.
## 띠를 깐 뒤 예고 0.8초 동안 영웅이 스스로 막힌 자리로 걸어 들어가는 것은 다시 보지 않는다 (보이는 붉은 띠 안으로 들어간 것).
static func leaves_way(a: EnemyAttack, marks: Array, p: Player, sp: EnemySpawner) -> bool:
	if p == null or not is_instance_valid(p):
		return true
	var from := p.global_position
	var to_boss := a.aim_origin - from
	var hazards: Array = p.get_tree().get_nodes_in_group(StepGuard.GROUP) if p.is_inside_tree() else []
	var others: Array = []  # 다른 표시·다른 적 (이 공격의 주인과 이 띠 말고)
	if sp:
		for c in sp.get_children():
			if (c is BossMark and not marks.has(c) and not (c as BossMark).struck) or (c is Enemy and (c as Enemy).attack != a):
				others.append(c)
	for i in 24:
		var dir := Vector2.from_angle(TAU * i / 24.0)
		var end := from + dir * PlayerDash.reach(p, dir, to_boss)  # 뒤로 빠지기는 짧다 (순신)
		if sp and (sp.bounded(end).distance_to(end) > 2.0 or (sp.blocked_check.is_valid() and bool(sp.blocked_check.call(end, 0.0)))):
			continue
		if a.contains(end) or marks.any(func(m: BossMark) -> bool: return m.contains(end)):
			continue
		if StepGuard.danger_at(hazards, end, 0.0) or _armed_at(hazards, end) or _danger_in(others, end):
			continue
		return true
	return false


## 무대 장치의 예고 중인 자리 (만주 들불 불씨: 터질 때 붙는다 — step_danger_at은 이미 타는 칸만 본다).
static func _armed_at(hazards: Array, pos: Vector2) -> bool:
	for n in hazards:
		if is_instance_valid(n) and n.has_method(&"armed_danger_at") and n.armed_danger_at(pos, 0.0):
			return true
	return false


static func _danger_in(others: Array, pos: Vector2) -> bool:
	for n in others:
		if not is_instance_valid(n):
			continue
		if n is BossMark and (n as BossMark).contains(pos):
			return true
		var e := n as Enemy
		if e and e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.contains(pos):
			return true
	return false


## 양옆 띠는 가운데 줄과 한 몸: 겨눔이 영웅을 따라 돌면(AttackTrack 오시와케 긴 창, 필살 다시 겨눔) 함께 돌고, 줄이 굳으면 함께 굳는다
## (12-25: 가운데만 돌아 양옆 띠로 넘어가던 것). 치는 자리(contains)도 이 자리라 그림과 같다.
func follow() -> void:
	var a := source.attack if data.place == BossMarkData.Place.FLANKS and is_instance_valid(source) else null
	if a == null or a.aim_dir.length_squared() < 0.01:
		return
	var to := a.aim_origin + a.aim_dir * _lane.x + a.aim_dir.orthogonal() * _lane.y
	if not to.is_equal_approx(global_position) or not dir.is_equal_approx(a.aim_dir):
		global_position = to
		dir = a.aim_dir
		_was_inside = player != null and is_instance_valid(player) and contains(player.global_position)  # 띠가 옮겨 간 것은 영웅이 빠져나간 것이 아니다
		_evaded = false  # 앞서 내달아 나갔어도 옮겨 온 띠 안이면 맞는다 (그림 자리 = 치는 자리)


## 따라가던 줄이 굳은 자리에서 빠질 길이 하나도 없으면 두 띠를 거둔다 (깔 때와 같은 규칙, leaves_way). 짝 가운데 먼저 본 띠가 한 번만.
func _settle() -> void:
	if _settled or _mates.is_empty() or not source.attack.has_meta(AttackTrack.LOCKED):
		return
	for m in _mates:
		m._settled = true
		m.follow()
	if not leaves_way(source.attack, _mates, player, get_parent() as EnemySpawner):
		for m in _mates:
			m.struck = true
			m.queue_free()


## 이 적의 이번 공격에 함께 깔 표시: 공격 자체의 marks, 없으면 줄 공격(돌진·찌르기)에 우두머리의 빠질 길 막기 (BossFeelData.lane_flanks).
static func marks_for(e: Enemy) -> BossMarkData:
	var a := e.attack if e else null
	if a == null or a.data == null:
		return null
	if a.data.marks:
		return a.data.marks
	var extra: Dictionary = e.get_meta(StageKnobs.EXTRA_MARKS, {})  # 표시 얹기 성질 (StageKnobs): 공격 꼴 → 표시
	if extra.has(int(a.data.kind)):
		return extra[int(a.data.kind)]
	return flanks_for(e.data.boss_feel if e.data else null, a.data)


## 줄 공격의 빠질 길 막기 (순수, 피할 틈 도구 tests/dodge_calc.gd도 같은 규칙): 돌진·찌르기이고 no_lane_flanks가 아니면 우두머리의 lane_flanks.
static func flanks_for(feel: BossFeelData, d: EnemyAttackData) -> BossMarkData:
	if feel == null or d == null or feel.lane_flanks == null or d.no_lane_flanks:
		return null
	return feel.lane_flanks if d.kind == EnemyAttackData.Kind.CHARGE or d.kind == EnemyAttackData.Kind.THRUST else null


## 터지기까지 남은 시간 (초, 늦게 치는 한 박자 포함, 떨어지고 구르는 것의 그림 — AcornFall·LogRollFx). 예고가 끊겼으면 INF.
func time_left() -> float:
	if _fire_left >= 0.0:
		return _fire_left
	return source.attack.strike_left() + maxf(data.strike_delay, wait) if owner_ok() else INF


func band_len() -> float:
	return length if length > 0.0 else data.band_length


func contains(p: Vector2) -> bool:
	var off := p - global_position
	if data.shape == BossMarkData.Shape.BAND:
		return absf(off.dot(dir)) <= band_len() * 0.5 and absf(off.dot(dir.orthogonal())) <= data.band_width * 0.5
	return off.length() <= data.radius


## 주인 공격이 칠 때 (EnemyActions.on_attack_result): 그 적이 놓은 표시를 모두 함께 터뜨린다.
static func fire(e: Enemy) -> void:
	var parent := e.get_parent()
	if parent == null:
		return
	for c in parent.get_children():
		var m := c as BossMark
		if m and m.source == e and not m.struck and m._fire_left < 0.0:
			m.follow()  # 친 줄의 바로 옆에서 터지게
			if m.data.strike_delay > 0.0:  # 주 공격 뒤 한 박자 늦게 (내닫기 무적이 끝난 뒤: 빠질 길 막기)
				m._fire_left = maxf(m.data.strike_delay, m.wait)
			else:
				m._strike()
				if m.struck: m.queue_free()  # 통나무 띠는 이제부터 구른다 (LogRollMark)


## 아직 안 터졌고 화면에 보이는 예고인가 (불길이 비켜 줄 때, FireView): 주 공격 뒤 늦게 터지는 동안(strike_delay)도 참.
func shown_warning() -> bool:
	return not struck and not _must_hidden and (_fire_left >= 0.0 or owner_ok())


## 주인이 살아 있고, 기절·얼어붙음이 아니고, 그 예고가 아직 이어지는가.
## 보스는 기절(EnemyAIData.boss_cc_scale)해도 예고가 끊기지 않고 멈췄다 이어지므로 기절을 따로 본다 (Codex 3529f635).
func owner_ok() -> bool:
	return is_instance_valid(source) and not source.health.is_dead() and not source.is_stunned() 		and not source.is_frozen() and source.attack != null and source.attack.state == EnemyAttack.State.WINDUP


func _physics_process(delta: float) -> void:
	if struck:  # 한 번만 (지우기를 기다리는 틱)
		return
	if FlankWait.gone(self) or _fuse > 0.0 and (not is_instance_valid(source) or source.health == null or source.health.is_dead()):
		struck = true
		queue_free()
		return
	if _fire_left >= 0.0:  # 주 공격은 이미 쳤다: 주인과 상관없이 남은 박자 뒤 터진다
		_check_escape()
		FlankWait.hold(self)
		_fire_left -= delta
		TelegraphTop.redraw(self, _top)
		if _fire_left <= 0.0:
			_strike()
			queue_free()
		return
	if not owner_ok():  # 죽음·기절·예고 끊김: 치지 않고 사라진다
		struck = true
		queue_free()
		return
	_check_escape()  # 보이던 자리에서 먼저 (EnemyAttackPhase도 회피를 본 뒤 겨눔을 돌린다)
	follow()
	_settle()
	if struck:
		return
	if PilsalThreat.hides_tell(source.attack):  # 물리 틱에서 붙잡는다 (그리기가 없는 시뮬에서도 같게)
		_must_hidden = true
	TelegraphTop.redraw(self, _top)


## 예고 중 대시로 표시 밖에 나가면 회피 (EnemyAttack._check_escape와 같은 규칙).
func _check_escape() -> void:
	if _evaded or player == null or not is_instance_valid(player) or player.is_dead():
		return
	var inside := contains(player.global_position)
	if _was_inside and not inside and (player.is_dashing() or player.dashed_within(EnemyAttack.escape_window)):
		_evaded = true
		HitLog.evade_from(source, player, big)
	_was_inside = inside


func _strike() -> void:
	struck = true
	if _must_hidden and is_instance_valid(source) and PilsalShape.made(PilsalRange.kind_of(source)):
		return  # 새 모양 필살: 표시는 살 곳에도 떨어지므로 그림·장판을 남기지 않는다 (치는 획은 PilsalShapeFx)
	if data.linger > 0.0 and data.shape == BossMarkData.Shape.BAND and get_parent():  # 돌아선 물살: 띠 자리에 남는다
		TideLinger.spawn(get_parent(), self)
	if data.vfx and data.shape != BossMarkData.Shape.BAND:  # 띠는 가운데 한 점 터짐 대신 띠를 채운다 (BandMarkFx.fill, 12-23)
		Feedback.vfx_burst(data.vfx, global_position, dir)
	if is_instance_valid(paper):
		paper.fold()
	elif is_instance_valid(acorns):
		acorns.land()
	elif is_instance_valid(jaws):
		jaws.snap()
	else:
		EnemyAttackFx.mark(data, global_position, dir, source if is_instance_valid(source) else null, 0.0 if _must_hidden else band_len())  # 지휘관 붓 그림 (겉모습만)
	if is_instance_valid(source):  # 장판에 있던 풀벌레도 (주인 공격과 같은 한 방)
		CritterSwat.swat(source, contains)
	if data.patch and get_parent():  # 떨어진 자리 장판 (초충도 침 덩이). 주인 = 이 표시 (우두머리 장판 상한 cap을 서로 빼앗지 않게)
		GroundPatch.lay(get_parent(), data.patch, global_position, player, self)
	if _must_hidden or player == null or not is_instance_valid(player) or player.is_dead() or _evaded and not FlankWait.back(self):
		return
	if not contains(player.global_position):
		return
	player.bite.dash_out()
	if player.is_dashing():
		HitLog.evade_from(source, player, big)
		return
	player.hurt_beat.from_above = data.shape == BossMarkData.Shape.CIRCLE  # 떨어진 포탄·돌: 무릎이 꺾인다 (그림만)
	hit = player.apply_hit(damage, &"mark")
	player.hurt_beat.from_above = false
	if hit:
		_end_chain()
		if is_instance_valid(jaws):
			jaws.held()  # 다리가 언다 (그림만)
	if hit and data.pull_to_line > 0.0:  # 그림 폭 접기 (맞았을 때만 — 막기·무적이면 끌지 않음, 제어 규칙) (묵포도도 다람쥐): 띠 안 영웅을 가운데 접힌 선으로
		BossFold.pull(self)


## 늦게 닫힌 표시에 맞았다: 피했을 때만 잇는 수면 여기서 끝 (이만주 둘레 덫 → 덮치기, 12-24).
func _end_chain() -> void:
	var a := source.attack if is_instance_valid(source) else null
	if a and a.state == EnemyAttack.State.RECOVER and a.data and a.data.marks == data and a.data.follow_if_evaded:
		a._skip_follow = true
		a.last_hit = true
		a._cooldown = maxf(a._cooldown, a.data.cooldown)


func _ready() -> void:
	_top = TelegraphTop.attach(self, func() -> void: _paint(_top, false, true))


func _draw() -> void:
	_paint(self, true, false)


## 채움(바닥, 이 노드)과 테(_top, 기술 효과 위)를 따로 그린다.
func _paint(c: CanvasItem, fill: bool, rim: bool) -> void:
	if data == null or struck or (_fire_left < 0.0 and not owner_ok()):
		return
	if _must_hidden:
		return
	var k := 1.0 - _fire_left / _fuse if _fuse > 0.0 else 1.0 if _fire_left >= 0.0 else source.attack.windup_ratio()
	var flash := _fire_left < Enemy.ai_data().strike_flash_time if _fuse > 0.0 else _fire_left >= 0.0 or source.attack.is_flashing(Enemy.ai_data().strike_flash_time) or BossHell.turn_flashing(source)  # 지옥 방향 틀기: 줄과 함께 번쩍
	if wait > 0.0:  # 늦춘 띠: 터지는 때에 맞춰 차고, 번쩍임은 그 직전에만
		k = FlankWait.filled(self)
		flash = _fire_left >= 0.0 and _fire_left < Enemy.ai_data().strike_flash_time
	if data.shape == BossMarkData.Shape.BAND:
		var h := dir * band_len() * 0.5
		TelegraphPaint.band(c, -h, h, dir.orthogonal() * data.band_width * 0.5, k, flash, fill, rim)
	else:
		TelegraphPaint.circle(c, Vector2.ZERO, data.radius, k, flash, fill, rim, _seed)
