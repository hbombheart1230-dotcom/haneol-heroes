class_name EmberCracks
extends Node2D
## 뼈를 따라가는 잉걸 금 (EmberCrackData, Live3DHeroData.ember_cracks): 실시간 3D 적 위에 2D 붓 금을 그린다.
## 뼈의 3D 자리 → 3D 화면 px (Live3DRig.screen_px) → 몸 그림 안 자리 → 이 노드 자리 (BladeTrailFx와 같은 길).
## 그리기: 금 전부 한 묶음 = 그리기 호출 1. 쓰러지면(EnemyDeathPose) 그리지 않는다. 시뮬(GameTime.clock)에서는 붙이지 않는다.

const META := &"ember_cracks"

var data: EmberCrackData
var enemy: Enemy
var bones: Live3DBonePoints
var _t: float = 0.0


## EnemySprite3D._wire가 부른다: 자료가 있고 그림이 있는 판에서만 한 번 붙인다.
static func attach(e: Enemy, l: Live3DHeroData, r: Node) -> EmberCracks:
	if e == null or l == null or l.ember_cracks == null or r == null or GameTime.clock.is_valid():
		return null
	var old := MetaRef.live(e, META) as EmberCracks
	if is_instance_valid(old):
		old.bones.rebind(r)
		return old
	var c := EmberCracks.new()
	c.data = l.ember_cracks
	c.enemy = e
	c.bones = Live3DBonePoints.new(r, PackedStringArray(c.data.bones.slice(0, mini(c.data.bones.size(), c.data.offsets.size()))))
	c.name = "EmberCracks"
	e.add_child(c)
	e.set_meta(META, c)
	return c


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(enemy) or enemy.sprite == null or not enemy.sprite.visible or enemy.has_meta(EnemyDeathPose.META):
		return
	if not bones.ready():
		return
	var s := Live3DBonePoints.px_scale(self, enemy)
	var b := InkBatch.new()
	for i in bones.ids.size():
		if bones.ids[i] < 0:
			continue
		var part := FrenzyReveal.crack_k(enemy, i, bones.ids.size())  # 광폭 변신 박자: 평소엔 없고 광폭 때 차례로 번진다 (자료 없으면 1)
		if part <= 0.0:
			continue
		var at := bones.to_node(self, enemy, bones.px(i) + data.offsets[i])
		var k := lerpf(data.min_k, 1.0, 0.5 + 0.5 * sin(TAU * data.breathe_hz * _t * (1.0 + 0.37 * float(i % 4)) + float(i) * 1.9))
		var p0 := at
		for j in data.segments:
			var ang := path_angle(i, j)
			var seg := clampf(part * data.segments - j, 0.0, 1.0)  # 뿌리 마디부터 그어진다
			if seg <= 0.0:
				break
			var p1 := p0 + Vector2.from_angle(ang) * data.seg_len * (1.0 + data.seg_var * float((i + j) % 3) * 0.5) * s * seg
			b.stroke(p0, p1, data.glow_width * s, Color(data.glow_color, data.glow_color.a * k))
			b.stroke(p0, p1, data.core_width * s, Color(data.core_color, data.core_color.a * k))
			p0 = p1
	b.flush(self)


## 순수 로직: 금 i의 마디 j 방향 (금마다 같은 꺾임 — 씨앗 없이 번호로, 시뮬 결정성과 무관한 그림만).
## 옆으로 가는 갈지자 금: 아래로 늘어진 획은 흐르는 피처럼 읽혀(12-20 astra·메인) 마디가 수평에서 MAX_TILT 넘게 기울지 않는다.
const MAX_TILT := 0.95
static func path_angle(i: int, j: int) -> float:
	var r := fposmod(sin(float(i * 7 + j * 3) + 0.5) * 43758.5453, 1.0)
	var base := -0.3 + 0.6 * r + (PI if i % 2 == 1 else 0.0)  # 금마다 왼쪽·오른쪽
	var kink := 0.6 * (1.0 if (i + j) % 2 == 0 else -1.0)  # 위·아래로 번갈아 꺾임
	return base + (kink if j % 2 == 1 else 0.0)
