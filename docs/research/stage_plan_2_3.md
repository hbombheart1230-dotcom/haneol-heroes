# 영웅별 2·3단계 전장 사전 준비 (문서만 — 코드·내려받기 없음)

사용자 확정 (2026-11-29): 순신 2 명량 · 3 노량 / 광개토 2 요동 후연(북방 기마) · 3 신라 구원 왜 격퇴(400년) /
세종 2 대마도 정벌(1419, 왜구 낭인, 섬·해안) · 3 4군 6진 두만강 여진+기마 / 사임당 2 초충도 다른 폭(가지·산차조기·원추리) · 3 묵포도도(포도·다람쥐, 먹만).

이 문서는 **설계 초안**이다. 세계관 정본(`docs/scenario.md`)에는 넣지 않는다 (CLAUDE.md 5). 전장 구조는 0.4.3 틀 그대로:
구역 셋(세로로 이어 위로 넘어감, 초충도만 가로) · 물결 2+2+2 · 마지막 구역 우두머리 · 구역마다 색(look)·장치 자리(ZoneData.hazards).

## 읽는 법

- **역사 요약**: 사실만 3~5줄. 기록이 엇갈리거나 내가 확실히 모르는 것은 "(확인 필요)"로 둔다.
- **우두머리 이름**: 기록에 실명이 있으면 실명 (사용자 결정 2026-11-24). 기록대로만 그린다 (누가 죽고 누가 달아났는지). 이름이 없으면 직함.
- **적 자리표**: 우두머리 1 · 중간 우두머리 3 · 잡몹 4. 모델 번호는 `docs/research/meshy_community_index.md` (가지 `origin/claude/meshy-community`). 그 문서에는 번호 줄이 여럿이라 이렇게 적는다:
  - **색인 n** = 맨 위 번호 표 1~237 (추천안 v2 포함)
  - **받은 n** = "명량·노량·북잡이 내려받기 12개"·"적 후보 이어서" 표의 번호 (사용자 수집 번호, GLB가 `build/meshy_agent/community/<번호>_…`에 있음)
  - **후보 n** = "새 후보 모음 59~81"·"새 후보 82~96" 표 중 아직 안 받은 것
  - **v3 A·C·F·H·J·E** = 추천안 v3·사용자 선택 4개 표의 칸 글자
  - **u n** = 사용자가 고른 u 번호 (메모 기준: u1·u2·u10 경복궁, u12·u13 궁수, u16·u17·u18 + u7 말 기마, u21~u24 두꺼비, u26~u29·u33 초충도 벌레·쥐, u15 궁수, u32 사자 얼굴 괴물)
  - **재사용** = 그 영웅 1단계 전장의 지금 적 (사용자 규칙: 새 전장은 우두머리·중간 우두머리가 반드시 새것, 앞 전장 적은 섞어 쓰는 채움)
  - **빈 자리** = 맞는 후보 없음 → 어떻게 채울지는 사용자가 정한다 (이 문서는 받기·만들기를 시키지 않는다)
- **GPT 지도 프롬프트**: 모두 같은 앞부분 + 구역마다 다른 뒷부분. 기존 지도(한산 판옥선·만주·경복궁·초충도)와 같은 화풍·시점.

### GPT 지도 공통 앞부분 (구역 프롬프트 앞에 붙임)

> Vertical game battlefield map, 1024×1536 portrait, seen from high above at a steep three-quarter top-down angle, painted in the same hand-painted Korean historical illustration style as the attached reference map (fine ink outlines, soft watercolour shading, warm aged-paper texture). The middle of the image is a wide, open, empty walkable ground with no objects on it; scenery, props and obstacles stay along the left, right, top and bottom edges. Absolutely no text, letters, writing, calligraphy, seals, signboards, crests, family emblems, flag symbols, people, soldiers, animals or creatures anywhere in the image. Flags and banners are plain cloth with no marks. No modern objects.

- 참고 그림으로 그 영웅 1단계 지도를 함께 올린다 (`build/stage_src/gpt_refs/<전장>/`).
- 위쪽 가장자리에 **다음 구역으로 넘어가는 자리**(문·난간·계단·물목)를, 아래쪽에 **들어오는 자리**를 그리게 한다. 마지막 구역은 위쪽에 **우두머리가 설 높은 자리**.
- 그린 뒤 처리: 이름 바꾸기 → 글자·문장·사람·동물 확인·지우기 → 2배 배경 → 걸을 곳·넘어가는 자리 초안 (`tools/art/make_zone_maps.py`·`zone_maps_layout.py` 틀, 가지 `claude/stage-zone-maps`).

---

## 1. 순신 2 — 명량 (1597)

**역사 요약**
- 정유재란 1597년 음력 9월 16일, 칠천량 패전 뒤 다시 삼도수군통제사가 된 이순신이 판옥선 13척(12척으로 적은 기록도 있음)으로 울돌목(명량해협)에서 왜 수군을 막았다.
- 좁은 물목과 빠른 조류를 이용해 훨씬 많은 적선을 상대했다 (적선 수는 130여 척 등 기록마다 다름, 확인 필요).
- 왜 수군 장수 구루시마 미치후사(来島通総)가 이 싸움에서 죽었다.
- 왜 수군의 서해 진출이 꺾였다.

**구역 셋**
1. **울돌목 입구 — 판옥선 갑판**: 거센 물살 위 우리 배, 소용돌이가 가장자리에 보임 (한산 판옥선 그림을 흐린 새벽 물빛으로 다시 그림).
2. **소용돌이 물목 — 왜 선봉선**: 물살에 기운 왜 중형선 갑판, 깨진 노·쓰러진 깃대.
3. **구루시마 대장선**: 높은 선루(우두머리 자리), 불붙기 시작한 돛.

**GPT 프롬프트 (구역별 뒷부분)**
- 구역 1: "The deck of a Korean Joseon panokseon warship in a narrow, violent sea strait at grey dawn. Fierce whirlpools and white rapids visible along the left and right edges beyond the wooden railings. Cannons and coiled ropes along the railings, a raised bow railing at the top edge where the hero leaps to the next ship, the stern at the bottom."
- 구역 2: "The tilted deck of a Japanese sekibune war vessel caught in a whirlpool current, broken oars and fallen poles along the edges, sea spray over the railings, a low cabin roof at the top edge with a gap at its side to jump across, entry railing at the bottom."
- 구역 3: "The deck of a large Japanese atakebune flagship in the strait, a tall two-storey wooden tower at the top edge with a wide stair in front of it (the commander's stand), a few sails starting to catch fire at the edges, smoke drifting, entry railing at the bottom."

**적 자리표** (사용자 확정 2026-11-24 명단)
| 자리 | 모델 | 비고 |
|---|---|---|
| 우두머리 | 색인 4 Samurai Warrior in Red Armor | **구루시마 미치후사**. 면 줄이기, 활·칼 손 묶기 |
| 중간 1 | 색인 5 Samurai Inferno | 웅크린 자세 → 서 있는 대기 자세로 |
| 중간 2 | 색인 6 Warrior in Shadows | 칼 둘 길게 벌어짐 |
| 중간 3 | 받은 41 Crimson Ronin (삿갓) | |
| 잡몹 1 | 받은 56 Japanese ashigaru 창병 | 받침 지우기 |
| 잡몹 2 | 받은 38 skull ninja | 가벼움(1만 면) |
| 잡몹 3 | 받은 39 dark ninja | |
| 잡몹 4 | 재사용: 한산 왜 졸병·조총병 | |

빈 자리: 없음. (받은 35 Armored Spearman은 조선 갑옷이라 적으로 쓰지 않음.)

---

## 2. 순신 3 — 노량 (1598)

**역사 요약**
- 1598년 도요토미 히데요시가 죽자 왜군이 물러나기 시작했다.
- 순천 왜교성에 갇힌 고니시 유키나가를 구하러 시마즈 요시히로(島津義弘) 등의 함대가 왔고, 조선·명 연합 수군(이순신·진린)이 음력 11월 19일 밤부터 새벽까지 노량해협에서 이를 맞았다.
- 왜선 다수가 깨지고 불탔으며 시마즈는 물러났다.
- 이순신은 이 싸움에서 총탄에 맞아 전사했다 ("싸움이 급하니 내 죽음을 알리지 말라"는 말이 전한다). 명 장수 등자룡도 전사했다.

**구역 셋**
1. **밤바다 — 판옥선 갑판**: 횃불·불화살 빛, 어두운 남색 바다.
2. **불타는 왜선 사이**: 불붙은 왜 중형선 갑판, 연기·불똥.
3. **시마즈 대장선 — 새벽**: 동이 트는 바다, 높은 선루(우두머리 자리).

> 줄거리 주의: 이순신 전사를 게임 안에서 어떻게 다룰지는 사용자 결정 전 — 여기서는 전장 그림·적만 준비한다.

**GPT 프롬프트**
- 구역 1: "The deck of a Korean Joseon panokseon warship at night on a dark navy sea, lit by torches and burning arrows, braziers along the railings, fire reflections on the water at the edges, a bow railing at the top edge to leap across, stern at the bottom."
- 구역 2: "The deck of a burning Japanese sekibune vessel at night, flames and black smoke along the left and right edges, scattered embers, charred planks, a gap in the forward railing at the top edge, entry railing at the bottom."
- 구역 3: "The deck of a large Japanese atakebune flagship at first light of dawn, pale orange sky low over the sea, a tall wooden tower with a stair at the top edge (the commander's stand), damaged railings, smoke from distant burning ships at the edges, entry railing at the bottom."

**적 자리표** (사용자 확정 2026-11-24 명단)
| 자리 | 모델 | 비고 |
|---|---|---|
| 우두머리 | 색인 3 Ornate Samuraiwarrior | **시마즈 요시히로** — 기록대로 마지막에 물러남으로 그릴 수 있음. 색인 4(명량)와 생김이 비슷 → 색 바꾸기 |
| 중간 1 | 받은 37 Lanternblade Samurai | 밤 싸움에 맞는 등불 |
| 중간 2 | 받은 49 samouraï ninja | |
| 중간 3 | 받은 52 Ironclad Ronin | |
| 잡몹 1 | 받은 58 조총 사무라이 | 받침 지우기 |
| 잡몹 2 | 받은 40 Crimson Shadow Assassin (닌자) | T자 자세 |
| 잡몹 3 | 받은 69 Armored Ashigaru | 가벼움, 받침 지우기 |
| 잡몹 4 | 재사용: 한산·명량 왜군 | |

빈 자리: 없음. 예비: 받은 72·73 (가벼운 붉은·어두운 사무라이).

---

## 3. 광개토 2 — 요동, 후연과의 싸움 (402~406년 무렵)

**역사 요약**
- 광개토왕 때 고구려는 요동을 두고 선비족 모용씨의 후연과 여러 차례 싸웠다.
- 『삼국사기』에 402년 고구려가 후연의 숙군성을 쳐 평주자사 모용귀가 성을 버리고 달아났다고 한다.
- 405년 후연 왕 모용희가 요동성을, 406년 목저성을 쳤으나 이기지 못하고 돌아갔다고 한다.
- 후연은 기마를 앞세운 북방 군대였다. (연도·성 이름은 『삼국사기』 기준, 확인 필요)

**구역 셋**
1. **요동 벌판 — 기마 진영 앞**: 마른 풀밭, 말 울타리, 부서진 수레 (만주 1구역과 다른 계절: 초겨울 서리).
2. **요동성 성벽 아래**: 돌 성벽·성가퀴가 위쪽 가장자리, 공성 사다리·부서진 충차, 성문이 넘어가는 자리.
3. **후연 본진**: 큰 천막과 깃대, 높은 단(우두머리 자리), 말 묶는 말뚝.

**GPT 프롬프트**
- 구역 1: "A frosty early-winter steppe plain in Liaodong, pale dry grass with thin frost, wooden horse corrals and broken supply carts along the edges, scattered spears stuck in the ground, a low ridge with a trampled path at the top edge leading on, open ground at the bottom."
- 구역 2: "The ground in front of a massive ancient stone fortress wall, the battlemented wall and a large wooden gate along the top edge (the gate is the way forward), siege ladders leaning on the wall, a broken battering ram and scattered arrows along the left and right edges, packed earth in the middle."
- 구역 3: "A northern nomadic war camp in winter, a large round command tent with a raised wooden platform in front of it at the top edge (the commander's stand), smaller felt tents, horse hitching posts, spear racks and braziers along the edges, trampled snowy earth in the middle, a broken palisade gap at the bottom."

**적 자리표**
| 자리 | 모델 | 비고 |
|---|---|---|
| 우두머리 | **v3 A** (사용자 결정 11-30: 그림 이름은 칭기즈칸이지만 게임 안 이름은 모용희로 바꾸면 됨, 지팡이) · 예비 v3 F · 색인 32 | **모용희** (기록: 요동성·목저성을 치고 못 이김). 만주 1단계 우두머리와 겹치지 않게 |
| 중간 1 | **v3 F Warrior of the Steppes** (돌격, **사용자 확정 11-30**: v3 H가 4군6진 우두머리로 가므로 바꿈) | 은·붉은 미늘 갑옷, 서 있음 |
| 중간 2 | 받은 59 Armored Archer of the Dunes (명궁) | 활+굽은 칼 |
| 중간 3 | 받은 63 Sandbound Shaman (무당·부르는 쪽) | 해골 가면+뿔 지팡이 |
| 잡몹 1 | 받은 67 Mongolian Warrior (근접) | |
| 잡몹 2 | 후보 68 青绿铁甲长矛卫士 (창병, 가벼움) | 아직 안 받음 |
| 잡몹 3 | 받은 84 Steppes Archer (궁기병, 말 한 덩어리) | 말째로 한 몸으로 움직임 |
| 잡몹 4 | 재사용: 만주 추격병·궁수·중갑 | |

빈 자리: 뿔나팔수(**넣기로 함**, 사용자 11-30 — 북방 전사 모델 + 후보 96 뿔나팔 소품. 사람 모델은 찾을 것. 사람 모델 없음 — 북방 전사 모델 + 후보 96 뿔나팔 소품). 기마 우두머리는 사용자 선택 색인 7이 말+사람 한 덩어리라 그대로는 뼈대를 못 붙임 (채우는 방법은 사용자가 정함).

---

## 4. 광개토 3 — 신라 구원, 왜 격퇴 (400년)

**역사 요약**
- 광개토왕릉비에 따르면 399년 신라가 왜의 침입을 알리고 도움을 청했다.
- 400년(경자년) 광개토왕은 보병·기병 5만을 보내 신라를 구원했고, 남거성에서 신라성에 이르기까지 가득하던 왜를 물리쳤다.
- 고구려군은 달아나는 왜를 임나가라의 종발성까지 쫓아가 항복을 받았다고 비문에 적혀 있다.
- 비문 글자가 닳아 읽기가 갈리는 대목이 있다 (확인 필요).

**구역 셋**
1. **신라성 앞 — 포위가 풀리는 들**: 흙 성벽 아래 왜군 진지 흔적, 부서진 방패·목책.
2. **강가 추격길**: 강가 갈대밭, 버려진 배, 얕은 여울(옆 가장자리).
3. **종발성 성문 앞**: 낮은 토성과 나무 성문, 높은 문루(우두머리 자리).

**GPT 프롬프트**
- 구역 1: "Open ground in front of an ancient Silla earthen city wall in early spring, the rammed-earth wall with a wooden gate along the top edge, an abandoned besieging camp along the left and right edges: broken wooden shields, toppled palisade stakes, cold campfire pits, packed dirt in the middle, a road entering at the bottom."
- 구역 2: "A riverside path along a wide calm river in ancient Korea, tall reeds and willow trees along the edges, an abandoned flat wooden boat pulled up on the bank at one side, shallow fords with stepping stones, a narrowing trail at the top edge leading on, sandy ground in the middle."
- 구역 3: "The ground before a small ancient hill fortress with low earthen walls and a timber gatehouse with a raised platform at the top edge (the commander's stand), sharpened stake barricades and stacked wooden shields along the edges, trampled earth in the middle, entry path at the bottom."

**적 자리표** — 4~5세기 왜(고분 시대) 모델은 후보에 없다. 지금 받은 왜군은 전부 16세기 사무라이·아시가루 차림이라 시대가 안 맞는다.
| 자리 | 모델 | 비고 |
|---|---|---|
| 우두머리 | **빈 자리** — 고분 시대 갑옷(판갑·충각부 투구) 장수 | 비문에 왜 장수 이름 없음 → 직함 "왜 장수" |
| 중간 1 | **빈 자리** — 왜 궁수 장 | |
| 중간 2 | **빈 자리** — 왜 창 장 | |
| 중간 3 | **빈 자리** — 왜 무당·북잡이 | |
| 잡몹 1~2 | **빈 자리** — 판갑 보병, 방패병 | |
| 잡몹 3~4 | (임시로만) 받은 69 아시가루 — 시대 안 맞음 | 만주·요동 북방 적은 이 전장에 맞지 않음 |

빈 자리: 거의 전부. 사용자 결정 필요 — (가) 고분 시대 왜군 모델을 따로 마련하기, (나) 시대를 느슨하게 두고 16세기 왜군 모델을 색·장식만 바꿔 쓰기.

---

## 5. 세종 2 — 대마도 정벌 (1419)

**역사 요약**
- 1419년(세종 1년) 왜구가 비인현·해주 등지를 노략하자, 상왕 태종의 주도로 대마도 정벌을 결정했다 (기해동정).
- 삼군도체찰사 이종무가 병선 227척, 군사 1만 7천여 명을 이끌고 음력 6월 거제를 떠나 대마도에 상륙했다.
- 조선군은 왜구의 배와 집을 불태우고 붙잡혀 있던 사람들을 구했으나, 니로(仁位) 부근 싸움에서는 큰 피해를 입었다 (『세종실록』, 숫자는 확인 필요).
- 조선군은 7월 초 거제로 물러났다. 그 뒤 대마도주 소 사다모리(宗貞盛) 쪽과의 통교·화친 교섭은 따로 이어졌다 (시점 확인 필요).

**구역 셋**
1. **포구 상륙 — 모래톱**: 왜구 작은 배들이 끌어올려진 모래톱.
2. **어촌 마을 — 불타는 초가와 창고**: 나무 덧문 집, 그물 말리는 대, 좁은 돌계단 길.
3. **산 위 왜구 산채 — 해안 절벽**: 나무 망루·목책, 바다가 내려다보이는 절벽 가장자리, 높은 단(우두머리 자리).

**GPT 프롬프트**
- 구역 1: "A rocky sandy cove on a mountainous island coast in early summer, small Japanese pirate boats pulled up on the sand along the left edge, waves lapping on the right edge, driftwood, fishing nets on poles, a path climbing between rocks at the top edge, wet sand in the middle, the shoreline at the bottom."
- 구역 2: "A small seaside fishing village on a steep island, wooden houses with thatched roofs along the left and right edges, some roofs burning with smoke, fishing nets drying on racks, stacked barrels and crates, a narrow stone stairway leading up at the top edge, packed earth lane in the middle."
- 구역 3: "A pirate stronghold on a forested island hilltop above sea cliffs, a wooden watchtower and a raised log platform at the top edge (the leader's stand), sharpened log palisade, weapon racks and storage sheds along the edges, cliff edge with the sea far below at one side, trampled earth in the middle."

**적 자리표** — 사용자: "왜구 낭인". 기록에 직접 싸운 왜구 두목 이름은 내가 아는 바 없음 → 직함 "왜구 두목". (소 사다모리는 정벌 뒤 교섭 상대였던 도주라 우두머리로 쓰지 않는 쪽 추천.)
| 자리 | 모델 | 비고 |
|---|---|---|
| 우두머리 | **색인 232 Ember Warlord** (사용자 결정 11-30: 검은 갑옷·붉은 망토·풀어 헤친 머리, 187만 면) · 예비 색인 10 Golden Samurai | 직함 "왜구 두목". **아직 안 받음**(내려받기는 사용자 확인 뒤). 긴 붉은 망토가 뼈대 붙이기를 방해 → 망토 분리 필요. 머리카락이 몸과 안 나뉜다는 지적이 예전에 있었으나 사용자는 괜찮다고 함 |
| 중간 (후보 넷, 셋을 고름) | 받은 90 The Rusted Ronin (해골 장식 갑옷, 해적풍 — 우두머리에서 내림) | 중간 우두머리감 |
| 중간 1 | 받은 88 The Ronin Under the Straw Hat (삿갓 낭인) | |
| 중간 2 | 받은 87 Sandstorm Samurai | 붉은 포인트 |
| 중간 3 | u15 "village" (파일명 Signal Crossbowman, 궁수) | 모양 확인 필요 |
| 잡몹 1 | 받은 89 Shadow Samurai (녹슨 갑옷+삿갓) | |
| 잡몹 2 | 받은 69 Armored Ashigaru | 노량과 겹치면 색 바꿈 |
| 잡몹 3 | 받은 38 skull ninja | 명량과 겹치면 색 바꿈 |
| 잡몹 4 | 재사용: 한산 왜 졸병 (경복궁 1단계 적은 여진이라 이 전장엔 안 맞음) | |

우두머리는 색인 232로 정함(빈 자리 아님). 해적풍 잡몹은 **낭인 모델로 채움**(사용자 11-30, 받은 88·89 등) — 더 찾지 않음.

---

## 6. 세종 3 — 4군 6진, 두만강 (1430~1440년대)

**역사 요약**
- 세종 때 압록강 상류에 4군, 두만강 하류에 6진을 두어 북방 경계를 넓혔다.
- 1433년 알목하(회령)의 여진 추장 동맹가첩목아가 다른 여진에게 죽어 그 일대가 흔들렸다. 이를 계기로 이듬해인 1434년부터 김종서가 함길도 도절제사로서 두만강 일대에 진을 차례로 세웠다 (회령·종성·온성·경원·경흥·부령).
- 4군 쪽은 1433년 최윤덕, 1437년 이천이 압록강 건너 파저강 여진을 쳤다 (1433년은 지금 경복궁 전장의 해).
- 여진은 기마와 활에 능했다. (진 세운 해·순서는 확인 필요)

**구역 셋**
1. **두만강 얼음 나루**: 언 강가, 갈대, 얼음에 갇힌 나룻배 (건너편으로 넘어가는 자리).
2. **새로 쌓는 진성 아래**: 쌓다 만 돌 성벽, 목책, 비계·돌무더기.
3. **여진 마을 — 산 아래 목책 마을**: 귀틀집, 말 우리, 높은 망루(우두머리 자리).

**GPT 프롬프트**
- 구역 1: "The frozen bank of a wide northern river in deep winter, cracked river ice along the right edge, frozen reeds and a small wooden ferry boat stuck in the ice, snow drifts and bare birch trees along the left edge, an ice-covered crossing at the top edge leading to the far bank, packed snow in the middle."
- 구역 2: "A half-built Joseon frontier stone fortress wall in winter at the top edge with an unfinished gateway (the way forward), wooden scaffolding, piles of cut stone and timber, a temporary wooden palisade along the edges, snowy trampled ground in the middle, a road at the bottom."
- 구역 3: "A Jurchen stockaded village at the foot of snowy mountains, log cabins and a horse pen along the edges, hanging furs and drying racks, a tall wooden watchtower with a raised platform at the top edge (the chieftain's stand), packed snow in the middle, a broken stockade gap at the bottom."

**적 자리표** — 우두머리 실명: 두만강 싸움을 직접 이끈 여진 추장 이름은 내가 확실히 아는 기록이 없다 → 직함 "여진 추장" (확인 필요). 경복궁 1단계 우두머리(파저강 여진 추장)와 다른 인물·모델이어야 한다.
| 자리 | 모델 | 비고 |
|---|---|---|
| 우두머리 | **v3 H Warrior of the North** (사용자 결정 11-30, 늑대털 어깨·굽은 칼) · 예비 v3 C Crimson Knight in the Field | 여진 추장 |
| 중간 1 | 받은 85 Warrior Nomad On Horseback (기마, 말 한 덩어리) | |
| 중간 2 | 받은 82 Ullr (털가죽 궁수 — 모델 이름은 안 씀) | 노인 수염이 애매 |
| 중간 3 | u16·u17·u18 + u7 말 (사용자 고른 기마) 중 하나 | 말 따로 |
| 잡몹 1 | 받은 67 Mongolian Warrior | 요동과 겹치면 색 바꿈 |
| 잡몹 2 | 후보 68 창병 | 아직 안 받음 |
| 잡몹 3 | u12·u13 (사용자 고른 궁수) | |
| 잡몹 4 | 재사용: 경복궁 여진 졸병·궁수·중갑 | |

사냥개: **넣기로 함**(사용자 11-30) — 색인 115~118 늑대 후보, 면 수 확인 필요.

---

## 7. 사임당 2 — 초충도 다른 폭 (가지 · 산차조기 · 원추리)

**역사 요약**
- 국립중앙박물관의 「전(傳) 신사임당 초충도」(신수3550)는 종이에 채색한 8폭 그림으로, 풀·꽃·채소와 벌레를 그렸다.
- "전(傳)"은 신사임당 그림으로 전해 온다는 뜻이다 (작가 확정 아님).
- 1단계 초충도 전장(수박밭·양귀비 꽃밭·연못가)에 이어, 2단계는 같은 묶음의 다른 폭(가지, 산차조기, 원추리)을 바탕으로 한다.
- 폭마다 함께 그려진 벌레(방아깨비·사마귀·개구리 등)는 그림을 보고 다시 확인 (확인 필요).

**구역 셋** (가로로 이어 오른쪽으로 넘어감)
1. **가지밭**: 보랏빛 가지와 잎, 땅에 떨어진 가지.
2. **산차조기 꽃밭**: 자주색 꽃대가 무리 진 풀밭.
3. **원추리 언덕**: 주황 원추리 무리, 바위 — 오른쪽 위 높은 바위가 우두머리 자리.

**GPT 프롬프트** (초충도 1단계 지도를 참고로 올림 — 같은 한지 바탕, 대각 배치: 왼쪽 위·오른쪽 아래에 식물 무더기, 가운데 옅은 먹 자국·풀. 양옆 가운데 높이는 비워 길로)
- 구역 1: "A Joseon chochungdo-style painted garden on warm aged hanji paper, eggplant plants with glossy purple fruits and broad leaves clustered in the upper-left and lower-right corners, a few fallen eggplants and small stones, faint ink wash marks and sparse grass tufts in the open middle, the left and right edges at mid-height left open as paths."
- 구역 2: "A Joseon chochungdo-style painted meadow on warm aged hanji paper, clumps of tall purple salvia flower spikes clustered in the upper-left and lower-right corners, low grasses and pebbles, faint ink wash in the open middle, the left and right edges at mid-height left open as paths."
- 구역 3: "A Joseon chochungdo-style painted hillside on warm aged hanji paper, clusters of orange daylilies and their long blade leaves in the upper-left and lower-right corners, a large flat-topped rock at the upper right (the boss stand), faint ink wash in the open middle, the left edge at mid-height left open as the entry path."

**적 자리표**
| 자리 | 모델 | 비고 |
|---|---|---|
| 우두머리 | 받은 74 Emerald Sentinel (사마귀, 실물풍) | 그림 속 생물이라 실명 없음 → 직함 |
| 중간 1 | 받은 91 Frog Warrior (창 든 개구리) | |
| 중간 2 | 받은 75 praying mantis (갑옷 낫풍) | 74와 색이 다르게 |
| 중간 3 | u21~u24 두꺼비 중 하나 | |
| 잡몹 1 | 받은 93 Grasshopper (실사) | |
| 잡몹 2 | 받은 94·95 grasshopper (가벼움) | |
| 잡몹 3 | 받은 76 Whimsical Monarch (나비) | |
| 잡몹 4 | 재사용: 초충도 1단계 들쥐·방아깨비·풍뎅이 + u26~u29 | |

빈 자리 없음: 벌 = **Forest Wasp Guardian** `01a1f5bf-1da7-73a7-b5e2-20c7a9c7e55d` (사용자 결정 11-30, Meshy CC0, 진짜 말벌형 노랑·검정, 바위 받침 떼기, 아직 안 받음). 예비(사람형 벌, 중간 우두머리감): Herald Of The Hive `01a20ebb-55e1-7381-b67e-5f22c59fad07`(창, 사람형) · Hornet Warrior `0196eacb-108e-72b1-94ae-ec9c346951cf`(웅크림) · Big boss humanoid bee `0195bf29-18cb-778b-b1d0-e0e5bbc88bc1`(T자, 날개 넷). 뺌: 거미벌, Horned Mecha Beeking(기계). 후보 77(창 든 말벌)은 받기 버튼이 없어 못 받음.

---

## 8. 사임당 3 — 묵포도도 (포도 · 다람쥐, 먹만)

**역사 요약**
- 「묵포도도」는 먹으로만 포도 넝쿨·잎·송이를 그린 그림으로, 간송미술관 소장품이 신사임당 그림으로 전한다 (소장처·작가 표기 확인 필요).
- 조선 시대 포도 그림에는 다람쥐를 함께 그린 것이 따로 많이 전하는데, 그 가운데 신사임당 작품이 있는지는 확인 필요 — 전장은 "포도 넝쿨과 다람쥐가 사는 먹 그림 세계"로만 잡는다.
- 색 없이 먹의 짙고 옅음만으로 그린다 — 전장도 흑백(먹빛) 화면.

**구역 셋** (가로)
1. **포도 넝쿨 아래**: 넝쿨이 위에서 늘어진 그늘, 떨어진 포도알.
2. **포도 시렁 길**: 나무 시렁 기둥 사이로 난 길, 짙은 송이.
3. **늙은 포도 줄기 둥치**: 굵게 뒤틀린 줄기, 높은 둥치 갈래(우두머리 자리).

**GPT 프롬프트** (먹만 — 공통 앞부분의 "soft watercolour shading" 대신 "monochrome ink only")
- 구역 1: "A monochrome Korean ink-wash (sumukhwa) painting world on pale hanji paper, using only black ink in light and dark tones, no colour at all. Grapevines with large leaves and hanging grape clusters drape across the upper-left and lower-right corners, a few fallen grapes, wet ink splashes and dry-brush texture, open empty paper in the middle, left and right edges at mid-height open as paths."
- 구역 2: "A monochrome Korean ink-wash painting world on pale hanji paper, black ink only. A simple wooden grape trellis with vine-covered posts along the top and bottom edges, dense dark grape clusters, leaves painted with broad wet strokes, open empty paper in the middle, left and right edges at mid-height open as paths."
- 구역 3: "A monochrome Korean ink-wash painting world on pale hanji paper, black ink only. A thick, gnarled old grapevine trunk rising at the upper right with a broad fork (the boss stand), heavy vines and leaves spreading along the edges, dry-brush bark texture, open empty paper in the middle, left edge at mid-height open as the entry path."

**적 자리표** — 모두 먹빛(회색조)으로 다시 칠한다.
| 자리 | 모델 | 비고 |
|---|---|---|
| 우두머리 | **The Daimyo's Pet** (큰 다람쥐, 통통·금박 귀, 사용자 결정 11-30 "일단") `01991355-716f-7de9-b4b6-35e4c45b5e5b` | 아직 안 받음, Meshy CC0 |
| 중간 1 | **복면 산적 다람쥐** (뼈 단검 둘, 페이지 제목 "Werewolf Warrior", 사용자 결정 11-30 "일단") `019ddf5a-af57-7e6d-a178-47b1926ccd1d` | 아직 안 받음 |
| 중간 2 | 받은 92 low poly desert rain frog warrior (망토 개구리, 가벼움) | 먹빛으로 |
| 중간 3 | **u32 The Deplusher (사자 얼굴 괴물)** — 먹 그림 속 괴물로 (사용자 결정 11-30: 사용) | |
| 잡몹 1 | u33 등 사용자 고른 쥐 | 먹빛 |
| 잡몹 2 | 받은 76 나비 (먹빛) | 사임당 2와 겹치면 크기·무늬 바꿈 |
| 잡몹 3 | 재사용: 초충도 메뚜기·방아깨비 (먹빛) | |
| 잡몹 4 | **Bacteria** (먹물 흐르는 덩어리, 가벼움, 먹 생물 — 사용자 결정 11-30 "일단") `0195d14a-8dc7-78f8-9fbb-a1378c069362` | 아직 안 받음 |
| 잡몹 5 (날개 다람쥐) | **Moonwing Bat** `019edc1c-7ded-7e22-933f-83b7634c2cf2` | 잡몹은 넷이라 자리 정해야 함 (예: 잡몹 1 쥐와 교체) |

빈 자리 없음 (사용자 11-30 "일단" 채움). 예비: Acorn Grove Guardian(잎 관·지팡이, 부르는 쪽감, 받침 떼기) `01a07d51-8622-73e6-9958-1cfcc3f181c3` · Autumn Squirrel Wood Carving(받침 떼기) `01a05b71-5fb8-7443-92ef-6682294af1ac` · Ghastly Grin(먹 귀신, 무서움) `019e1e09-ca62-729b-aaa1-ca0632ed0c71` · Modern Firedragon(먹 용, 특별 적감) `019fa3f7-e4ab-742f-afe1-66a5a8c497c5`. 뺌: SMILE(설명에 Ordem Paranormal IP), Rootbound Skull, Neon Ronin Hamster, Squirrel token(서양 기사), Leafveil Fox, 수정 날개 다람쥐. 비고: 동물형이라 Meshy 자동 뼈대가 안 될 수 있음 → 안 되면 초충도 벌레처럼 뼈대 없이 굽기, 굽기 때 묵포도도는 먹빛(채도 0)으로 통일.

---

## 빈 자리 모음

| 전장 | 빈 자리 | 안 |
|---|---|---|
| 광개토 2 요동 | 뿔나팔수, (쓴다면) 기마 우두머리 | 북방 전사 + 뿔나팔 소품(후보 96), 기마는 사람·말 따로 새로 |
| 광개토 3 신라 구원 | 고분 시대 왜군 거의 전부 (우두머리·중간 셋·잡몹 둘) | 사용자 결정: 고분 시대 모델 따로 마련 / 16세기 왜군 색 바꿔 쓰기 |
| 세종 2 대마도 | 해적풍 잡몹 하나 | 낭인 모델로 채우거나 새로 |
| 세종 3 4군 6진 | (짐승 잡몹 넣는다면) 사냥개 | 늑대 후보 115~120 확인 |
| 사임당 2 | (채움 — Forest Wasp Guardian) | 사용자 11-30 |
| 사임당 3 | (채움 — 위 8 참고) | 사용자 11-30 "일단" |

## 사용자가 정할 것

**결정됨 (사용자 2026-11-30)**
1. 광개토 3(신라 구원, 400년) 왜군: **고분 시대 모습으로 새로 마련**한다 (16세기 왜군 색 바꿔 쓰기는 하지 않음). 빈 자리로 남기고 후보 찾기 대상으로 한다.
2. 세종 2 대마도 우두머리: 직함 **"왜구 두목" = 색인 232 Ember Warlord** (아직 안 받음, 망토 분리 필요). 받은 90은 **중간 우두머리로 내린다**. 해적풍 잡몹은 낭인 모델로 채운다.
3. 노량: **이순신 전사는 전장에서 다루지 않는다.** 이기고 끝나며, 이야기 글에서 조용히 한 줄로만 적는다.
4. 명량·노량: 11-24 확정 명단 그대로 (노량 우두머리 색인 3 시마즈 요시히로, 색인 10은 예비).
5. 요동 우두머리 v3 A (게임 안 이름 모용희) · 4군6진 우두머리 v3 H. 요동 중간 1(돌격)은 v3 F로 **확정**.
6. 4군6진 사냥개를 넣는다 (색인 115~118 늑대 후보, 면 수 확인 필요). 초충도 2에 벌을 넣는다. 묵포도도 중간 3은 u32.

7. 요동 뿔나팔수: **넣는다** (북방 전사 모델 + 후보 96 뿔나팔 소품). 사람 모델은 찾아야 할 목록에.

**미정**
8. 사임당 3 묵포도도: **일단 채움** (사용자 11-30) — 우두머리 The Daimyo's Pet, 중간 1 복면 산적 다람쥐, 잡몹 Moonwing Bat·Bacteria. 예비·뺌 목록은 8장 끝.

## 찾아야 할 모델 (한 표)
| 전장 | 자리 | 찾을 것 | 비고 |
|---|---|---|---|
| 세종 2 대마도 | 우두머리 | 색인 232 Ember Warlord **내려받기**(사용자 확인 뒤) | 망토 분리 필요, 받은 90은 중간으로 내림 |
| 사임당 2 초충도 | 잡몹 | 내려받기: Forest Wasp Guardian (벌) | 정함, 내려받기는 사용자 확인 뒤. 바위 받침 떼기 |
| 사임당 3 묵포도도 | 우두머리·중간 1·잡몹 | 내려받기: The Daimyo's Pet · 복면 산적 다람쥐 · Moonwing Bat · Bacteria | 일단 정함, 내려받기는 사용자 확인 뒤. 동물형이라 자동 뼈대 안 될 수 있음 |
| 광개토 3 신라 구원 | 우두머리·중간 셋·잡몹 둘 | 고분 시대 왜군 (판갑·충각부 투구) | 오늘 결정: 새로 마련 |
| 광개토 2 요동 | 뿔나팔수 | 뿔나팔 부는 사람 모델 (소품은 후보 96) | 넣기로 함, 사람 모델 없음 |
| 세종 3 4군6진 | 잡몹 | 사냥개 | 색인 115~118 늑대, 면 수 확인 필요 |
