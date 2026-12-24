class_name BotAttr
extends RefCounted
## 맞음 붙이기 (12-22 astra 2차 5-2): '무엇에 맞았나'를 짐작이 아니라 게임이 맞는 순간 적어 둔 값으로 —
##   친 적 = Player.hit_log.src (적 공격·화살·몸통 닿기가 맞히기 바로 앞에 HitLog.cur로 넣는 그 적),
##   원인 = Player.hit_log.final_cause (attack 예고된 공격 · arrow 날아온 탄 · mark 우두머리 표시 · contact 몸통 · lane 함포 · fire 불길 · poison 장판).
##   맞은 기록 파일(HitRecordLog)과 같은 원천이다. 그 적의 공격 자료는 봇이 물리 틱마다 적어 둔 '마지막 예고' (BotMetrics._last_att) —
##   HitRecord의 kind 칸은 그리기 프레임마다 훑어서 헤드리스(그리기 프레임 0.3~0.5초)에선 짧은 예고를 놓치므로 쓰지 않는다.
## 이름 없는 공격의 이름 (예전: 자료 경로의 파일 이름 = 대장 id라 한 대장의 이름 없는 공격이 모두 'K:K' 하나로 뭉쳤다):
##   move_name → resource_name → .tres 안 sub_resource id (경로의 '::' 뒤, 예 K_cone_read_follow) → 꼴_예고_반경 (예 cone_w85_r306).
## 옛 짐작(guess: 그 틱에 예고가 끝난 것 중 영웅 점을 품은 것, 없으면 가장 가까운 것에 ~)은 견줌용으로만 남긴다 ([bot] attr_same/attr_diff).


## 공격 자료의 안정된 이름.
static func att_name(d: EnemyAttackData) -> String:
	if d == null:
		return "?"
	if d.move_name != "":
		return d.move_name
	if d.resource_name != "":
		return d.resource_name
	var path := d.resource_path
	if path.contains("::"):
		return path.get_slice("::", 1)
	if path != "":
		return path.get_file().get_basename()
	return "%s_w%d_r%d" % [String(EnemyAttackData.Kind.find_key(d.kind)).to_lower(), roundi(d.windup * 100.0), roundi(d.radius)]


## 게임 기록으로 붙인 이름. enemy = 친 적 id ("" = 없음), att = 그 적의 마지막 예고 이름 ("" = 모름), shoot = 그 예고가 쏘기인가,
## mark_of = 표시에 맞았을 때 그 표시 주인의 "id:공격" ("" = 못 찾음).
static func real(cause: String, enemy: String, att: String, shoot: bool, mark_of: String) -> String:
	match cause:
		"mark":
			return (mark_of if mark_of != "" else "?:?") + "+mark"
		"arrow":
			return "%s:%s" % [enemy if enemy != "" else "?", att if shoot and att != "" else "arrow"]
		"attack":
			return "%s:%s" % [enemy if enemy != "" else "?", att if att != "" else "?"]
		"contact":
			return "%s:contact" % (enemy if enemy != "" else "?")
	if cause == "pilsal":
		return "%s:필살" % (enemy if enemy != "" else "?")  # 필살 마지막 타 (친 적이 적혀 있으면 그 대장)
	return "stage:%s" % (cause if cause != "" else "?")


## 늦게 떨어진 필살 타의 이름 (PilsalLateBlow) — 표의 '필살에 맞음'에 든다.
static func late_name(boss_id: String) -> String:
	return "%s:필살(늦은 타)" % boss_id


## 필살 피해인가 (표·셈 공통 뜻): 마지막 타 · 늦은 타 · 필살이 뿌린 것 (stage:pilsal_lob·pilsal_acorn·pilsal_fire 등).
static func is_pilsal(name: String) -> bool:
	return name.ends_with(":필살") or name.contains(":필살(") or name.begins_with("stage:pilsal")


## 옛 짐작 (순수): live = [{name, ended (예고가 끝났거나 0.05초 안), has (영웅 점을 품음), mark (그 적 표시가 품음), dist (겨눈 자리까지)}] — 적어 둔 차례대로.
static func guess(live: Array) -> String:
	var name := "other"
	var near := INF
	for x: Dictionary in live:
		if not bool(x["ended"]):
			continue
		if bool(x["has"]):
			return String(x["name"])
		if bool(x["mark"]):
			return String(x["name"]) + "+mark"
		if float(x["dist"]) < near:
			near = float(x["dist"])
			name = "~" + String(x["name"])
	return name


## 두 이름이 같은 공격을 가리키나 (~ 와 +mark 꼬리는 떼고 견줌).
static func same(a: String, b: String) -> bool:
	return a.trim_prefix("~").trim_suffix("+mark") == b.trim_prefix("~").trim_suffix("+mark")
