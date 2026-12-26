class_name FightSense
extends RefCounted
## 싸움 읽기 공용 자리 (코드 정리 12-20, 다음: 적장 봇): 영웅을 읽는 적장·우두머리와 사람 닮은 봇(SimHuman·자동 조작)이
## 같은 셈으로 '보고 → 반응 시간 뒤 → 붐비면 놓치기도 → 한 계기에 한 번' 판단한다. 시계는 하나 (싸움 시계 EnemyAttack.now_sec).
## 값(반응 폭·놓침 몫)은 부르는 쪽 데이터 — 여기는 셈만. 정해진 값만 (randf 없음): 씨앗 + 계기 번호로 고른다.
## 다음 봇 작업이 여기에 반응 지연 0.2~0.35초·실수 확률·보이는 예고를 얹는다.

## 계기를 이만큼(초) 넘게 못 봤으면 새 계기 (바빴던 사이).
const SEEN_GAP := 0.1


static func now() -> float:
	return EnemyAttack.now_sec()


## 0~1 정해진 값 (씨앗 + 번호).
static func roll(seed_id: int, n: int) -> float:
	return float(hash([seed_id, n]) & 0xFFFF) / 65535.0


## 이 계기에 대한 반응 시간 lo~hi.
static func react_time(seed_id: int, n: int, lo: float, hi: float) -> float:
	return lerpf(lo, hi, roll(seed_id, n))


## 붐빔 놓침 몫: 보이는 예고가 visible개면 base + per × (visible − 1), 최대 cap (사람 봇·적장 같은 꼴).
static func crowd_share(base: float, per: float, visible: int, cap: float) -> float:
	return minf(base + per * float(maxi(visible - 1, 0)), cap)


## 몫 share로 이 계기를 놓치는지 (정해진 값).
static func misses(seed_id: int, n: int, share: float) -> bool:
	return roll(seed_id, n + 7919) < share


## 계기 key를 처음 본 뒤 반응까지 남은 초: 0 = 읽음, -1 = 놓침. 처음 부르면 지금을 본 시각으로 적고, 놓칠지 그때 정한다.
## 보는 사이가 gap초보다 끊겼으면 새 계기로 다시 본다 (옛 계기의 반응·놓침을 물려받지 않게). holder 메타에 [본 시각, 반응, 놓침, 마지막 본 시각].
static func react_left(holder: Object, key: StringName, seed_id: int, lo: float, hi: float, share: float, gap: float = SEEN_GAP) -> float:
	var t := now()
	if not holder.has_meta(key) or t - float((holder.get_meta(key) as Array)[3]) > gap:
		var n := int(t * 100.0)
		holder.set_meta(key, [t, react_time(seed_id, n, lo, hi), misses(seed_id, n, share), t])
	var m: Array = holder.get_meta(key)
	m[3] = t
	if m[2]:
		return -1.0
	return maxf(float(m[0]) + float(m[1]) - t, 0.0)


## 계기 시각 seen에 아직 남아 있던 반응 시간 (본 적 없으면 0).
static func late_by(holder: Object, key: StringName, seen: float) -> float:
	if not holder.has_meta(key):
		return 0.0
	var m: Array = holder.get_meta(key)
	return maxf(float(m[0]) + float(m[1]) - seen, 0.0)


## 한 계기(at)에 한 번만: 처음이면 적고 true.
static func once(holder: Object, key: StringName, at: float) -> bool:
	if float(holder.get_meta(key, -INF)) == at:
		return false
	holder.set_meta(key, at)
	return true


## 화면 안에 보이는가 (봇·측정 같은 기준: 카메라 화면 가운데 ± spawner.view_half, edge = 가장자리에서 이만큼(px) 안쪽일 때만). 1 보임, 0 안 보임, -1 잴 수 없음 (카메라·화면 없음).
static func on_screen(spawner: Node, pos: Vector2, edge := 0.0) -> int:
	if spawner == null or not is_instance_valid(spawner) or not spawner.is_inside_tree() or not spawner.has_method(&"view_half"):
		return -1
	var half: Vector2 = spawner.call(&"view_half")
	var cam := spawner.get_viewport().get_camera_2d()
	if half == Vector2.INF or cam == null:
		return -1
	var d := pos - CameraView.center(cam)  # 흔들림 뺀 중심 (12-21)
	return 1 if absf(d.x) <= half.x - edge and absf(d.y) <= half.y - edge else 0


## --- 영웅 읽기 (적장·우두머리·봇이 같은 뜻으로) ---

## 내닫기가 막 끝남: 지금 아니고, 시작한 지 window초 안.
static func dash_ended(p: Player, window: float) -> bool:
	return p != null and not p.is_dashing() and p.dashed_within(window)


## 긴 내닫기 중.
static func long_dash(p: Player) -> bool:
	var c := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	return c != null and p.is_dashing() and c.dash_auto.walk.long_dash


## 기 모으는 중.
static func charging(p: Player) -> bool:
	var c := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	return c != null and c.is_charging()


## 큰 기술(충전·반격 같은 '긴 빈 칸') 쓴 시각, 없으면 -1.
static func big_at(p: Player) -> float:
	return HeroCues.big_at(p)
