class_name SynergyStarLetters
extends SynergyCall
## 세종 짝패 '별이 된 글자' (32, 메인 12-26): 성좌진(charge)의 별자리가 다 이어지면 큰 글자 셋(ㅂ·ㅕ·ㄹ = 별)이 한 박자에 하나씩 땅에 찍히고,
## 떠올라 별이 되어 먹 선으로 이어진다 (StarLettersFx). 끝 글자가 가장 크고, 가장 센 적에게 찍힌다. 한 번에 한 적은 한 글자에만 맞는다.
## 별자리 둘레에 적이 없으면 안 나온다. 피해 = 정음진 글자 한 타 × hits[i] × call_mult. 성좌진·정음진 파일은 그대로 둔다.

@export_group("박자 (초)")
## 별자리가 다 이어진 뒤 끝마무리(큰 별·거듭 긋기·변형)가 지나고 이만큼 쉰 다음 첫 글자.
@export var rest: float = 0.1
## 글자 사이, 획이 다 모여 찍히기까지, 찍힌 뒤 머무름, 떠올라 별이 되기까지.
@export var beat: float = 0.32
@export var write: float = 0.22
@export var stay: float = 0.1
@export var rise: float = 0.24
## 찍히기 이만큼 전에 자리를 못박는다.
@export var lock_before: float = 0.1
## 별 둘 사이의 줄이 이어지는 시간, 다 이어진 뒤 별자리가 머무는 시간, 스러지는 시간.
@export var link: float = 0.12
@export var glow: float = 0.3
@export var fade: float = 0.25
@export_group("글자")
@export var word: String = "ㅂㅕㄹ"
## 글자마다 크기 (px, 맞는 지름과 같다)와 피해 (정음진 글자 한 타의 배).
@export var sizes: PackedFloat32Array = PackedFloat32Array([180, 180, 240])
@export var hits: PackedFloat32Array = PackedFloat32Array([5, 5, 10])
## 획의 반 굵기 (크기의 몫), 별이 되어 뜨는 높이 (px), 글자끼리 가장 가까운 거리 (px).
@export var thick: float = 0.075
@export var lift: float = 210.0
@export var apart: float = 200.0
## 적을 찾는 넓이 (성좌진의 별마다, px), 졸병이 밀리는 거리 (px), 글자마다 흔들림.
@export var near: float = 200.0
@export var push_px: float = 36.0
@export var shakes: PackedFloat32Array = PackedFloat32Array([0.2, 0.2, 0.5])
@export_group("별과 줄")
@export var star_px: float = 26.0
@export var ink_px: float = 14.0
@export var light_px: float = 7.0
@export_group("소리")
@export var stamp_sfx: Array[StringName] = [&"gugak_pyeon", &"gugak_pyeon", &"gugak_big"]
@export var pitches: PackedFloat32Array = PackedFloat32Array([0.9, 1.0, 1.0])


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var glyph := call_def(ctx) as JeongeumSkill
	if glyph == null or not ctx.skill is ConstellationSkill or float(ctx.player.get_meta(_key(), -INF)) > SynergyMark.now():
		return null
	return LettersRun.new(self, ctx, glyph)


## 별자리가 다 이어진 때부터 첫 글자까지 (초): 큰 별, 거듭 긋기, 고른 변형의 한 방이 지난 다음이라야 따로 보인다.
func wait_after(s: ConstellationSkill, stars: int) -> float:
	var f := StarFormData.get_default()
	if s.gather_ratio > 0.0:
		return f.wait + f.gather_late + f.gather_flow + f.gather_flash + rest
	if s.pop_ratio > 0.0:
		return f.wait + f.pop_swell + f.pop_flash + rest
	return maxf(s.fall_delay + s.core_delay, s.star_step * s.redraw_k * stars * s.redraws) + rest


## 글자가 찍힐 적·자리: 끝 자리 = 가장 센 적, 앞의 둘 = 거기서 apart 밖, 서로도 apart 밖의 적이 많은 자리 (모자라면 별자리의 별).
## 반환: 세계 자리들 (왼쪽 글자부터, 끝이 센 적). 적이 없으면 빈 것.
func seats(ctx: SkillContext, pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.is_empty():
		return out
	var foes: Array[Enemy] = []
	for p in pts:
		for en in ctx.enemies_in_radius(p, near):
			if not foes.has(en):
				foes.append(en)
	var top := StrongestFoe.of(StrongestFoe.fair(foes, pts[-1]))
	if top == null:
		return out
	var last := top.global_position
	var around := StrongestFoe.fair(foes, last)
	var packed := around.map(func(en: Enemy) -> Array: return [StrongestFoe.crowd(en, around), en.global_position])
	packed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var spots := packed.map(func(a: Array) -> Vector2: return a[1])
	var stars := Array(pts)
	stars.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(last) < b.distance_squared_to(last))
	spots.append_array(stars)
	for p: Vector2 in spots:
		if out.size() < word.length() - 1 and p.distance_to(last) >= apart and p.distance_to(last) <= StrongestFoe.PICK \
				and not Array(out).any(func(q: Vector2) -> bool: return q.distance_to(p) < apart):
			out.append(p)
	for side: float in [-1.0, 1.0]:  # 별도 적도 한데 몰렸으면 센 적의 양옆
		if out.size() < word.length() - 1:
			var p := last + Vector2(side * apart, -apart * 0.35)
			if not Array(out).any(func(q: Vector2) -> bool: return q.distance_to(p) < apart * 0.8):
				out.append(p)
	var by_x := Array(out)
	by_x.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	by_x.append(last)
	return PackedVector2Array(by_x)


## 성좌진의 진행을 지켜보다가 다 이어지면 글자를 부른다.
class LettersRun extends SkillRun:
	const PATIENCE := 1.0  ## 성좌진이 이만큼(초) 안에 안 나가면 그만둔다

	var eff: SynergyStarLetters
	var glyph: JeongeumSkill
	var ctx := SkillContext.new()  # 성좌진의 시전 상태와 나누지 않는다
	var chain: ConstellationSkill.StarChainRun
	var fx: StarLettersFx
	var _before: Array = []
	var _t := 0.0
	var _go := INF
	var _called := false

	func _init(p_eff: SynergyStarLetters, c: SkillContext, p_glyph: JeongeumSkill) -> void:
		eff = p_eff
		glyph = p_glyph
		ctx.player = c.player
		ctx.world = c.world
		ctx.fx = c.fx
		ctx.projectile_scene = c.projectile_scene
		ctx.enemy_source = c.enemy_source
		ctx.hit_stop_enabled = c.hit_stop_enabled
		ctx.skill = glyph
		_before = _chains()
		cancelled = true  # 성좌진의 발동 알림(소리·흔들림·점수)을 또 내지 않는다

	## 지금 긋고 있는 별자리들.
	func _chains() -> Array:
		var caster := ctx.player.get_node_or_null("SkillCaster") as SkillCaster
		return caster.runs.list.map(func(e: Array) -> SkillRun: return e[1]).filter(func(r: SkillRun) -> bool: return r is ConstellationSkill.StarChainRun) if caster else []

	func tick(delta: float) -> bool:
		if finished:
			return true
		if not is_instance_valid(ctx.player) or ctx.player.is_dead():
			return cancel()
		_t += delta
		if _called:  # 글자가 다 찍힐 때까지 쥐고 있다가 (구역을 넘으면 cancel이 지운다) 끝난다
			finished = not is_instance_valid(fx) or fx.struck >= fx.spots.size() or _t > _go + eff.write + eff.beat * eff.word.length() + 0.5
			return finished
		if chain == null:
			for r in _chains():
				if not _before.has(r):
					chain = r
			finished = chain == null and _t > PATIENCE
			return finished
		if chain.cancelled:
			return cancel()
		if _go == INF and (chain.next >= chain.pts.size() or chain.again > 0):
			_go = _t + eff.wait_after(chain.skill, chain.pts.size())
		if _t >= _go:
			_called = true
			_call()
		return finished

	func _call() -> void:
		if float(ctx.player.get_meta(eff._key(), -INF)) > SynergyMark.now():  # 기다리는 사이 다른 별자리가 불렀다
			return
		var spots := eff.seats(ctx, chain.pts)
		if spots.is_empty():
			return
		ctx.player.set_meta(eff._key(), SynergyMark.now() + eff.lock)
		if ctx.fx and eff.label != "":
			ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), eff.label, eff.color)
		fx = StarLettersFx.spawn(ctx, eff, spots, maxi(roundi(glyph.damage * eff.call_mult), 1))

	func cancel() -> bool:
		if is_instance_valid(fx):
			fx.queue_free()
		finished = true
		return true
