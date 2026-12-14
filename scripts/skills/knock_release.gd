class_name KnockRelease
extends RefCounted
## 날거나 쓰러진 동안(HeroKnock) 뗀 모으기 (사용자 12-13 '모았는데 안 터짐'): 그때는 기술이 막혀(SkillFlow.cast_def)
## 모으기만 사라졌다 → 뗀 세기와 겨눈 쪽을 적어 두고 일어나는 순간 낸다. 새 누름·cancel_input이 지운다.

## 뗀 세기 0~1 (없으면 -1).
var charge: float = -1.0
## 그때 겨눈 쪽 [dir, steered, power] (조준하던 때만, 아니면 빈 배열).
var aim: Array = []


func pending() -> bool:
	return charge >= 0.0


## 날거나 쓰러진 동안 뗌 (SkillFlow.on_release). 쿨타임 판단은 뗀 이때 한 번 (서서 뗀 것과 같게: 쿨이면 안 나감).
## 나는 동안엔 기술이 막혀 CHARGE 쿨이 새로 걸릴 일이 없다 → 일어날 때 다시 묻지 않는다 (검토 07bcd9ef).
func hold(c: SkillCaster, p_charge: float) -> void:
	clear()
	if not c.is_ready(SkillCaster.Slot.CHARGE):
		c.scatter.burst(c)  # 쿨타임 중 뗌: 안 나감 (서서 뗀 것과 같게 흩어짐)
		return
	charge = p_charge
	aim = [c.aim.dir, c.aim.steered, c.aim.power] if c.aim.active else []


## 들고 있던 모으기를 버린다 (새 누름·cancel_input): 들고 있었으면 흩어짐으로 보인다.
func drop(c: SkillCaster) -> void:
	if pending():
		c.scatter.burst(c)
	clear()


func clear() -> void:
	charge = -1.0
	aim = []


## 매 프레임 (SkillFlow.tick): 일어났으면 낸다 (날다 죽었으면 버림).
func tick(c: SkillCaster) -> void:
	if charge < 0.0 or c.player == null or c.player.knock.active():
		return
	var k := charge
	var a := aim
	clear()
	if c.player.is_dead():
		c.scatter.burst(c)  # 날다 죽음: 들고 있던 모으기가 흩어짐
		return
	if a.size() == 3:  # 뗄 때 겨눈 쪽 (날며 몸이 돌아도)
		c.aim.active = true
		c.aim.dir = a[0]
		c.aim.steered = a[1]
		c.aim.power = a[2]
	c.cast(SkillCaster.Slot.CHARGE, k)
	c.aim.active = false
