class_name SynergyStarLetters
extends SynergyCall
## 세종 짝패 '별이 된 글자' (32, 메인 12-26): 성좌진(charge)의 별자리가 다 이어지면 자모 셋이 한 박자에 하나씩 적을 찍고 (ㅂ·ㅕ = 떼가 많은 자리, ㄹ = 가장 센 적),
## 저마다 하늘(센 적의 머리 위 빈 곳)로 떠올라 '별' 한 글자로 모였다가, 획이 풀려 별 셋이 되고, 그 셋을 이은 먹 줄이 떼를 한 번 더 친다 (StarLettersFx).
## 완성의 '거듭 긋기'는 이 줄이 대신한다 (짝을 고른 시전에서만). 별자리 둘레에 적이 없으면 안 나온다.
## 피해 = 정음진 글자 한 타 × (hits[i], line_hit) × call_mult. 자모는 한 적에 하나만. 성좌진·정음진 파일은 그대로 둔다.

@export_group("박자 (초)")
## 별자리가 다 이어진 뒤 큰 별(또는 고른 변형의 한 방)이 지나고 이만큼 뒤에 첫 자모가 찍힌다.
@export var rest: float = 0.12
## 자모 사이, 획이 다 모여 찍히기까지, 찍힌 뒤 몸 위에 있는 시간, 하늘까지, 셋이 다 모여 '별'로 머무름, 풀려 별이 되어 제자리로 가기까지.
@export var beat: float = 0.24
@export var write: float = 0.22
@export var press: float = 0.05
@export var rise: float = 0.2
## 머무는 끝에 획이 한 점으로 모여 큰 별 하나가 되는 시간 (초, stay 안에서), 그 별의 크기 (px).
@export var merge: float = 0.15
@export var core_px: float = 80.0
@export var stay: float = 0.3
@export var part: float = 0.2
## ㄹ과 별의 자리는 찍히기·닿기 이만큼 전에 못박는다.
@export var lock_before: float = 0.1
## 별 둘 사이의 줄이 이어지는 시간, 다 이어진 뒤 머무는 시간, 스러지는 시간.
@export var link: float = 0.12
@export var glow: float = 0.42
@export var fade: float = 0.25
@export_group("글자")
@export var word: String = "ㅂㅕㄹ"
## 자모마다 크기 (px, 맞는 지름과 같다).
@export var sizes: PackedFloat32Array = PackedFloat32Array([170, 170, 230])
## 하늘에 모일 때 자모의 자리 (한글 짜임, ㄹ 기준 px)와 크기 (sizes의 몫). 짜임도 같은 몫으로 준다.
@export var layout: PackedVector2Array = PackedVector2Array([Vector2(-70, -140), Vector2(68, -140), Vector2(0, 0)])
@export var sky_scale: float = 0.74
## 하늘에 모인 글자의 밝기 (0 = 금빛, 1 = 흰빛): 누런 바닥에서도 '별'이 읽히게.
@export var sky_heat: float = 0.55
## 머리와 글자 사이, 화면 위에서 비우는 폭 (체력 줄·시간), 화면 옆에서 비우는 폭 (px).
@export var sky_gap: float = 16.0
@export var sky_top: float = 160.0
@export var sky_side: float = 24.0
## 자모마다 피해와 별을 이은 줄의 피해 (정음진 글자 한 타의 배). 대장·중장은 줄 피해를 line_boss 몫만.
@export var hits: PackedFloat32Array = PackedFloat32Array([9, 9, 10])
@export var line_hit: float = 15.0
@export var line_boss: float = 0.12
## 획의 반 굵기 (크기의 몫), 그 밑에 까는 짙은 먹 테의 굵기 (획의 배: 누런 바닥에서도 글자가 읽히게).
@export var thick: float = 0.085
@export var rim: float = 1.55
## 적을 찾는 넓이 (성좌진의 별마다, px), 자모끼리·별끼리 가장 가까운 거리 (px), 졸병이 밀리는 거리 (px), 자모마다 흔들림.
@export var near: float = 200.0
@export var apart: float = 170.0
@export var push_px: float = 36.0
@export var shakes: PackedFloat32Array = PackedFloat32Array([0.2, 0.2, 0.5])
@export_group("별과 줄")
@export var star_px: float = 26.0
## 내려앉은 별의 붓 빛살 길이 (px, 가로·세로; 줄이 맞는 폭 + 졸병 몸 안)와 반 굵기.
@export var ray: Vector2 = Vector2(50, 66)
@export var ray_px: float = 16.0
## 별이 앉는 높이 (발에서 px), 줄에서 이만큼 안의 적이 맞는다 (px, 몸은 따로).
@export var star_lift: float = 30.0
## 영웅에서 이만큼 안에는 별이 앉지 않는다 (줄이 영웅을 덮지 않게, px).
@export var star_clear: float = 100.0
@export var line_reach: float = 56.0
@export_group("소리")
## 둔하게 눌러 찍는 소리만 (맑은 음의 gugak_pyeon은 오락실 소리로 들린다, 12-26). db = 원래 크기에 더함.
@export var stamp_sfx: Array[StringName] = [&"mat_brush", &"mat_brush", &"card_seal"]
@export var pitches: PackedFloat32Array = PackedFloat32Array([0.8, 0.74, 0.7])
@export var stamp_db: PackedFloat32Array = PackedFloat32Array([4.0, 4.0, 0.0])
## '별'이 하늘에 모인 때.
@export var word_sfx: StringName = &"skill_drum"
@export var word_pitch: float = 0.7
@export var word_db: float = 2.0
@export var line_sfx: StringName = &"mat_ink"
@export var line_pitch: float = 0.7


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var glyph := call_def(ctx) as JeongeumSkill
	if glyph == null or not ctx.skill is ConstellationSkill or float(ctx.player.get_meta(_key(), -INF)) > SynergyMark.now():
		return null
	return LettersRun.new(self, ctx, glyph)


## 별자리가 다 이어진 때부터 글자가 써지기 시작할 때까지 (초): 큰 별이나 고른 변형의 한 방 바로 다음에 첫 자모가 찍힌다.
func wait_after(s: ConstellationSkill) -> float:
	var f := StarFormData.get_default()
	var last := s.fall_delay + s.core_delay
	if s.gather_ratio > 0.0:
		last = f.wait + f.gather_late + f.gather_flow + f.gather_flash
	elif s.pop_ratio > 0.0:
		last = f.wait + f.pop_swell + f.pop_flash
	return maxf(last + rest - write, 0.0)


## 별자리 둘레의 적들 (화면 안, 마지막 별에서 PICK 안).
func around(ctx: SkillContext, pts: PackedVector2Array) -> Array[Enemy]:
	var foes: Array[Enemy] = []
	for p in pts:
		for en in ctx.enemies_in_radius(p, near):
			if not foes.has(en):
				foes.append(en)
	return StrongestFoe.fair(foes, pts[-1]) if not pts.is_empty() else foes


## 자모가 찍힐 자리 (늘 셋): 끝 = 센 적(last), 앞의 둘 = 거기서도 서로도 apart 밖의 가장 빽빽한 자리 (모자라면 한글 짜임 자리, 둘레), 왼쪽부터.
func seats(foes: Array[Enemy], last: Vector2, view: Rect2, home: Vector2) -> PackedVector2Array:
	var packed := foes.map(func(en: Enemy) -> Array: return [StrongestFoe.crowd(en, foes), en.global_position])
	packed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var spots := PackedVector2Array(packed.map(func(a: Array) -> Vector2: return a[1]).filter(func(p: Vector2) -> bool: return p.distance_to(last) <= StrongestFoe.PICK))
	for i in word.length() - 1:
		spots.append(last + layout[i] * 1.3)
	spots.append_array(ring(last))
	spots.append_array(ring(home))
	var out := Array(fill(PackedVector2Array([last]), spots, func(p: Vector2) -> bool: return p.distance_to(home) <= StrongestFoe.PICK and (not view.has_area() or view.has_point(p)))).slice(1)
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	out.append(last)
	return PackedVector2Array(out)


## 둘레의 빈 자리들 (가까운 고리부터, 위쪽부터).
func ring(at: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for r: float in [1.2, 1.65]:
		for i in 12:
			out.append(at + Vector2.UP.rotated(TAU * i / 12.0) * apart * r)
	return out


## picked에 more를 차례로 보태 글자 수만큼 채운다: 서로 apart 밖이고 ok인 자리, 그래도 모자라면 ok가 아닌 자리도.
func fill(picked: PackedVector2Array, more: PackedVector2Array, ok: Callable) -> PackedVector2Array:
	var out := picked.duplicate()
	for loose: bool in [false, true]:
		for p in more:
			if out.size() < word.length() and (loose or ok.call(p)) and Array(out).all(func(q: Vector2) -> bool: return q.distance_to(p) >= apart):
				out.append(p)
	return out


## 하늘에 모인 글자의 자리 (ㄹ의 가운데): 센 적의 머리(head) 위. 화면(view) 위쪽 줄을 가릴 만큼 높으면 그 아래로 내리고, 몸을 덮게 되면 넓은 쪽 옆으로 비킨다.
func sky(head: Vector2, half_body: float, view: Rect2) -> Vector2:
	var box := sky_box()
	var at := Vector2(head.x - box.get_center().x, head.y - sky_gap - box.end.y)
	if not view.has_area():
		return at
	var top := view.position.y + sky_top - box.position.y
	if at.y < top:
		at.y = top
		var right := head.x < view.get_center().x
		at.x = head.x + half_body + sky_gap - box.position.x if right else head.x - half_body - sky_gap - box.end.x
	at.x = clampf(at.x, view.position.x + sky_side - box.position.x, view.end.x - sky_side - box.end.x)
	return at


## 모인 글자가 차지하는 네모 (ㄹ의 가운데 기준).
func sky_box() -> Rect2:
	var box := Rect2(layout[0] * sky_scale, Vector2.ZERO)
	for i in word.length():
		var r := Vector2.ONE * sizes[i] * 0.42 * sky_scale
		box = box.merge(Rect2(layout[i] * sky_scale - r, r * 2.0))
	return box


## 성좌진의 진행을 지켜보다가 다 이어지면 글자를 부른다.
class LettersRun extends SkillRun:
	const PATIENCE := 1.0  ## 성좌진이 이만큼(초) 안에 안 나가면 그만둔다

	const CALM := 0.15  ## 성좌진의 먹금이 옅어지는 초

	var eff: SynergyStarLetters
	var glyph: JeongeumSkill
	var ctx := SkillContext.new()  # 성좌진의 시전 상태와 나누지 않는다
	var chain: ConstellationSkill.StarChainRun
	var fx: StarLettersFx
	var _before: Array = []
	var _t := 0.0
	var _go := INF
	var _called := false
	var _own: ConstellationSkill  ## 거듭 긋기를 빼기 전의 성좌진

	func _init(p_eff: SynergyStarLetters, c: SkillContext, p_glyph: JeongeumSkill) -> void:
		eff = p_eff
		glyph = p_glyph
		ctx.player = c.player
		ctx.world = c.world
		ctx.fx = c.fx
		ctx.projectile_scene = c.projectile_scene
		ctx.enemy_source = c.enemy_source
		ctx.hit_stop_enabled = c.hit_stop_enabled
		ctx.skill = glyph.duplicate() as SkillDef
		ctx.skill.soldier_fill = PackedFloat32Array()  # 졸병 채움은 좁아진 고리의 몫이다: 짝패의 글자는 좁아지지 않았다
		ctx.set_meta(EnemyFling.META_CAST, true)  # 졸병은 반 걸음만 밀린다 (멀리 날아가지 않게)
		_before = _chains()
		cancelled = true  # 성좌진의 발동 알림(소리·흔들림·점수)을 또 내지 않는다

	## 마지막 자모가 찍히는 때 (_go부터 초).
	func _stamped() -> float:
		return eff.write + eff.beat * (eff.word.length() - 1)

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
		if chain and chain.hold and _t > _go - CALM:  # 글자가 찍히는 동안 검은 금은 가늘게, 마지막 자모가 찍힌 뒤 빠르게 걷힌다 (밝은 바닥에서 글자를 덮었다)
			chain.hold.calm(clampf((_t - _go) / CALM + 1.0, 0.0, 1.0), clampf((_t - _go - _stamped()) / CALM, 0.0, 1.0))
		if _called:  # 별 셋의 줄이 다 이어질 때까지 쥐고 있다가 (구역을 넘으면 cancel이 지운다) 끝난다
			finished = not is_instance_valid(fx) or fx.linked >= fx.spots.size() - 1 or _t > _go + fx.over_at() + 0.5
			return finished
		if chain == null:
			for r in _chains():
				if not _before.has(r):
					chain = r
					_take_redraw()
			finished = chain == null and _t > PATIENCE
			return finished
		if chain.cancelled:
			return cancel()
		if _go == INF and chain.next >= chain.pts.size():
			if _own and _foe() == null:  # 칠 적이 없다: 거듭 긋기가 제때 나온다
				return _miss()
			_go = _t + eff.wait_after(chain.skill)
		if _t >= _go:
			_called = true
			_call()
		return finished

	## 완성의 거듭 긋기를 이 시전에서만 맡아 둔다 (기술 자료는 그대로): 별이 된 글자의 줄이 대신 긋는다. 글자가 안 나오면 돌려준다 (_miss).
	func _take_redraw() -> void:
		if chain.skill.redraws > 0 and not StarForms.picked(chain.skill):
			_own = chain.skill
			chain.skill = chain.skill.duplicate() as ConstellationSkill
			chain.skill.redraws = 0

	## 지금 글자가 칠 적 (없거나, 기다리는 사이 다른 별자리가 글자를 불렀으면 null).
	func _foe() -> Enemy:
		return null if float(ctx.player.get_meta(eff._key(), -INF)) > SynergyMark.now() else StrongestFoe.of(eff.around(ctx, chain.pts))

	## 글자가 안 나온다: 맡아 둔 거듭 긋기를 돌려주고 끝난다 (짝패를 골라서 약해지지 않게).
	func _miss() -> bool:
		if _own:
			chain.skill = _own
			chain.wait = maxf(chain.wait, 0.0)  # 기다리는 사이 밀린 줄이 한 틱에 몰려 나오지 않게
		if chain and chain.hold:
			chain.hold.calm(0.0)  # 옅어지던 검은 금도 성좌진 그대로
		finished = true
		return true

	func _call() -> void:
		var foe := _foe()
		if foe == null:
			_miss()
			return
		var foes := eff.around(ctx, chain.pts)
		ctx.player.set_meta(eff._key(), SynergyMark.now() + eff.lock)
		if ctx.fx and eff.label != "":
			ctx.fx.add_label(ctx.player.global_position - Vector2(0, 120), eff.label, eff.color)
		fx = StarLettersFx.spawn(ctx, eff, foe, foes, maxi(roundi(glyph.damage * eff.call_mult), 1), chain.pts[-1])

	func cancel() -> bool:
		if is_instance_valid(fx):
			fx.queue_free()
		finished = true
		return true
