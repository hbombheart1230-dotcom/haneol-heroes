class_name SynergyNoonStar
extends SynergyCall
## 세종 짝패 '정오의 별' (32, 메인 12-26): 해시계(counter)를 쓰면 바늘이 '오' 눈금에 서는 순간, 판 안의 가장 센 적 하나에게 0장의 size배 유성(dash) 하나가 떨어진다 (NoonStarFx).
## 그때 판에 적이 없으면 뒤따르는 바늘이 정오에 설 때마다 다시 보고 (40: 바늘 여럿이 한 바퀴를 함께 돈다), 떨어진 뒤 lock초는 다시 안 부른다. 유성의 쉬는 시간과 따로 (캐스터를 거치지 않는다).
## 해시계·유성 파일은 그대로 둔다: 해시계의 자리와 바늘은 발동 직전 같은 셈으로 읽는다.

const NOON := 6  ## 십이지 '오'의 눈금 (자 = 0): 한 바퀴의 절반

@export_group("그림 (NoonStarFx)")
## 빛이 판을 떠나 하늘로 휘어 솟는 시간, 유성이 떨어지는 시간 (초).
@export var rise_time: float = 0.14
@export var fall_time: float = 0.22
## 닿기 이만큼 전에 자리를 못박는다 (초), 꼬리가 끌리는 시간 (초).
@export var lock_before: float = 0.1
@export var trail_time: float = 0.09
## 유성이 떨어지기 시작하는 하늘 (맞을 자리 기준 px, 바로 위), 빛줄기와 별 꼬리의 굵기 (px).
@export var sky: Vector2 = Vector2(0, -300)
@export var light_px: float = 22.0
## 별이 솟는 획의 끝에서 맺히는 시간 (초, 떨어지기 전).
@export var bud_time: float = 0.06
## 갈라져 떨어지는 작은 별 수 (첫 별이 센 적에게), 하나씩 어긋나는 시간 (초, 첫 별이 마지막), 둘레에 앉는 자리 (맞는 넓이의 몫), 둘레 별의 크기 (첫 별의 몫).
@export var stars: int = 3
@export var star_late: float = 0.015
@export var star_spread: float = 0.62
@export var star_small: float = 0.55
## 떨어진 별이 땅에 박혀 남는 시간 (초).
@export var star_stay: float = 0.24
## 첫 별 (33, 센 적을 치는 별): 별 그림의 크기 (배), 내리꽂히는 금빛 붓 획의 반 굵기 (px)와 길이 (sky의 몫), 닿은 자리에 꽂히는 붓 별의 빛살 (px: 옆, 위, 아래; 커진 채 높이까지 더해 맞는 넓이 안)과 밑동의 반 굵기, 털 수, 처음 크기 (배), 걷히는 시간 (초), 그 별의 높이 (발에서 px).
@export var lead_big: float = 1.7
@export var lead_px: float = 30.0
@export var lead_long: float = 0.75
@export var lead_ray: Vector3 = Vector3(90, 118, 70)
@export var lead_ray_px: float = 18.0
@export var lead_hairs: float = 5.0
@export var lead_pop: float = 1.2
@export var lead_time: float = 0.22
@export var lead_lift: float = 40.0
## 떨어지는 동안의 별 크기 (lead_big의 몫): 작게 떨어지다 닿는 순간 큰 별이 핀다 (39).
@export var lead_fall: float = 1.0
@export_group("떨어지는 순간 (메인 12-26 '아, 이거')")
## 0장 유성보다 이만큼 크게: 터짐·맞는 넓이 함께.
@export var size: float = 1.4
## 적의 발밑에서 옆으로 퍼지는 흙과 먹 (BossHitFx, 적 아래 층).
@export var land_hit: BossHitData
## 맞은 센 적이 젖혀지는 크기 (여느 타의 배, 그림만), 둘레 졸병이 밀리는 거리 (px, 반 걸음).
@export var reel: float = 1.8
@export var push_px: float = 36.0
## 별이 떨어지는 동안 바늘이 그 둘레 (맞는 넓이의 배)를 지나면 타격 그림을 내지 않는다 (피해·숫자는 그대로), 닿은 뒤 이만큼 더 (초).
@export var hush_reach: float = 1.0
@export var hush_after: float = 0.2
@export_group("소리")
@export var rise_sfx: StringName = &"mat_brush"
@export var rise_db: float = 2.0
@export var rise_pitch: float = 0.8
@export var land_sfx: StringName = &"gugak_jing"
@export var land_db: float = 6.0


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var star := call_def(ctx) as MeteorSkill
	var dial := (ctx.skill if ctx else null) as SundialSkill
	if star == null or dial == null or float(ctx.player.get_meta(_key(), -INF)) > SynergyMark.now():
		return null
	return NoonRun.new(self, ctx, dial, plain(star, call_mult, size))


const PLAIN_BEATS := 3  ## 0장 유성의 타수: '거듭 별' 패는 타수와 총 피해를 같은 배로 키운다 → 0장의 총 피해로 되돌린다


## 패 없는 유성 하나 (0장의 그림과 피해, 크기 × k, 한 번에 치는 한 방), 피해 × mult. 소리는 NoonStarFx가 낸다.
static func plain(s: MeteorSkill, mult: float, k: float = 1.0) -> MeteorSkill:
	var c := s.duplicate() as MeteorSkill
	c.vfx_level = 0
	c.radius_base *= k
	c.radius = c.radius_base
	c.fall_size *= k
	c.hit_vfx_once = true  # 먹 튀김은 가장 센 적에게만 (NoonStarFx._land: 졸병 열둘이 한 틀에 맞으면 그리기가 40 늘었다)
	c.vfx_hit = null  # 맞은 적마다의 금빛 부채는 바늘 타격과 같은 그림이라 발밑의 터짐을 덮었다
	c.impact_sfx = &""
	c.impact_sfx_early = &""
	c.damage = roundi(float(s.damage) * PLAIN_BEATS / maxi(s.beats, 1))
	c.beats = 1  # 여진 없이 한 번에 쾅: 짝패의 한 방이 바늘의 잔 타격과 갈린다 (숫자·튐도 셋에서 하나로)
	c.extra_stars = 0
	c.orbit_stars = 0
	c.rain_ratio = 0.0
	c.dive_ratio = 0.0
	return TapCombo.scaled_def(c, mult) as MeteorSkill


## 판(center, r) 안의 가장 센 적. 화면 밖과 340 밖은 안 고른다.
static func pick(ctx: SkillContext, center: Vector2, r: float) -> Enemy:
	return StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(center, r), center))


## 정오를 기다린다: 첫 바늘이 '오'에 서는 때부터 바늘마다 한 번씩 보고, 적이 있으면 그 하나만.
class NoonRun extends SkillRun:
	var eff: SynergyNoonStar
	var star: MeteorSkill
	var ctx := SkillContext.new()  # 해시계의 시전 상태와 나누지 않는다
	var center: Vector2
	var radius: float
	var sweep: float
	var hands: int
	var fx: NoonStarFx
	var dial_ctx: SkillContext  # 바늘이 치는 시전 (그림만 잠깐 재운다)
	var loud: SkillDef
	var quiet: SkillDef
	var start: float  # 바늘이 떠난 각, 도는 쪽
	var way: float
	var _aim := Vector2.ZERO
	var _t := 0.0
	var _looks := 0
	var foe_found := false
	var _until := INF
	var _since := 0.0  # 별이 떠난 뒤

	func _init(p_eff: SynergyNoonStar, c: SkillContext, dial: SundialSkill, p_star: MeteorSkill) -> void:
		eff = p_eff
		star = p_star
		dial_ctx = c
		loud = dial
		ctx.player = c.player
		ctx.world = c.world
		ctx.fx = c.fx
		ctx.projectile_scene = c.projectile_scene
		ctx.enemy_source = c.enemy_source
		ctx.hit_stop_enabled = c.hit_stop_enabled
		ctx.skill = star
		ctx.set_meta(EnemyFling.META_CAST, true)  # 졸병이 멀리 날아가지 않는다: 반 걸음만 밀려 판 위에 남는다
		center = SkillAim.point(c, true) if SkillAim.enabled(c) else c.player.global_position
		radius = dial.radius
		hands = dial.hands()
		var v := dial.vfx_impact
		sweep = v.piece_sweep if v else 0.9
		var facing := c.player.facing.angle() if c.player.facing.length_squared() > 0.0001 else -PI * 0.5
		fx = NoonStarFx.new()
		fx.ctx = ctx
		fx.star = star
		fx.eff = eff
		fx.center = center
		fx.plate = radius
		fx.reach = radius * dial.zodiac_reach
		start = facing
		way = v.piece_dir if v else 1.0
		fx.start = start
		fx.way = way
		fx.sweep = sweep
		ctx.add_to_world(fx, Vector2.ZERO)
		cancelled = true  # 해시계의 발동 알림(소리·흔들림·점수)을 또 내지 않는다

	func tick(delta: float) -> bool:
		if finished:
			return true
		if not is_instance_valid(ctx.player) or ctx.player.is_dead():
			_fade()
			_wake()
			finished = true
			return true
		_t += delta
		if foe_found:
			return _hush(delta)
		if _t < noon_at(_looks):
			return false
		_looks += 1
		var free := float(ctx.player.get_meta(eff._key(), -INF)) <= SynergyMark.now()  # 기다리는 사이 다른 해시계가 불렀으면 이번 정오는 거른다
		var foe := SynergyNoonStar.pick(ctx, center, radius) if free else null
		if foe:
			ctx.player.set_meta(eff._key(), SynergyMark.now() + eff.lock)
			if ctx.fx and eff.label != "":
				ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), eff.label, eff.color)
			if is_instance_valid(fx):
				fx.launch(foe)
			foe_found = true
			return false
		if noon_at(_looks) >= sweep:
			_fade()
			finished = true
		elif is_instance_valid(fx):
			fx.start -= way * TAU / hands  # 빛은 다음에 정오에 설 바늘로 옮겨 탄다: 늘 그 바늘에서 떠난다
		return finished

	## i번째로 보는 때 (초): 첫 바늘이 반 바퀴를 돈 때, 그 뒤로는 다음 바늘이 그 자리에 설 때마다.
	func noon_at(i: int) -> float:
		return sweep * (float(NOON) / 12.0 + float(i) / hands)

	## 별이 떨어지는 동안과 닿은 직후: 바늘이 떨어질 자리 둘레를 지나는 틀에는 타격 그림(금빛 부채·글자) 없는 해시계로 친다.
	func _hush(delta: float) -> bool:
		if is_instance_valid(fx) and not fx.landed:
			_since += delta
			if _since > eff.rise_time + eff.fall_time + 0.5:  # 그림이 안 돌아가는 곳(손으로 굴리는 시뮬)에서도 끝난다
				_fade()
				_wake()
				finished = true
				return true
			if fx._t < fx.drop_at():
				return false
			_aim = fx.aim
			_until = _t + eff.hush_after
		if _t >= _until or _until == INF:
			_wake()
			finished = true
			return true
		var near := false
		for k in hands:
			var tip := center + Vector2.from_angle(start + way * TAU * _t / sweep + TAU * k / hands) * radius
			near = near or Geometry2D.get_closest_point_to_segment(_aim, center, tip).distance_to(_aim) <= star.radius * eff.hush_reach
		if near and quiet == null:
			quiet = loud.duplicate() as SkillDef
			quiet.vfx_hit = null
			quiet.hit_style = 6  # 줄기 없음 (SkillDef.hit_style "none")
		dial_ctx.skill = quiet if near else loud
		return false

	func _wake() -> void:
		dial_ctx.skill = loud

	func _fade() -> void:
		if is_instance_valid(fx):
			fx.fade_out()

	func cancel() -> bool:
		_fade()
		_wake()
		finished = true
		return true
