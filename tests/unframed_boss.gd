class_name UnframedBoss
extends RefCounted
## 시험용: 보스 틀(BossFeelData.frame)을 뗀 우두머리 데이터 사본. 와키자카는 보스 틀을 쓰지만(12-09), 공용 규칙
## (35초 큰 박자·3초 무력화·잠금·광폭 채우기 등) 시험은 틀 없는 우두머리로 본다.


static func of(d: EnemyData) -> EnemyData:
	if d == null or d.boss_feel == null or d.boss_feel.frame == null:
		return d
	var c := d.duplicate() as EnemyData
	c.boss_feel = d.boss_feel.duplicate() as BossFeelData
	c.boss_feel.frame = null
	return c
