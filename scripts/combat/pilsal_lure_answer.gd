class_name PilsalLureAnswer
extends RefCounted
## 필살 답 LURE (죽림공 '대숲에 낫 박기', 12-22): 굵은 대숲 둘. 죽림공이 그 자리에서 낫을 벼르며 영웅을 겨눈다 (붉은 겨눔 획).
## '대장 → 영웅' 줄을 대숲이 막은 채 lure_stand초 숨어 있으면 그때 바로 달려들어 낫이 대숲에 박히고 기세 꺾임 + 그로기 (12-24: 창 끝까지 기다리게 하니
## 그 사이 대장이 돌아서 숨은 것이 풀렸다). 어려움부터는 창 중간에 한 번 돌아서되, 먼저 몸짓으로 알리고 이미 숨은 영웅 앞에서는 안 돈다.
## 치는 답이 아니다. 붙어서 치는 영웅은 대숲 뒤일 수 없고, 지나가다 겹친 것은 안 셈 (lure_stand초 숨어 있어야). 그림은 PilsalLureView.

const META := &"pilsal_lure"
const APART := 230.0  # 대숲 둘 사이 (px, 큰 대숲은 apart)

var boss: Enemy
var data: PilsalAnswerData
var spots := PackedVector2Array()
var area := PackedVector2Array()  # 걸을 수 있는 곳 (숨을 자리가 벽 속이면 안 됨)
var home := Vector2.ZERO  # 벼르는 동안 대장은 안 움직인다 (겨눔 줄이 읽히게)
var hid := -1  # 지금 막아 주는 대숲
var hid_for := 0.0
var last := 0.0
var lock_at := 0.0
var shift_at := INF
var turn_from := INF  # 돌아서겠다는 몸짓을 시작한 때 (lure_shift_warn초 뒤 돈다)
var shift_from := Vector2.ZERO
var shift_to := Vector2.ZERO
var bite_at := INF
var caught := -1
var bitten := false
var cut_at := INF  # 박힌 대숲을 벤 때 (lure_cut_time > 0)
var won := false
var view: PilsalLureView


static func of(e: Enemy) -> PilsalLureAnswer:
	return e.get_meta(META) as PilsalLureAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData, window: float) -> void:
	var run := PilsalLureAnswer.new()
	run.boss = e
	run.data = d
	run.last = EnemyAttack.now_sec()
	run.lock_at = run.last + window - 0.08
	run.home = e.global_position
	if d.lure_shift_deg > 0.0 and e.difficulty_mode >= d.lure_shift_from:
		run.shift_at = run.last + window * d.lure_shift_at
	var hero := BossFlagFar.fight_center(e)
	var p := MetaRef.valid(e.target) as Player
	run.area = p.walk_area if p else PackedVector2Array()
	run.spots = place(e.global_position, hero, d, PilsalAnswerSpots.view_rect(), run.area)
	var sp := e.get_parent() as EnemySpawner
	for i in run.spots.size():
		if sp:
			run.spots[i] = sp.safe_point(run.spots[i], run.spots[i], 40.0, 120.0)
	run.view = PilsalLureView.make(run)
	e.set_meta(META, run)


## 순수: 대숲을 꼭 세운다 (못 숨으면 반드시 맞는 필살이라 하나도 없으면 억울하다): 화면·전장 안 → 전장 안 → 아무 데나.
static func place(boss_at: Vector2, hero: Vector2, d: PilsalAnswerData, r: Rect2, walk: PackedVector2Array) -> PackedVector2Array:
	var out := choose(boss_at, hero, d, r, walk)
	if out.is_empty():
		out = choose(boss_at, hero, d, Rect2(), walk)
	return out if not out.is_empty() else choose(boss_at, hero, d, Rect2())


## 순수: 대숲 둘 사이 (그림이 크면 한 벽으로 붙어 보이지 않게 더 멀리).
static func apart(d: PilsalAnswerData) -> float:
	return maxf(APART, d.lure_art_px * 1.15)


## 순수: 대숲 자리 — 대장 둘레 lure_gap, 뒤에 설 자리까지 화면 안, 처음부터 영웅을 가려 주지 않는 곳, 서로 가장 멀리.
static func choose(boss_at: Vector2, hero: Vector2, d: PilsalAnswerData, r: Rect2, walk := PackedVector2Array()) -> PackedVector2Array:
	var off := d.lure_off_deg
	var out := _pick(boss_at, hero, d, _open_spots(boss_at, hero, d, r, off, walk), walk)
	while off > 40.0 and (out.size() < d.count or (out.size() > 1 and out[0].distance_to(out[1]) < apart(d))):  # 전장 구석: 모자라거나 붙으면 영웅 쪽도 조금씩
		off -= 15.0
		out = _pick(boss_at, hero, d, _open_spots(boss_at, hero, d, r, off, walk), walk)
	return out


static func _pick(boss_at: Vector2, hero: Vector2, d: PilsalAnswerData, all: PackedVector2Array, walk: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	while out.size() < d.count and not all.is_empty():
		var best := 0
		var score := -INF
		for i in all.size():
			var v := all[i].distance_to(hero) * -0.2 + (all[i].y - boss_at.y) * 0.4  # 아래쪽 먼저: 숨은 영웅이 대숲·대장 앞에 보이게
			if tight(boss_at, all[i], d, walk):
				v -= 600.0  # 트인 데가 먼저
			for q in out:
				v += all[i].distance_to(q) - (1000.0 if all[i].distance_to(q) < apart(d) else 0.0)  # 둘이 붙어 한 벽으로 보이지 않게
			if v > score:
				score = v
				best = i
		out.append(all[best])
		all.remove_at(best)
	return out


static func _open_spots(boss_at: Vector2, hero: Vector2, d: PilsalAnswerData, r: Rect2, off: float, walk: PackedVector2Array) -> PackedVector2Array:
	var all := PackedVector2Array()
	var hero_way := (hero - boss_at).normalized()
	for i in 24:
		var way := Vector2.from_angle(TAU * i / 24.0)
		var p := boss_at + way * d.lure_gap
		if absf(way.angle_to(hero_way)) < deg_to_rad(off):
			continue
		if not WalkArea.contains(walk, hide_at(boss_at, p, d)):
			continue
		if r.size == Vector2.ZERO or r.has_point(p + way * (d.lure_behind * 0.5 + 20.0)):
			all.append(p)
	return all


## 순수: 대숲 뒤 숨을 자리 (고리가 뜨는 곳).
static func hide_at(boss_at: Vector2, bamboo: Vector2, d: PilsalAnswerData) -> Vector2:
	return bamboo + (bamboo - boss_at).normalized() * d.lure_behind * 0.5


## 순수: 전장 끝에 낀 대숲인가 — 대숲을 옆으로 돌아 들어갈 길이 양쪽 다 전장 안이 아니다 (12-24 영상: 벽에 걸려 못 들어감).
static func tight(boss_at: Vector2, bamboo: Vector2, d: PilsalAnswerData, walk: PackedVector2Array) -> bool:
	var side := (bamboo - boss_at).normalized().orthogonal() * (d.lure_px + 37.0)
	return not (WalkArea.contains(walk, bamboo + side) and WalkArea.contains(walk, bamboo - side))


## 순수: 이 대숲이 겨눔 줄을 막나 — 영웅이 대숲 뒤쪽 lure_behind 안, 줄에서 lure_px 안.
static func blocks(boss_at: Vector2, hero: Vector2, bamboo: Vector2, d: PilsalAnswerData) -> bool:
	var line := hero - boss_at
	var far := line.length()
	if far < 1.0:
		return false
	var along := (bamboo - boss_at).dot(line / far)
	return along > 0.0 and far - along >= 20.0 and far - along <= d.lure_behind \
		and absf((bamboo - boss_at).cross(line / far)) <= d.lure_px


func tick() -> void:
	var p := MetaRef.valid(boss.target) as Player
	var now := EnemyAttack.now_sec()
	var dt := now - last
	last = now
	if p == null:
		return
	if caught >= 0:
		_bite(now)
		return
	_shift(p, now)
	boss.global_position = home
	var was := hid
	hid = -1
	for i in spots.size():
		if blocks(home, p.global_position, spots[i], data):
			hid = i
	hid_for = hid_for + dt if hid >= 0 and hid == was else 0.0
	if hid >= 0 and hid_for >= data.lure_stand:
		_catch(p, now)
	elif now >= lock_at and hid >= 0:
		# 창 끝에 막 숨었다: 막힌 것으로 보이는데 맞지 않게, 숨은 채면 다 셀 때까지 기다린다 (나가면 바로 끝, 12-23 검토)
		boss.set_meta(BossPilsalAnswer.UNTIL, maxf(float(boss.get_meta(BossPilsalAnswer.UNTIL, now)), now + 0.1))
		BossPilsalAnswer.hold_back(boss, 0.15)


## 돌아서겠다는 몸짓의 몫 (0 = 아님, 그림이 봄).
func turning() -> float:
	return clampf((last - turn_from) / maxf(data.lure_shift_warn, 0.01), 0.0, 1.0) if turn_from < INF and last < turn_from + data.lure_shift_warn else 0.0


## 창 중간에 한 번 (어려움부터): 영웅에게 가까운 대숲을 끼고 돌아 선다 (겨눔 획이 함께 돌아 숨은 자리를 옮겨야 함).
## 먼저 lure_shift_warn초 몸짓. 이미 숨은 영웅 앞에서는 안 돌고 (곧 낫이 박힌다), 다시 숨을 틈이 없으면 안 돈다.
func _shift(p: Player, now: float) -> void:
	if now < shift_at - data.lure_shift_warn or spots.is_empty():
		return
	var go := turn_from + data.lure_shift_warn
	if now < go:
		if hid >= 0:
			turn_from = INF
			return
		if turn_from == INF and lock_at - now < data.lure_shift_warn + data.lure_shift_time + data.lure_stand + 0.6:
			return
	if turn_from == INF:
		turn_from = now
		var near := spots[0]
		for s in spots:
			if p.global_position.distance_to(s) < p.global_position.distance_to(near):
				near = s
		shift_from = home
		var view := PilsalAnswerSpots.view_rect()
		shift_to = shifted(home, near, data.lure_shift_deg, data.lure_gap, view, p.global_position)
		if hides(shift_to, p.global_position):  # 돌아 선 자리가 저절로 숨겨 주면 반대쪽으로
			var other := mirror(shift_to, near, home)
			if not hides(other, p.global_position) and (view.size == Vector2.ZERO or view.has_point(other)):
				shift_to = other
		if not WalkArea.contains(area, hide_at(shift_to, near, data)):  # 돌아 선 뒤 숨을 자리가 벽 속이면 반대쪽으로
			var other := mirror(shift_to, near, home)
			if WalkArea.contains(area, hide_at(other, near, data)):
				shift_to = other
		var sp := boss.get_parent() as EnemySpawner
		if sp:
			shift_to = sp.safe_point(shift_to, home, 40.0, 160.0)
		EnemySprite.show_pose(boss, &"attack2", data.lure_shift_warn + data.lure_shift_time)
		if Feedback.instance:
			Feedback.instance.play(&"e_bow", 0.0, 0.7)
		return
	if now >= go:
		home = shift_from.lerp(shift_to, ease(clampf((now - go) / data.lure_shift_time, 0.0, 1.0), 0.5))


## 순수: at을 대숲→from 줄에 거울처럼 뒤집은 자리 (반대쪽으로 돈 자리).
static func mirror(at: Vector2, bamboo: Vector2, from: Vector2) -> Vector2:
	var u := (from - bamboo).normalized()
	var v := at - bamboo
	return bamboo + u * 2.0 * v.dot(u) - v


## 대장이 from에 서면 대숲 어느 하나가 영웅을 가려 주나.
func hides(from: Vector2, hero: Vector2) -> bool:
	for s in spots:
		if blocks(from, hero, s, data):
			return true
	return false


## 순수: 대숲을 끼고 deg도 돈 자리 (대숲에서 gap만큼) — 영웅을 덮치지 않는 쪽 (190px까지는 먼 쪽이 먼저), 비슷하면 화면 안, 위쪽.
static func shifted(from: Vector2, bamboo: Vector2, deg: float, gap: float, r: Rect2, hero: Vector2) -> Vector2:
	var way := (from - bamboo).normalized()
	var one := bamboo + way.rotated(deg_to_rad(deg)) * gap
	var two := bamboo + way.rotated(deg_to_rad(-deg)) * gap
	var room := minf(one.distance_to(hero), 190.0) - minf(two.distance_to(hero), 190.0)
	if absf(room) > 5.0:
		return one if room > 0.0 else two
	if r.size != Vector2.ZERO and r.has_point(one) != r.has_point(two):
		return one if r.has_point(one) else two
	return one if one.y <= two.y else two  # 대장은 위쪽에: 숨은 영웅을 안 가림


func _catch(p: Player, now: float) -> void:
	caught = hid
	bite_at = now + data.lure_dash
	p.grant_invulnerability(data.lure_dash + 0.4)  # 대숲이 막아 준다
	var stay := data.lure_stuck if data.lure_cut_time <= 0.0 else data.lure_cut_time + data.lure_fall_time
	boss.set_meta(BossPilsalAnswer.UNTIL, bite_at + stay + 1.0)
	BossPilsalAnswer.hold_back(boss, data.lure_dash + stay + 0.3)
	EnemySprite.show_pose(boss, &"attack", data.lure_dash + 0.25)
	BigBeatCueView.dismiss(boss)
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 1.2)


## 달려들어 (lure_dash초) 대숲에 콱 박히고, 낫을 못 빼 버둥댄다 (lure_stuck초).
func _bite(now: float) -> void:
	var way := (spots[caught] - home).normalized()
	var stop := spots[caught] - way * data.lure_bite_px
	if now < bite_at:
		boss.global_position = home.lerp(stop, ease(1.0 - (bite_at - now) / data.lure_dash, 2.0))
		return
	if not bitten:
		bitten = true
		if is_instance_valid(view):
			view.bite(caught)
		GameTime.stop(boss.get_tree(), 0.14, 0.05, 0.0, true, 0.0, &"pilsal_lure")
		var fb := Feedback.instance
		if fb:
			fb.play(&"gugak_buk", 0.0, 0.7)
			fb.add_trauma(0.6)
		if data.lure_cut_time > 0.0:
			BigBeatCueView.stagger(boss, data.cut_text, data.lure_cut_time, 92, 0.2)
		else:
			BigBeatCueView.stagger(boss, data.finish_text, data.lure_stuck + 0.1, 70, 0.2)
	boss.global_position = stop + way.orthogonal() * sin((now - bite_at) * TAU * 5.0) * 6.0
	if data.lure_cut_time <= 0.0:
		won = won or now >= bite_at + data.lure_stuck
	elif cut_at == INF:
		if _cut(now):
			cut_at = now
			PilsalPayoff.note(boss, spots[caught])  # 덮친 대나무에 밀려남 (payoff_push)
			BigBeatCueView.dismiss(boss)
			if is_instance_valid(view):
				view.fell()
			if Feedback.instance:
				Feedback.instance.play(&"slash", 0.0, 0.9)
		elif now >= bite_at + data.lure_cut_time:  # 안 벴다: 낫을 빼고 그냥 이어 싸운다 (벌 없음)
			BossPilsalAnswer.let_go(boss)
	elif now >= cut_at + data.lure_fall_time and not won:
		won = true
		if Feedback.instance:
			Feedback.instance.play(&"e_heavy", 0.0, 0.6)
			Feedback.instance.add_trauma(0.8, (boss.global_position - spots[caught]).normalized())
		GameTime.stop(boss.get_tree(), 0.12, 0.05, 0.0, true, 0.0, &"pilsal_bamboo")


## 박힌 대숲을 벴나: 박힌 뒤 손으로 친 것 한 번 (대숲 곁 lure_cut_px 안). 저절로 나가는 평타는 안 셈.
func _cut(now: float) -> bool:
	var p := MetaRef.valid(boss.target) as Player
	if p == null or p.is_dead() or p.knock.active() or p.global_position.distance_to(spots[caught]) > data.lure_cut_px:
		return false
	var since := PilsalCounterAnswer.since_hand(p, now)
	return since <= 0.1 and now - since > bite_at + 0.05


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a == null:
		return
	if is_instance_valid(a.view):
		a.view.finish(a.won)
	e.remove_meta(META)
