class_name StandBoltFx
extends Node2D
## 낙뢰 완성 '한 기둥'과 변형 '벼락 기둥' (32): 거듭 떨어지는 벼락이 아니라 이어진 기둥 하나가 한 적 위에 서서 짓누른다.
## 꽂히는 순간 FRONT초만 몸 앞에서 환하고, 그 뒤로는 몸들 뒤에 서서 맞는 적이 보인다. 변형은 닿는 첫 순간과 마지막 타의 세 틀만 몸을 꿰뚫는다 (GwPierce, 39: 대장의 몸과 예고가 읽히게). 적이 움직이면 따라간다.
## 같은 그물 한 벌을 앞·뒤 두 겹이 때를 나눠 그린다 (한 번에 그리기 하나). 그림뿐, 판정과 피해는 LightningSkill.

const FRONT := 0.1   ## 몸 앞에 있는 시간 (초)
const NARROW := 0.62  ## 벼락 기둥(변형)은 완성보다 좁은 한 줄로 서고, 굵기 대신 흰 심이 자란다
const LAST_HOLD := 0.12  ## 벼락 기둥(변형): 마지막 타 뒤 굵은 채 이만큼 더 서 있다 (땅 금만 남고 기둥이 먼저 사라졌다, 38)
const TAIL := 0.04  ## stand에 든 마지막 타 뒤의 몫 (LightningSkill이 더해 준다)
const FADE := 0.14   ## 다 선 뒤 끝에서부터 가늘어지며 꺼지는 시간 (셰이더와 같다)

var foe: Enemy
var wait := 0.0      ## 땅에 닿을 때까지 (초)
var stand := 0.9     ## 서 있는 시간
var beat := 0.12     ## 굵게 뛰는 간격 = 맞는 간격
var strands := 3
var thick := 1.4     ## 처음 굵기
var grow := 1.0      ## 끝 굵기 / 처음 굵기
var last := 0.0      ## 마지막 타가 치는 때 (꽂힌 뒤 초, 0 = 없음): 숨 → 가장 굵게 (셰이더 last_blow)
var _t := 0.0
var _drawn := false
var _layers: Array[GwStormLayer] = []
var _pierce: GwPierce  # 변형만


static func spawn(ctx: SkillContext, p_foe: Enemy, p_wait: float, p_stand: float, p_beat: float, p_strands: int, p_thick: float, p_grow: float) -> StandBoltFx:
	if ctx.fx == null or not ctx.fx.is_inside_tree():
		return null
	var s := StandBoltFx.new()
	s.foe = p_foe
	s.wait = p_wait
	s.stand = p_stand
	s.beat = p_beat
	s.strands = p_strands if p_grow <= 1.0 else 0
	s.thick = p_thick * (NARROW if p_grow > 1.0 else 1.0)
	s.grow = p_grow
	if p_grow > 1.0:
		s.last = p_stand - TAIL
		s.stand += LAST_HOLD
	ctx.fx.add_child(s)  # GwStorm과 같은 자리: 적들보다 먼저 그려져 뒤 겹이 몸에 가린다
	s.global_position = p_foe.global_position
	return s


## 지금 기둥이 처음의 몇 배로 굵은가 (땅 빛이 자라는 몫. 변형의 기둥 그림은 굵기 대신 흰 심이 자란다).
func swell() -> float:
	return lerpf(1.0, grow, clampf((_t - wait) / maxf(last if last > 0.0 else stand, 0.01), 0.0, 1.0))


## 몸을 꿰뚫은 번수: 닿기 전 0, 닿은 뒤 1, 마지막 타부터 2 (셰이더의 last_blow와 같은 때).
func blows() -> int:
	var t := _t - wait
	return 0 if t < -GwPierce.NEAR else (2 if last > 0.0 and t >= last - 0.015 else 1)


## 벼락 기둥의 마지막 타: 발치의 흰 빛이 몸 뒤 땅에서 터진다 (land_big이 쓰는 빛을 겹쳐 희게, 39).
static func foot(storm: GwStorm, at: Vector2, reach: float) -> void:
	for k: float in [2.0, 1.4]:
		storm._behind[&"burst"].put(Transform2D(0.0, Vector2(reach * k, reach * k * 0.5), 0.0, at), storm._now, 0.0, 0, 2.0, 0.34, 0.34)


## 싸움이 비고 패가 열렸다 (CastLife.settle): 아직 안 꽂혔으면 버리고, 서 있으면 멈춘 동안 마저 꺼진다.
func run_out() -> void:
	if _drawn:
		process_mode = Node.PROCESS_MODE_ALWAYS
	else:
		queue_free()


func _ready() -> void:
	add_to_group(CastLife.RUN_OUT)
	z_as_relative = false
	var f := Feedback.instance
	for front: bool in [false, true]:
		var l := GwStormLayer.make(self, GwStormMesh.of(&"big"), GwStorm.BOLT, 1, {"core": 1.0 if GwStorm.look == &"na" or grow > 1.0 else 0.0,
			"stand": stand, "stand_beat": beat, "grow": minf(grow, 1.12), "heart": 1.0 if grow > 1.0 else 0.0, "last_blow": last, "part": Vector2(-1.0, 9.0) if grow > 1.0 else (Vector2(-1.0, FRONT) if front else Vector2(FRONT, 9.0))})
		l.z_as_relative = false
		l.z_index = 5 if front else (f.feel.skill_art_z if f and f.feel else 0)
		_layers.append(l)
	if grow > 1.0:
		_pierce = GwPierce.new(_layers[1], _layers[0])


func _process(delta: float) -> void:
	_t += delta
	if FoeMark.here(foe):
		global_position = foe.global_position
	if not _drawn and _t >= wait - GwStorm.FALL:
		_drawn = true
		var set_no := VfxRng.range_i(0, int(GwStormMesh.SETS[&"big"]) - 1)
		var xf := Transform2D(Vector2(1.0 if VfxRng.f() < 0.5 else -1.0, 0.0), Vector2.DOWN, Vector2.ZERO)
		for l in _layers:
			l.put(xf, _t, _t - (wait - GwStorm.FALL), set_no, 1.0, clampi(strands, 0, GwStormMesh.STRANDS) + clampf(thick, 0.2, 7.5) / 8.0, GwStorm.FALL + stand + FADE)
	for l in _layers:
		l.tick(_t)
	if _pierce:
		_pierce.tick(blows(), delta)
	if Feedback.instance and is_instance_valid(Feedback.instance.player):
		(_layers[1].material as ShaderMaterial).set_shader_parameter("hero", Feedback.instance.player.global_position)
	if _t > wait + stand + FADE + 0.05:
		queue_free()
