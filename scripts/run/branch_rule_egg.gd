class_name BranchRuleEgg
extends BranchRule
## 사임당 벌레 갈래 규칙 · 알 낳기 (사용자 12-14 승인): 풀벌레·매화가 졸병을 쓰러뜨리면 그 자리에 먹 알이 남고, hatch_time초 뒤
## 작은 풀벌레(per_egg마리)로 깬다. 깬 벌레는 life초·bites번 물고, 한꺼번에 max_alive마리까지 (넘으면 알이 그냥 마름).
## 소환 무리가 싸울수록 불어난다 (수가 축). 대장 싸움에서는 졸병이 쓰러져야 생기므로 대장을 녹이지 않는다.
## 깬 벌레는 풀벌레 기술(CritterSkill) 값을 빌린 SummonCritter — critter_skill.gd는 건드리지 않는다 (효과 쪽 파일, 메인 12-14).
## 자기 무리(GROUP)만: 3초 사는 작은 벌레라 대장 털어 내기·구역 넘기 대상이 아니다 (넘으면 제자리에서 사라짐).
## 패 꼬임(RuleTwist): 마리(per_egg)·유지(life)·물기(bites)·깨는 시간·매화 맞힘에도 알(plum_every)·최대 마리(max_alive).
## 동작만 — 알 그림은 look (BranchEggLook), 그리기·박자는 BranchEggLayer.

const GROUP := &"rule_hatchlings"
const LAID := &"egg_laid"

@export var hatch_time: float = 1.0
@export var per_egg: int = 1
@export var life: float = 3.0
@export var bites: int = 2
@export var max_alive: int = 3
## 0이 아니면 매화에 맞은 졸병 plum_every마리마다 하나에 (쓰러뜨리지 않아도) 알.
@export var plum_every: int = 0
@export var max_eggs: int = 6
## 깬 벌레 크기 = 풀벌레 × size_mult (작게: 화면 혼잡 줄이기, 메인 12-14 주의 2).
@export var size_mult: float = 0.75
@export var look: BranchEggLook
@export_group("모아 터뜨리기 (CritterPile, 12-24)")
## 켜면 풀벌레가 흩어지지 않고 가장 센 적 하나(대장 > 중장 > 정예 > 가까운 적)에 몰려 붙는다.
@export var focus: bool = true
## 센 적(중장 이상)에 붙은 벌레의 물기 배율 (매화를 안 쓰면 지금보다 세지면 안 됨).
@export var focus_bite_k: float = 0.5
## 매화가 터뜨리는 문턱 (붙은 벌레 수), 한 방 몫 상한 수, 한 입 피해 대비 배율 (한 방 = 수 × 한 입 × 이 값).
@export var pile_need: int = 8
@export var pile_cap: int = 12
@export var slam_k: float = 80.0
## 거듭 꽃잎(매화 타수)이 이 수 이상이면 큰 나비가 한 번 더 (둘째는 second_share 몫, 같은 적, second_delay초 뒤).
@export var second_beats: int = 6
@export var second_share: float = 0.5
@export var second_delay: float = 0.4
## 매화를 낸 뒤 큰 나비가 내리꽂기까지 (그 사이 벌레가 날아오른다: on_launch는 바로, on_slam·피해·boost는 이 뒤). 적이 그사이 쓰러지면 피해도 on_slam도 없다.
@export var slam_delay: float = 0.42
## 한 방 상한 (그 판 적의 실제 최대 체력 몫, 첫·둘째 나비 합쳐): 대장 / 중장·정예.
@export var cap_boss: float = 0.12
@export var cap_mid: float = 0.30
## 터진 뒤 boost_time초 동안 그 적에 붙는 벌레의 물기 배율 (focus_bite_k 대신, 모자란 몫 채우기). 매화를 안 쓰면 일어나지 않는다.
@export var boost_bite_k: float = 1.0
@export var boost_time: float = 4.0
## 마무리 타(평타 끝 타)로 대장·중장 몸에 알: 이 초마다 한 번 (알이 깨면 그 적에 몰려 쌓인다).
@export var finisher_egg_gap: float = 2.5
## 쌓인 센 적이 휘청일 때 매화 창을 이 초만큼 열어 준다 (피하지 않아도).
@export var stagger_open: float = 0.8

## 알: {rule, pos, born, at, ctx, tpl}. 난 차례.
static var eggs: Array = []
static var _plum_count: int = 0
static var _last_ctx: SkillContext
static var _boss_egg_at: float = -99.0


static func clear_live() -> void:
	eggs.clear()
	_plum_count = 0


func on_hit(ctx: SkillContext, en: Enemy, _dmg: int) -> void:
	if not mine(ctx) or en == null or not is_instance_valid(en) or en.health == null or commander(en) or boss(en) \
			or en.has_meta(LAID):
		return
	_last_ctx = ctx
	var lay := not en.health.is_alive()
	if not lay and ctx.skill and ctx.skill.id == &"plum" and int(v(&"plum_every")) > 0:
		_plum_count += 1
		lay = _plum_count % int(v(&"plum_every")) == 0
	if not lay or eggs.size() >= max_eggs:
		return
	var tpl := template(ctx)
	if tpl == null:
		return
	en.set_meta(LAID, true)
	BranchEggLayer.ensure(ctx.fx)
	var now := EnemyAttack.now_sec()
	eggs.append({"rule": self, "pos": en.global_position, "born": now, "at": now + maxf(float(v(&"hatch_time")), 0.05),
		"ctx": hatch_ctx(ctx, tpl), "tpl": tpl})


## 평타 마무리 타가 대장·중장 몸에 닿으면 알 하나 (쌓일 벌레를 보탠다). 피해는 그대로.
func on_melee(player: Player, en: Enemy, dmg: int) -> int:
	if not focus or en == null or en.data == null or not (boss(en) or en.data.boss_feel != null) or _last_ctx == null or player == null:
		return dmg
	var atk := player.get_node_or_null("AutoAttack") as AutoAttack
	var now := EnemyAttack.now_sec()
	if atk == null or not atk.is_heavy() or now - _boss_egg_at < finisher_egg_gap or eggs.size() >= max_eggs or not is_instance_valid(_last_ctx.player):
		return dmg
	var tpl := template(_last_ctx)
	if tpl == null:
		return dmg
	_boss_egg_at = now
	BranchEggLayer.ensure(_last_ctx.fx)
	eggs.append({"rule": self, "pos": en.global_position, "born": now, "at": now + maxf(hatch_time, 0.05), "ctx": hatch_ctx(_last_ctx, tpl), "tpl": tpl})
	return dmg


## 깬 벌레의 기술 맥락 = 풀벌레 기술 (매화가 낳은 알도 풀벌레로 문다 — 매화 효과·매화 짝·셋에 하나 셈이 물 때마다 돌지 않게, 독립 검토).
static func hatch_ctx(ctx: SkillContext, tpl: CritterSkill) -> SkillContext:
	var c := SkillContext.new()
	c.player = ctx.player
	c.world = ctx.world
	c.fx = ctx.fx
	c.enemy_source = ctx.enemy_source
	c.hit_stop_enabled = ctx.hit_stop_enabled
	c.summon = true  # 깬 벌레는 틀 우두머리 갑옷 없이 문다 (26 그대로, tests/test_boss_summon_armor)
	c.skill = tpl
	return c


## 풀벌레 기술 값 (지금 시전이 풀벌레면 그것 = 패가 바꾼 값, 아니면 영웅 기술 묶음에서 찾는다).
static func template(ctx: SkillContext) -> CritterSkill:
	if ctx.skill is CritterSkill:
		return ctx.skill
	var kit: SkillKit = ctx.player.hero.kit if ctx.player and ctx.player.hero else null
	if kit:
		for s in [kit.tap, kit.dash, kit.charge, kit.counter]:
			if s is CritterSkill:
				return s
	return null


## 박자 (BranchEggLayer._physics_process).
static func tick(tree: SceneTree) -> void:
	if eggs.is_empty():
		return
	if not UpgradeFormsData.get_default().rules_on:
		clear_live()
		return
	var now := EnemyAttack.now_sec()
	var due: Array = []
	for i in range(eggs.size() - 1, -1, -1):
		var g: Dictionary = eggs[i]
		if float(g["at"]) <= now or float(g["at"]) > now + 60.0:
			due.append(g)
			eggs.remove_at(i)
	due.reverse()
	for g in due:
		(g["rule"] as BranchRuleEgg)._hatch(g, tree)


func _hatch(g: Dictionary, tree: SceneTree) -> void:
	var ctx: SkillContext = g["ctx"]
	var tpl: CritterSkill = g["tpl"]
	if ctx == null or ctx.player == null or not is_instance_valid(ctx.player) or not ctx.player.is_inside_tree():
		return
	var alive := tree.get_nodes_in_group(GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
	var n := mini(int(v(&"per_egg")), int(v(&"max_alive")) - alive)
	for i in n:
		var c := SummonCritter.new()
		c.ctx = ctx
		c.owner_node = ctx.player
		c.kind = SummonCritter.Kind.GRASSHOPPER
		c.lifetime = float(v(&"life"))
		c.bites = int(v(&"bites"))
		c.damage = tpl.damage
		c.hit_interval = tpl.hit_interval
		c.speed = tpl.speed
		c.color = tpl.fx_color
		c.art = tpl.grasshopper_art
		c.art_size = tpl.critter_size * size_mult
		c.touch_radius = tpl.touch_radius
		c.bite_scale = tpl.bite_scale
		c.boss_scale = tpl.boss_bite_scale
		c.boss_soft = tpl.boss_soft
		c.boss_bite_slow = tpl.boss_bite_slow
		c.boss_bite_slow_time = tpl.boss_bite_slow_time
		c.swat_max = tpl.boss_swat_max
		c.swat_vfx = tpl.swat_vfx
		c.flinch = tpl.flinch
		c.add_to_group(GROUP)  # 풀벌레 무리(CritterSkill.GROUP)엔 안 넣음 — 넣으면 풀벌레 기술의 최대 수 정리가 진짜 풀벌레를 먼저 지운다 (독립 검토)
		ctx.add_to_world(c, (g["pos"] as Vector2) + Vector2.from_angle(TAU * i / maxi(n, 1)) * 12.0)
