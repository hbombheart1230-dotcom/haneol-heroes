class_name SimGlobals
extends RefCounted
## 시뮬 전역 상태 비우기 (BossSim에서 옮김 12-28, 400줄 규칙): 판 앞뒤·after_test에서 부른다. 호출 순서는 그대로.


static func reset() -> void:
	EnemyAttack.active_windups = 0
	EnemyAttack.volley_windups = 0
	WindupReserve.clear()
	EnemyAttack.clock = Callable()
	GameTime.clock = Callable()
	DashStyleRunner.clock = Callable()
	AttackTokens.clear()
	VolleyBeat.reset()  # 일제 사격 명중 수 (같은 프로세스의 앞 싸움이 넘어오지 않게)
	SkillHitStop.reset()
	HardHit.reset()  # 광개토 묵직함 간격 (앞 씨앗의 판 시각이 넘어오지 않게)
	CritterSwarm.reset()  # 풀벌레 무리 연출 수 (앞 판이 넘어오지 않게)
	ArrowDeflect.reset()  # 일제 사격 튕겨내기 수
	TraitLink.reset()  # 중장 성질의 고리 (앞 판 시각이 넘어오지 않게)
	CommanderMoves.reset()  # 적장 행동 벌주기 틈 (앞 판 시각이 넘어오지 않게)
	CommanderMovesActs.reset()  # 적장 행동 수
	GameTime.reset_all()  # 묶기 설정·멈춤 기록까지 (앞 시험의 Feedback이 남긴 것 없이)
	Engine.time_scale = 1.0
	GrowthApply.reset()  # 판 밖 성장 0 기준
	SimHuman.reset()  # 사람 닮은 봇이 알아챈 때 (예고별)
	CritterSwat.reset()  # 풀벌레 한 방 몫·지운 수 (앞 싸움이 넘어오지 않게)
	EnemyLeap.reset()  # 뛰기·땅굴 예고 동시 상한 셈
	EnemyFling.reset()  # 졸병 날리기 주사위·간격 (앞 판의 난수 흐름·시각이 넘어오지 않게, 통합 18.7)
	BossShake.reset(); EnemySpriteFrame.reset(); EnemySprite.step_clock = Callable()  # 그리기 프레임 줄·잡몹 그림 걸음 번호 (앞 판의 적·연결이 남지 않게)
	SynergyState.reset(); SynergyState.level = 0; BladeBite.reset(); SkillMultiHit.reset(); FriendlyFire.clear_cache(); FriendlyFire.hits = 0  # 짝·갈래 규칙, 칼 박힘·연타 끝 멈춤 시각, 편 맞힘 적 목록 (앞 판 시각이 둘째 판에 남아 같은 씨앗이 갈렸다, 12-20)
	SkillGrowthData.mode = -1; InputSensitivity.pin_normal()  # 기술 맨 위 단계 난이도 상한 (setup이 level로 다시 넣는다); 내닫기 감도·기 모으기 시작은 봇·시뮬 늘 보통
