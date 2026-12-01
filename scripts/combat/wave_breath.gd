class_name WaveBreath
extends RefCounted
## 물결을 깬 뒤 숨 고르기 회복: 물결마다 WaveSetData.wave_clear_heal, 중간 우두머리 물결이면 elite_clear_heal이 더해진다.


## 회복한 양 (둘 다 꺼져 있거나 이미 죽었으면 0).
static func on_cleared(runner: WaveRunner, health: Health) -> int:
	if runner == null or health == null or health.is_dead():
		return 0
	var frac: float = runner.data.wave_clear_heal
	if runner.is_elite_wave():
		frac += runner.data.elite_clear_heal
	if frac <= 0.0:
		return 0
	var before := health.current
	health.heal(roundi(health.max * frac))
	HitProbe.heal("wave", health.current - before)  # 탐침
	return health.current - before
