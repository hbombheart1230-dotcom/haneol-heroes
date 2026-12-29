class_name PilsalVineAnswer
extends RefCounted
## 필살 답 VINE (묵포공 '덩굴 그리기', 12-23 사용자 "좋아!"): 바닥의 흐린 덩굴 밑그림을 따라 걸으면 지나간 마디가 먹으로 차오르고,
## 끝까지 채우면 덩굴이 살아나 묵포공을 휘감는다 (기세 꺾임 + 그로기). 어느 끝에서든, 끊었다 이어도 된다.
## 치는 것은 아무 도움이 안 되고, 내닫기로 건너뛴 마디는 안 찬다 (저절로 안 풀리게). 난수 없음.
## 그동안 묵포공은 영웅 자리로 도토리를 하나씩 던진다 (약한 방해, 걸어서 비켜짐). 그림은 PilsalVineView.

const META := &"pilsal_vine"
const PLUCKS := 8  ## 다 채울 때까지 가야금 소리 수 (갈수록 높아짐)

var boss: Enemy
var data: PilsalAnswerData
var cells := PackedVector2Array()
var inked: Array[bool] = []
var filled := 0
var bind_at := INF
var won := false
var acorn_at := 0.0
var acorns: Array[Dictionary] = []  # {at, land}
var view: PilsalVineView
var _was := Vector2.INF
var _told_at := -INF


static func of(e: Enemy) -> PilsalVineAnswer:
	return e.get_meta(META) as PilsalVineAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var run := PilsalVineAnswer.new()
	run.boss = e
	run.data = d
	run.acorn_at = EnemyAttack.now_sec() + d.acorn_first
	var p := MetaRef.valid(e.target) as Player
	var hero := p.global_position if p else e.global_position + Vector2(0, 200)
	var r := PilsalAnswerSpots.view_rect()
	if not r.has_area():
		r = Rect2(hero.lerp(e.global_position, 0.5) - Vector2(260, 350), Vector2(520, 700))
	var space := PilsalPushPlan.space_of(e, p) if p else PilsalPushPlan.Space.new()
	run.lay(PilsalVinePath.make(hero, e.global_position, d.vine_length(e.difficulty_mode), d.vine_boss_gap, r, space))
	run.view = PilsalVineView.make(run)
	e.set_meta(META, run)


func lay(path: PackedVector2Array) -> void:
	cells = path
	inked.resize(path.size())
	inked.fill(false)
	filled = 0


func share() -> float:
	return float(filled) / maxi(cells.size(), 1)


## 순수: a → b로 걸은 걸음이 마디 at을 칠하나.
static func inks(a: Vector2, b: Vector2, at: Vector2, width: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, a, b).distance_squared_to(at) <= width * width


## a → b로 걸었다: 닿은 마디를 채운다. 새로 찬 수.
func walk(a: Vector2, b: Vector2) -> int:
	var n := 0
	for i in cells.size():
		if not inked[i] and inks(a, b, cells[i], data.vine_width):
			inked[i] = true
			n += 1
			if is_instance_valid(view):
				view.ink(i)
	filled += n
	return n


func tick() -> void:
	var p := MetaRef.valid(boss.target) as Player
	var now := EnemyAttack.now_sec()
	if p == null:
		return
	if bind_at < INF:
		won = won or now >= bind_at
		return
	_acorns(p, now)
	var at := p.global_position
	if p.is_dashing() or p.hinder.blast.pushing() or p.knock.active():  # 걸은 것만: 내닫기·날아감은 안 그어진다
		_was = Vector2.INF
		if p.is_dashing():
			_dashed(p, now)
		return
	var before := int(share() * PLUCKS)
	if walk(_was if _was.is_finite() and _was.distance_to(at) < 60.0 else at, at) > 0 and int(share() * PLUCKS) > before and Feedback.instance:
		Feedback.instance.play(&"gugak_gaya", 0.0, 0.8 + 0.6 * share())
	_was = at
	if not cells.is_empty() and share() >= data.vine_enough:
		_wake(p, now)


## 아직 안 찬 줄 위를 내달았다: 왜 안 그어지는지 (메인 12-24, 2초에 한 번).
func _dashed(p: Player, now: float) -> void:
	if now < _told_at + 2.0:
		return
	for i in cells.size():
		if not inked[i] and cells[i].distance_to(p.global_position) <= data.vine_width:
			_told_at = now
			PilsalWhy.say(boss, data, p.global_position + PilsalWhy.BELOW)
			return


func _wake(p: Player, now: float) -> void:
	bind_at = now + data.vine_wake + data.vine_bind
	acorns.clear()
	BigBeatCueView.dismiss(boss)  # 다 그었다: 할 일 글은 끝
	p.grant_invulnerability(data.vine_wake)  # 다 그은 순간 떨어지던 것에 벌받지 않게
	boss.set_meta(BossPilsalAnswer.UNTIL, bind_at + 2.0)  # 휘감는 동안 창이 넉넉히 남게 (끝 1.5초에 뜨는 붉은 범위가 안 나오게)
	BossPilsalAnswer.hold_back(boss, bind_at + 0.3 - EnemyAttack.now_sec())
	if is_instance_valid(view):
		view.wake(data.vine_wake, data.vine_bind)
	GameTime.stop(boss.get_tree(), 0.09, 0.05, 0.0, true, 0.0, &"pilsal_vine")
	var fb := Feedback.instance
	if fb:
		fb.play(&"gugak_buk", 0.0, 1.0)
		fb.add_trauma(fb.feel.poise_trauma)


## 약한 방해: 영웅 자리에 도토리 하나씩 (둥근 예고, 걸어서 비킴).
func _acorns(p: Player, now: float) -> void:
	if now >= acorn_at and now + data.acorn_time <= float(boss.get_meta(BossPilsalAnswer.UNTIL, INF)):  # 창이 끝난 뒤 떨어질 것은 안 던진다
		acorn_at = now + data.acorn_every
		acorns.append({"at": p.global_position, "land": now + data.acorn_time})
		if is_instance_valid(view):
			view.acorn(p.global_position, data.acorn_time, boss.global_position + Vector2(0, -90))
		EnemySprite.show_pose(boss, &"shout", 0.5)
	for a in acorns.duplicate():
		if now >= float(a["land"]):
			acorns.erase(a)
			if p.global_position.distance_to(a["at"]) <= data.acorn_px:
				p.apply_hit(data.lob_damage, &"pilsal_acorn")


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a == null:
		return
	if is_instance_valid(a.view):
		a.view.finish(a.won)
	e.remove_meta(META)
