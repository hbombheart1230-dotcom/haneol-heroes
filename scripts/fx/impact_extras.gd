class_name ImpactExtras
extends RefCounted
## 맞음 덧그림 (12-16 사용자 고름 '라', data/vfx/impact_extras.tres): heroes 영웅의 기술이 적을 한 번에 끊어 칠 때(SkillContext.hit)
## 먹 튀김 입자 (InkBurstParticles) + 화면 일렁임 (ShockwaveFx), 기술을 쓸 때(SkillCaster.skill_cast) 앞쪽 물보라.
## 적을 덮지 않게 입자는 기술 그림 층(SkillArtLayer와 같은 절대 z)에서 적 묶음(EnemySpawner) 바로 앞 — 바닥·기술 그림 위, 적·영웅 아래.
## 일렁임은 색을 더하지 않고 비틀기만 한다 (위 층).

const PATH := "res://data/vfx/impact_extras.tres"

## 측정 도구가 끌 수 있다 (전/후 비교).
static var enabled: bool = true
static var _data: ImpactExtrasData
## 맞음 튀김 상한 셈 (창 시작 시각 ms, 그 안 수), 마지막 일렁임 시각 ms.
static var _win_at: int = -100000
static var _win_n: int = 0
static var _shock_at: int = -100000
## 꽃잎·먹 번갈이 차례.
static var _petal_turn: bool = false


static func data() -> ImpactExtrasData:
	if _data == null:
		_data = load(PATH) as ImpactExtrasData
		if _data == null:
			_data = ImpactExtrasData.new()
	return _data


## 이 영웅의 먹 튀김 색 (heroes에 없으면 null → 아무것도 안 함).
static func color_of(p: Player) -> Variant:
	var h := entry(p)
	return h.get("color", Color.BLACK) if not h.is_empty() else null


## 이 영웅의 설정 (없으면 빈 것).
static func entry(p: Player) -> Dictionary:
	if not enabled or p == null or p.hero == null:
		return {}
	var h: Variant = data().heroes.get(String(p.hero.id))
	return h if h is Dictionary else {}


## 날아가는 탄이 맞힘 (SkillContext.on_projectile_hit): "projectile" 영웅만.
static func on_projectile_hit(ctx: SkillContext, en: Node2D) -> void:
	if ctx and ctx.player and entry(ctx.player).get("projectile", false):
		on_hit(ctx, en)


## 둥근 일렁임 한 번 (세종 해시계 박동): radius 둘레. 꺼져 있거나 heroes 영웅이 아니면 없음.
static func ripple(ctx: SkillContext, at: Vector2, radius: float) -> void:
	if ctx == null or entry(ctx.player).is_empty():
		return
	var s := ShockwaveFx.make(data())
	s.radius = radius
	_add(ctx.world if ctx.world else ctx.player.get_parent(), s, at)


## 한 번에 끊어 친 적 하나 (SkillContext.hit).
static func on_hit(ctx: SkillContext, en: Node2D) -> void:
	if ctx == null or en == null or ctx.player == null:
		return
	var h := entry(ctx.player)
	if h.is_empty():
		return
	var col: Color = h.get("color", Color.BLACK)
	var d := data()
	var now := Time.get_ticks_msec()
	if now - _win_at > int(d.hit_window * 1000.0):
		_win_at = now
		_win_n = 0
	var dir := (en.global_position - ctx.player.global_position).normalized()
	var world := ctx.world if ctx.world else ctx.player.get_parent()
	if _win_n < d.hit_max_per_window and d.part_tex:
		_win_n += 1
		_petal_turn = not _petal_turn
		if _petal_turn and h.has("petal_color") and d.petal_tex:  # 꽃잎은 두 번에 한 번 (먹 튀김과 번갈아, 아껴서)
			_add(world, InkBurstParticles.make(d, false, dir, h["petal_color"], 1.0, -1, d.petal_tex), en.global_position)
		else:
			_add(world, InkBurstParticles.make(d, false, dir, col, float(h.get("dot_k", 1.0)), int(h.get("dot_n", -1))), en.global_position)
		if h.has("fleck_color") and d.fleck_tex:
			_add(world, InkBurstParticles.make(d, false, dir, h["fleck_color"], 1.0, d.fleck_amount, d.fleck_tex), en.global_position)
	if bool(h.get("shock", true)) and now - _shock_at >= int(d.shock_gap * 1000.0):
		_shock_at = now
		_add(world, ShockwaveFx.make(d), en.global_position)


## 기술을 쓸 때: player의 SkillCaster.skill_cast에 잇는다 (heroes 영웅만).
static func attach(player: Player) -> void:
	if player == null or color_of(player) == null or not entry(player).get("swing", true):
		return
	var caster := player.get_node_or_null("SkillCaster") as SkillCaster
	if caster and not caster.skill_cast.is_connected(_on_cast.bind(player)):
		caster.skill_cast.connect(_on_cast.bind(player))


static func _on_cast(_slot: int, _hits: int, player: Player) -> void:
	on_swing(player)


## 앞쪽(바라보는 쪽)으로 물보라.
static func on_swing(player: Player) -> void:
	if player == null or not player.is_inside_tree():
		return
	var col: Variant = color_of(player)
	var d := data()
	if col == null or d.part_tex == null:
		return
	var dir := player.facing.normalized() if player.facing != Vector2.ZERO else Vector2.DOWN
	_add(player.get_parent(), InkBurstParticles.make(d, true, dir, col), player.global_position + dir * d.swing_ahead)


static func _add(world: Node, n: Node2D, pos: Vector2) -> void:
	if world == null or n == null:
		return
	if n is InkBurstParticles:
		InkBurstParticles.attach(world, n, pos)  # 풀에서 꺼낸 것도 (FxPool)
	else:
		world.add_child(n)
		n.global_position = pos
	if n is ShockwaveFx:
		return
	var f := Feedback.instance
	n.z_as_relative = false
	n.z_index = f.feel.skill_art_z if f and f.feel else 0
	var foes := world.get_node_or_null("EnemySpawner")
	if foes:
		world.move_child(n, foes.get_index())
