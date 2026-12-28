class_name ConquerorSealFx
extends Node2D
## 정복자의 옥새 (사용자 12-27 "너무 늦게 나오고" → "너무 그냥 짜잔하고 나오는거 같은 느낌"): 판이 나타나는 게 아니라 내려침이 땅에 王을 눌러 새긴다.
## 창이 땅에 닿는 칸에 어두운 음각이 파이고, 쿵마다 깊어지며 금빛이 가운데에서 바깥으로 차고, 쾅에 다 차 번쩍인 뒤 식어 자국만 남는다.
## 쓸 때마다 하나. 그림은 gw_seal 그대로 (밝기 문턱으로 획만 뽑는다, gw_seal_carve). 그리기 하나, 갈라진 땅 위·몸 아래 층 (SkillArtLayer). 그림뿐, 판정·피해는 ConquerorSkill.

const SHADER := preload("res://shaders/gw_seal_carve.gdshader")
const CONTACT := 0.05  ## 쓴 뒤 창이 땅에 닿는 때 (초): 그 앞에는 아무것도 없다. 땅이 갈라지기 시작하는 칸과 같다
const PRESS := 0.05   ## 한 번 눌리는 시간 (초)
const TAP := 5.0      ## 첫 쿵 뒤의 깊이 (px). 뒤의 쿵들은 여기서 DEEP까지를 고르게 나눈다 (많이를 모으면 쿵이 여섯)
const DEEP := 17.0
const BOOM := 24.0    ## 마지막 쾅은 한 번에 여기까지
const DEEPEST := 40.0  ## 깊은 옥새: 쾅 뒤에 한 번 더 꺼진 깊이
const RICH := 0.16     ## 그때 더 진한 금이 가운데에서 다시 차는 시간
const RUN := 0.11     ## 쿵마다 금빛이 제 몫까지 번지는 시간 (쾅은 PRESS)
const FLASH := 0.16   ## 쾅의 번쩍임이 꺼지는 시간
const COOL_AT := 0.34 ## 마지막으로 눌린 뒤 식기 시작하는 때: 둘레의 적이 떠올라 비킨 뒤에도 금빛이다
const COOL := 0.45    ## 식는 시간: 밝은 판이 그대로 남지 않는다
const STAY := 0.92    ## 마지막으로 눌린 뒤 자국이 버티는 시간
const FADE := 0.35
const SQUARE := 0.7   ## 그림에서 옥새 네모의 몫 (둘레 번개 금은 뺀다)
const SIZE := [1.0, 1.18, 1.38, 1.6, 1.83]  ## 넓게 장 수마다. 자리는 가운데 그대로, 크기는 작게 시작해 장마다 눈에 띄게 (사용자 12-28 "초장부터 너무 크다"). 가려진 王은 네모와 획 끝으로 읽힌다

var center := Vector2.ZERO  # 내리찍은 자리
var size := 180.0
var presses := 0
var _depth := 0.0
var _from := 0.0
var _to := 0.0
var _gold := 0.0   # 금빛이 찬 몫 (앞 쿵까지)
var _gold_to := 0.0
var _last := false  # 쾅이 왔다
var _press := PRESS
var _rich := false  # 깊은 옥새: 더 진한 금
var _t := 0.0      # 마지막으로 눌린 뒤
var _born := 0.0   # 쓴 뒤
var ground: GwQuakeGround  # 이 옥새가 찍힌 땅: 옥새가 걷히면 그 밑의 금이 드러난다
var _slam: SealSlamFx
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
			old._leave()
			old.queue_free()
		live = ConquerorSealFx.new()
		live.center = center
		live.size = size_at(d, level)
		live._tex = d.decal
		ctx.add_to_world(live, center)  # 갈라짐의 한가운데 그대로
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
	_gold = gold()
	_gold_to = maxf(_gold, clampf(k, 0.0, 1.0))  # 쿵의 수에 고르게
	_last = _last or k >= 1.0
	_t = 0.0
	if _mat == null:
		_dress()
	_show()


## 깊은 옥새 (변형): 쾅 뒤에 그 자리에서 time초에 걸쳐 한 번 더 깊이 꺼지고, 더 진한 금이 다시 찬다. 자리는 늘 가운데 그대로다.
func deepen(time: float) -> void:
	if _rich or _mat == null:
		return
	_rich = true
	_from = _depth
	_to = DEEPEST
	_press = maxf(time, 0.01)
	_gold = gold()
	_gold_to = 1.0
	_last = true
	_t = 0.0
	if is_instance_valid(_slam):
		_slam.again()
	_show()


## 지금 금빛이 찬 몫.
func gold() -> float:
	return lerpf(_gold, _gold_to, 1.0 - pow(1.0 - clampf(_t / (PRESS if _last else RUN), 0.0, 1.0), 2.0))


func _dress() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("noise_tex", InkNoise.texture())
	_mat.set_shader_parameter("seal_tex", _tex)
	_mat.set_shader_parameter("half_px", size * 0.5)
	_mat.set_shader_parameter("round_hero", 1.0)
	_mat.set_shader_parameter("seed", VfxRng.f())
	material = _mat
	visible = false
	queue_redraw()


func _process(delta: float) -> void:
	_born += delta
	if not visible:
		if _born < CONTACT:
			return
		visible = true
		_slam = SealSlamFx.spawn(self, size, true)
	else:
		_t += delta
	if _t >= STAY + FADE:
		queue_free()
		return
	_show()


func _show() -> void:
	var k := clampf(_t / _press, 0.0, 1.0)
	if _rich:
		k *= k  # 버티다 확 꺼진다
	_depth = lerpf(_from, _to, k) if presses > 1 or _rich else _to  # 첫 쿵은 닿는 칸에 벌써 패어 있다
	_mat.set_shader_parameter("depth", _depth)
	_mat.set_shader_parameter("fill", gold())
	_mat.set_shader_parameter("flash", (1.0 - clampf(_t / FLASH, 0.0, 1.0)) if _last else 0.0)
	_mat.set_shader_parameter("rich", clampf(_t / RICH, 0.0, 1.0) if _rich else 0.0)
	_mat.set_shader_parameter("cool", clampf((_t - COOL_AT) / COOL, 0.0, 1.0))
	var gone := clampf((_t - STAY) / FADE, 0.0, 1.0)
	_mat.set_shader_parameter("fade", gone)
	if gone > 0.0 and is_instance_valid(ground):
		ground.seal_gone(gone)


func _exit_tree() -> void:
	_leave()


## 땅을 놓는다: 비워 둔 네모에 금이 돌아온다. 같은 자리에 새로 찍을 때는 새 옥새가 비우기 전에.
func _leave() -> void:
	if is_instance_valid(ground):
		ground.seal_gone(1.0)
	ground = null


## 셰이더를 판 시작에 미리 굽는다 (GwStorm).
static func warm(parent: Node) -> void:
	var fx := ConquerorSealFx.new()
	fx.size = 40.0
	fx._tex = preload("res://assets/vfx/gw_seal.png")
	fx._born = CONTACT
	parent.add_child(fx)
	fx.press(1.0)


func _draw() -> void:
	var half := Vector2.ONE * size * 0.5 * 1.45
	draw_texture_rect(_tex, Rect2(-half, half * 2.0), false)
