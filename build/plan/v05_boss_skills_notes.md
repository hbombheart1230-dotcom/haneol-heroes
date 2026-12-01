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

## 둘째 묶음: 우두머리 여섯 (뼈대 가지 sejong·saimdang·yodong·silla를 합친 뒤)

| 우두머리 | 바탕 장치 (보통 고정) | 뽑기 넷 |
|---|---|---|
| 요동 모용희 (`yodong_murongxi`) | `Yo_stones` 투석 날리기: 둘레 원 2 (190/85), tags multi, `stone_dust` | iron_hook 쇠갈고리 당기기 (pull) · rider_charges 선비 철기 연달아 돌진 (lane) · frozen_stones 얼어붙은 성돌 (field) · ladder_shields 사다리 방패 세우기 (wall) |
| 신라 구원 왜 장수 (`silla_relief_chief`) | `Si_shields` 나무 방패벽: 방패 2, 간격 200, tags wall | arrow_rain 화살 비 (multi) · gong_charges 징 울려 3연 돌진 (charge) · ford_mud 여울 진흙 (field, 흙빛) · vine_snare 덩굴 올가미 (root) |
| 대마도 왜구 두목 (`tsushima_pirate_chief`) | `Ts_ambush` 숲 매복: 뒤 반원 2 세우기, tags summon | powder_jars 화약 단지 (multi) · chain_snare 쇠사슬 올가미 (root) · hook_pull 갈고리 당기기 (pull) · boulder_roll 바위 굴리기 (lane) |
| 4군 6진 여진 추장 (`four_garrisons_chief`) | `Fg_whirl` 쌍칼 회오리: 충격파 190, 밀기 220, tags control·push | hounds 사냥개 풀기 (summon) · log_roll 통나무 굴리기 (lane) · snow_ground 눈 덮인 땅 (field, 눈빛) · bow_volley 활 3연사 (ranged) |
| 초충도 2 사마귀 (`chochungdo2_mantis`) | `Ma_grab` 앞발 붙잡기: 묶기 0.8 → 앞발 베기, tags control·root | leaf_sweep 원추리 잎 쓸기 (lane) · wing_threat 날개 펴 위협 (wave) · grass_pounces 풀숲 3연 덮치기 (charge) · bug_swarm 벌레 떼 부르기 (summon) |
| 묵포도도 큰 다람쥐 (`mukpodo_squirrel`) | `Sq_grapes` 포도 송이 떨구기: 둘레 원 3 (175/75), tags multi | vine_drag 넝쿨 끌기 (pull) · squirrel_pack 다람쥐 무리 부르기 (summon) · vine_pounces 줄기 타고 3연 덮치기 (charge) · acorn_scatter 도토리 흩뿌리기 (lane) |

- 금지 짝: 요동 +`wall+lane`·`field+lane`, 신라 +`root+field`, 4군 6진 +`field+lane`, 나머지는 공통만 (문서대로).
- 빌린 잡몹·그림 (모델 전까지): 방패는 `hansan_bamboo_shield`, 매복은 `waegun_soldier`, 사냥개는 `jurchen_soldier`, 벌레는 `cc_grasshopper`, 다람쥐는 `cc_mouse`.
- 사마귀·다람쥐는 개구리 시트(`cc_frog`)를 빌려 `shout` 동작이 없다 (엔진이 다른 동작으로 대신함). 개구리 늪 기운(aura)과 끈끈이 장판은 뺐다 (두 전장은 장판 없음).
- 먹물 튀김 vfx는 아직 없어 포도 송이는 vfx 없이 둔다. 투석·바위는 `stone_dust`.
- needs code: 여전히 없음.
