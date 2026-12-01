# 0.5 우두머리 기술 데이터 메모 (feat/v05-boss-skills)

바탕: `build/plan/stage23_review/boss_skills.md` 1·2장. 새 GDScript 클래스·칸 없음, 지금 칸만 썼다.

## 만든 것

| 우두머리 | 바탕 장치 (보통 고정) | 뽑기 넷 (`data/enemies/draw/<전장>/`) |
|---|---|---|
| 명량 구루시마 미치후사 (`myeongnyang_kurushima`) | `Ku_current` 울돌목 물살: 띠 ACROSS 1500×110, 예고 1.1, tags lane, 물보라 `sea_splash` | fire_arrow_rain 불화살 비 (multi) · anchor_snare 닻줄 올가미 (control, root) · hook_boats 갈고리 배 대기 (control, pull) · call_gunners 조총병 부르기 (summon) |
| 노량 시마즈 요시히로 (`noryang_shimazu`) | `Sh_mud` 갯벌 진흙: 장판 140, 느리게 0.65, 4.5초, 회갈색 (0.42,0.38,0.32), tags field | powder_jars 화약 단지 (multi) · gunner_ring 철포대 에워싸기 (wall, summon) · rope_drag 밧줄 끌기 (control, pull) · tower_leap 누각에서 뛰어내리기 (heavy, 예고 1.4) |

- 기본 셋·단계(2단계·3단계·지옥 `extra_phase`)는 문서대로 다시 짰다. 한산 장수에게 빌린 기술(깃발·갈고리·먼 돌진·덮치기)은 뺐다.
- 시마즈 3단계·지옥의 조총 3연사 머리에 `kite_while_aiming` 0.9 (물러나며 쏨).
- 묶음 `draws_by_level`은 문서의 0·1·2 대신 지금 묶음 넷과 같은 `0,1,3,4,4,4`로 맞췄다 (보통 0 = 바탕 장치만).

## needs code

- 없음. 바탕 장치 ↔ 뽑기 금지 짝은 이미 `BossDraw.base_attacks()`/`allowed()`가 바탕 `draw_tags`로 막는다.

## 코드 아닌 남은 것 (데이터·그림)

- 모습은 아직 한산 장수 시트 (`waegun_commander`). 돌진 동작은 문서대로 `run`을 쓴다. 새 모델이 오면 `times`에 예고를 맞춘다.
- 시마즈 대비색 푸른빛 (`rim_color`)은 모습 작업 때 바꾼다 (지금은 빌린 값).
- 조총병 부르기·철포대 에워싸기는 노량 잡몹 모델 전까지 한산 조총병 `waegun_gunner`.

## 안 한 우두머리 (EnemyData 없음)

요동 모용희 · 신라 구원 왜 장수 · 대마도 왜구 두목 · 4군 6진 여진 추장 · 초충도 2 사마귀 · 묵포도도 큰 다람쥐.
