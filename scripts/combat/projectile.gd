class_name Projectile
extends HitBox2D
## 검기 투사체. 자동 원거리 공격(단일 적중)과 해일검기(관통 대형 물결)에 함께 쓴다.
## 피해 적용은 HitBox2D(health_hitbox_hurtbox)가 HurtBox2D에 들어갈 때 처리한다.
## 관통 시 같은 적은 한 번만 맞는다 (영역 진입 시 1회 적용).

@export var speed: float = 700.0
@export var lifetime: float = 0.8
## 이 초가 지나면 판정을 끄고 남은 시간 동안 옅어지며 그림만 남는다 (물결이 빠져나가는 꼬리, 메인 12-10). 0 이하 = 끝까지 판정.
@export var harm_time: float = 0.0
## 옅어지며 물드는 색 (harm_time 뒤, 흰색 = 색 그대로): 빈 곳에 던진 글자가 먹으로 풀림.
var fade_ink := Color.WHITE
## 참이면 lifetime이 다 돼도 화면 안에 있는 동안 계속 난다 (기본 원거리 탄, ScreenCull).
@export var to_edge: bool = false
@export var damage: int = 10
## 적중 시 진행 방향으로 미는 힘 (0이면 없음).
@export var knockback: float = 0.0
## 번짐: 맞은 적 둘레 splash_radius(px) 안 다른 적에게 splash_damage (0이면 없음, RangedShot이 BasicAttackData에서 채운다).
@export var splash_radius: float = 0.0
@export var splash_damage: int = 0
@export var splash_vfx: SkillVfxData
## 비어 있지 않고 ranged_splash_forks > 0이면 둘레 전부 대신 갈래로 차례로 튄다 (SplashFork, 세종 문자탄).
var splash_fork: BasicAttackData
## true면 적중 후에도 사라지지 않고 계속 관통한다.
@export var pierce: bool = false
## 영웅 평타 탄 (RangedShot.spawn이 켬): 평타를 막는 적(EnemyData.blocks_basic_shots, 목책)에 닿으면 피해 없이 사라진다.
var basic := false
## 쏜 영웅 (RangedShot·SkillContext가 넣는다): 맞힌 피해·번짐을 되찾기(HeroRally)에 센다 — 근접과 같게 (12-20: 예전엔 탄 피해가 빠졌다).
var by: Player = null
## 크기 배율 (충돌 영역과 그림 모두).
@export var size_scale: float = 1.0
## true면 해일검기 물결 모양으로 그린다.
@export var wave_style: bool = false
## 비어 있지 않으면 이 글자를 붓글씨로 그린다 (세종 문자탄).
@export var glyph: String = ""
@export var glyph_px: int = 40
## 글자 색 (기본 문자탄 금빛, 정음진 스물여덟 자는 청록·흰빛).
@export var glyph_color: Color = UiStyle.GOLD
## 영웅별 탄 그림 (오른쪽 = 진행 방향)과 길이·두께(px). 비면 먹 획.
@export var art: Texture2D
@export var art_size: Vector2 = Vector2(96, 36)
## 그림 길이 가운데 판정 자리 앞으로 나가는 몫 (길게 늘려도 앞 끝이 맞는 자리를 넘지 않게).
@export var art_front: float = 0.4
## 뒤 자취 자취 색과 길이(px). 길이 0이면 없음.
@export var trail_color: Color = Color(0.3, 0.55, 0.9, 0.6)
@export var trail_len: float = 0.0
@export_group("물결 연출 (해일검기)")
## 그림 뒤에 끌리는 옅은 잔상 수와 간격(px). 0이면 없음.
@export var ghosts: int = 0
@export var ghost_gap: float = 30.0
## 나갈 때 앞으로 늘어났다 자리 잡는 시간(초)과 출렁임 세기 (0이면 그림 그대로).
@export var launch_stretch: float = 0.0
@export var surge: float = 0.0
## 날아가며 뒤로 흩뿌리는 물보라 (wake_interval초마다). 비면 없음.
@export var wake: SkillVfxData
@export var wake_interval: float = 0.06
## 0보다 크면 그림 속이 일렁인다 (수묵 그림 셰이더, 잔상은 먹으로 갉혀 옅어짐). 0이면 보통 그림.
@export var flicker: float = 0.0
## 물결 몸통의 물마루 겹 수 (해일검기 긁기): 앞선 날 뒤로 날이 줄지어 출렁이며 밀려온다. 0이면 한 장.
@export var blades: int = 0
## 0보다 크면 앞 물마루를 판정 크기로 또렷하게 (판정 원 반지름 HIT_R × 크기 + 이 값 = 적 몸, px): 앞 끝·옆 끝이 판정 끝.
## 원래 큰 물결·뒤따르는 날·잔상은 back_alpha배로 흐리게 남겨 큰 느낌만 (사용자 7ce32eb 결정 (b), 해일검기).
@export var crest_reach: float = 0.0
@export var back_alpha: float = 0.4
## 비어 있지 않으면 판정을 그림의 눈에 보이는 몸통에 맞춘다: 그림 안 비율 사각(x·y 0~1, 오른쪽 = 진행 방향)을
## 감싸는 캡슐 (해일검기: 사용자 9e19cfb "맞는 범위도 그림에 맞추긴 해야지"). 비면 판정 원 HIT_R.
@export var hit_body: Rect2 = Rect2()
## 겹 사이 간격 (그림 길이 대비).
@export var blade_gap: float = 0.42
## 뒤따르는 날의 길이 배율 (짧아야 날 사이 틈이 보인다).
@export var blade_len: float = 0.5
## 칼선에서 솟는 물결 (ArtEmerge, HaeilCut): 나온 자리에서 이 px 앞 줄보다 뒤로는 안 그린다 — 뒤 끝을 줄에 붙여 눌러 그림 (0 = 끔), 이 시간(게임 초) 동안은
## 그림을 숨긴다 (칼선이 먼저 그어진 뒤 물이 터져 나옴). 판정은 그대로. art_below_strips = 기술 그림 층에서 그림 띠(칼선) 아래에.
@export var emerge_px: float = 0.0
@export var emerge_delay: float = 0.0
@export var art_below_strips: bool = false
var _from := Vector2.ZERO
## 비어 있지 않으면 art 대신 이 프레임 시트를 되풀이 재생한다 (칸 수, 초당 장 수, 쓸 장 수 0 = 전부).
@export var art_sheet: Texture2D
@export var art_sheet_grid: Vector2i = Vector2i(4, 2)
@export var art_sheet_fps: float = 14.0
@export var art_sheet_count: int = 0

static var _flow_mat: ShaderMaterial
## 판정 원 반지름 (scenes/projectile.tscn CircleShape2D, size_scale배).
const HIT_R := 12.0

var direction: Vector2 = Vector2.RIGHT
var hits: int = 0
var _age: float = 0.0
var _wake_left: float = 0.0


func _ready() -> void:
	super._ready()
	var a: Array[HealthAction] = [HealthAction.new(Health.Affect.DAMAGE, HealthActionType.Enum.KINETIC, damage)]
	actions = a
	action_applied.connect(_on_action_applied)
	rotation = direction.angle()
	scale = Vector2.ONE * size_scale
	_from = global_position
	if hit_body.has_area() and art_size.x > 0.0:
		_apply_body_shape()
	if art_sheet and art == null:
		art = art_sheet  # 그림 있음 표시 (실제로는 장마다 바꿔 그림)
	if flicker > 0.0 and art:
		material = flow_material()


## 일렁이는 물결용 수묵 셰이더 (VfxDecals와 같은 셰이더, 한 번만 만든다).
static func flow_material() -> ShaderMaterial:
	if _flow_mat == null:
		_flow_mat = ShaderMaterial.new()
		_flow_mat.shader = preload("res://shaders/ink_decal.gdshader")
		_flow_mat.set_shader_parameter("noise_tex", InkNoise.texture())  # 효과 층과 같은 잡음 하나
		_flow_mat.set_shader_parameter("flicker_amp", 0.05)
		_flow_mat.set_shader_parameter("flicker_speed", Vector2(-0.6, 0.1))  # 물결이 뒤로 흘러간다
	return _flow_mat


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	_age += delta
	if ScreenCull.done(self, global_position, _age, lifetime, to_edge):
		queue_free()
	if harm_time > 0.0 and _age >= harm_time:
		if not ignore_collisions:
			ignore_collisions = true
			set_deferred("monitoring", false)
		var left := clampf(1.0 - (_age - harm_time) / maxf(lifetime - harm_time, 0.001), 0.0, 1.0)
		modulate = Color(fade_ink.lerp(Color.WHITE, left * left), left)
	if wake:
		_wake_left -= delta
		if _wake_left <= 0.0:
			_wake_left += wake_interval
			Feedback.vfx_burst(wake, global_position - direction * art_size.x * 0.4 * size_scale, -direction)
	if wave_style or ghosts > 0:
		queue_redraw()


## 맞기 전에 (HitBox2D가 피해를 넣기 전): 평타 탄이 엄폐 적(목책)에 닿으면 피해 없이 막힌다 — 맞은 몸만 번쩍, 둔탁한 소리.
func _on_area_entered(area: Area2D) -> void:
	if basic and not ignore_collisions and area is HurtBox2D:
		var en := area.get_parent() as Enemy
		if en and en.data and (en.data.blocks_basic_shots or FarAnswers.shield_blocks(en, direction)):  # 목책·방패 답 (세종 전장)
			ignore_collisions = true
			set_deferred("monitoring", false)
			BossFlash.hit(en, 0.08)
			if Feedback.instance:
				Feedback.instance.play(&"mat_blunt", 0.05, 1.3)
				if not en.data.blocks_basic_shots:  # 방패 답: '막힘' 글자 (정면 방패와 같은 표시)
					ImpactFx.hit_label(Feedback.instance, en.global_position, HitBonus.GUARD)
			queue_free()
			return
	var en2 := MetaRef.valid(area.get_parent()) as Enemy if area is HurtBox2D and (has_meta(BossSkillBreak.KIND) or has_meta(BossFrame.SUMMON)) else null
	BossSkillBreak.mark(en2, int(get_meta(BossSkillBreak.KIND, 0)))  # 기술 탄: 피해 동안 기술 종류를 붙인다 (풀린·풀릴 적은 안 붙임)
	if has_meta(BossFrame.SUMMON):
		BossFrame.summon_begin(en2)  # 깬 벌레 쪽 탄: 갑옷 없이
	if basic:
		CastFreeze.basic_begin()  # 평타 탄의 멈춤은 그대로
	var prev_from := HeroRally.from
	if by:
		HeroRally.from = by  # 되찾기: 영웅이 준 피해만 (맞음·번짐 모두 super 안에서 일어남)
		HitBlow.set_flight(direction, Vector2.INF, area.get_parent())  # 글자·탄: 날아온 쪽으로 몸이 밀린다
	var by_was := DealtBy.enter(by if is_instance_valid(by) else null, DealtBy.BASIC if basic else StringName(get_meta(DealtBy.SHOT, &"")))
	super(area)
	DealtBy.leave(by_was)
	HitBlow.clear()
	HeroRally.from = prev_from
	if basic:
		CastFreeze.basic_end()
	BossFrame.summon_end(en2)
	BossSkillBreak.clear(en2)


func _on_action_applied(hurt_box: HurtBox2D) -> void:
	hits += 1
	if knockback > 0.0 and hurt_box and hurt_box.get_parent() is Enemy:
		(hurt_box.get_parent() as Enemy).apply_knockback(direction * knockback)
	if hurt_box and hurt_box.get_parent() is Enemy:
		splash(hurt_box.get_parent() as Enemy)
	if pierce:
		return
	ignore_collisions = true
	set_deferred("monitoring", false)
	queue_free()


## 번짐: 맞은 적 둘레 splash_radius 안 다른 살아 있는 적에게 splash_damage, 맞은 자리에 붓 별빛 한 번. 맞힌 적 수.
func splash(hit_en: Enemy) -> int:
	if splash_radius <= 0.0 or splash_damage <= 0 or not is_inside_tree() or not is_instance_valid(hit_en):
		return 0
	var at := hit_en.global_position
	var ring := splash_radius
	var forked := splash_fork != null and splash_fork.ranged_splash_forks > 0
	if forked:
		if splash_fork.ranged_splash_ring <= 0.0:
			return SplashFork.run(get_tree(), hit_en, at, splash_fork, splash_damage, splash_radius)
		ring = splash_fork.ranged_splash_ring  # 둘레 전부 + 그 밖 갈래 (사용자 2026-12-04 v3 세종 '범위')
	var n := 0
	for e in get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := e as Enemy
		if en == null or en == hit_en or not is_instance_valid(en) or en.is_queued_for_deletion() or (en.data and not en.data.auto_target):
			continue  # 목책처럼 자동 공격이 고르지 않는 적은 번짐도 안 맞는다
		var h := en.get_node_or_null("Health") as Health
		if h == null or not h.is_alive() or en.global_position.distance_to(at) > ring:
			continue
		h.damage(splash_damage)
		n += 1
	Feedback.vfx_burst(splash_vfx, at, direction, 0, ring)
	if forked:
		n += SplashFork.run(get_tree(), hit_en, at, splash_fork, splash_damage, splash_radius, ring)
	return n


## 판정 캡슐 (이 노드 좌표, size_scale 전): [앞뒤 선분 시작, 끝, 반지름].
func body_capsule() -> Array:
	var x0 := -art_size.x * 0.6 + hit_body.position.x * art_size.x
	var x1 := x0 + hit_body.size.x * art_size.x
	var r := hit_body.size.y * art_size.y * 0.5
	var cy := -art_size.y * 0.5 + (hit_body.position.y + hit_body.size.y * 0.5) * art_size.y
	return [Vector2(minf(x0 + r, (x0 + x1) * 0.5), cy), Vector2(maxf(x1 - r, (x0 + x1) * 0.5), cy), r]


func _apply_body_shape() -> void:
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null:
		return
	var cap: Array = body_capsule()
	var sh := CapsuleShape2D.new()
	sh.radius = cap[2]
	sh.height = (cap[1] as Vector2).distance_to(cap[0]) + 2.0 * float(cap[2])
	cs.shape = sh
	cs.rotation = PI * 0.5  # 캡슐은 세로가 기본 → 진행 방향으로 눕힌다
	cs.position = ((cap[0] as Vector2) + (cap[1] as Vector2)) * 0.5


## 점 p(월드)에서 판정 가장자리까지 거리 (px, 음수 = 안). 손으로 굴리는 시뮬이 영역 겹침 대신 쓴다.
func hit_reach(p: Vector2) -> float:
	var local := (global_transform if is_inside_tree() else transform).affine_inverse() * p
	if hit_body.has_area() and art_size.x > 0.0:
		var cap: Array = body_capsule()
		var q := Geometry2D.get_closest_point_to_segment(local, cap[0], cap[1])
		return (local.distance_to(q) - float(cap[2])) * size_scale
	return (local.length() - HIT_R) * size_scale


## 앞 물마루 반 높이 = 앞 끝 거리 (이 노드 좌표, size_scale 전): 판정 원 + 적 몸을 크기로 나눈 것.
func crest_half() -> float:
	return HIT_R + crest_reach / maxf(size_scale, 0.01)


## 나갈 때 앞으로 쭉 늘었다 자리 잡고, 날아가며 물마루가 출렁인다 (그림 한 장이 그대로 밀려 나가지 않게).
func _surge_scale() -> Vector2:
	var sx := 1.0
	if launch_stretch > 0.0 and _age < launch_stretch:
		var k := _age / launch_stretch
		sx = lerpf(0.45, 1.0, 1.0 - pow(1.0 - k, 3.0)) + 0.25 * sin(k * PI)
	var sy := 1.0 + surge * sin(_age * 17.0)
	return Vector2(sx - surge * 0.5 * sin(_age * 17.0), sy)


func _draw() -> void:
	if trail_len > 0.0:  # 뒤 자취: 뒤로 갈수록 가늘고 옅게
		var w := art_size.y * 0.45 if art else float(glyph_px) * 0.22  # 자모는 글자 칸 안에 작게 그려진다
		Ink.stroke(self, Vector2(-trail_len, 0), Vector2(-4, 0), w, trail_color)
	if art:
		if _age < emerge_delay:
			return
		var line := ArtEmerge.line_x(emerge_px, (global_position - _from).dot(direction.normalized()), size_scale)
		var tex := art
		if art_sheet:
			var f := VfxSheets.frame_at(art_sheet, art_sheet_grid.x, art_sheet_grid.y, art_sheet_count, art_sheet_fps, _age, true)
			tex = f if f else tex
		var rect := Rect2(-art_size.x * (1.0 - art_front), -art_size.y * 0.5, art_size.x, art_size.y)
		var back := back_alpha if crest_reach > 0.0 or hit_body.has_area() else 1.0  # 뒤 날·잔상은 흐리게
		var main_a := back_alpha if crest_reach > 0.0 else 1.0  # 판정 = 몸통이면 몸통은 또렷이
		for g in range(ghosts, 0, -1):  # 잔상: 뒤로 갈수록 옅고 가늘게
			var f := 1.0 - float(g) / float(ghosts + 1)
			draw_set_transform(Vector2(-ghost_gap * g, 0.0), 0.0, Vector2(1.0, lerpf(0.6, 1.0, f)))
			var gc := Color(0.85, flicker, 0.0, lerpf(0.2, 0.75, f) * back) if flicker > 0.0 else Color(0.75, 0.9, 1.0, 0.45 * f * f * back)
			ArtEmerge.draw(self, tex, rect, gc, ArtEmerge.hidden(rect, -ghost_gap * g, 1.0, line))
		for b in range(blades, 0, -1):  # 뒤따르는 날: 저마다 다른 박자로 출렁이며 위아래로 엇갈린다
			var ph := sin(_age * 19.0 + b * 1.9)
			var bx := -art_size.x * blade_gap * b
			var bs := blade_len * (1.0 + 0.1 * ph)
			draw_set_transform(Vector2(bx, art_size.y * 0.14 * (1.0 if b % 2 else -1.0) * ph),
				0.0, Vector2(bs, lerpf(0.95, 0.7, float(b) / float(blades + 1))))
			ArtEmerge.draw(self, tex, rect, VfxRamp.pack(1.0, flicker, 0.0, lerpf(0.9, 0.55, float(b) / float(blades + 1)) * back)
				if flicker > 0.0 else Color(1, 1, 1, 0.7 * back), ArtEmerge.hidden(rect, bx, bs, line))
		var ss := _surge_scale()
		draw_set_transform(Vector2.ZERO, 0.0, ss)
		ArtEmerge.draw(self, tex, rect, VfxRamp.pack(1.0, flicker, 0.0, main_a) if flicker > 0.0 else Color(1, 1, 1, main_a),
			ArtEmerge.hidden(rect, 0.0, ss.x, line))
		if crest_reach > 0.0:  # 앞 물마루: 앞 끝·옆 끝 = 판정 원 + 적 몸 (그림 비율 그대로, 앞 끝에 맞춤)
			var hh := crest_half()
			var cw := hh * 2.0 * art_size.x / maxf(art_size.y, 1.0)
			var cr := Rect2(hh - cw, -hh, cw, hh * 2.0)
			ArtEmerge.draw(self, tex, cr, VfxRamp.pack(1.0, flicker, 0.0, 1.0) if flicker > 0.0 else Color.WHITE,
				ArtEmerge.hidden(cr, 0.0, ss.x, line))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if glyph != "":
		draw_set_transform(Vector2.ZERO, -rotation, Vector2.ONE)  # 글자는 똑바로
		var g := float(glyph_px)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(-g * 0.5, g * 0.35), glyph, glyph_px, glyph_color, g,
			Color(0, 0, 0, 0.7), maxi(roundi(g / 8.0), 3))
		return
	if wave_style:
		var a := 1.0 - _age / lifetime * 0.5
		for i in 3:  # 붓 초승달 그림 셋 (선 호 없음): 앞이 크고 진하게
			var r := 22.0 - i * 6.0
			InkPaint.stamp(self, InkPaint.CRESCENT, Vector2(-i * 10.0, 0), 0.0, Vector2(r * 2.0 * 1.88, r * 2.0),  # 그림 비율 그대로 (256×136, 검토 8f1c1cbf)
				Color(Ink.WATER.darkened(0.2 * i), a * (1.0 - i * 0.25)))
		return
	Ink.stroke(self, Vector2(-20, 0), Vector2(18, 0), 8.0, Ink.INDIGO)
	Ink.stroke(self, Vector2(-8, 0), Vector2(14, 0), 2.5, Ink.WATER)  # 가는 물빛 획 (곧은 선 대신 붓)
