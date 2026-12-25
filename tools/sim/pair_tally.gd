class_name PairTally
extends RefCounted
## 협공 셈 한 줄 (12-25): [vs-pair] 전장/영웅 seed 씨앗 done 끝난 수 broken 깨진 수 delayed 미룬 수 kinds {종류 번호: 끝난 수} calls {종류 번호: 외친 수} (마지막 번호 = 몰고 기다렸다 치기).


static func write(sp: EnemySpawner, who: String, s: int) -> void:
	var p := FoePairs.of(sp)
	if p:
		print("[vs-pair] %s seed %d off %s done %d broken %d delayed %d kinds %s calls %s" % [who, s, FoePairs.sim_off, p.done, p.broken, p.delayed, str(p.kinds).replace(" ", ""), str(p.calls).replace(" ", "")])
