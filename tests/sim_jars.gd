class_name SimJars
extends RefCounted
## 시뮬의 탕약 항아리 (시뮬 점검 2026-12-02, build/plan/sim_audit.md): 게임은 무대마다 깨지는 항아리 3개(BreakableData: 25초마다 다시,
## 60% 탕약, 최대 체력 25% 회복)가 있는데 시뮬엔 없었다. 켜면(HH_JARS=1 또는 StageSim.use_jars) 게임과 같은 BreakableField를
## 붙여 손으로 굴린다 (깨기: 근접 휘두름·내닫기로 지나감, 줍기: 밟으면). 게임 코드·값은 그대로.
## 봇 (사람 짐작): 체력이 SEEK_HP 아래면 가장 가까운 탕약으로 걷고, 탕약이 없으면 SEEK_RANGE 안 항아리로 걸어가 깬다
## (가까우면 내닫아 지나간다). 예고를 피하는 것이 늘 먼저 (StageSim이 _dodge 뒤에 부른다).

static var ON: bool = OS.get_environment("HH_JARS") == "1"
const SEEK_HP := 0.6
const SEEK_RANGE := 700.0


## 판 꾸리기 끝에 붙인다 (게임 StageApply: 영역 = 지도 사각형에서 max(prop_inset, 160) 안쪽, 씨앗 = 무대 seed).
static func attach(sim: StageSim) -> BreakableField:
	var st := sim.stage
	if st == null or st.breakable == null:
		return null
	var f := BreakableField.new()
	f.player = sim.player
	f.auto_attack = sim.atk  # _ready에서 휘두름 신호를 잇는다
	f.obstacles = sim.obstacles
	sim.suite.add_child(f)
	f.set_physics_process(false)
	var rect := st.background_rect if st.background_rect.has_area() else Arena.new().rect
	f.setup(st.breakable, rect.grow(-maxf(st.prop_inset, 160.0)), st.seed)
	return f


static func tick(f: BreakableField, dt: float) -> void:
	if f and is_instance_valid(f):
		f.tick(dt)


## 다쳤으면 탕약·항아리 쪽으로. 움직였으면 true (그 틱은 적에게 붙지 않는다).
static func steer(f: BreakableField, p: Player) -> bool:
	if f == null or not is_instance_valid(f) or p.health.current >= p.health.max * SEEK_HP:
		return false
	var at := p.global_position
	var best := Vector2.INF
	for pot in f.potions:
		var q: Vector2 = pot.pos
		if q.distance_to(at) < best.distance_to(at):
			best = q
	var jar := best == Vector2.INF
	if jar:
		for q in f.jars:
			if q.distance_to(at) <= SEEK_RANGE and q.distance_to(at) < best.distance_to(at):
				best = q
	if best == Vector2.INF:
		return false
	var to := best - at
	if jar and to.length() < 220.0 and p.dash.is_full():
		p.request_dash(to.normalized())  # 내닫아 지나가면 깨진다
	else:
		p.set_move_input(to.normalized())
		p.facing = to.normalized()
	return true
