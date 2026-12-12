# 패 더미 전체 (test/19.2d a7b208dd, 2026-12-13)

`data/upgrades/<영웅>.tres`(일반 + 갈래 변형) · `<영웅>_major.tres`(큰 변형). 갈래 `-` = 공용. 상한 = max_stacks. 수정 = StatMod (x = 곱, + = 더함).
보통 난이도에서는 한 기술에 일반 패가 3장 쌓이면 그 기술 패가 더 나오지 않는다 (SkillGrowthData.card_gate 4단계 = 4장, max_stage_by_mode 보통 3).


## 순신 — 일반 패 + 갈래 변형

| id | 이름 | 갈래 | 상한 | 무게 | 설명 | 수정 | 종류 |
|---|---|---|---|---|---|---|---|
| haeryong_wide | 해룡참 · 넓은 물결 | blade | 3 | 1.0 | 베기 범위 +25% | tap.radiusx1.25 | 수치 |
| haeryong_deep | 해룡참 · 겹물결 | blade | 3 | 1.0 | 같은 자리를 한 번 더 벤다 | tap.beats+1.0 | +1타/+1개 |
| haeryong_finish | 해룡참 · 날려 보냄 | blade | 3 | 1.0 | 맞은 적이 더 멀리 날아간다 | tap.launch_pxx1.4 | 수치 |
| pado_more | 파도격 · 연파 | wave | 3 | 1.0 | 연타 +1회 | dash.hit_count+1.0 | +1타/+1개 |
| pado_long | 파도격 · 긴 물길 | wave | 2 | 1.0 | 길이 +25%, 폭 +15% | dash.lengthx1.25; dash.widthx1.15 | 수치 |
| haeil_big | 칼바람 · 넓은 바람 | wave | 3 | 1.0 | 칼바람 범위 +15% | charge.radiusx1.15 | 수치 |
| haeil_fast | 칼바람 · 빠른 충전 | wave | 3 | 1.0 | 충전 시간 -25% | kit.full_charge_timex0.75 | 수치 |
| counter_power | 울돌목 · 칼물결 | blade | 3 | 1.0 | 반격 때 칼날 두 줄이 사방으로 / 범위 +15% | counter.radial_blades+2.0; counter.radiusx1.15 | 행동 바뀜 |
| counter_window | 울돌목 · 기회 | blade | 2 | 0.8 | 반격 가능 시간 +0.35초 | kit.counter_window+0.35 | 수치 |
| dash_breath | 무영보 · 고른 숨 | - | 3 | 1.0 | 내닫기 충전 시간 -20% | hero.dash_recharge_timex0.8 | 수치 |
| vitality | 막기 | - | 3 | 1.0 | 먹 고리가 공격을 한 번 막아 준다 / 숨 고르기마다 다시 찬다 | hero.guard_charges+1.0 | 막기 |
| blade | 기본 검 · 빠른 칼 | - | 3 | 1.0 | 기본 공격 속도 +20% | attack.melee_intervalx0.83; attack.ranged_intervalx0.83 | 수치 |
| swift | 발놀림 | - | 3 | 0.8 | 이동 속도 +10% | hero.move_speedx1.1 | 수치 |
| reward_path | 칼바람 · 물길 | wave | 1 | 1.0 | 물결이 지나간 길에 4초간 물길이 남고 / 파도격이 그 길을 따라 다시 친다 | charge.path_time+4.0 | 행동 바뀜 |
| reward_blink | 해룡참 · 이어 베기 | blade | 1 | 1.0 | 4타 마무리 뒤에 반격처럼 / 순간이동하며 세 번 벤다 | tap.counter_follow_ratio+0.6 | 행동 바뀜 |
- 갈래 &"wave" "물결" — 변형 받는 장수 3
- 갈래 &"blade" "칼" — 변형 받는 장수 3

## 순신 — 큰 변형 (정예 처치마다 1장, 한 판 한 번)

| id | 이름 | 갈래 | 상한 | 무게 | 설명 | 수정 | 종류 |
|---|---|---|---|---|---|---|---|
| major_whirl | 해룡참 · 소용돌이 | - | 1 | 1.0 | 베고 난 자리에 2초간 / 적을 끌어당기는 소용돌이 | tap.whirl_time+2.0 | 행동 바뀜 |
| major_burst | 파도격 · 물보라 | - | 1 | 1.0 | 물길 끝에서 크게 터진다 | dash.end_burst_radius+150.0 | 행동 바뀜 |
| major_triple | 칼바람 · 세 갈래 | - | 1 | 1.0 | 물결이 세 갈래로 퍼진다 | charge.extra_waves+2.0 | 행동 바뀜 |
| major_radial | 울돌목 · 사방 검기 | - | 1 | 1.0 | 반격 때 여덟 방향으로 / 관통 검기 | counter.radial_blades+8.0 | 행동 바뀜 |

## 광개토 — 일반 패 + 갈래 변형

| id | 이름 | 갈래 | 상한 | 무게 | 설명 | 수정 | 종류 |
|---|---|---|---|---|---|---|---|
| quake_wide | 뇌진격 · 넓은 진동 | earth | 3 | 1.0 | 충격파 범위 +25% | tap.radiusx1.25 | 수치 |
| quake_heavy | 뇌진격 · 거듭 울림 | earth | 3 | 1.0 | 충격이 한 번 더 울린다 | tap.beats+1.0 | +1타/+1개 |
| quake_daze | 뇌진격 · 혼절 | earth | 2 | 0.9 | 기절 +0.3초 | tap.stun_time+0.3 | 수치 |
| quake_finish | 뇌진격 · 날려 보냄 | earth | 3 | 1.0 | 맞은 적이 더 멀리 날아간다 | tap.launch_pxx1.4 | 수치 |
| trail_power | 벽력돌파 · 거듭 벼락 | thunder | 3 | 1.0 | 길 위에 벼락이 한 번 더 친다 | dash.beats+1.0 | +1타/+1개 |
| trail_wide | 벽력돌파 · 넓은 벼락 | thunder | 2 | 1.0 | 폭 +30% | dash.widthx1.3 | 수치 |
| bolt_more | 낙뢰 · 많은 벼락 | thunder | 3 | 1.0 | 최대 벼락 +3 | charge.max_bolts+3.0 | +1타/+1개 |
| bolt_power | 낙뢰 · 지직임 | thunder | 3 | 1.0 | 맞은 자리에 번개가 한 번 더 튄다 | charge.crackle_hits+1.0 | +1타/+1개 |
| bolt_fast | 낙뢰 · 빠른 충전 | thunder | 3 | 1.0 | 충전 시간 -25% | kit.full_charge_timex0.75 | 수치 |
| conq_power | 정복자의 일격 · 거듭 내리찍기 | earth | 3 | 1.0 | 한 번 더 내리찍는다 / 범위 +15% | counter.beats+1.0; counter.radiusx1.15 | +1타/+1개 |
| conq_window | 정복자의 일격 · 기회 | earth | 2 | 0.8 | 반격 가능 시간 +0.35초 | kit.counter_window+0.35 | 수치 |
| dash_breath | 돌격 · 숨 고르기 | - | 3 | 1.0 | 내닫기 충전 시간 -20% | hero.dash_recharge_timex0.8 | 수치 |
| vitality | 막기 | - | 3 | 1.0 | 먹 고리가 공격을 한 번 막아 준다 / 숨 고르기마다 다시 찬다 | hero.guard_charges+1.0 | 막기 |
| blade | 대검 · 빠른 칼 | - | 3 | 1.0 | 기본 공격 속도 +20% | attack.melee_intervalx0.83; attack.ranged_intervalx0.83 | 수치 |
- 갈래 &"thunder" "벼락" — 변형 받는 장수 3
- 갈래 &"earth" "땅" — 변형 받는 장수 3

## 광개토 — 큰 변형 (정예 처치마다 1장, 한 판 한 번)

| id | 이름 | 갈래 | 상한 | 무게 | 설명 | 수정 | 종류 |
|---|---|---|---|---|---|---|---|
| major_aftershock | 뇌진격 · 여진 | - | 1 | 1.0 | 0.5초 뒤 같은 자리에 / 두 번째 충격파 (피해 70%) | tap.aftershock_delay+0.5 | 행동 바뀜 |
| major_field | 벽력돌파 · 감전 지대 | - | 1 | 1.0 | 내리친 길 가운데에 2.5초 / 감전 지대 | dash.field_time+2.5 | 행동 바뀜 |
| major_chain | 낙뢰 · 연쇄 | - | 1 | 1.0 | 벼락마다 근처 적 / 두 명에게 튄다 | charge.chain_count+2.0 | 행동 바뀜 |
| major_reign | 정복자의 일격 · 천둥 군림 | - | 1 | 1.0 | 내리찍은 자리에 3초 / 천둥 지대 | counter.field_time+3.0 | 행동 바뀜 |

## 세종 — 일반 패 + 갈래 변형

| id | 이름 | 갈래 | 상한 | 무게 | 설명 | 수정 | 종류 |
|---|---|---|---|---|---|---|---|
| jeong_dmg | 정음진 · 잦은 획 | letter | 3 | 1.0 | 글자가 더 자주 친다 | tap.hit_intervalx0.8 | 수치 |
| jeong_wide | 정음진 · 넓은 고리 | letter | 2 | 1.0 | 고리 반경 +20% | tap.radiusx1.2 | 수치 |
| jeong_long | 정음진 · 긴 울림 | letter | 2 | 1.0 | 지속 +1.5초 | tap.duration+1.5 | 수치 |
| jeong_quick | 정음진 · 빠른 붓 | letter | 3 | 1.0 | 재사용 대기 -20% (연타 마무리 포함) | tap.cooldownx0.8 | 수치 |
| meteor_dmg | 유성 · 거듭 별 | star | 3 | 1.0 | 별이 한 번 더 떨어진다 | dash.beats+1.0 | +1타/+1개 |
| meteor_wide | 유성 · 큰 별 | star | 2 | 1.0 | 범위 +25% | dash.radiusx1.25 | 수치 |
| star_more | 성좌진 · 많은 별 | star | 3 | 1.0 | 최대 별 +1 | charge.max_stars+1.0 | +1타/+1개 |
| star_dmg | 성좌진 · 굵은 별빛 | star | 3 | 1.0 | 별빛 줄 폭 +30% | charge.line_widthx1.3 | 수치 |
| star_fast | 성좌진 · 빠른 관측 | star | 3 | 1.0 | 충전 시간 -25% | kit.full_charge_timex0.75 | 수치 |
| sundial_long | 해시계 · 긴 그림자 | letter | 2 | 1.0 | 느려짐 +0.5초 | counter.slow_time+0.5 | 수치 |
| sundial_dmg | 해시계 · 짧은 멈춤 | letter | 3 | 1.0 | 느려진 적이 잠깐 멈춘다 | counter.freeze_time+0.25 | 수치 |
| vitality | 막기 | - | 3 | 1.0 | 먹 고리가 공격을 한 번 막아 준다 / 숨 고르기마다 다시 찬다 | hero.guard_charges+1.0 | 막기 |
| letters | 문자탄 · 빠른 글자 | - | 3 | 1.0 | 기본 공격 속도 +20% | attack.melee_intervalx0.83; attack.ranged_intervalx0.83 | 수치 |
| letters_splash | 문자탄 · 번지는 글자 | - | 3 | 1.0 | 기본 공격 번짐 범위 +30% | attack.ranged_splash_radiusx1.3 | 수치 |
| swift | 걸음 | - | 3 | 0.8 | 이동 속도 +10% | hero.move_speedx1.1 | 수치 |
- 갈래 &"star" "별" — 변형 받는 장수 3
- 갈래 &"letter" "글자" — 변형 받는 장수 3

## 세종 — 큰 변형 (정예 처치마다 1장, 한 판 한 번)

| id | 이름 | 갈래 | 상한 | 무게 | 설명 | 수정 | 종류 |
|---|---|---|---|---|---|---|---|
| major_double | 정음진 · 두 겹 고리 | - | 1 | 1.0 | 바깥에 글자 고리가 하나 더\n반대로 돈다 | tap.outer_radius+190.0 | 행동 바뀜 |
| major_shower | 유성 · 유성우 | - | 1 | 1.0 | 주변에 작은 별 넷이 더 떨어진다 | dash.extra_stars+4.0 | 행동 바뀜 |
| major_big_dipper | 성좌진 · 북두칠성 | - | 1 | 1.0 | 별마다 터진다 | charge.star_burst_radius+70.0 | 행동 바뀜 |
| major_stopped | 해시계 · 멈춘 시간 | - | 1 | 1.0 | 느려진 적이 잠시 완전히 멈춘다 | counter.freeze_time+0.8 | 행동 바뀜 |

## 사임당 — 일반 패 + 갈래 변형

| id | 이름 | 갈래 | 상한 | 무게 | 설명 | 수정 | 종류 |
|---|---|---|---|---|---|---|---|
| critter_more | 풀벌레 · 한 마리 더 | critter | 2 | 1.0 | 부를 때 한 마리 더 · 한꺼번에 남는 수 +2 | tap.count+1.0; tap.max_alive+2.0 | +1타/+1개 |
| critter_dmg | 풀벌레 · 오래 사는 벌레 | critter | 3 | 1.0 | 풀벌레가 1.5초 더 머문다 | tap.lifetime+1.5 | 수치 |
| critter_long | 풀벌레 · 한 입 더 | critter | 2 | 1.0 | 무는 횟수 +1 | tap.bites+1.0 | +1타/+1개 |
| critter_quick | 풀벌레 · 빠른 붓 | critter | 2 | 1.0 | 풀벌레가 20% 더 빨리 날고 자주 물며 한 번 더 문다 | tap.hit_intervalx0.8333333333333334; tap.speedx1.2; tap.bites+1.0 | +1타/+1개 |
| ink_long | 발묵 · 깊은 먹 | ink | 2 | 1.0 | 번짐 지속 +1초 | dash.duration+1.0 | +1타/+1개 |
| ink_heavy | 발묵 · 진한 먹 | ink | 2 | 1.0 | 더 느리게 (속도 -20%) | dash.slow_factorx0.8 | 수치 |
| ink_dmg | 발묵 · 넓은 먹 | ink | 3 | 1.0 | 번짐 폭 +25% | dash.widthx1.25 | 수치 |
| canvas_wide | 화폭 · 넓은 화폭 | ink | 2 | 1.0 | 최대 반경 +20% | charge.max_radiusx1.2 | 수치 |
| canvas_hold | 화폭 · 오래 가둠 | ink | 2 | 1.0 | 최대 가둠 +0.5초 | charge.max_hold+0.5 | 수치 |
| canvas_dmg | 화폭 · 조임 | ink | 3 | 1.0 | 가둔 적을 한 번 더 조인다 | charge.squeeze_hits+1.0 | +1타/+1개 |
| plum_heal | 매화 · 향기 | critter | 2 | 1.0 | 반격 회복 +4 | counter.heal+4.0 | 수치 |
| plum_dmg | 매화 · 거듭 꽃잎 | critter | 3 | 1.0 | 꽃잎이 한 번 더 친다 | counter.beats+1.0 | +1타/+1개 |
| vitality | 막기 | - | 3 | 1.0 | 먹 고리가 공격을 한 번 막아 준다 / 숨 고르기마다 다시 찬다 | hero.guard_charges+1.0 | 막기 |
| brush | 붓 · 빠른 붓끝 | - | 3 | 1.0 | 기본 공격 속도 +20% | attack.melee_intervalx0.83; attack.ranged_intervalx0.83 | 수치 |
- 갈래 &"ink" "먹" — 변형 받는 장수 3
- 갈래 &"critter" "벌레" — 변형 받는 장수 3

## 사임당 — 큰 변형 (정예 처치마다 1장, 한 판 한 번)

| id | 이름 | 갈래 | 상한 | 무게 | 설명 | 수정 | 종류 |
|---|---|---|---|---|---|---|---|
| major_butterflies | 풀벌레 · 화접도 | - | 1 | 1.0 | 나비 셋이 더 날아온다 | tap.extra_butterflies+3.0; tap.max_alive+6.0 | 행동 바뀜 |
| major_cloud | 발묵 · 먹구름 | - | 1 | 1.0 | 번진 먹이 끝날 때 터진다 | dash.burst_damage+40.0 | 행동 바뀜 |
| major_screen | 화폭 · 병풍 | - | 1 | 1.0 | 가둔 적에게 두 배 피해 | charge.damage_mult+1.0 | 행동 바뀜 |
| major_petals | 매화 · 꽃비 | - | 1 | 1.0 | 꽃잎이 3초간 남아 계속 피해 | counter.petal_time+3.0 | 행동 바뀜 |
