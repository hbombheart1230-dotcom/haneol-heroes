class_name PilsalThreat
extends Node2D
## 대장 필살 마지막 칼 위협 (PilsalThreatData, 12-17 밤 연구): 예고 동안 모음(방울·좁혀 드는 고리·빨라지는 북) → 정적 → 터짐 '쿵'.
## BossPilsalDodge.on_windup이 start(e, 예고 초)를 부른다. 예고가 끊기면(무력화·답 성공·죽음·다른 공격) 소리 없이 빨리 걷힌다.
## 겉모습·소리만 (판정·시간은 그대로). 그림: 같은 그림 두 장(방울 묶음·고리) → 그리기 +2. 시뮬에서는 만들지 않는다.

const META := &"pilsal_threat"
## 답 물체 (boss-rush-match 12-17: BossPilsalAnswer.GROUP, 답 창 동안 들어 있음). 비어 있으면 영웅이 답 (와키 마지막 칼 피하기).
const ANSWER_GROUP := &"pilsal_answer"
## 답 못 한 마지막 칼 (boss-rush-match BossPilsalAnswer.ATTACK_MUST, EnemyAttack meta): 반드시 맞는다 → 피할 영역 예고를 감추고 어둠·정적만 (메인 12-17).
const MUST_STRIKE := &"pilsal_must_strike"
## 답 실패부터 마지막 칼이 칠 때까지 우두머리 meta (boss-rush-match BossPilsalAnswer.MUST_HIT).
const MUST_HIT := &"pilsal_must_hit"

static var _data: PilsalThreatData

var boss: Enemy
var d: PilsalThreatData
var total := 1.8
var age := 0.0
var serial := -1
var _next_roll := 0.0
var _hushed := false
var _boomed := false
var _must := false  # 반드시 맞는 칼 (어둠 더)
var _gone := -1.0  # 끊긴 뒤 걷히는 나이 (−1 = 안 끊김)
var _sky: BossPilsalSky
var _sky_data: BossPilsalLookData


static func data() -> PilsalThreatData:
	if _data == null:
		_data = load(PilsalThreatData.PATH) as PilsalThreatData if ResourceLoader.exists(PilsalThreatData.PATH) else null
		if _data == null:
			_data = PilsalThreatData.new()
			_data.enabled = false
	return _data


## 반드시 맞는 칼이 걸린 우두머리가 있나: 그동안 전장 사건(불화살 비 등)은 새 예고를 미룬다 — 이미 시작한 예고는 끝까지
## (StageHazards.event_free, 메인 12-17 '나': 피할 신호가 섞이지 않게 앞뒤를 비운다). 노드 없이 meta만 봐서 시뮬에서도 같다.
static func holds_events(tree: SceneTree) -> bool:
	if not data().enabled or not data().must_hold_events or tree == null:
		return false
	for b in tree.get_nodes_in_group(Enemy.BOSS_GROUP):
		if b is Enemy and is_instance_valid(b) and (b.has_meta(MUST_HIT) or ((b as Enemy).attack and (b as Enemy).attack.has_meta(MUST_STRIKE))):
			return true
	return false


## 이 예고는 바닥 영역을 그리지 않는다: '반드시 맞는' 마지막 칼 (판정은 그대로 반드시 맞음, 겉모습만). EnemyArt.telegraph_part가 본다.
static func hides_tell(a: EnemyAttack) -> bool:
	return a != null and a.has_meta(MUST_STRIKE) and data().enabled and data().must_hide_tell


static func start(e: Enemy, windup: float) -> void:
	var dd := data()
	if not dd.enabled or GameTime.clock.is_valid() or e == null or not e.is_inside_tree() or e.attack == null or windup <= dd.hush:
		return
	var old: Variant = e.get_meta(META, null)
	if is_instance_valid(old):
		(old as PilsalThreat).queue_free()
	var t := PilsalThreat.new()
	t.boss = e
	t.d = dd
	t.total = windup
	t.serial = e.attack.windup_serial
	t.z_index = 30
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	e.get_parent().add_child(t)
	e.set_meta(META, t)


func _ready() -> void:
	_sky = BossPilsalSky.of(boss)
	if _sky and _sky.data:  # 마지막 칼 동안만 더 어둡게 (사본, 원래 자원은 그대로)
		_sky_data = _sky.data
		var dark := _sky_data.duplicate() as BossPilsalLookData
		dark.sky_max = maxf(d.sky_max, _sky_data.sky_max)
		_sky.data = dark


## 아직 그 마지막 칼 예고 중인가 (끊기면 거둔다).
func _live() -> bool:
	if not is_instance_valid(boss) or boss.health == null or boss.health.is_dead() or boss.attack == null:
		return false
	return boss.attack.windup_serial == serial and boss.attack.state == EnemyAttack.State.WINDUP


func _process(delta: float) -> void:
	if get_tree().paused:
		return
	var dt := delta / maxf(Engine.time_scale, 0.001)  # 실제 초 (타격 멈춤에 늘지 않게)
	age += dt
	if _gone < 0.0 and not _boomed and not _live():
		if age >= total - 0.12:  # 예고를 다 채우고 친 것 = 터짐
			_boom()
		else:
			_gone = age
	if _gone >= 0.0 or _boomed:
		if age - maxf(_gone, total) > 0.25:
			queue_free()
		queue_redraw()
		return
	if not _must and boss.attack.has_meta(MUST_STRIKE):  # 답 실패 칼 (BossPilsalAnswer가 on_windup 끝에 붙임 — 그래서 여기서 늦게 본다)
		_must = true
		if _sky and _sky.data != _sky_data:
			_sky.data.sky_max = maxf(_sky.data.sky_max, d.must_sky_max)
	var hush_at := total - d.hush
	var fb := Feedback.instance
	if age < hush_at and age >= _next_roll and fb and d.roll != &"":
		var k := age / maxf(hush_at, 0.01)
		fb.play(d.roll, 0.0, lerpf(d.roll_pitch.x, d.roll_pitch.y, k))
		_next_roll = age + lerpf(d.roll_gap.x, d.roll_gap.y, k * k)
	if age >= hush_at and not _hushed:
		_hushed = true
		if fb:
			fb.duck_music(d.hush_db, 0.04, d.hush + 0.15, d.hush_out)
	queue_redraw()


func _boom() -> void:
	_boomed = true
	var fb := Feedback.instance
	if fb and d.boom != &"":
		fb.play(d.boom, 0.0, d.boom_pitch)


func _exit_tree() -> void:
	if _sky and is_instance_valid(_sky) and _sky_data:
		_sky.data = _sky_data
	if is_instance_valid(boss) and boss.get_meta(META, null) == self:
		boss.remove_meta(META)


## 모음 정도 0~1 (정적부터는 1에서 멈춤), 끊기면 빨리 0으로.
func build() -> float:
	var hush_at := total - d.hush
	var k := pow(clampf(age / maxf(hush_at, 0.01), 0.0, 1.0), d.build_pow)
	if _gone >= 0.0:
		k *= clampf(1.0 - (age - _gone) / 0.2, 0.0, 1.0)
	elif _boomed:
		k *= clampf(1.0 - (age - total) / 0.12, 0.0, 1.0)
	return k


func _draw() -> void:
	if not is_instance_valid(boss):
		return
	global_position = boss.global_position
	var k := build()
	if k <= 0.0:
		return
	var r := boss.body_radius * EnemySprite.look(boss)
	var t := minf(age, total - d.hush)  # 정적: 움직임이 멈춘다
	_draw_answers(k, t)
	_draw_doom()
	var rr := r * lerpf(d.ring_from, d.ring_to, k)  # 좁혀 드는 고리: 끊긴 거친 붓 호 몇 개 (완전한 원 아님, Codex 12-17 FIX)
	var spin := t * d.ring_spin
	var gap := TAU / maxf(float(d.ring_arcs), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
	for i in d.ring_arcs:
		var a0 := spin + gap * float(i) + 0.35 * sin(float(i) * 2.3)
		InkPaint.arc(self, Vector2.ZERO, rr, a0, a0 + gap * d.ring_fill, d.ring_width * lerpf(0.6, 1.0, k), Color(d.ring_color, d.ring_alpha * k), 10)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if d.mote_art:  # 붓 줄기: 머리(굵은 쪽)가 대장 쪽, 꼬리가 바깥으로 — 빨려 드는 기운
		var core := Vector2(0, -r * 0.6)
		for i in d.motes:
			var ph := fposmod(t / d.mote_life + float(i) / d.motes, 1.0)  # 0 = 멀리, 1 = 몸에 닿음
			var ang := TAU * float(i) / d.motes + float(i) * 1.7
			var dist := r * lerpf(d.mote_from, 0.6, ph * ph)
			var dir := Vector2(cos(ang), sin(ang) * 0.7)
			var p := core + dir * dist
			var ln := r * d.mote_size * lerpf(1.0, 0.5, ph)
			var th := r * d.mote_thick * lerpf(1.0, 0.6, ph)
			draw_set_transform(p, (-dir).angle(), Vector2.ONE)
			draw_texture_rect(d.mote_art, Rect2(Vector2(-ln, -th * 0.5), Vector2(ln, th)), false, Color(d.color, k * sin(ph * PI) * 0.95))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 답만 밝게: 어둠 속에서 답 물체(없으면 영웅) 둘레에 한지빛 붓 테두리가 숨 쉬듯 (가리지 않게 둘레만).
func _draw_answers(k: float, t: float) -> void:
	if d.answer_alpha <= 0.0:
		return
	var targets: Array[Node2D] = []
	for n in get_tree().get_nodes_in_group(ANSWER_GROUP):
		if n is Node2D and (n as Node2D).is_visible_in_tree():
			targets.append(n)
	if targets.is_empty() and is_instance_valid(boss.target):
		targets.append(boss.target)
	var pulse := 0.75 + 0.25 * sin(TAU * d.answer_hz * t)
	var col := Color(d.answer_color, d.answer_alpha * maxf(k, 0.35) * pulse)
	for n in targets:
		var p := to_local(n.global_position)
		draw_set_transform(p, 0.0, Vector2(1.0, 0.6))
		for i in 3:
			var a0 := -t * 0.6 + TAU * float(i) / 3.0
			InkPaint.arc(self, Vector2.ZERO, d.answer_radius, a0, a0 + TAU / 3.0 * 0.72, d.answer_width, col, 10)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 반드시 맞는 칼: 정적이 시작되면 영웅 몸에 먹 베임 자국이 이미 그어져 있다 ('피할 공격이 아니라 정해진 타격', Codex 12-17). 붓 획 그림 한 장.
func _draw_doom() -> void:
	var tgt := MetaRef.valid(boss.target) as Node2D
	if not _must or d.mote_art == null or tgt == null:
		return
	var since := age - (total - d.hush)
	if since < 0.0 or _gone >= 0.0:
		return
	var a := clampf(since / 0.06, 0.0, 1.0) * (clampf(1.0 - (age - total) / 0.15, 0.0, 1.0) if _boomed else 1.0)
	var p := to_local(tgt.global_position) + Vector2(0, -d.doom_lift)
	draw_set_transform(p, -0.6, Vector2.ONE)
	var w := d.doom_size
	draw_texture_rect(d.mote_art, Rect2(-w * 0.5, -w * 0.14, w, w * 0.28), false, Color(d.doom_color, d.doom_alpha * a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
