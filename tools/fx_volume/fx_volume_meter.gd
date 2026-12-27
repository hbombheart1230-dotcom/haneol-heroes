class_name FxVolumeMeter
extends RefCounted
## 기술 효과 '볼륨' 재기 (12-21 사용자 '대장 기술이 영웅 3단계 급인지 비교 수치를 가지고 있었어야'):
## 같은 장면의 효과 없는 화면(바탕)과 효과 있는 화면을 칸마다 견줘, 달라진 점(효과 점)이 화면을 얼마나 덮는지·얼마나 오래·얼마나 진한지 센다.
## 효과 점 = (화면 전체 물듦을 뺀) RGB 차이 최대값 > THRESHOLD (0~255). 화면을 STEP 점 간격으로 훑는다 (속도). 넓이는 화면 전체(세로 화면) 대비 몫.
## 진하기 = 효과 점의 평균 차이 (0~1). 볼륨 = Σ 칸마다 (넓이 × 진하기) × 칸 시간 — '화면·초' 단위 하나로 묶은 값.
## 먹/색/빛 = 효과 점 밝기(L) < 0.25 / 0.25~0.6 / ≥ 0.6 몫 (tex_measure와 같은 기준). 묶음 = 최고 칸의 떨어진 효과 덩어리 수(8점 칸 격자).
## 쓰는 곳: fx_volume_hero.gd (영웅 기준표), boss_fx_board.gd HH_FXVOL=1 (적 기술). 사용법 docs/fx_volume.md.

const THRESHOLD := 32
const STEP := 2
const CELL := 8
## 화면의 이 몫 이상 덮은 칸만 '보이는 시간'에 셈.
const SHOWN := 0.01
## 덩어리로 칠 최소 크기 (화면 몫).
const PART_MIN := 0.002

var dt := 1.0 / 30.0
var rows: Array[Dictionary] = []
static var _held_cam: Camera2D  # hold_view가 칸마다 다시 세울 카메라·자리 (center를 준 freeze_view만)
static var _held_at := Vector2.ZERO
static var _held_zoom := Vector2.ONE
var _peak_img: Image
var _peak_base: Image


## 화면 고정 (재는 동안만): 카메라가 영웅을 따라가거나 흔들리면 바닥 전체가 '효과'로 세어진다.
## 카메라를 지금 자리에 세우고(top_level, 따라감 끔), 흔들림·튕김을 쓰는 Feedback에는 쓰지 않는 빈 카메라를 준다.
## center를 주면 그 자리에 세우고 무대 끝 제한도 푼다 (대장 판: 대장이 무대 끝에 서면 제한에 막혀 싸움이 화면 밖이었다 — 명량 12-22).
static func freeze_view(main: Node, center := Vector2.INF) -> void:
	var cam := main.get_node_or_null("Player/Camera2D") as Camera2D
	if cam == null:
		return
	cam.reset_smoothing()  # 12-22: 부드러운 따라감이 아직 덜 와서 화면이 영웅 밖에 섰음 (명량 구루시마 — 싸움이 화면 왼쪽 밖, 뱃칼 7%)
	cam.force_update_scroll()
	var at := cam.get_screen_center_position()
	if center != Vector2.INF:
		at = center
		_held_cam = cam
		_held_at = center
		_held_zoom = cam.get_meta(&"base_zoom", cam.zoom)
		cam.zoom = _held_zoom
		_unlimit(cam)
		for n in main.get_tree().root.find_children("*", "Node", true, false):
			if n is GiantFrame:  # 거인 화면 맞춤이 칸마다 카메라를 당기고 줌을 바꿨다 (명량 배 난간이 통째로 효과, 12-22)
				n.process_mode = Node.PROCESS_MODE_DISABLED
	cam.position_smoothing_enabled = false
	cam.top_level = true
	cam.global_position = at
	cam.offset = Vector2.ZERO
	var arena := main.get_node_or_null("Arena")
	var hz: Node = arena.get("hazards") if arena else null
	if hz:  # 무대 장치(한산 포격선·눈보라·불·아군 장면)는 제 시계로 아무 때나 나와 바탕과 어긋난다 — 재는 동안 멈추고 숨김
		hz.process_mode = Node.PROCESS_MODE_DISABLED
		hz.set("visible", false)
	for n in ["HUD", "HeroHpBar", "EnemyBars"]:  # 글·단추 식힘·체력 띠는 효과가 아님 (식힘 고리가 오래 남아 '보인 시간'을 늘렸다)
		var h := main.get_node_or_null(n)
		if h:
			h.set("visible", false)
	if Feedback.instance:
		var spare := Camera2D.new()
		spare.enabled = false
		main.add_child(spare)
		Feedback.instance.camera = spare


## 적 몸 숨김 (재는 동안만): 몸(EnemyArt 직접 그림·몸 그림 자식)이 움직이면 효과로 세어진다 (거인은 화면 몫이 크다).
## 몸에 붙은 효과 노드(자식 Node2D)는 그대로 보인다.
static func hide_body(e: Node2D) -> void:
	e.self_modulate.a = 0.0
	for c in e.get_children():
		if c is AnimatedSprite2D or c is Sprite2D or c is SubViewportContainer:
			(c as CanvasItem).visible = false


## 다른 적 숨김 (재는 동안만): 대장 판에 남은·새로 나온 졸병의 몸과 바닥 예고 띠(TelegraphOverlap 등, 적이 직접 그림)가
## 대장 효과로 세어졌다 (시마즈 칼 베기 넓이 169%, 12-22). keep(재는 대장)만 남긴다.
static func hide_others(tree: SceneTree, keep: Node) -> void:
	for n in tree.get_nodes_in_group(Enemy.GROUP):
		if n != keep and n is CanvasItem and (n as CanvasItem).visible:
			(n as CanvasItem).visible = false
	_hide_scenery(tree)


## 글 띠(우두머리·물결·잠금·짝 띠 — '깃발을 꺾어라')와 거인 뱃전 판(GiantDeck 뱃전 그림: 내려앉으며 통째로 움직였다)은 효과가 아님.
## 갈고리·포 같은 GiantDeck의 공격 그림은 남긴다. 칸마다 (띠는 아무 때나 새로 뜬다).
static func _hide_scenery(tree: SceneTree) -> void:
	for n in tree.root.find_children("*", "CanvasItem", true, false):
		var sc := n.get_script() as Script
		if sc and String(sc.get_global_name()).ends_with("Banner"):  # BossBanner·WaveBanner·BranchLockBanner·SynergyBanner …
			(n as CanvasItem).visible = false
		elif n is GiantDeck:
			for k in [&"_high", &"_low"]:
				var sp := n.get(k) as CanvasItem
				if sp:
					sp.visible = false


## 대장 자기 예고 보이기/숨기기: 몸을 숨겨도 예고 테(TelegraphRim 자식)와 원거리 예고 층(RangedTelegraphLayer)은 따로 그린다.
## 예고 동안(FXVOL tell)은 보이고, 친 뒤(영웅과 비교하는 줄)는 숨긴다 — 와키 갈고리 peak가 다음 예고 부채를, 갈로한 말 돌진이 양옆 띠를 셌다 (12-22).
static func show_tell(e: Node, on: bool) -> void:
	var rim := e.get_node_or_null(^"TelegraphRim") as CanvasItem
	if rim:
		rim.visible = on
	var leap := e.get_node_or_null(NodePath(String(EnemyLeap.NODE))) as CanvasItem  # 뛰기 그림자·자국: 예고 시작에 깔려 다시 찍은 바탕에 들어갔다 (오이당 giant_leap 459%, 12-22)
	if leap:
		leap.visible = on
	var parent := e.get_parent()
	if parent:
		for c in parent.get_children():
			if c is RangedTelegraphLayer or c is BossMark:  # BossMark 띠·판자(갈로한 말발굽 양옆 띠)도 대장 예고 모양 — 터지는 물기둥 등 효과 그림은 따로 노드라 남는다
				(c as CanvasItem).visible = on


## 기술 사이 (대장 판): 앞 기술이 남긴 대장 표시(BossMark 띠·판자, BossChaseDash)와 바닥 장판(GroundPatch)을 지운다 —
## 다음 기술 넓이에 섞였다 (시마즈 어깨 돌진 peak에 앞 기술 붉은 띠, 12-22).
static func clear_leftovers(e: Node) -> void:
	var parent := e.get_parent()
	if parent:
		for c in parent.get_children():
			if c is BossMark or c is BossChaseDash:
				c.queue_free()
	for n in e.get_tree().get_nodes_in_group(GroundPatch.GROUP):
		n.queue_free()


## 기술마다 (대장 판, 바탕 찍기 전): 대장이 기술 사이에 자리를 옮기면 고정한 화면 밖에서 싸웠다 (명량 보통 뱃칼, 12-22) — 그 기술 동안 세울 자리를 다시 정함.
static func recenter(at: Vector2) -> void:
	_held_at = at
	hold_view()


## 공격 자리 가운데 (예고가 시작돼 겨냥이 정해진 뒤): 부채 가운데·띠 가운데·찍을 곳. 화면을 여기에 세운다 —
## 영웅·대장 자리로만 세우면 부채가 화면 밖으로 나갔다 (시마즈 칼 베기 r230, 12-22).
static func area_center(a: EnemyAttack) -> Vector2:
	var d := a.data
	match d.kind:
		EnemyAttackData.Kind.CONE:
			return a.aim_origin + a.aim_dir * d.radius * 0.5
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL, EnemyAttackData.Kind.THRUST:
			return a.aim_origin + a.aim_dir * d.length * 0.5
		EnemyAttackData.Kind.SHOCKWAVE:
			return a.aim_origin
	return a.target_point


## 칸마다 (대장 판): 어려움 판 등에서 무대가 카메라 끝 제한·자리를 다시 놓아 싸움이 화면 밖으로 밀렸다 (명량 12-22) — 다시 세움.
static func hold_view() -> void:
	if _held_cam == null or not is_instance_valid(_held_cam):
		return
	_unlimit(_held_cam)
	_held_cam.zoom = _held_zoom
	_held_cam.global_position = _held_at
	_held_cam.offset = Vector2.ZERO


static func _unlimit(cam: Camera2D) -> void:
	cam.limit_left = -10000000
	cam.limit_top = -10000000
	cam.limit_right = 10000000
	cam.limit_bottom = 10000000


## 바탕(효과 없는 같은 장면)과 지금 화면을 견줘 한 칸을 더한다. 두 그림은 같은 크기.
func add(img: Image, base: Image) -> Dictionary:
	var r := measure(img, base)
	if _peak_img == null or float(r["area"]) > float(rows.map(func(x: Dictionary) -> float: return x["area"]).max()):
		_peak_img = img
		_peak_base = base
	rows.append(r)
	return r


## 가장 넓은 칸 그림 (무엇을 효과로 셌는지 눈으로): 왼쪽 그 칸, 오른쪽 효과 점을 자홍으로 칠한 바탕.
func save_peak(path: String) -> void:
	if _peak_img == null:
		return
	var a := _rgb(_peak_img)
	var b := _rgb(_peak_base)
	var w := a.get_width()
	var h := a.get_height()
	var out := Image.create(w * 2, h, false, Image.FORMAT_RGB8)
	out.blit_rect(a, Rect2i(0, 0, w, h), Vector2i.ZERO)
	out.blit_rect(b, Rect2i(0, 0, w, h), Vector2i(w, 0))
	var pa := a.get_data()
	var pb := b.get_data()
	var off := _tint(pa, pb, w, h)
	for y in h:
		for x in w:
			var i := (y * w + x) * 3
			var d := maxi(maxi(absi(pa[i] - pb[i] - off.x), absi(pa[i + 1] - pb[i + 1] - off.y)), absi(pa[i + 2] - pb[i + 2] - off.z))
			if d > THRESHOLD:
				out.set_pixel(w + x, y, Color(1, 0, 1))
	out.save_png(path)


## 효과 점이 at(그림 px)에서 닿는 끝: 거리의 99번째 백분위 (흩날린 조각 몇 점은 뺌), 그림 px.
static func far(img: Image, base: Image, at: Vector2) -> float:
	var a := _rgb(img)
	var b := _rgb(base)
	var w := a.get_width()
	var pa := a.get_data()
	var pb := b.get_data()
	var off := _tint(pa, pb, w, a.get_height())
	var ds := PackedFloat32Array()
	for y in range(0, a.get_height(), STEP):
		for x in range(0, w, STEP):
			var i := (y * w + x) * 3
			if maxi(maxi(absi(pa[i] - pb[i] - off.x), absi(pa[i + 1] - pb[i + 1] - off.y)), absi(pa[i + 2] - pb[i + 2] - off.z)) > THRESHOLD:
				ds.append(at.distance_to(Vector2(x, y)))
	if ds.size() < 20:
		return 0.0
	ds.sort()
	return ds[int(ds.size() * 0.99)]


static func _rgb(img: Image) -> Image:
	if img.get_format() == Image.FORMAT_RGB8:
		return img
	var c := img.duplicate() as Image
	c.convert(Image.FORMAT_RGB8)
	return c


## 한 칸: area(화면 몫), inten(0~1), dark/mid/light(점 수), parts(덩어리 수).
static func measure(img: Image, base: Image) -> Dictionary:
	var a := _rgb(img)
	var b := _rgb(base)
	var w := a.get_width()
	var h := a.get_height()
	var pa := a.get_data()
	var pb := b.get_data()
	var gw := ceili(float(w) / CELL)
	var gh := ceili(float(h) / CELL)
	var cells := PackedInt32Array()
	cells.resize(gw * gh)
	var off := _tint(pa, pb, w, h)  # 화면 전체 물듦(어두워짐·눈보라 빛)은 빼고 그림만: 채널마다 차이의 가운데 값
	var n := 0
	var total := 0
	var sum := 0.0
	var dark := 0
	var mid := 0
	var light := 0
	for y in range(0, h, STEP):
		var row := y * w * 3
		for x in range(0, w, STEP):
			total += 1
			var i := row + x * 3
			var d := maxi(maxi(absi(pa[i] - pb[i] - off.x), absi(pa[i + 1] - pb[i + 1] - off.y)), absi(pa[i + 2] - pb[i + 2] - off.z))
			if d <= THRESHOLD:
				continue
			n += 1
			sum += d
			var l := (0.2126 * pa[i] + 0.7152 * pa[i + 1] + 0.0722 * pa[i + 2]) / 255.0
			if l < 0.25:
				dark += 1
			elif l < 0.6:
				mid += 1
			else:
				light += 1
			cells[(y / CELL) * gw + x / CELL] += 1
	return {"area": float(n) / maxf(total, 1.0), "inten": (sum / n / 255.0) if n > 0 else 0.0,
		"dark": dark, "mid": mid, "light": light, "parts": _parts(cells, gw, gh, total)}


## 채널마다 (지금 - 바탕)의 가운데 값 (화면 절반 넘게 덮지 않은 그림은 0에 가깝고, 화면 전체 물듦은 그 몫).
static func _tint(pa: PackedByteArray, pb: PackedByteArray, w: int, h: int) -> Vector3i:
	var hist := PackedInt32Array()  # 채널마다 511칸 (차이 -255~255), 한 줄로 (배열 속 PackedInt32Array는 값 복사라 크기가 안 붙는다)
	hist.resize(511 * 3)
	var cnt := 0
	for y in range(0, h, STEP * 2):
		var row := y * w * 3
		for x in range(0, w, STEP * 2):
			var i := row + x * 3
			for c in 3:
				hist[c * 511 + pa[i + c] - pb[i + c] + 255] += 1
			cnt += 1
	var med := Vector3i.ZERO
	for c in 3:
		var acc := 0
		for v in 511:
			acc += hist[c * 511 + v]
			if acc * 2 >= cnt:
				med[c] = v - 255
				break
	return med


## 효과 점이 칸의 1/4 넘게 찬 격자 칸을 이웃끼리 묶어, PART_MIN보다 큰 덩어리 수.
static func _parts(cells: PackedInt32Array, gw: int, gh: int, total: int) -> int:
	var per := float(CELL * CELL) / (STEP * STEP)  # 한 칸의 훑은 점 수
	var seen := PackedByteArray()
	seen.resize(gw * gh)
	var min_cells := PART_MIN * total / per
	var count := 0
	for s in gw * gh:
		if seen[s] == 1 or cells[s] < per * 0.25:
			continue
		var stack := [s]
		seen[s] = 1
		var size := 0
		while not stack.is_empty():
			var c: int = stack.pop_back()
			size += 1
			var cx := c % gw
			var cy := c / gw
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := cx + o.x
				var ny := cy + o.y
				if nx < 0 or ny < 0 or nx >= gw or ny >= gh:
					continue
				var k := ny * gw + nx
				if seen[k] == 0 and cells[k] >= per * 0.25:
					seen[k] = 1
					stack.append(k)
		if size >= min_cells:
			count += 1
	return count


## 모은 칸들의 요약: peak·mean(보인 칸 평균 넓이)·vis(초, 화면 1% 넘게)·hold(초, 최고 넓이 절반 넘게)·inten·ink/color/light(몫)·parts(최고 칸)·volume.
func summary() -> Dictionary:
	var peak := 0.0
	var pk := 0
	var shown := 0
	var area_sum := 0.0
	var inten_sum := 0.0
	var vol := 0.0
	var dark := 0
	var mid := 0
	var light := 0
	for i in rows.size():
		var r: Dictionary = rows[i]
		vol += float(r["area"]) * float(r["inten"]) * dt
		dark += int(r["dark"])
		mid += int(r["mid"])
		light += int(r["light"])
		if float(r["area"]) > peak:
			peak = float(r["area"])
			pk = i
		if float(r["area"]) >= SHOWN:
			shown += 1
			area_sum += float(r["area"])
			inten_sum += float(r["inten"])
	var px := maxf(dark + mid + light, 1.0)
	var held := 0  # 본 그림 시간: 최고 넓이의 절반 넘게 덮은 칸 (바닥 자국이 오래 남아 '보인 초'는 재는 창 끝까지 찼다)
	for r: Dictionary in rows:
		if float(r["area"]) >= peak * 0.5 and peak > 0.0:
			held += 1
	return {"peak": peak, "mean": area_sum / maxf(shown, 1.0), "vis": shown * dt, "hold": held * dt, "inten": inten_sum / maxf(shown, 1.0),
		"ink": dark / px, "color": mid / px, "light": light / px,
		"parts": int(rows[pk]["parts"]) if rows.size() > 0 else 0, "volume": vol}


## 한 줄 (로그·표에 붙여 넣기).
static func line(s: Dictionary) -> String:
	return "peak %.3f mean %.3f vis %.2f hold %.2f inten %.3f ink %.2f color %.2f light %.2f parts %d volume %.4f" % [
		s["peak"], s["mean"], s["vis"], s["hold"], s["inten"], s["ink"], s["color"], s["light"], s["parts"], s["volume"]]
