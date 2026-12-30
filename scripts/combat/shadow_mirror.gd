class_name ShadowMirror
extends Node2D
## 영웅 그림자 사본 (MirrorCopyData, 명량 중간 '그림자' — 적 다양화 4묶음 12-08): 그림자 중간의 자식 (함께 지워진다).
## 매 틱 영웅 몸 그림(지금 칸·자리·크기)을 적어 두고 delay초 전 것을 먹빛으로 그린다 — 걷기·평타·내닫기 몸짓이 그대로 늦게 되풀이된다.
## 영웅의 평타(AutoAttack.melee_swung·ranged_windup)와 내닫기 끝(Player.dash_ended)도 적어 두었다가 delay초 뒤 같은 자리에서 되풀이하고,
## 그때 영웅이 그 자리 hit_radius 안이면 맞힌다. 실시간 3D 영웅은 구운 칸으로 그린다 (DashLookFx 잔상과 같은 방법).
## 그리기: 사본 그림 한 장 (그림자 중간이 살아 있는 동안만).

const NODE := &"ShadowMirror"
## 적어 두는 몸 그림 수 (60틱 × 0.7초 = 42, 넉넉히).
const KEEP := 90
enum Ev { SWING, DASH }

var data: MirrorCopyData
var enemy: Enemy
var player: Player
var _t := 0.0
var _cd := 0.0
## 몸 그림 [시각, 변환, 그림, 그릴 사각(몸 그림 좌표)].
var _snaps: Array = []
## 되풀이할 일 [시각, Ev, 자리, 쪽, 시작 자리].
var _events: Array = []
var _shown: Array = []
## 치켜듦 0~1 (0 = 아님)과 지금까지 낸 예고 소리 수.
var _cue := 0.0
var cues := 0
## 그림자 중간의 공격 차례 (이어치기는 한 차례): 지금 차례 · 마지막으로 친 차례 · 내닫기를 시작할 때 친 차례 · 이미 되풀이에 쓴 차례.
var _turn := 0
var _struck := 0
var _dash_from := 0
var _used := 0
var _serial := -1
var _strikes := -1
## 구운 칸 동작 시각 (3D 영웅: 화면 판은 칸이 하나라 동작이 바뀐 뒤 흐른 시간으로 칸을 고른다).
var _anim := ""
var _anim_t := 0.0
## 칠 자리 예고의 테 층 (TelegraphTop, 채움은 이 노드).
var _top: Node2D

## 3D 영웅 사본이 쓰는 구운 동작 (판 시작 때 이것만 읽는다 — warm). 나머지 동작은 가까운 것으로.
const BAKED := ["idle", "run", "attack", "dash"]


static func attach(e: Enemy, d: MirrorCopyData) -> ShadowMirror:
	var m := ShadowMirror.new()
	m.name = String(NODE)
	m.data = d
	m.enemy = e
	if d.show_mark:
		m._top = TelegraphTop.attach(m, func() -> void: m._paint_marks(m._top, false, true))
	e.add_child(m)  # 그림자 중간의 자식: 그 적의 그리기 차례에 그린다 (전장 좌표는 _draw에서 되돌림, 검토 12-08)
	return m


func _physics_process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead():
		_shown = []
		_events.clear()  # 칠 자리 그림자도 함께 사라진다 (이제 아무것도 안 친다)
		TelegraphTop.redraw(self, _top)
		set_physics_process(false)
		return
	_bind()
	_count_turns()
	if player == null:
		return
	_t += delta
	_cd -= delta
	_snap(delta)
	var at := _t - data.delay
	while not _events.is_empty() and float(_events[0][0]) <= at:
		_replay(_events.pop_front())
	_raise(at)
	_shown = []
	while _snaps.size() > 1 and float(_snaps[1][0]) <= at:
		_snaps.pop_front()
	if not _snaps.is_empty() and float(_snaps[0][0]) <= at:
		_shown = _snaps[0]
	TelegraphTop.redraw(self, _top)


## 치켜듦 (12-25): 곧 칠 내닫기가 cue_lead초 안이면 사본이 치켜들고, 내닫기마다 그 순간에 정예의 예고 소리 (잇달아 내달아도 하나하나 0.35초 전). 갓 맞아 이번엔 안 다치면 없음.
func _raise(at: float) -> void:
	_cue = 0.0
	for ev: Array in _events:
		var left := float(ev[0]) - at
		if left >= data.cue_lead:
			return
		if (int(ev[1]) != Ev.DASH and not data.swing_hits) or _cd > left:
			continue
		if _cue <= 0.0:  # 몸짓은 가장 먼저 칠 것으로
			_cue = maxf(1.0 - left / data.cue_lead, 0.001)
		if ev.size() < 6:  # 내닫기 하나에 한 번
			ev.append(true)
			if hits(ev[2], player.global_position, data.cue_sound_px):
				cues += 1
				TellSound.play(enemy, cue_sfx(enemy.difficulty_mode))


## 그 난이도의 내려찍기 예고 소리 (지옥은 종류별 소리, 비었으면 없음).
static func cue_sfx(mode: int) -> StringName:
	var ts := TellShowData.get_default()
	var slam := int(EnemyAttackData.Kind.SLAM)
	return StringName(ts.kind_sfx.get(slam, &"")) if ts.no_floor(mode) else (Enemy.ai_data().attack_sfx[slam][0] as StringName)


## 그 판 영웅에 한 번 잇는다 (나온 뒤 과녁이 정해지면).
func _bind() -> void:
	if player != null and is_instance_valid(player):
		return
	player = MetaRef.valid(enemy.target) as Player
	if player == null:
		return
	player.dash_started.connect(_on_dash_started)
	player.dash_ended.connect(_on_dash_ended)
	var aa := player.get_node_or_null("AutoAttack") as AutoAttack
	if aa:
		aa.melee_swung.connect(_on_swing)  # 메서드로 잇는다: 사본이 지워지면 이음도 함께 풀린다
		aa.ranged_windup.connect(_on_ranged)


func _note(kind: int, dir: Vector2, from := Vector2.ZERO) -> void:
	if player and is_instance_valid(player) and not player.is_dead():
		_events.append([_t, kind, player.global_position, dir, from])


func _on_swing(d: Vector2, _hits: int) -> void:
	_note(Ev.SWING, d)


func _on_ranged(d: Vector2) -> void:
	_note(Ev.SWING, d)


func _on_dash_started(_dir: Vector2) -> void:
	_count_turns()
	_dash_from = _struck


## 그림자 중간이 새로 겨눈 것과 다 친 것을 센다 (이어칠 타가 남았으면 아직 다 친 것이 아니다: 둘째 타를 피한 내닫기까지 되풀이하면 안 된다).
func _count_turns() -> void:
	var a := enemy.attack
	if a == null:
		return
	if a.windup_serial != _serial:
		_serial = a.windup_serial
		if not a.is_chain_hit():
			_turn += 1
	if a.strikes != _strikes:
		var more := a.last_struck != null and a.last_struck.follow_up != null and not a._skip_follow
		if _strikes >= 0 and not more:
			_struck = _turn
		_strikes = a.strikes


## 이 난이도는 그의 공격 뒤 첫 내닫기만 되풀이하나.
func _only_after_strike() -> bool:
	return CommanderThreatData.frac_at(PackedFloat32Array(Array(data.after_strike_by_level)), enemy.difficulty_mode) > 0.0


func hit_wait() -> float:
	return data.hit_cooldown if data.hit_cooldown_by_level.is_empty() else CommanderThreatData.frac_at(data.hit_cooldown_by_level, enemy.difficulty_mode)


## 이 내닫기 뒤를 치나: at 근처에 칠 자리 그림자가 떠 있는가 (봇 BotShadow).
func will_repeat(at: Vector2) -> bool:
	return marks().any(func(spot: Vector2) -> bool: return spot.distance_to(at) < data.hit_radius)


func _on_dash_ended() -> void:
	if _only_after_strike():
		if _dash_from <= _used:
			return
		_used = _dash_from
	if player and is_instance_valid(player):
		_note(Ev.DASH, Vector2.ZERO, player.dash_start_position())


## 적어 둔 평타·내닫기를 사본이 되풀이: 먹 획 + 그 자리에 영웅이 있으면 맞음.
func _replay(ev: Array) -> void:
	var pos: Vector2 = ev[2]
	var center := pos
	if int(ev[1]) == Ev.SWING:
		var d: Vector2 = (ev[3] as Vector2).normalized()
		if d == Vector2.ZERO:
			d = Vector2.RIGHT
		center = pos + d * data.strike_reach
		var side := d.orthogonal() * data.stroke_px * 0.5
		Feedback.vfx_stroke(center - side, center + side, data.stroke_width, data.stroke_time, data.stroke_color)
	else:
		Feedback.vfx_stroke(ev[4], pos, data.stroke_width, data.stroke_time, data.stroke_color)
	if (int(ev[1]) == Ev.DASH or data.swing_hits) and hits(center, player.global_position, data.hit_radius) and _cd <= 0.0:
		HitLog.cur = enemy  # 맞은 기록이 그림자 중간으로 셈 (적 공격과 같게)
		if player.apply_hit(data.damage):
			_cd = hit_wait()
		HitLog.cur = null


static func hits(center: Vector2, hero: Vector2, radius: float) -> bool:
	return center.distance_to(hero) <= radius


## 판 시작 때 (Main.begin_run): 이 전장에 사본을 쓰는 적이 있고 영웅이 3D면 사본이 쓸 구운 동작 그림을 미리 읽는다 (처음 나올 때 끊기지 않게).
static func warm(h: HeroData, st: StageTheme) -> void:
	var sheet := h.sprite_sheet if h else null
	if sheet == null or st == null or st.waves == null or not _uses_mirror(st):
		return
	for a in BAKED:
		var i := sheet.anim_names.find(a)
		if i >= 0:
			sheet.texture(i)


static func _uses_mirror(st: StageTheme) -> bool:
	for w in st.waves.waves:
		for e: EnemyData in w.enemies + w.elite_group:
			if e and e.mirror_copy:
				return true
	return false


## 지금 영웅 몸 그림을 적는다 (그림이 없으면 — 시뮬 등 — 적지 않는다: 맞히기는 그대로). 몸이 숨었으면 빈 칸 (사본도 숨음).
func _snap(delta: float) -> void:
	var view := BodyMotion.view_of(player)
	var sp := view._sprite if view else null
	if sp == null or sp.sprite_frames == null:
		return
	if not sp.is_visible_in_tree():
		_keep([_t, Transform2D.IDENTITY, null, Rect2()])
		return
	var tex := sp.sprite_frames.get_frame_texture(sp.animation, sp.frame)
	var k := 1.0
	if tex is ViewportTexture:  # 실시간 3D 판은 늘 지금 자세: 구운 칸으로 (DashLookFx._baked_frame과 같은 방법)
		var baked := _baked(view, String(sp.animation), delta)
		if baked == null:
			return
		k = Live3DHeroData.still_px(view, tex) / maxf(baked.get_size().x, 1.0)
		tex = baked
	if tex == null:
		return
	var size := tex.get_size() * k
	var rect := Rect2(sp.offset - (size * 0.5 if sp.centered else Vector2.ZERO), size)
	if sp.flip_h:  # 음수 폭 = 제자리 뒤집기
		rect.size.x = -rect.size.x
	_keep([_t, sp.global_transform, tex, rect])


func _keep(snap: Array) -> void:
	_snaps.append(snap)
	if _snaps.size() > KEEP:
		_snaps.pop_front()


## 3D 영웅: 화면 판 동작 이름 '<동작>_<쪽>'에서 동작을 떼어 미리 읽은 구운 동작(BAKED)의 칸을 고른다 — 쪽은 그려진 몸이 보는 쪽,
## 칸은 동작이 바뀐 뒤 흐른 시간 × fps (되풀이 동작은 돌고, 아니면 끝 칸에 멈춤).
func _baked(view: PlayerView, live_anim: String, delta: float) -> Texture2D:
	var sheet := player.hero.sprite_sheet if player.hero else null
	if sheet == null:
		return null
	var base := live_anim.substr(0, live_anim.rfind("_")) if live_anim.rfind("_") > 0 else live_anim
	var anim := base if base in BAKED else ("attack" if base.begins_with("attack") or base.begins_with("cast") else ("dash" if base.contains("dash") or base == "backstep" else "run"))
	if anim != _anim:
		_anim = anim
		_anim_t = 0.0
	else:
		_anim_t += delta
	var i := sheet.anim_names.find(anim)
	if i < 0:  # 그 영웅 시트에 없는 동작이면 달리기
		anim = "run"
		i = sheet.anim_names.find(anim)
	if i < 0:
		return null
	var n := maxi(sheet.frame_count(anim), 1)
	var f := int(_anim_t * maxf(sheet.fps[i], 1.0))
	f = f % n if sheet.is_loop(anim) else mini(f, n - 1)
	var look := view.shown_facing() if view.shown_facing() != Vector2.ZERO else player.facing
	return sheet.frame_texture(anim, sheet.dir_index(look), f)


## 칠 자리들 (이번에 다칠 수 있는 것만): 내닫기가 끝난 바로 그때부터 치는 순간까지.
func marks() -> Array:
	return _due().map(func(ev: Array) -> Vector2: return ev[2])


func _due() -> Array:
	return _events.filter(func(ev: Array) -> bool: return int(ev[1]) == Ev.DASH and _cd <= float(ev[0]) + data.delay - _t)


## 칠 자리 = 여느 적 예고와 같은 붉은 붓 원 (치는 순간까지 차오르고 직전에 번쩍). 그리는 도구가 변형을 새로 잡으므로 자리·크기는 여기서 옮긴다.
func _paint_marks(c: CanvasItem, fill: bool, rim: bool) -> void:
	for ev: Array in _due():
		var left := float(ev[0]) + data.delay - _t
		TelegraphPaint.circle(c, to_local(ev[2]), data.hit_radius / maxf(absf(global_scale.x), 0.01), clampf(1.0 - left / data.delay, 0.0, 1.0),
			left <= Enemy.ai_data().strike_flash_time, fill, rim, 3.0)


func _draw() -> void:
	if data.show_mark:
		_paint_marks(self, true, false)
	if _shown.is_empty() or _shown[2] == null:
		return
	draw_set_transform_matrix(get_global_transform().affine_inverse() * (_shown[1] as Transform2D))  # 전장 좌표 → 이 노드
	var r: Rect2 = _shown[3]
	if _cue > 0.0:  # 발은 제자리, 키만 위로 (치켜듦) + 끝으로 갈수록 한지빛으로
		var up := r.size.y * (lerpf(1.0, data.cue_rise, sqrt(_cue)) - 1.0)
		r = Rect2(r.position - Vector2(0.0, up), r.size + Vector2(0.0, up))
		for i in 2:  # 두 번 겹쳐 밝게
			draw_texture_rect(_shown[2], r, false, data.color.lerp(data.cue_color * Color(3.0, 3.0, 3.0, 1.0), _cue * _cue))
	else:
		draw_texture_rect(_shown[2], r, false, data.color)
	draw_set_transform_matrix(Transform2D.IDENTITY)
