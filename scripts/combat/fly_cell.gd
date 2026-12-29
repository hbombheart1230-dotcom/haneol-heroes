class_name FlyCell
extends RefCounted
## 날아가는 동작 동안 3D 카메라를 위로 옮긴다 (12-29 왜군 총병 중장·활 중장·딱정벌레 고수…: 몸이 솟아 칸 위에서 곧게 잘림).
## 솟은 몸은 키가 아니라 자리가 칸을 벗어난다 → 칸 크기(그리는 픽셀)는 그대로 두고 보는 자리만 (Live3DHeroData.fly_raise).
## 옮긴 만큼 스프라이트를 되올려 화면의 몸 자리는 그대로. 칸을 1.8배로 넓히는 길은 셋이 뜨는 동안 틀마다 +15ms였다 (Actions).

const KEY := "fly"
## 지금 옮긴 몫 (0~1)
const UP := &"fly_cell_up"


## EnemySprite3D.sync 뒤에 (지금 튼 동작을 보고). 옮길 값이 없는 적은 바로 나간다.
static func tick(e: Enemy) -> void:
	var rig := EnemySprite3D.rig_of(e)
	if rig == null or (rig.data as Live3DHeroData).fly_raise <= 0.0:
		return
	if rig.body_anim() == KEY:
		fit(e, rig, 1.0)
	elif e.has_meta(UP):  # 다음 동작으로 섞여 내려오는 동안 같은 빠르기로 따라 내려온다 (바로 바뀌면 바로)
		var sec: float = rig.blend_sec()
		fit(e, rig, float(e.get_meta(UP)) - e.get_physics_process_delta_time() / sec if sec > 0.0 else 0.0)


## 바로 제자리로 (나는 채 쓰러져 EnemyDeathPose가 이어받기 전에도).
static func leave(e: Enemy) -> void:
	var rig := EnemySprite3D.rig_of(e)
	if rig and e.has_meta(UP):
		fit(e, rig, 0.0)


static func fit(e: Enemy, rig: Node, k: float) -> void:
	k = 0.0 if k < 0.001 else minf(k, 1.0)  # 조금씩 빼다 남은 부스러기는 0으로
	if k == float(e.get_meta(UP, 0.0)):
		return
	if k > 0.0:
		e.set_meta(UP, k)
	else:
		e.remove_meta(UP)
	var d: Live3DHeroData = rig.data
	rig.raise(d.fly_raise * k)
	if e.sprite == null:
		return
	e.sprite.offset.y = -0.5 * d.fly_raise * k * d.frame * d.render_scale
	var m := e.sprite.material as ShaderMaterial
	if m:
		m.set_shader_parameter("cell_raise", d.fly_raise * k)
