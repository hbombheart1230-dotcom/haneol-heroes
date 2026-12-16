class_name SetPieceTrigger
extends RefCounted
## 역사 장면의 때 (BattleEventData.trigger, 12-16 안 가): 판마다 한 번. 조건이 선 뒤 trigger_delay초,
## 그리고 우두머리 큰 한 방·다른 사건 예고가 없을 때 (StageHazards.event_free) 연다. 판정·피해와 무관 — 언제만.
## 우두머리 등장 = 물결이 우두머리전(BOSS)이 되고 우두머리가 판에 있음, 마지막 물결 = 마지막 물결 싸움(RUN),
## 우두머리 첫 무력화 = 판의 우두머리 중 하나가 무력화(BossBreak.broken) 중 — 무력화 중엔 우두머리가 치지 않아 고요한 틈.

var data: BattleEventData
var fired := false
## 조건이 이어 선 시간(초).
var held: float = 0.0
## 이미 연 장면 (물결 진행 하나 = 판 하나 기준): 구역을 넘어 장치를 다시 만들어도 같은 판에선 다시 열지 않는다.
static var _done := {}


func _init(d: BattleEventData) -> void:
	data = d


## 이번 틱에 장면을 열어야 하면 true (한 번만).
func step(delta: float, host: StageHazards) -> bool:
	if fired or host == null or _done.has(_key(host)):
		return false
	if not host.running() or not _cond(host):
		held = 0.0
		return false
	held += delta
	if held < data.trigger_delay or not host.event_free(null):
		return false
	if EnemyAttack.active_windups > 0 and held < data.trigger_delay + 2.0:  # 떠 있는 적 예고가 끝나길 잠깐 (최대 2초) — 장면이 예고를 덮지 않게
		return false
	fired = true
	_done[_key(host)] = true
	return true


func _key(host: StageHazards) -> String:
	var w: Variant = host.spawner.waves if host.spawner else null
	return "%d|%s" % [w.get_instance_id() if w is Object else 0, data.resource_path]


func _cond(host: StageHazards) -> bool:
	var w: WaveRunner = host.spawner.waves if host.spawner else null
	match data.trigger:
		BattleEventData.Trigger.LAST_WAVE:
			return w != null and w.phase == WaveRunner.Phase.RUN and w.is_last()
		BattleEventData.Trigger.BOSS_ENTER:
			return host.boss() and not _bosses(host).is_empty()
		BattleEventData.Trigger.BOSS_BREAK:
			for b in _bosses(host):
				if BossBreak.broken(b):
					return true
	return false


static func _bosses(host: StageHazards) -> Array:
	var out: Array = []
	if not host.is_inside_tree():
		return out
	for b in host.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		if b is Enemy and is_instance_valid(b) and (b as Enemy).health and (b as Enemy).health.is_alive():
			out.append(b)
	return out


## 장면이 이 적에게 주는 몫: 우두머리 0, 적장(정예·중장, CommanderBrain) commander_scale, 졸개 1.
static func share(d: BattleEventData, en: Enemy) -> float:
	if not d.is_set_piece() or en.data == null:
		return 1.0
	if en.data.is_boss:
		return 0.0
	return d.commander_scale if CommanderBrain.is_commander(en) else 1.0
