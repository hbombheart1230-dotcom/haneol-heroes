class_name FuseBlast
extends Node2D
## 광폭 도화선 폭발 판정·바닥 예고 (FuseBlastData, BossFrameData.frenzy_fuse — 12-21 소다 '도화선'): 광폭이 켜지면 (BossFrenzy.check)
## 생성기 앞쪽 자식으로 하나. 우두머리 발밑을 따라다니며 (붉은 예고가 깔리면 그 자리에 멈춤, tell_fixed) 도화선 시계를 돌리고 (그로기 동안 멈춤), 마지막 tell초 붉은 원을 깔고,
## 다 타면 원 안 영웅에게 큰 수 피해 + 날아감 (내닫는 중이면 회피). 우두머리가 죽으면 사라진다.
## 허리 통·도화선 그림은 FuseArt (그림 있는 판에서만, 몸에 늘 붙어 이 노드를 읽음), 이 노드는 시뮬에서도 돈다 (싸움이 바뀜).

const META := &"frenzy_fuse"
const GROUP := &"flee_hazards"  # 봇이 보는 '예고 안이면 바깥으로' 장치 (flee_dir)

var data: FuseBlastData
var source: Enemy
var player: Player
## 광폭이 켜진 뒤 지난 초 (그로기 동안 멈춤).
var t: float = 0.0
## 터진 횟수, 마지막 폭발에 영웅이 맞았나 (시험·보고).
var blasts: int = 0
var hit: bool = false
var _top: Node2D
## 그림만 (picture_only): 통이 다시 보일 시각 (t 기준).
var _back_at: float = 0.0


static func data_of(e: Enemy) -> FuseBlastData:
	var f := BossFrame.of(e)
	return f.frenzy_fuse if f else null


static func of(e: Enemy) -> FuseBlast:
	return MetaRef.live(e, META) as FuseBlast if e else null


## 광폭이 켜진 순간 (BossFrenzy.check): 자료가 있는 우두머리에 한 번.
static func start(e: Enemy) -> FuseBlast:
	var d := data_of(e)
	var parent := e.get_parent() as Node2D if e else null
	if d == null or parent == null or of(e) != null or (d.picture_only and GameTime.clock.is_valid()):
		return null
	var n := FuseBlast.new()
	n.name = "FuseBlast"
	n.data = d
	n.source = e
	n.player = MetaRef.valid(e.target) as Player
	parent.add_child(n)
	parent.move_child(n, 0)  # 바닥 예고: 적 몸 아래 (BossMark와 같은 자리)
	n.global_position = e.global_position
	e.set_meta(META, n)
	return n


## 지금 상태 (FuseBlastData.state_at).
func state() -> Dictionary:
	if data.picture_only:  # 터지지 않는 통: 불 붙은 채 돈다 (left는 예고·지지직·솟기에 안 걸리게 멀리)
		return {"cycle": 0, "lit": t >= _back_at, "left": 9999.0, "frac": 1.0, "tau": t}
	return data.state_at(t)


## 붉은 바닥 예고 중인가 (불 붙었고 남은 시간 ≤ tell).
func telling() -> bool:
	var s := state()
	return bool(s.lit) and float(s.left) <= data.tell


func paused() -> bool:
	if data.picture_only:
		return BossBreak.broken(source)  # 필살 동안에도 돈다 — 답의 불이 이 통으로 달려온다
	return (data.pause_when_broken and BossBreak.broken(source)) or BossBigBeat.running(source)  # 필살 답의 화약통과 겹치지 않게 (12-23)


func contains(pos: Vector2) -> bool:
	return pos.distance_to(global_position) <= data.radius


func _ready() -> void:
	add_to_group(GROUP)
	_top = TelegraphTop.attach(self, func() -> void: _paint(_top, false, true))


func _physics_process(delta: float) -> void:
	if not is_instance_valid(source) or source.health == null or source.health.is_dead():
		queue_free()
		return
	if not (data.tell_fixed and telling()):  # 붉은 예고가 깔린 뒤엔 그 자리에 선다 (예고 모양이 영웅을 쫓아오지 않게)
		global_position = source.global_position
	if player == null or not is_instance_valid(player):
		player = MetaRef.valid(source.target) as Player
	if not paused():
		var t0 := t
		t += delta
		if not data.picture_only and data.blasts_between(t0, t) > 0:
			_strike()
	elif telling():  # 붉은 예고 중에 멈췄다: 다시 갈 때 예고를 처음부터 (다 찬 예고가 갑자기 터지지 않게)
		t -= data.tell - float(state().left) + 0.001
	TelegraphTop.redraw(self, _top)


## 바깥 불이 통에 붙어 먼저 터졌다 (PilsalFireRun, 필살 답): 판정 없이 그림만, 통은 다시 채우기부터 — 판정은 필살의 기꺾이 맡는다.
func set_off() -> void:
	var s := state()
	if data.picture_only:
		_back_at = t + data.refill
	elif bool(s.lit):
		t += float(s.left) + 0.001


## 통을 다시 채우는 중이면 곧바로 새 통에 불 (화약통 필살이 열릴 때, 12-23 검토: 다섯 번에 한 번쯤 터질 통이 없었다). 남은 시간은 burn초 그대로라 불리하지 않다.
static func relight(e: Enemy) -> void:
	var n := of(e)
	if n and n.data.picture_only:
		n._back_at = minf(n._back_at, n.t)
	elif n and not bool(n.state().lit):
		var r := fposmod(n.t - n.data.first_burn, maxf(n.data.refill + n.data.burn, 0.01))
		n.t += n.data.refill - r + 0.001


func _strike() -> void:
	blasts += 1
	hit = false
	var at := blast_at()
	if at.distance_to(global_position) > 1.0:  # 머리 위 통이 먼저 터지고 (작게), 큰 폭발은 판정 중심에 (영웅이 날아가 화면이 따라 내려가도 보이게)
		PilsalKegBlast.play_art(get_parent(), at, data.blast_art, data.radius * data.keg_burst_scale, data.keg_burst_time, 0.0)
	PilsalKegBlast.play_art(get_parent(), global_position, data.blast_art, data.radius * data.blast_scale, data.blast_time, data.blast_trauma)
	if Feedback.instance and not SoundSlots.play_key(SoundSlots.BLAST):
		Feedback.instance.play_db(&"boom_low", 4.0)
		Feedback.instance.play(&"e_gun", 0.0, 0.6)  # 터짐 = 낮은 쿵 + 화약 (예전 이름 e_explode는 묶음에 없어 소리가 안 났다)
	CritterSwat.swat(source, contains)
	var p := player
	if p == null or not is_instance_valid(p) or p.is_dead() or data.hit == null:
		return
	if not contains(p.global_position):
		if p.dashed_within(EnemyAttack.escape_window) and contains(p.dash_start_position()):
			HitLog.evade_from(source, p, true)  # 내닫아 빠져나감
		return
	p.bite.dash_out()
	if p.is_dashing():
		HitLog.evade_from(source, p, true)
		return
	var a := source.attack
	var dmg := int(a.hit_damage.call(data.hit, p)) if a and a.hit_damage.is_valid() else data.hit.damage
	hit = p.apply_hit(dmg, &"mark")
	if hit:
		HeroKnockRun.try_start(source, data.hit, p)


## 통 터짐 그림 자리: 머리 위로 솟은 통 자리 (FuseArt, 12-22 '나'), 그림 없는 판(시뮬)은 판정 중심. 판정·큰 폭발은 늘 이 노드 자리.
## 가까이 붙으면 거인 머리 위가 화면 밖이라 — 화면 안 (가장자리 blast_view_margin px 안쪽)으로 당긴다 (폭발이 안 보이면 안 됨).
func blast_at() -> Vector2:
	var art := MetaRef.live(source, FuseArt.META) as FuseArt
	if art == null or art.keg_at == null:
		return global_position
	var at: Vector2 = art.keg_at
	var vp := get_viewport()
	if vp == null:
		return at
	var view := (vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()).grow(-data.blast_view_margin)
	if view.size.x <= 0.0 or view.size.y <= 0.0:
		return at
	return Vector2(clampf(at.x, view.position.x, view.end.x), clampf(at.y, view.position.y, view.end.y))


## 봇 (stage_sim._dodge_hazard): 남은 시간이 bot_lead 이하이고 원(+몸) 안이면 바깥쪽, 아니면 0.
func flee_dir(pos: Vector2, body: float) -> Vector2:
	var s := state()
	if data.bot_lead <= 0.0 or not bool(s.lit) or float(s.left) > data.bot_lead or paused():
		return Vector2.ZERO
	var off := pos - global_position
	if off.length() > data.radius + body:
		return Vector2.ZERO
	return off.normalized() if off.length_squared() > 1.0 else Vector2.RIGHT


func _draw() -> void:
	_paint(self, true, false)


## 채움(바닥, 이 노드)과 테(_top, 기술 효과 위). 붉은빛은 이 예고 모양에만.
func _paint(c: CanvasItem, fill: bool, rim: bool) -> void:
	if data == null or not is_instance_valid(source) or paused():
		return
	var s := state()
	var left := float(s.left)
	if not bool(s.lit) or left > data.tell:
		return
	var k := clampf(1.0 - left / maxf(data.tell, 0.01), 0.0, 1.0)
	TelegraphPaint.circle(c, Vector2.ZERO, data.radius, k, left < 0.12, fill, rim, 0.37)
