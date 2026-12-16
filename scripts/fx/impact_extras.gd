class_name ImpactExtras
extends RefCounted
## 맞음 덧그림 (시험 12-16 안 다·라, data/vfx/impact_extras.tres): 기술이 적을 칠 때·휘두를 때 부른다.
## 다 = FlipbookFx (붓 물보라 넘김 그림), 라 = 먹 입자 (InkBurstParticles) + 화면 일렁임 (ShockwaveFx). 모두 끄면 아무것도 안 한다.
## 적을 덮지 않게 입자·넘김 그림은 기술 그림 층(SkillArtLayer와 같은 절대 z)에서 적 묶음(EnemySpawner) 바로 앞에 —
## 바닥·용 그림 위, 적·영웅 아래. 일렁임은 덮지 않고 비튼다 (위 층).

const PATH := "res://data/vfx/impact_extras.tres"

static var _data: ImpactExtrasData


static func data() -> ImpactExtrasData:
	if _data == null:
		_data = load(PATH) as ImpactExtrasData
		if _data == null:
			_data = ImpactExtrasData.new()
	return _data


static func any_on() -> bool:
	var d := data()
	return d.flip_on or d.part_on or d.shock_on


## 적 하나를 칠 때 (pos = 적 자리, dir = 기술이 나간 쪽).
static func on_hit(ctx: SkillContext, pos: Vector2, dir: Vector2) -> void:
	var d := data()
	if ctx == null or not any_on():
		return
	if d.flip_on and d.flip_sheet:
		_add(ctx, FlipbookFx.make(d), pos + dir * d.flip_push)  # 적 뒤쪽으로 밀어 몸에 덜 가리게
	if d.part_on and d.part_tex:
		_add(ctx, InkBurstParticles.make(d, false, dir), pos)
	if d.shock_on:
		_add(ctx, ShockwaveFx.make(d), pos)


## 휘두를 때 (center = 영웅, dir = 부채 쪽).
static func on_swing(ctx: SkillContext, center: Vector2, dir: Vector2) -> void:
	var d := data()
	if ctx == null or not d.part_on or d.part_tex == null:
		return
	_add(ctx, InkBurstParticles.make(d, true, dir), center + dir * 40.0)


static func _add(ctx: SkillContext, n: Node2D, pos: Vector2) -> void:
	if n == null:
		return
	ctx.add_to_world(n, pos)
	if n is ShockwaveFx:
		return
	var f := Feedback.instance
	n.z_as_relative = false
	n.z_index = f.feel.skill_art_z if f and f.feel else 0
	var parent := n.get_parent()
	var foes := parent.get_node_or_null("EnemySpawner") if parent else null
	if foes:
		parent.move_child(n, foes.get_index())
