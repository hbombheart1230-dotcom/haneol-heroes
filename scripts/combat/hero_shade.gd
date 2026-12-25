class_name HeroShade
extends ShadowMirror
## 순신의 분신 (32, 파도격 몰아치기 '되짚어 베기', 사용자 12-25 "진짜 간지난다"): 명량 그림자 사본(ShadowMirror)과 같은 방법 —
## 영웅 몸 그림을 적어 두었다가 delay초 늦게 남색으로 되풀이한다 — 다만 영웅 쪽이고, 되풀이하는 동안 지나는 길의 적을 벤다.
## 적 그림자(검은 먹빛)와 갈리게 남색 몸 + 칼붓 끝 흰 물빛 획. 하나만, 길 끝에서 먹 물결로 풀려 사라진다.
## 몰아치기: 길에 걸린 가장 센 적에게 가장 크게 (STRONG_K배).

const STRONG_K := 1.8
const TAIL := 0.3  ## 되풀이가 끝난 뒤 풀려 사라지는 시간
const SAME_GAP := 0.2  ## 같은 적을 다시 베는 최소 간격

var ctx: SkillContext
var dmg := 10
var reach := 45.0  ## 몸에서 이만큼(px) 안의 적을 벤다
var rec_time := 0.5  ## 영웅 몸을 적어 두는 시간 (내닫기 길이)
var _prev := Vector2.INF
var _last: Dictionary = {}


## 파도격 한 번에 분신 하나. d = 늦는 시간·색 자료, rec = 적어 둘 시간.
static func spawn(c: SkillContext, d: MirrorCopyData, damage: int, width: float, rec: float) -> HeroShade:
	if c == null or c.player == null or not c.player.is_inside_tree() or d == null:
		return null
	var s := HeroShade.new()
	s.data = d
	s.ctx = c
	s.player = c.player
	s.dmg = damage
	s.reach = width * 0.5
	s.rec_time = rec
	s.z_index = 3
	c.player.get_parent().add_child(s)
	return s


## 순수: 가장 센 적 (최대 체력, 같으면 앞). 없으면 null.
static func strongest(list: Array) -> Enemy:
	var best: Enemy = null
	for e in list:
		if e != null and is_instance_valid(e) and (best == null or e.health.max > best.health.max):
			best = e
	return best


func _physics_process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or ctx == null:
		queue_free()
		return
	_t += delta
	if _t <= rec_time:
		_snap(delta)
	var at := _t - data.delay
	_shown = []
	while _snaps.size() > 1 and float(_snaps[1][0]) <= at:
		_snaps.pop_front()
	if not _snaps.is_empty() and float(_snaps[0][0]) <= at:
		_shown = _snaps[0]
	if not _shown.is_empty():
		var pos := (_shown[1] as Transform2D).origin
		if _prev != Vector2.INF and pos.distance_to(_prev) > 4.0:
			_cut(_prev, pos)
		_prev = pos
	modulate.a = clampf((data.delay + rec_time + TAIL - _t) / TAIL, 0.0, 1.0)
	queue_redraw()
	if _t > data.delay + rec_time + TAIL:
		queue_free()


func _cut(a: Vector2, b: Vector2) -> void:
	Feedback.vfx_stroke(a, b, data.stroke_width, data.stroke_time, data.stroke_color)  # 칼붓 끝의 흰 물빛
	var near := ctx.enemies_in_radius(b, reach)
	var top := strongest(near)
	for en in near:
		if not en.health.is_alive():
			continue
		var id := en.get_instance_id()
		if _t - float(_last.get(id, -INF)) < SAME_GAP:
			continue
		_last[id] = _t
		ctx.hit(en, roundi(dmg * (STRONG_K if en == top else 1.0)))
