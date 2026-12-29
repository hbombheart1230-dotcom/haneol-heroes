class_name FlyCell
extends RefCounted
## 날아가는 동작 동안만 3D 칸을 넓힌다 (12-29 왜군 총병 중장: 몸이 솟아 갓과 총이 칸 위에서 곧게 잘림).
## 늘 넓은 칸(Live3DHeroData.room)은 그리는 픽셀이 늘 느니, 몸이 솟는 동작만 (Live3DHeroData.fly_view). 크기·가운데는 그대로.

const KEY := "fly"
const UNTIL := &"fly_cell_until"
## 동작이 끝나고도 이만큼(초): 다음 동작으로 섞여 내려오는 동안 잘리지 않게.
const LINGER := 0.3


## EnemySprite3D.sync가 매번 부른다. 넓힐 값이 없는 적은 바로 나간다.
static func tick(e: Enemy, rig: Node, anim: String) -> void:
	var d: Live3DHeroData = rig.data
	if d.fly_view <= d.room:
		return
	var now := EnemyAttack.now_sec()
	if anim == KEY:
		if not e.has_meta(UNTIL):
			fit(e, rig, d.fly_view)
		e.set_meta(UNTIL, now + LINGER)
	elif e.has_meta(UNTIL) and now >= float(e.get_meta(UNTIL)):
		leave(e, rig)


## 넓힌 칸을 바로 되돌린다 (나는 채 쓰러져 EnemyDeathPose가 제 넓이로 바꾸기 전에도).
static func leave(e: Enemy, rig: Node) -> void:
	if e.has_meta(UNTIL):
		e.remove_meta(UNTIL)
		fit(e, rig, (rig.data as Live3DHeroData).room)


## 칸을 k배로 맞추고 스프라이트에 다시 단다 (스프라이트는 화면 크기가 바뀐 것을 모른다). 칸 크기로 몸을 재는 곳(ROOM)도 함께.
static func fit(e: Enemy, rig: Node, k: float) -> void:
	rig.widen(k)
	e.set_meta(EnemySprite.ROOM, k)
	if e.sprite == null:
		return
	var m := e.sprite.material as ShaderMaterial
	if m:
		m.set_shader_parameter("cell_room", k)
	var an := e.sprite.animation
	var speed := e.sprite.speed_scale
	e.sprite.sprite_frames = EnemySprite3D.PV3D.single_frames(e.data.sprite_sheet, rig.texture())
	e.sprite.play(an)
	e.sprite.speed_scale = speed
