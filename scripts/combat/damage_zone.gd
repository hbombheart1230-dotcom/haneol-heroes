class_name DamageZone
extends Node2D
## 잠시 남는 피해 영역 (해룡참 · 소용돌이 등). interval마다 반경 안 적에게 피해.
## 기술 공통 도구(SkillContext)로 적을 찾고 때린다.

var ctx: SkillContext
var radius: float = 120.0
var duration: float = 2.0
var interval: float = 0.3
var damage: int = 6
var color: Color = Color(0.35, 0.75, 1.0)
## 안쪽으로 끌어당기는 힘 (0이면 없음).
var pull: float = 0.0
## 1 미만이면 영역 안 적을 이 배율의 속도로 느리게 (발묵).
var slow_factor: float = 1.0
## 0보다 크면 사는 동안 반경이 radius → radius_end로, 느려짐이 slow_factor → slow_end로 점점 바뀐다 (사임당 발묵 '넓게 번짐').
var radius_end: float = 0.0
var slow_end: float = -1.0
## 사라지기 직전 한 번 부른다 (이 노드를 넘김): 마무리 한 방 (발묵 꽃 '팍').
var on_end: Callable
## 틱마다 (판정 순간) 부른다: on_tick(틱 수) — 그림을 판정에 맞출 때 (순신 사임당식 소용돌이 12-18).
var on_tick: Callable
## true = 마지막 틱도 작은 틱 (끝 멈춤·큰 진동 없음, 사임당 먹 독처럼 늦게 끝나는 약한 영역)
var quiet_end: bool = false
## 있으면 공통 웅덩이(pool_art) 대신 이 붓 그림 (사임당 매화 꽃자리 = 꽃잎 그림).
var art: Texture2D
## 켜면 웅덩이 그림을 그리지 않는다 (그림은 따로, 예: 순신 소용돌이 = 둥근 붓획 BrushArcFx, 12-18).
var no_art: bool = false
## 웅덩이 그림의 진하기와 마르는 빠르기 (1 = 고르게, 크면 처음에 짙고 빨리 옅어진다. 끝까지 옅게 남아 자리를 알린다).
var art_alpha: float = 0.8
var art_dry: float = 1.0
var art_share: float = 1.0  ## 겹치는 웅덩이의 그림 몫 (1 = 그대로, 작을수록 옅다. 판정과 상관없다)

var ticks: int = 0
var _gen := 0  # 생겨난 구역의 번호 (over)
var _age: float = 0.0
var _next: float = 0.0


## 지금 반경 (점점 넓어지면 그만큼).
func cur_radius() -> float:
	return lerpf(radius, radius_end, clampf(_age / maxf(duration, 0.001), 0.0, 1.0)) if radius_end > 0.0 else radius


## 웅덩이 그림의 진하기 (k = 남은 몫 1 → 0). 빨리 마르는 먹(art_dry > 1)도 아직 치는 동안은 바닥 진하기로 보이고 끝에서만 걷힌다.
func art_shade(k: float) -> float:
	if art_dry <= 1.0:
		return art_alpha * k
	return maxf(art_alpha * pow(k, art_dry), ART_FLOOR * minf(k / 0.12, 1.0))


## 지금 느려짐 배율.
func cur_slow() -> float:
	return lerpf(slow_factor, slow_end, clampf(_age / maxf(duration, 0.001), 0.0, 1.0)) if slow_end >= 0.0 else slow_factor
## 영웅이 남긴 머무는 영역 무리 (기술 counter_tags "linger"만, 노량 무쇠 무사 '소용돌이 밟기'가 읽는다).
const GROUP := &"hero_linger_zones"
const ART_FLOOR := 0.24


func _ready() -> void:
	if ctx and ctx.skill and "linger" in ctx.skill.counter_tags:
		add_to_group(GROUP)
	if ctx:
		_gen = CastLife.zone_of(ctx)


## 남은 타가 끝나야 하나: 영웅이 쓰러졌거나 구역을 넘겼다. 틱을 따로 도는 영역(_physics_process를 덮어쓴 것)도 맨 앞에서 본다.
func over() -> bool:
	return CastLife.over(ctx, _gen)


func _physics_process(delta: float) -> void:
	if ctx and over():  # 마무리(on_end) 없이 끝난다
		queue_free()
		return
	_age += delta
	_next -= delta
	if _next <= 0.0 and ctx:
		_next += interval
		ticks += 1
		if on_tick.is_valid():
			on_tick.call(ticks)
		var last := _age + interval > duration and not on_end.is_valid() and not quiet_end  # 다음 틱 전에 사라진다 = 마지막 타 (크게 한 번). 마무리(on_end)가 있으면 그쪽이 큰 한 번
		var sf := cur_slow()
		for en in ctx.enemies_in_radius(global_position, cur_radius()):
			if not en.health.is_alive():
				continue  # 죽어서 지워지기 전인 적은 끌지 않는다
			if sf < 1.0:
				en.slow(sf, interval + 0.1)
			if pull > 0.0:
				HeroCues.note_pull(en, ctx.skill)  # 끌어당기는 영역 (요동 돌격 기병)
				en.apply_knockback((global_position - en.global_position).normalized() * pull)
			if damage > 0:  # 피해 0 = 느려짐·끌기만 (사임당 그림 속 먹)
				ctx.tick_hit(en, damage, last)
	if _age >= duration:
		if on_end.is_valid():
			on_end.call(self)
			on_end = Callable()
		queue_free()
	queue_redraw()


func _draw() -> void:
	if no_art:
		return
	var k := clampf(1.0 - _age / maxf(duration, 0.001), 0.0, 1.0)
	var tex: Texture2D = art if art else Feedback.feel_data().pool_art
	if tex:  # 붓으로 그린 웅덩이가 천천히 돈다 (기술 색)
		var s := cur_radius() * 2.2
		draw_set_transform(Vector2.ZERO, _age * 0.8, Vector2.ONE)
		draw_texture_rect(tex, Rect2(-s * 0.5, -s * 0.5, s, s), false, Color(color, art_shade(k) * art_share))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	var spin := _age * 6.0
	for i in 3:
		var a := spin + i * TAU / 3.0
		InkPaint.arc(self, Vector2.ZERO, cur_radius() * (0.45 + 0.2 * i), a, a + PI * 0.9, 14.0 - 2.0 * i, Color(color, 0.6 * k))
