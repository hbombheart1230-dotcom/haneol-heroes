class_name WindupBeat
extends RefCounted
## 정예·중장 예비동작 칸 고르기 (WindupBeatData, 그림만). EnemySprite·EnemySprite3D가 묻는다.
##   구운 중장: 젖힌 칸·내려온 칸을 자료로 적은 시트만 여기서 칸을 고른다 (나머지는 AttackTiming.enemy_frame).
##   돌진 예고: 제자리에 선 정예·중장은 달리던 자세 대신 치는 동작의 젖힌 자세로 버틴다. 뛰쳐나가면 다시 달린다.

const ATTACK := "attack"


## 이 시트의 [젖힌 칸, 내려온 칸], 없으면 빈 배열.
static func beat(sheet: SpriteSheetSet, anim: String) -> PackedInt32Array:
	var d := WindupBeatData.get_default()
	if not d.enabled or sheet == null or anim != ATTACK:
		return PackedInt32Array()
	return d.sheets.get(sheet.resource_path.get_file().get_basename(), PackedInt32Array())


## 예고 칸 (순수): left = 칠 때까지 남은 초, total = 예고 전체 초.
static func windup_frame(left: float, total: float, hold: int, land: int, d: WindupBeatData) -> int:
	var between := land - hold - 1
	if between > 0 and left <= d.snap_sec:
		return hold + 1 + mini(int((1.0 - left / maxf(d.snap_sec, 0.001)) * between), between - 1)
	var u := clampf((total - left) / maxf(total * d.raise_share, 0.001), 0.0, 1.0)
	return mini(int((1.0 - (1.0 - u) * (1.0 - u)) * (hold + 1)), hold)


## 회복 칸 (순수): 내려온 칸부터 끝 칸까지.
static func recover_frame(r: float, land: int, frames: int) -> int:
	return clampi(land + int(clampf(r, 0.0, 1.0) * (frames - land)), land, frames - 1)


## 지금 공격 칸. 적어 둔 시트가 아니면 -1 (예전 길).
static func frame(e: Enemy, anim: String) -> int:
	var b := beat(e.data.sprite_sheet, anim)
	if b.size() < 2:
		return -1
	var a := e.attack
	if a.state == EnemyAttack.State.RECOVER:
		return recover_frame(BossMotion.ratios(e).y, b[1], e.data.sprite_sheet.frame_count(anim))
	var d := WindupBeatData.get_default()
	var total := LiveAttackMotion.strike_total(a)  # 늦게 치기 한 박자 포함
	var left := a.strike_left()
	if charge_wait(e):
		left = maxf(left, d.snap_sec + 0.001)  # 돌진: 뛰쳐나갈 때까지 젖힌 채 (제자리서 내려치지 않는다)
	return windup_frame(left, total, b[0], b[1], d)


## 돌진 예고로 제자리에 서 있는 정예·중장인가 (대장은 제 동작이 따로 있다).
static func charge_wait(e: Enemy) -> bool:
	var d := WindupBeatData.get_default()
	var a := e.attack if e else null
	if not d.enabled or not d.charge_hold or a == null or a.data == null or e.data == null or e.data.is_boss:
		return false
	if a.state != EnemyAttack.State.WINDUP or a.data.kind != EnemyAttackData.Kind.CHARGE or a.data.anim != &"run" or a.data.live_anim != &"":
		return false
	if e.data.rider != null:
		return false  # 말 탄 중장의 제 돌진 몸짓이 있으면 그쪽 (RiderPose)
	if (e.velocity - e.knockback).length() > EnemyMotionData.get_default().idle_below:
		return false  # 걸으며 예고: 다리는 달린다 (맞아서 밀린 것은 걸음이 아니다)
	if EnemySprite3D.rig_of(e) != null:
		return _live_clip(e).has("strike_i")
	return beat(e.data.sprite_sheet, ATTACK).size() >= 2


## 3D 달리기 재생 배율: 돌진은 트윈이 몸을 옮겨 velocity가 0 → 실제 달리는 빠르기로, 적어도 1배 (느리면 젖힌 자세에서 달리기로 섞는 시간까지 늘어져 젖힌 채 미끄러진다).
static func dash_rate(e: Enemy, px: float) -> float:
	var d := e.attack.data if e.attack else null
	var v := d.length / maxf(d.charge_time, 0.01) if d and d.kind == EnemyAttackData.Kind.CHARGE else 0.0  # 벽에 막혀 짧아져도 빠르기는 같다 (ChargeRun.launch)
	if e.charge_run == null and not (e._charge_tw and e._charge_tw.is_valid() and d and e._charge_tw.get_total_elapsed_time() < d.charge_time):
		v *= 0.5  # 길을 다 달린 뒤: 미끄러지며 선다 (MountStride.charge_speed와 같은 몫)
	return maxf(v / maxf(px, 1.0), 1.0)


static func _live_clip(e: Enemy) -> Dictionary:
	return (EnemySprite3D.rig_of(e).data as Live3DHeroData).clip(String(WindupBeatData.get_default().charge_key))


## 3D 돌진 예고의 원본 시각: 젖힌 점(strike_i - 1)까지 빨리 올라가 뛰쳐나갈 때까지 버팀 (휘두르지 않는다).
static func charge_time(e: Enemy, clip: Dictionary) -> float:
	var top := int(clip["strike_i"]) - 1
	return LiveAttackMotion.time_at(clip["times"], top * BossMotion.wind(e.attack.windup_ratio(), BossMotionData.get_default()))
