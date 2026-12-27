class_name ConquerorSealFx
extends Node2D
## 정복자의 옥새 (사용자 12-27 "옥쇄도 좀 너무 늦게 나오고"): 첫 쿵에 바로 찍히고, 뒤의 쿵과 쾅에는 같은 옥새가 그 자리에서 더 깊이 눌린다.
## 새로 찍는 것은 쓸 때마다 한 번. 그림·색은 gw_seal 그대로 (금테·붉은 속), 바로 선 한 장, 돌지 않는다.
## 그리기 하나, 갈라진 땅 위·몸 아래 층 (SkillArtLayer). 깊은 옥새(DeepSealFx)와 같은 셰이더로 땅에 눌린다. 그림뿐, 판정·피해는 ConquerorSkill.

const PRESS := 0.05   ## 한 번 눌리는 시간 (초)
const DROP := 0.06    ## 첫 쿵: 이만큼 (초) 걸려 1.18배에서 제 크기로 내려앉고, 닿는 순간 먼지와 금이 퍼진다 (SealSlamFx)
const FIRST := 0.486  ## 셰이더의 press가 이 값이면 1.18배이고 그림은 처음부터 다 보인다
const TAP := 5.0      ## 첫 쿵 뒤의 깊이 (px). 뒤의 쿵들은 여기서 DEEP까지를 고르게 나눈다 (많이를 모으면 쿵이 여섯)
const DEEP := 17.0
const BOOM := 24.0    ## 마지막 쾅은 한 번에 여기까지
const GLOW := 0.45    ## 쿵마다의 금빛 (쾅은 1)
const DIM := 0.2      ## 금빛이 식는 시간
const STAY := 0.65    ## 마지막으로 눌린 뒤 버티는 시간
const FADE := 0.35
const SQUARE := 0.7   ## 그림에서 옥새 네모의 몫 (둘레 번개 금은 뺀다)
const SIZE := [1.0, 1.12, 1.24, 1.36, 1.4]  ## 넓게 장 수마다 (32의 크기 그대로, 하나와 둘이 같던 것만 고름)
const AHEAD := 0.47   ## 가운데가 영웅의 발보다 화면 아래로 나온 몫: 0.34는 王의 윗획이 몸에 가려 土로 읽혔다

var center := Vector2.ZERO  # 내리찍은 자리
var size := 180.0
var presses := 0
var _depth := 0.0
var _from := 0.0
var _to := 0.0
var _glow := 0.0
var _t := 0.0      # 마지막으로 눌린 뒤
var _born := 0.0   # 찍힌 뒤
var _slam: SealSlamFx
var _hit := false  # 땅에 닿았다
var _tex: Texture2D
var _mat: ShaderMaterial


## k 0 = 첫 쿵 → 1 = 쾅. 첫 쿵은 새로 찍고 (앞 옥새는 걷는다), 뒤의 쿵은 그 옥새를 더 누른다.
static func stamp(ctx: SkillContext, d: SkillVfxData, center: Vector2, k: float, level: int) -> ConquerorSealFx:
	if d == null or d.decal == null or ctx.fx == null or ctx.player == null or not ctx.player.is_inside_tree() or Feedback.instance == null:
		return null
	var live := find(ctx, center)
	if live == null or k <= 0.0:
		var others := _all(ctx)
		if k > 0.0 and not others.is_empty():
			return null  # 그 사이 다른 자리에 새로 썼다: 앞 기술의 남은 쿵이 옥새를 도로 옮기지 않는다
		for old in others:
			old.queue_free()
		live = ConquerorSealFx.new()
		live.center = center
		live.size = size_at(d, level)
		live._tex = d.decal
		ctx.add_to_world(live, center + Vector2(0.0, live.size * AHEAD))
	live.press(k)
	return live


## 네모 한 변 (px, 순수): 넓게 장마다 커진다, 0장이 가장 작다.
static func size_at(d: SkillVfxData, level: int) -> float:
	return d.decal_size * SQUARE * SIZE[mini(SkillGrowthData.get_default().wide_cards(level), SIZE.size() - 1)]


static func _all(ctx: SkillContext) -> Array[ConquerorSealFx]:
	var out: Array[ConquerorSealFx] = []
	for c in (ctx.world if ctx.world else ctx.player.get_parent()).get_children():
		if c is ConquerorSealFx and not c.is_queued_for_deletion():
			out.append(c)
	return out


## 이 자리에 아직 남은 옥새 (없으면 null).
static func find(ctx: SkillContext, at: Vector2) -> ConquerorSealFx:
	for s in _all(ctx):
		if s.center.is_equal_approx(at):
			return s
	return null


## 이 쿵 뒤의 깊이 (순수). k 0 = 첫 쿵 → 1 = 쾅.
static func depth_at(k: float) -> float:
	return BOOM if k >= 1.0 else lerpf(TAP, DEEP, clampf(k, 0.0, 1.0))


func press(k: float) -> void:
	presses += 1
	_from = _depth
	_to = maxf(_depth, depth_at(k))
	_glow = 1.0 if k >= 1.0 else GLOW
	_t = 0.0
	if _mat == null:
		_dress()
	_show()


func _dress() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = DeepSealFx.SHADER
	_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	_mat.set_shader_parameter("half_px", Vector2.ONE * size * 0.5)
	_mat.set_shader_parameter("seed", VfxRng.f())
	material = _mat
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_born += delta
	if not _hit and _born >= DROP:
		_hit = true
		_slam = SealSlamFx.spawn(self, size)
	if _t >= STAY + FADE:
		queue_free()
		return
	_show()


func _show() -> void:
	var k := clampf(_t / PRESS, 0.0, 1.0)
	_depth = lerpf(_from, _to, k * k)
	_mat.set_shader_parameter("depth", _depth)
	_mat.set_shader_parameter("press", lerpf(FIRST, 1.0, pow(clampf(_born / DROP, 0.0, 1.0), 2.0)))
	_mat.set_shader_parameter("glow", _glow * (1.0 - clampf((_t - PRESS) / DIM, 0.0, 1.0)))
	_mat.set_shader_parameter("fade", clampf((_t - STAY) / FADE, 0.0, 1.0))


func _draw() -> void:
	var half := (Vector2.ONE * size * 0.5 + Vector2.ONE * DeepSealFx.EDGE) * 1.35
	draw_texture_rect(_tex, Rect2(-half, half * 2.0), false)
