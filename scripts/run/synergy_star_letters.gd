class_name SynergyStarLetters
extends SynergyCall
## 세종 짝패 '별이 된 글자' (32, 메인 12-26): 성좌진(charge)의 별자리가 다 이어지면 큰 글자 셋이 한 박자에 하나씩 땅에 찍혀 '별' 한 글자로 모이고 (ㅂ·ㅕ 위, ㄹ 아래),
## 떠올라 별이 되어 먹 선으로 이어진다 (StarLettersFx). 끝 글자가 가장 크고, 가장 센 적에게 찍힌다. 한 번에 한 적은 한 글자에만 맞는다.
## 별자리 둘레에 적이 없으면 안 나온다. 피해 = 정음진 글자 한 타 × hits[i] × call_mult. 성좌진·정음진 파일은 그대로 둔다.

@export_group("박자 (초)")
## 별자리가 다 이어진 뒤 끝마무리(큰 별·거듭 긋기·변형)가 지나고 이만큼 쉰 다음 첫 글자.
@export var rest: float = 0.1
## 글자 사이, 획이 다 모여 찍히기까지, 셋이 다 찍혀 '별'로 머무름, 하나가 떠올라 별이 되기까지, 떠오르는 차례 사이.
@export var beat: float = 0.32
@export var write: float = 0.22
@export var stay: float = 0.28
@export var rise: float = 0.24
@export var rise_step: float = 0.1
## 짜임은 첫 글자가, 센 적의 글자는 그 글자가 찍히기 이만큼 전에 못박는다.
@export var lock_before: float = 0.1
## 별 둘 사이의 줄이 이어지는 시간, 다 이어진 뒤 별자리가 머무는 시간, 스러지는 시간.
@export var link: float = 0.12
@export var glow: float = 0.3
@export var fade: float = 0.25
@export_group("글자")
@export var word: String = "ㅂㅕㄹ"
## 글자마다 크기 (px, 맞는 지름과 같다)
@export var sizes: PackedFloat32Array = PackedFloat32Array([170, 170, 230])
## 글자마다 자리 (px, 서로의 사이만 쓴다): 한글 짜임 그대로라 셋이 '별'로 읽힌다. 다 합쳐 화면 반 너비(360) 안.
@export var layout: PackedVector2Array = PackedVector2Array([Vector2(-70, -140), Vector2(68, -140), Vector2(0, 0)])
## 첫 글자가 찍힌 뒤 센 적의 글자가 적을 따라 짜임에서 벗어나는 한도 (px).
@export var slack: float = 40.0
## 글자마다 피해 (정음진 글자 한 타의 배). 센 적은 늘 끝 값.
@export var hits: PackedFloat32Array = PackedFloat32Array([5, 5, 10])
## 획의 반 굵기 (크기의 몫), 그 밑에 까는 짙은 먹 테의 굵기 (획의 배: 누런 바닥에서도 글자가 읽히게), 별이 되어 뜨는 높이 (px).
@export var thick: float = 0.085
@export var rim: float = 1.55
@export var lift: float = 95.0
## 적을 찾는 넓이 (성좌진의 별마다, px), 졸병이 밀리는 거리 (px), 글자마다 흔들림.
@export var near: float = 200.0
@export var push_px: float = 36.0
@export var shakes: PackedFloat32Array = PackedFloat32Array([0.2, 0.2, 0.5])
@export_group("별과 줄")
@export var star_px: float = 26.0
@export var ink_px: float = 16.0
@export var light_px: float = 24.0
## 줄이 휘는 만큼 (길이의 몫): 곧으면 막대로 보인다.
@export var bow: float = 0.14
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


## 별자리 둘레에서 가장 센 적 (없으면 null).
func pick(ctx: SkillContext, pts: PackedVector2Array) -> Enemy:
	var foes: Array[Enemy] = []
	for p in pts:
		for en in ctx.enemies_in_radius(p, near):
			if not foes.has(en):
				foes.append(en)
	return StrongestFoe.of(StrongestFoe.fair(foes, pts[-1])) if not pts.is_empty() else null


## 센 적이 at에 있을 때 몇째 글자를 그 적에게 놓나: 끝 글자부터, 세 글자가 모두 보이는 화면(view) 안에 드는 것. 다 넘치면 가장 덜 넘치는 것.
## 화면 위쪽 적이면 윗글자가 그 적에게 가고 짜임은 아래로 놓인다.
func main_letter(at: Vector2, view: Rect2) -> int:
	var last := word.length() - 1
	if not view.has_area():
		return last
	var best := last
	var least := INF
	for m in range(last, -1, -1):
		var over := 0.0
		for i in word.length():
			var p := at + layout[i] - layout[m]
			var r := Vector2.ONE * sizes[i] * 0.4
			over += (view.position - (p - r)).max(Vector2.ZERO).length() + ((p + r) - view.end).max(Vector2.ZERO).length()
		if over < least - 0.5:
			least = over
			best = m
	return best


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
		ctx.set_meta(EnemyFling.META_CAST, true)  # 졸병은 반 걸음만 밀린다 (멀리 날아가지 않게)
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
		var foe := eff.pick(ctx, chain.pts)
		if foe == null:
			return
		ctx.player.set_meta(eff._key(), SynergyMark.now() + eff.lock)
		if ctx.fx and eff.label != "":
			ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), eff.label, eff.color)
		fx = StarLettersFx.spawn(ctx, eff, foe, maxi(roundi(glyph.damage * eff.call_mult), 1))

	func cancel() -> bool:
		if is_instance_valid(fx):
			fx.queue_free()
		finished = true
		return true
