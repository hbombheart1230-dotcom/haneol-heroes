class_name ShockTrailZone
extends DamageZone
## 벽력돌파 · 남은 벼락 (32, 쓸어버리기): 길을 달려간 벼락 한 획이 가는 줄로 길에 남아 있다가 박자마다 그 줄이 다시 환해지며 친다 (넷, 마지막은 굵게).
## 맞는 곳은 남은 길의 폭 (벽력돌파의 width × field_spread, WIDEST까지): 그때그때 길 위에 있는 적이라 나중에 들어온 적도 맞는다. 길 밖으로 뻗는 가지는 없다 (적과 적 사이 짧은 번개만 보여 길이 안 읽혔다, 메인 12-26).
## 그림은 GwStorm.path_live (남은 줄) · path_beat · path_run (환해지는 순간): 셋 다 달려간 그 획 하나.

const BEATS := 4  ## 다시 환해지는 수
const SFX := &"mat_lightning"
const WIDEST := 190.0  ## 남은 길의 가장 넓은 폭 (px, 메인 12-26)

var a: Vector2  # 길 (세계 좌표)
var b: Vector2
var width: float = 97.0  ## 맞는 폭 = 길 폭 (px)
var shares := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])  ## 졸병 · 정예 · 중장 · 대장이 받는 배율
var wait := 0.5  ## 달려간 벼락이 꺼질 때까지 기다리는 시간 (초): 그 뒤에 같은 획이 다시 환해진다
var storm: GwStorm
var stroke: Array = []  ## 달려간 그 획 (GwStorm.path_stroke)


## 남은 길의 폭: 벽력돌파의 폭 × field_spread, WIDEST까지.
static func wide(skill: ThunderTrailSkill) -> float:
	return minf(skill.width * skill.field_spread, WIDEST)


## 지금 환해지면 맞는 적 (길 폭 안, 화면 안).
func on_road() -> Array[Enemy]:
	return ctx.enemies_near_segment(a, b, width * 0.5).filter(func(en: Enemy) -> bool:
		var vp := en.get_viewport() if en.is_inside_tree() else null
		return en.health.is_alive() and not EnemyLeap.is_hidden(en) and (vp == null or vp.get_camera_2d() == null or AimKeep.on_screen(en, CameraView.rect(vp))))


func _ready() -> void:
	super()
	_next = wait


func _physics_process(delta: float) -> void:
	_age += delta
	_next -= delta
	if _next <= 0.0 and ctx and ticks < BEATS:
		_next += GwStorm.LIVE_BEAT
		_flash(ticks)
		ticks += 1
	if ticks >= BEATS and _next <= 0.0:
		queue_free()


func _flash(n: int) -> void:
	var last := n == BEATS - 1
	_sound(last)
	if is_instance_valid(storm) and stroke:
		if n == 0:
			storm.path_live(stroke, width, BEATS)
		if last:
			storm.path_run(a, b, width, stroke)
		else:
			storm.path_beat(stroke, width)
	for en in on_road():
		ctx.tick_hit(en, amount(en))  # 마지막도 적마다의 큰 타격 획은 안 낸다 (한꺼번에 겹쳐 낙서로 보였다): 크기는 굵어진 줄이 낸다
	if last:
		ctx.shake(0.2)


## 환해질 때마다 벼락 소리 하나. 마지막은 낮고 크게.
func _sound(last: bool) -> void:
	if Feedback.instance == null:
		return
	if last:
		Feedback.instance.play_db(SFX, 5.0, 0.8)
	else:
		Feedback.instance.play(SFX, 0.0, 1.1)


## 그 적이 한 번에 받는 피해 (계급마다 몫이 다르다: 떼를 쓸어버리는 쪽, 대장 하나에게는 완성보다 약하다).
func amount(en: Enemy) -> int:
	return maxi(roundi(damage * shares[clampi(StrongestFoe.rank(en), 0, shares.size() - 1)]), 1)
