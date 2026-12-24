class_name SoundSlots
extends RefCounted
## 새 소리를 끼울 자리 (12-24, 후보를 듣고 고른 것만). 자리 이름 = 소리 묶음(sfx_bank)의 종류 이름.
## 묶음에 그 이름의 소리가 없으면 지금 소리가 그대로 난다 (소리·크기·높이·간격 모두 같게). 넣기: tools/audio/install_sounds.py.

const SKILL_DRUM := &"skill_drum"      # 1 기술용 북 (필살·예고 북과 갈라짐)
const ANSWER_OK := &"answer_ok"        # 2 답 성공
const ANSWER_FAIL := &"answer_fail"    # 3 답 실패·필살 맞음
const BLAST := &"blast"                # 4 화약 폭발
const BIND := &"bind"                  # 5 디버프 걸림
const UNBIND := &"unbind"              # 5 풀려남 (지금은 소리 없음)
const FLOOR_WET := &"floor_wet"        # 6 바닥이 젖음·얼음 (지금은 소리 없음)
const FLOOR_SNOW := &"floor_snow"      # 6 눈보라 (지금은 소리 없음)
const HEARTBEAT := &"heartbeat"        # 7 심장
const DIAL_TICK := &"dial_tick"        # 8 세종 째깍
const CARD_SEAL := &"card_seal"        # 10 패 고름
## 9 대장 예고 원소는 TellShowData.element_tell (원소 이름 → 자리).


## 묶는 소리(쇠사슬)를 쓰는 디버프: 줄로 끌기 · 끌고 달림 · 방패 우리. 독풀·꿀·눈보라·연기·삼킴·붙잡기는 지금 소리 그대로.
## 이름으로 견준다 (종류가 늘어도, 아직 없는 종류여도).
const BIND_DEBUFFS := [&"TETHER", &"DRAG", &"CAGE"]


## 이 공격이 쇠사슬·밧줄·방패로 묶는 것인가.
static func binds(d: EnemyAttackData) -> bool:
	if d == null:
		return false
	if d.debuff:
		return BIND_DEBUFFS.has(StringName(BossDebuffData.Kind.find_key(d.debuff.kind)))
	return d.bind_sound


static func filled(slot: StringName) -> bool:
	var fb := Feedback.instance
	return slot != &"" and fb != null and fb.bank != null and fb.bank.has(slot)


## 자리에 소리가 있으면 자리 이름, 없으면 지금 소리.
static func pick(slot: StringName, now: StringName) -> StringName:
	return slot if filled(slot) else now


## 영웅 기술이 겹쳐 내는 북만 기술용 북으로 (다른 소리는 그대로).
static func skill(kind: StringName) -> StringName:
	return pick(SKILL_DRUM, kind) if kind == &"gugak_buk" else kind


## 자리에 소리가 있으면 중요한 소리로 내고 true (부른 쪽은 지금 소리를 건너뛴다).
static func play_key(slot: StringName, pitch: float = 1.0) -> bool:
	if not filled(slot):
		return false
	Feedback.instance.play_db(slot, 0.0, pitch)
	return true
