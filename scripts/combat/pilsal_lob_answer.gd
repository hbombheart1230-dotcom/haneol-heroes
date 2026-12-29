class_name PilsalLobAnswer
extends RefCounted
## 필살 답 LOB (오이당 '침 되먹이기', 12-22): 큰 침을 높고 느리게 뱉어 영웅 곁이 아닌 빈 자리에 떨어뜨린다. 그 자리에 먼저 가서
## 떨어지는 순간 우두머리 쪽으로 내달으면 침이 입으로 되날아가 꿀꺽 → 배가 부풀어 뒤집힘 (기세 꺾임 + 그로기).
## 오시와케(영웅에게 곧장 오는 화살을 뚫기)와 다른 점: 자리를 찾아가 때를 맞춰 방향까지 — 대장만 치며 내닫는 손에는 안 걸리게
## (12-22 통과 조건: 답을 노리지 않는 손이 저절로 푸는 비율 5% 아래). 그림은 제 것만 (PilsalLobView).

const META := &"pilsal_lob"
## 우두머리 meta: 삼킨 때 (몸 부풂·뒤집힘 그림, EnemySprite.pose).
const BODY := PilsalFallBody.BODY

var boss: Enemy
var data: PilsalAnswerData
var fired := 0
var next_at := 0.0
var globs: Array[Dictionary] = []  # {spot, land, view, done, near, soon, told}
var gulp_at := INF
var gulped := false
var last := -1.0  # 지난 틱 시각
var won := false
var over := false  # 침이 다 떨어졌다 (안내 글을 걷음)


static func of(e: Enemy) -> PilsalLobAnswer:
	return e.get_meta(META) as PilsalLobAnswer if e != null and e.has_meta(META) else null


static func start(e: Enemy, d: PilsalAnswerData) -> void:
	var run := PilsalLobAnswer.new()
	run.boss = e
	run.data = d
	run.next_at = EnemyAttack.now_sec() + d.shot_first
	e.set_meta(META, run)


static func mouth(e: Enemy) -> Vector2:
	var d := BossPilsalAnswer.data_of(e)
	return e.global_position + (d.lob_mouth if d else Vector2.ZERO)


## 순수: n번째 침이 떨어질 자리 — 거인 몸에 안 가리게 늘 우두머리 앞(화면 아래쪽) 빈 땅, 영웅에게서 lob_px쯤 떨어진 곳.
## 대장을 치던 자리에서는 안 밟힌다 (적어도 lob_px × 0.8). 좌우 번갈아.
static func spot(from: Vector2, hero: Vector2, n: int, r: Rect2, d: PilsalAnswerData) -> Vector2:
	var side := 1.0 if n % 2 == 0 else -1.0
	var best := from + Vector2(0, d.lob_front)
	var score := INF
	for deg in d.lob_degs:
		var p := PilsalAnswerSpots.clamp_into(from + Vector2.DOWN.rotated(deg_to_rad(deg) * side) * d.lob_front, r)
		var gap := p.distance_to(hero)
		var bad := absf(gap - d.lob_px) + (1000.0 if gap < d.lob_px * 0.8 else 0.0) + maxf(d.lob_front * 0.55 - (p.y - from.y), 0.0) * 4.0
		if bad < score - 1.0:
			score = bad
			best = p
	return best


## 금빛이 되는 자리 = 받아지는 자리 (lob_radius 배수). 재는 것은 내닫기를 시작한 자리 (12-24: 금빛 112px · 받기는 내닫는 중에 90px라, 대장 쪽에서 다가와 금빛에 서도 못 받았다).
const LIT := 1.25


## 순수: 지금 내닫기가 되받기인가 (자리 · 때 · 방향). hero = 내닫기를 시작한 자리.
static func catches(hero: Vector2, dash: Vector2, at: Vector2, to_boss: Vector2, left: float, d: PilsalAnswerData) -> bool:
	return left <= d.lob_early and left >= -d.lob_late and hero.distance_to(at) <= d.lob_radius * LIT \
		and dash.normalized().dot(to_boss.normalized()) >= d.lob_dot


## 순수: 자리·방향은 맞는데 때가 이른 내닫기인가 (받아지기 전 — "너무 일러!"를 알려 줄 것).
static func too_soon(hero: Vector2, dash: Vector2, at: Vector2, to_boss: Vector2, left: float, d: PilsalAnswerData) -> bool:
	return left > d.lob_early and catches(hero, dash, at, to_boss, d.lob_early, d)


## 매 틱 (BossPilsalAnswer.tick).
func tick() -> void:
	var p := MetaRef.valid(boss.target) as Player
	var now := EnemyAttack.now_sec()
	if p == null:
		return
	if gulp_at < INF:
		if not gulped and now >= gulp_at:
			_gulp()
		elif gulped and now >= gulp_at + data.lob_gulp:
			won = true  # 배가 다 부풀었다 → BossPilsalAnswer가 기꺾 + 그로기
		return
	if fired < data.count and now >= next_at:
		_fire(p, now)
	last = now if last < 0.0 else last
	var lead := true  # 가장 먼저 떨어질 침에만 내달을 길
	for g in globs:
		if g["done"]:
			continue
		var left := float(g["land"]) - now
		_slide(g, left)
		if not p.is_dashing():  # 떨어질 자리에 먼저 가 있던 시간
			g["near"] = float(g["near"]) + now - last if p.global_position.distance_to(g["spot"]) <= data.lob_radius * LIT else 0.0
		if _view(g):
			_view(g).guide(lead, float(g["near"]) > 0.0)
		lead = false
		_note_soon(g, p, left)
		if float(g["near"]) >= data.lob_ready and p.is_dashing() and catches(p.dash_start_position(), p.get_dash_direction(), g["spot"], boss.global_position - (g["spot"] as Vector2), left, data):
			_catch(g, now)
			return
		if left < -data.lob_late:
			g["done"] = true
			if _view(g):
				_view(g).splat()
			if p.global_position.distance_to(g["spot"]) <= data.lob_radius:
				p.apply_hit(data.lob_damage, &"pilsal_lob")
	last = now
	if not over and fired >= data.count and globs.all(func(g: Dictionary) -> bool: return g["done"]):
		over = true
		BigBeatCueView.dismiss(boss)  # 받을 침이 더 없다: 할 일 글은 끝


## 순수: 떨어지기 left초 전의 자리 — slip_stop초 전에 다 밀려 멈춘다.
static func drift(a: Vector2, b: Vector2, left: float, d: PilsalAnswerData) -> Vector2:
	return a.lerp(b, smoothstep(0.0, 1.0, (d.slip_stop + d.slip_time - left) / maxf(d.slip_time, 0.01)))


## 밀리는 쪽: 옆이 먼저, 화면 끝이나 영웅에게 막히면 비스듬히 아래로 (대장 쪽인 위로는 안 밀린다).
const SLIPS: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0.8, 0.6), Vector2(-0.8, 0.6), Vector2(0.4, 0.9), Vector2(-0.4, 0.9), Vector2(0.7, 0), Vector2(-0.7, 0)]


## 바닥 자국이 화면 옆 끝에 잘리지 않게 안으로 들이는 폭 (px). 그런 자리가 없을 때만 끝까지 쓴다.
const SLIP_INSET := 50.0


## 순수: 밀려 갈 자리들 — 영웅에게서 spot과 같은 거리(lob_px × 0.8) 밖만. 자국이 다 보이는 자리가 먼저.
static func slips(a: Vector2, hero: Vector2, r: Rect2, d: PilsalAnswerData) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for inset in [SLIP_INSET, 0.0]:
		for k in SLIPS:
			var q := PilsalAnswerSpots.clamp_into(a + k * d.slip_px, r.grow_individual(-inset, 0.0, -inset, 0.0))
			if a.distance_to(q) >= d.slip_px * 0.6 and q.distance_to(hero) >= d.lob_px * 0.8:
				out.append(q)
	return out


## 이 침이 밀려 갈 자리 (단단한 소품을 비켜서). 없으면 안 밀린다.
func _slip_to(a: Vector2, hero: Vector2) -> Vector2:
	var sp := boss.get_parent() as EnemySpawner
	for q in slips(a, hero, PilsalAnswerSpots.view_rect(), data):
		var at := sp.safe_point(q, q, 40.0, 160.0) if sp else q
		if at.distance_to(q) < 40.0:
			return at
	return a


## 지옥: 바람에 밀리는 침. 바닥 고리·붓 길·그림이 모두 같은 자리를 본다.
func _slide(g: Dictionary, left: float) -> void:
	if g["from"] == g["to"]:
		return
	g["spot"] = drift(g["from"], g["to"], left, data)
	var v := _view(g)
	if v:
		v.to = g["spot"]
	if not g["slid"] and left <= data.slip_stop + data.slip_time:
		g["slid"] = true
		if v:
			v.gust(((g["to"] as Vector2) - (g["from"] as Vector2)).normalized())


## 너무 일찍 내달아 자리를 벗어났다: 그 자리에서 바로 까닭을 말해 준다 (침 하나에 한 번). 아직 안 떨어졌으니 돌아오면 다시 받을 수 있다.
func _note_soon(g: Dictionary, p: Player, left: float) -> void:
	if g["told"]:
		return
	if p.is_dashing():
		if float(g["near"]) >= data.lob_ready and too_soon(p.dash_start_position(), p.get_dash_direction(), g["spot"], boss.global_position - (g["spot"] as Vector2), left, data):
			g["soon"] = true
	elif g["soon"]:
		g["told"] = true
		PilsalWhy.say(boss, data, (g["spot"] as Vector2) + PilsalWhy.BELOW)  # 빈 땅 쪽


func _fire(p: Player, now: float) -> void:
	var sp := boss.get_parent() as EnemySpawner
	var at := spot(boss.global_position, p.global_position, fired, PilsalAnswerSpots.view_rect(), data)
	at = sp.safe_point(at, at, 40.0, 160.0) if sp else at
	fired += 1
	next_at = now + data.shot_every
	var slip := fired - 1 == data.slip_nth
	globs.append({"from": at, "to": _slip_to(at, p.global_position) if slip else at, "slid": not slip, "spot": at, "land": now + data.lob_flight, "done": false, "near": 0.0, "soon": false, "told": false, "view": PilsalLobView.make(boss, mouth(boss), at, data)})
	EnemySprite.show_pose(boss, &"attack", 0.7)
	if Feedback.instance:
		Feedback.instance.play(&"mat_water", 0.0, 0.7)


func _catch(g: Dictionary, now: float) -> void:
	g["done"] = true
	gulp_at = now + data.lob_return
	boss.set_meta(BossPilsalAnswer.UNTIL, gulp_at + data.lob_gulp + 1.0)  # 삼키는 동안 창이 닫히지 않게
	BossPilsalAnswer.hold_back(boss, gulp_at + data.lob_gulp + 0.3 - EnemyAttack.now_sec())
	PilsalKegBlast.play_art(boss.get_parent(), g["spot"], data.blast_art, data.lob_radius * 2.8, 0.35, 0.0)  # 받아친 자리 튐
	GameTime.stop(boss.get_tree(), 0.12, 0.05, 0.0, true, 0.0, &"pilsal_lob")  # 닿는 순간 한 번 멈칫 (이름 있는 큰 순간)
	if _view(g):
		_view(g).back(mouth(boss), data.lob_return)
	BigBeatCueView.dismiss(boss)  # 안내 띠를 걷어 입으로 들어가는 것이 보이게
	for x in globs:
		if not x["done"]:
			x["done"] = true
			if _view(x):
				_view(x).fade()
	var fb := Feedback.instance
	if fb:
		fb.play(&"e_heavy", 0.0, 1.2)
		fb.add_trauma(fb.feel.poise_trauma * 0.6)


func _gulp() -> void:
	gulped = true
	boss.set_meta(BODY, EnemyAttack.now_sec())
	PilsalKegBlast.play(boss.get_parent(), mouth(boss), data)  # 입에서 터져 나옴 (제 그림)
	var fb := Feedback.instance
	if fb:
		fb.play(&"mat_water", 0.0, 0.5)
		fb.add_trauma(fb.feel.poise_trauma)
		if fb.fx:
			PilsalWhy.word(fb.fx, mouth(boss) + Vector2(0, 60), "꿀꺽!", Color(0.96, 0.92, 0.82), 96, 1.4)


## 이 침의 그림 (시뮬에서는 없음).
static func _view(g: Dictionary) -> PilsalLobView:
	return MetaRef.valid(g["view"]) as PilsalLobView  # 시뮬(그림 없음)·지워진 뒤면 null


static func clear(e: Enemy) -> void:
	var a := of(e)
	if a == null:
		return
	for g in a.globs:
		var v := MetaRef.valid(g["view"]) as PilsalLobView
		if v and not g["done"]:
			v.fade()
	e.remove_meta(META)


## 몸 그림 (EnemySprite.pose): [기울기, 가로 배율, 세로 배율]. 3D 몸은 PilsalFallBody가 눕히고 여기서는 부풂·출렁임만. 구운 그림이면 옆으로 눕힌다.
static func body(e: Enemy) -> Vector3:
	var d := PilsalFallData.get_default()
	var live := EnemySprite3D.rig_of(e) != null
	if not live and not PilsalFallBody.step(e, d) or not e.has_meta(BODY):
		return Vector3(0, 1, 1)
	var now := EnemyAttack.now_sec()
	var t := now - float(e.get_meta(BODY))
	if not e.has_meta(PilsalFallBody.FLIP):
		var swell := 1.0 + 0.12 * smoothstep(0.0, d.gulp, t)
		return Vector3(0.03 * sin(t * 34.0), swell, swell)
	var f := now - float(e.get_meta(PilsalFallBody.FLIP))
	var sq := PilsalFallBody.squash(f - d.fall, d) * lerpf(1.12, 1.0, clampf(f / d.fall, 0.0, 1.0))
	var lie := 0.0
	if not live:
		lie = PI * 0.5 * pow(clampf(f / d.fall, 0.0, 1.0), 2.2)
		if e.has_meta(PilsalFallBody.UP):
			lie *= 1.0 - smoothstep(0.0, 1.0, (now - float(e.get_meta(PilsalFallBody.UP))) / d.rise)
	return Vector3(lie, sq.x, sq.y)
