class_name MeteorFalls
extends Node
## 유성의 거듭 별·유성우 (32, 사용자 12-26 "작은 별 여러 개가 천천히"): 닿는 때는 그대로 두고 늦게 출발시켜 본 별과 같은 빠르기로 떨어뜨린다.
## 예전에는 모두 누른 순간 출발해, 늦게 닿을 별일수록 느리게 떠내려왔다. 그림만 (피해는 StarRun·BeatHits). 시계 = 물리 틱 (기술 진행과 같은 시계).

const GROUP := &"meteor_falls"

const IN := 0.06  ## 하늘에서 스며 나오는 초

var ctx: SkillContext
var skill: MeteorSkill
## 아직 출발 안 한 별 (닿을 자리 x, y, 닿는 때 초, 크기 몫).
var waiting: Array[Vector4] = []
var _t := 0.0


static func start(p_ctx: SkillContext, p_skill: MeteorSkill, stars: Array[Vector4]) -> MeteorFalls:
	if stars.is_empty() or p_ctx.fx == null or not p_ctx.fx.is_inside_tree():
		return null
	var f := MeteorFalls.new()
	f.ctx = p_ctx
	f.skill = p_skill
	f.waiting = stars
	f.add_to_group(GROUP)
	p_ctx.fx.add_child(f)
	return f


## 순수: 자리마다 정해진 0~1 (별마다 크기와 때가 조금씩 다르게, 닿는 때 그림과 떨어지는 그림이 같은 값을 읽는다).
static func odd(to: Vector2, k: float) -> float:
	return fposmod(sin(to.x * 12.9898 + to.y * 78.233 + k * 37.719) * 43758.5453, 1.0)


## 순수: to에 닿을 별이 떨어지는 초 (small_fall 앞뒤로 조금). 길이도 같은 몫이라 본 별과 빠르기가 같고, 짧은 만큼 낮은 데서가 아니라 하늘에서 보인다 (36).
static func fall_time(s: MeteorSkill, to: Vector2) -> float:
	return s.small_fall * lerpf(0.88, 1.12, odd(to, 1.0))


## 순수: to에 닿을 별의 크기 배.
static func size_k(to: Vector2) -> float:
	return lerpf(0.82, 1.2, odd(to, 2.0))


func _physics_process(delta: float) -> void:
	if ctx.player == null or not is_instance_valid(ctx.player) or ctx.player.is_dead():
		cancel()
		return
	_t += delta
	for i in range(waiting.size() - 1, -1, -1):
		var w := waiting[i]
		var to := Vector2(w.x, w.y)
		if _t >= w.z - fall_time(skill, to) - 0.0001:
			waiting.remove_at(i)
			SejongBrush.fall_in(ctx.fx, ctx.fx.add_fall(skill.fall_art, to + skill.fall_from * ((w.z - _t) / maxf(skill.delay, 0.01)), to, w.z - _t, skill.fall_size * w.w * size_k(to), skill.fall_angle_deg), IN)
	if waiting.is_empty():
		queue_free()


## 아직 출발 안 한 별을 버린다 (구역 넘기 전: SkillCaster.cancel_runs, 영웅이 쓰러짐).
func cancel() -> void:
	waiting.clear()
	set_physics_process(false)
	queue_free()
