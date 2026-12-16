extends SceneTree
## 효과 균형 판 촬영 (메인 12-16 밤 연구: 기술 효과가 패 단계마다 자라나, 네 영웅이 비슷한가, 대장 효과가 영웅 3단계(보통)·
## 4단계(어려움·지옥) 기준에 맞나). 도구만 — 게임 값은 이 프로세스 안에서만 바꾼다.
## 영웅: 4기술 × 단계 1~4 (vfx_level 1·3·6·9), 칸마다 판 셋 — base(기술 없음)·cast_m(냄, 영웅 몸 숨김: 수치용)·cast_v(냄, 몸 보임: 판 그림).
## 대장: 이름난 기술 앞 4개 + 필살, 등급 = 난이도 mode (0 보통 = 효과 3단계 · 1 어려움 = 4단계, BossFxFrame), 판 셋 — 영웅과 같음.
## 수치용 판(base·cast_m)은 영웅·적·대장 몸 스프라이트를 숨긴다 (대기 동작 박자가 판마다 달라 몸 전체가 효과로 세어져서).
## 모든 칸 같은 바닥(STAGE)·같은 적 여섯·같은 카메라. 결과: <out>/<칸>/<판>/f_###.png·times.txt, <out>/cells.tsv.
## godot --path . --resolution 405x720 --fixed-fps 60 -s res://tools/shots/fx_balance_shot.gd -- <out> hero <영웅 id> [칸 0123] [단계 1234]
## godot --path . --resolution 405x720 --fixed-fps 60 -s res://tools/shots/fx_balance_shot.gd -- <out> boss <대장 .tres> <mode 0|1>
## 수치·판 그림: python tools/shots/fx_balance_metrics.py <out> ...

const STAGE := &"manchuria_395"
const LEVEL := [0, 1, 3, 6, 9]  # 단계 → vfx_level (SkillGrowthData.stage_from)
const SLOTS := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.COUNTER, SkillCaster.Slot.CHARGE]  # 1번·2번·3번·4번
const SLOT_ID := ["tap", "dash", "counter", "charge"]
const HERO_SEC := 2.5
const BOSS_SEC := 2.0
const PILSAL_SEC := 6.0
const BOSS_UP := Vector2(0, -220)  # 대장 자리 = 영웅 자리 + 이것 (기술이 영웅 쪽으로)

var rig: FxBalanceRig
var cells: PackedStringArray = []


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(11)
	rig = FxBalanceRig.new(self)
	if a[1] == "hero":
		await _hero(out, StringName(a[2]), a[3] if a.size() > 3 else "0123", a[4] if a.size() > 4 else "1234")
	else:
		await _boss(out, a[2], int(a[3]) if a.size() > 3 else 0)
	var tag: String = a[2].get_file().get_basename() + ("" if a[1] == "hero" else "_m" + (a[3] if a.size() > 3 else "0"))
	var f := FileAccess.open(out.path_join("cells_%s.tsv" % tag), FileAccess.WRITE)
	f.store_string("\n".join(cells) + "\n")
	f.close()
	print("FXBAL done cells=%d" % cells.size())
	quit()


func _hero(out: String, hero: StringName, slots: String, stages: String) -> void:
	SkillGrowthData.top_open = true  # 4단계 열기 (판에서는 많이 깬 영웅만)
	SkillGrowthData.mode = 1  # 어려움 상한 = 4단계
	await rig.open(STAGE, hero)
	SkillGrowthData.top_open = true  # 판 시작이 다시 닫았을 수 있어 한 번 더
	SkillGrowthData.mode = 1
	var caster := rig.player.get_node("SkillCaster") as SkillCaster
	_mute_auto()
	for si in slots:
		var slot: SkillCaster.Slot = SLOTS[int(si)]
		var def := caster.def_of(slot)
		if def == null:
			continue
		for st in stages:
			def.vfx_level = LEVEL[int(st)]
			var cell := "%s_%s_s%s" % [hero, SLOT_ID[int(si)], st]
			for pass_name in ["base", "cast_m", "cast_v"]:
				_reset_hero(caster, slot)
				rig.show_body(pass_name == "cast_v")
				await rig.settle(0.4)
				var cast: bool = pass_name != "base"
				await rig.record(out.path_join(cell).path_join(pass_name), HERO_SEC,
					func() -> void:
						if cast:
							caster.cast(slot, 1.0))
				await rig.settle(2.2)
			cells.append("\t".join([cell, "hero", hero, SLOT_ID[int(si)], caster.display_name(slot), st]))
			print("FXBAL %s" % cell)


func _reset_hero(caster: SkillCaster, slot: SkillCaster.Slot) -> void:
	caster.cancel_runs()
	caster.reset_cooldown(slot)
	rig.player.global_position = rig.home
	rig.player.velocity = Vector2.ZERO
	rig.player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	rig.ring(rig.home)


## 영웅 평타·자동 마무리가 판에 섞이지 않게.
func _mute_auto() -> void:
	var aa := rig.player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED


func _boss(out: String, boss_path: String, mode: int) -> void:
	SkillGrowthData.mode = mode  # 대장 효과 등급 (BossFxFrame.tier)
	await rig.open(STAGE, &"yi_sun_sin")
	SkillGrowthData.mode = mode
	_mute_auto()
	var d := load(boss_path) as EnemyData
	var tier := TierLookData.tier(d)  # 0 졸병·1 정예·2 중장·3 대장 (게임 기준)
	if mode > 0:  # 그 난이도 판의 뽑기 기술·간판 기술 단계 (stage_apply와 같은 길, boss_fx_board)
		d = BossDraw.apply(d, 7, -1, mode, mode)
		if d.is_boss:
			d = BossLevels.apply(d, mode)
	var sp := rig.spawner
	sp.boss_data = d
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	print("FXBAL boss pre once=%s scene=%s target=%s" % [sp.boss_spawned_once, sp.enemy_scene != null, sp.target])
	sp.boss_spawned_once = false  # 판이 제 대장을 이미 냈어도 재는 대장을 낸다
	var e := sp.spawn_boss()
	print("FXBAL boss spawned %s" % e)
	if e == null:  # 못 내면 곧장 끝낸다 (기다리다 시간 끝에 잘리지 않게)
		push_error("FXBAL boss spawn failed: %s" % boss_path)
		quit(3)
		return
	e.attack.hold(99999.0)
	await rig.wait_frames(150)
	print("FXBAL boss settled")
	sp.active = false
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	var id := boss_path.get_file().get_basename()
	var grade := tier + mode  # 목표 영웅 단계: 정예 1·중장 2·대장 3, 어려움 +1 (사용자 12-17)
	var kind: String = ["mob", "elite", "mid", "boss"][clampi(tier, 0, 3)]
	var moves := _moves(e)
	if BossBigBeat.of(e) or (e.data.boss_feel and e.data.boss_feel.big_beat and e.data.boss_feel.big_beat.attack):
		moves.append(["필살", null])  # 필살이 있는 적만
	for mi in moves.size():
		var m: Array = moves[mi]
		var cell := "%s_g%d_m%d" % [id, grade, mi]
		var pilsal: bool = m[1] == null
		for pass_name in ["base", "cast_m", "cast_v"]:
			_reset_boss(e)
			rig.show_body(pass_name == "cast_v")
			rig.player.get_node("PlayerView").visible = false  # 대장 판: 영웅 몸은 늘 숨김
			await rig.settle(0.5)
			if pass_name != "base" and not pilsal:
				await _windup(e, m[1])  # 예고(빨간 자리)는 빼고 친 순간부터
			var go: bool = pass_name != "base" and pilsal
			await rig.record(out.path_join(cell).path_join(pass_name), PILSAL_SEC if pilsal else BOSS_SEC,
				func() -> void:
					if go:
						_pilsal(e))
			e.attack.hold(99999.0)
			await rig.settle(2.0)
		cells.append("\t".join([cell, kind, id, "m%d" % mi, m[0], str(grade)]))
		print("FXBAL %s %s" % [cell, m[0]])


func _reset_boss(e: Enemy) -> void:
	e.attack.hold(99999.0)
	e.global_position = rig.home + BOSS_UP
	e.knockback = Vector2.ZERO
	e.health.current = e.health.max
	rig.player.global_position = rig.home


func _windup(e: Enemy, p: EnemyAttackData) -> void:
	AttackSwap.to(e.attack, p)
	e.attack.hold_left = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, rig.player)
	EnemyActions.on_windup(e)
	var cap := int(p.windup * 60.0) + 240
	while e.attack.state == EnemyAttack.State.WINDUP and cap > 0:
		cap -= 1
		rig.player.global_position = rig.home
		await physics_frame


## 필살: 틀 걸린 대장은 필살 시계를 걸고, 아니면 큰 박자 기술을 바로 (외침·체크 창 포함 PILSAL_SEC초).
func _pilsal(e: Enemy) -> void:
	e.attack.hold_left = 0.0
	var beat := BossBigBeat.of(e)
	if beat and beat.clock:
		beat.clock.pending = true
	elif e.data.boss_feel and e.data.boss_feel.big_beat and e.data.boss_feel.big_beat.attack:
		AttackSwap.to(e.attack, e.data.boss_feel.big_beat.attack)
		e.attack.state = EnemyAttack.State.READY
		e.attack.begin_windup(e.global_position, rig.player)


## 이름난 기술 앞 4개 (같은 이름 한 번, boss_fx_board와 같은 고르기).
func _moves(e: Enemy) -> Array:
	var out: Array = []
	var seen := {}
	var pats: Array = e.attack.patterns if not e.attack.patterns.is_empty() else [e.data.attack]  # 정예: 패턴 없이 기술 하나
	for p: EnemyAttackData in pats:
		if p == null:
			continue
		var n := p.move_name if p.move_name != "" else String(p.resource_name)
		if n == "":
			n = "기본 공격"
		if seen.has(n):
			continue
		seen[n] = true
		out.append([n, p])
	return out.slice(0, 4)
