<!--
CurseForge Project ID: 1757289
CurseForge title: BayzUI Font Changer - UI, Chat, Combat & Nameplate Fonts
CurseForge slug: bayzui-font-changer
CurseForge categories: Artwork, Chat & Communication, Miscellaneous
CurseForge summary (EN): Customize fonts and scaling independently for game UI, chat frames, floating combat numbers and nameplates (CJK ready).
CurseForge summary (KO): 게임 UI·채팅창·전투 숫자·이름표의 글꼴과 크기를 각각 자유롭게 바꾸는 다국어(한글/CJK 완벽 대응) 글꼴 변경기.
-->
# BayzUI - Font Changer

**English** · [한국어](#한국어)

Change the font and size of five parts of WoW Forever separately: the game UI, chat, tooltips, combat numbers, and nameplates / names above heads. The 22 bundled fonts each contain Hangul, Latin, Cyrillic, Greek, kana and the everyday Han characters, so **names and chat from other regions no longer show as boxes (□)**.

![Settings window](https://raw.githubusercontent.com/BayzUI/BayzUI-FontChanger/main/docs/images/ui_en.png)

*In-game screenshots with the addon set to English. The game client is Korean, so game text such as zone, item and spell names stays Korean. Character and player names and chat text are blurred.*

## Features

### Fonts per area
- Game UI text, chat, tooltips, combat numbers, and nameplates / names above heads each get their own font.
- **Change all fonts** sets one font for every area at once; each area keeps its size.
- The font list draws every name in its own face, applies your pick at once and shows a sample in several languages under the button. Hover a font for its style and letters.
- Size 70–150% per area in 5% steps; click the number for 100%, **R** resets only that area. Chat follows the game's chat tab font size, and your font stays when that size changes.
- Tooltips follow the game UI font at first, or get their own font and size.
- Combat numbers and names above heads change after a relog; the window tells you when one is waiting.

### 22 bundled fonts
- Clean sans, bold, round, serif, brush, handwriting and pixel styles, all free fonts under the SIL Open Font License.
- Every font has Hangul, Latin with accents, Cyrillic, Greek, kana, symbols and 8,836 everyday Han characters; **BayzUI World Sans** has every Han character.

### More settings
- **Per-language mix**: pick a font for Latin, Korean, Simplified Chinese, Traditional Chinese and Russian letters; every character is drawn with the font of its language. One button sets chat and UI to the mix and names above heads to BayzUI World Sans.
- **Font test**: samples in 7 languages drawn with an area's font, with *All shown / Partly / Missing* for each, plus a box to type a name and check it.
- **Your own fonts**: put them in `_forever_/Interface/AddOns/BayzUI-MyFonts/` (kept through updates). `font1.ttf`–`font30.ttf` are found automatically, other names can be typed in. Fonts other addons register in the common font list show up too.

### Easy to use
- Settings window languages: Automatic, English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.
- Hover help on every control.
- Also opens from the game's Settings → AddOns page and the minimap addon menu.

## Gamepad
- With the gamepad UI on, BayzUI windows work with a gamepad: D-pad to move, A (✕) to press, X (□) for right-click, LB/RB to scroll, B (○) to close. A key guide in your pad's button style shows under the window.
- With no game window open, press **View (Back) / Create** to move to the BayzUI frames on screen. Press it again or B to go back.
- To use another button: Key Bindings > AddOns > BayzUI > "Gamepad: move to / leave the BayzUI frames" (with BayzUI-MapFinder installed).

## Record sharing
- Shared by all BayzUI addons and **on by default**: quest NPCs, rare monster sightings, item drops and gathering spots you have seen yourself are shared with other BayzUI users.
- `/bzshare on` / `off`, `/bzshare channel on` / `off`, `/bzshare status`

## Commands
- `/bzfont` (`/bayzuifontchanger`) — open the settings
- `/bzfont reset` — every area back to the game font at 100%
- `/bzfont diag` — a window that shows how Chinese text is drawn

After updating the addon or adding font files, **restart the game completely**; `/reload` alone keeps the old font files in memory.

---

## 한국어

WoW Forever의 게임 화면을 다섯 영역(게임 UI, 채팅창, 툴팁, 전투 숫자, 이름표·머리 위 이름)으로 나눠 각각 글꼴과 크기를 바꾸는 애드온입니다. 기본 글꼴 22종은 모두 한글·영어·러시아어·그리스어·일본어와 자주 쓰는 한자를 담고 있어서 **다른 나라 플레이어의 이름과 채팅이 상자(□)로 깨지지 않습니다.**

![설정창](https://raw.githubusercontent.com/BayzUI/BayzUI-FontChanger/main/docs/images/ui_ko.png)

*실제 게임 화면입니다(WoW Forever, 한국어 클라이언트). 캐릭터 · 다른 플레이어 이름과 채팅 내용은 가렸습니다.*

## 기능

### 영역별 글꼴
- 게임 UI, 채팅창, 툴팁, 전투 숫자, 이름표·머리 위 이름마다 글꼴을 따로 고릅니다.
- **전체 글꼴 변경**으로 모든 영역의 글꼴을 한 번에 바꿉니다. 영역별 크기는 그대로입니다.
- 글꼴 목록은 이름을 그 글꼴로 보여 주고, 고르면 바로 적용되며 단추 아래에 여러 언어 예문이 보입니다. 글꼴에 마우스를 올리면 느낌과 들어 있는 글자를 알려 줍니다.
- 영역마다 70~150%(5% 단위) 크기 조절. 가운데 숫자를 누르면 100%, **R**은 그 영역만 기본값. 채팅은 게임의 채팅 탭 글꼴 크기를 따르고, 크기를 바꿔도 고른 글꼴이 유지됩니다.
- 툴팁은 처음에 게임 UI 글꼴을 따르고, 글꼴과 크기를 따로 정할 수도 있습니다.
- 전투 숫자와 머리 위 이름은 재접속 후 바뀌며, 기다리는 중이면 설정창에 표시됩니다.

### 기본 글꼴 22종
- 깔끔한 고딕, 굵은 제목용, 둥근 글꼴, 명조, 붓글씨, 손글씨, 픽셀까지. 모두 SIL Open Font License 무료 글꼴입니다.
- 모든 글꼴에 한글, 악센트 문자, 키릴·그리스 문자, 일본어 가나, 기호, 자주 쓰는 한자 8,836자가 들어 있고, **BayzUI World Sans**에는 모든 한자가 들어 있습니다.

### 추가 설정
- **언어별 조합**: 영어·유럽 문자, 한글, 중국어 간체, 중국어 번체, 러시아어마다 글꼴을 고르면 글자마다 그 언어의 글꼴로 그립니다. 단추 하나로 채팅·UI는 언어별 조합, 머리 위 이름은 BayzUI World Sans로 맞출 수 있습니다.
- **글꼴 테스트**: 7개 언어 예문을 영역의 글꼴로 그려 보고 언어마다 "모두 표시 / 일부만 / 글자 없음"을 알려 줍니다. 깨져 보였던 이름을 직접 입력해 확인할 수도 있습니다.
- **내 글꼴**: `_forever_/Interface/AddOns/BayzUI-MyFonts/` 폴더에 넣으면 업데이트해도 지워지지 않습니다. `font1.ttf`~`font30.ttf`는 자동으로 인식되고, 다른 이름은 입력해서 추가합니다. 다른 애드온이 공용 글꼴 목록에 등록한 글꼴도 함께 나옵니다.

### 편의 기능
- 설정창 언어: 자동, 한국어, English, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.
- 모든 단추와 항목에 마우스 오버 설명.
- 게임의 설정 → 애드온 화면과 미니맵의 애드온 메뉴에서도 열 수 있습니다.

## 게임패드
- 게임패드 UI를 켜면 BayzUI 창을 패드로 다룰 수 있습니다. 방향키로 이동, A(✕)로 누르기, X(□)로 오른쪽 클릭, LB/RB로 스크롤, B(○)로 닫기입니다. 창 아래에 연결된 패드 모양으로 키 안내가 나옵니다.
- 블리자드 창이 열려 있지 않을 때 **보기(Back) / Create 버튼**을 누르면 화면의 BayzUI 프레임으로 이동합니다. 다시 누르거나 B를 누르면 돌아갑니다.
- 다른 버튼을 쓰려면: 설정 > 단축키 > 애드온 > BayzUI > "게임패드: BayzUI 창으로 이동/돌아가기" (BayzUI-MapFinder 설치 시)

## 기록 공유
- 모든 BayzUI 애드온이 함께 쓰며 **기본으로 켜져 있습니다**. 직접 확인한 퀘스트 NPC, 희귀 몬스터 목격, 아이템 드롭, 채집 위치를 다른 BayzUI 사용자와 나눕니다.
- `/bzshare on` / `off` (또는 `/공유`), `/bzshare channel on` / `off`, `/bzshare status`

## 명령어
- `/bzfont` (`/bayzuifontchanger`) — 설정창 열기
- `/bzfont reset` (`/bzfont 초기화`) — 모든 영역을 게임 기본 글꼴과 100% 크기로
- `/bzfont 진단` (`diag`) — 중국어가 어떻게 그려지는지 확인하는 창

애드온을 업데이트하거나 글꼴 파일을 넣은 뒤에는 **게임을 완전히 껐다 켜세요.** `/reload`만 하면 예전 글꼴 파일이 계속 쓰입니다.

---

**Support:** If you find this addon useful, you can support its development. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

**후원:** 애드온이 도움이 되셨다면 개발 후원으로 응원해 주세요. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

---

## Part of the BayzUI Suite (19 Modular Addons)

All **BayzUI** addons share a unified look, combat-safe architecture, gamepad navigation, and optional cross-addon integrations:

| Addon | Focus | Slash |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | Categorized bags & empty bag groups, alt bank viewer, AH price history, gold ledger & quick junk bar for WoW Forever. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | Find BiS & instant gear upgrades for DPS/Tank/Heal with drop sources, crafting, quests, wishlist & 3-color bag arrows. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | Compact party & raid grid for one-click class buffs and instant poison/disease/curse/magic dispels, combat-safe. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | Shared offline database for the BayzUI suite: items, Forever drops, raids, dungeons, quests, recipes & NPC spots. | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | Smart one-button druid shapeshift automatically choosing aquatic, travel, cat, bear or indoor form with zero taint. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D dungeon & raid routes with live in-dungeon position tracking, shortest-path nav, loot & LFG search. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lightweight Lua error, taint & blocked-action catcher with clean stack traces and one-click copy for WoW Forever. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | One-key fishing with automatic lure & rod swap, catch journal, session stats and guild-shared fish pool map markers. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | Clean dedicated flight master map displaying taxi points, travel times and flight costs without world map icon clutter. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) **(this addon)** | Customize fonts and scaling independently for game UI, chat frames, floating combat numbers and nameplates (CJK ready). | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | Drag, Ctrl+Wheel resize and permanently save positions for default WoW UI frames with combat-safe layout restoration. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | Auto-sorted LFG dungeon chat board, easy recruitment poster, watch/ignore player notes & 100% silent addon layer swap. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | Offline world map database for NPCs, mobs, quests, hunter pets, herb/ore heatmaps, road routing & 3D waypoint arrow. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | Browse learned & unlearned profession recipes in one tabbed window, track alt crafters and inspect reagent usage tooltips. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | All-in-one Forever quest tracker, map pins, auto accept/turn-in, Tier 0.5/1 & Undermine tracker, PvP Hub & XP summary. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | Modern unified tooltips with live auction prices, 7-day trends, gear score, unit inspect, guild info & alt bag counts. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | Real-time 9-language chat translator (EN/KO/ZH/JA/RU/DE/FR/ES) with WoW terms, gamer slang dictionary & spam filter. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | Sleek player, target, focus, pet, party & raid unit frames with threat glow, castbars, heal prediction & raid readiness. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | Auto-grouped utility action bar for potions, food, hearthstone, class buffs, professions & cooldowns with clean styling. | `/bzub, /bzbar` |

## BayzUI 통합 애드온 시리즈 (19종)

모든 **BayzUI** 애드온은 통일된 디자인·전투 안전 구조·게임패드 조작 및 상호 연동을 지원합니다:

| 애드온 | 주요 기능 | 명령어 |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | 분류별 통합 가방·가방 종류별 빈 칸 분류, 부캐 가방·은행, 경매장 시세 그래프·장바구니, 골드 원장, 잡템 빠른 삭제. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | 직업·레벨별 BiS 및 즉시 업그레이드 장비 탐색, 던전·제작·퀘스트 출처 안내, 위시리스트, 가방 3색 업그레이드 화살표. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | 파티·공격대 직업 버프와 독·질병·저주·마법 디버프 해제를 클릭 한 번으로 시전하는 전투 안전 보조 그리드. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | BayzUI 애드온들이 함께 쓰는 오프라인 게임 자료 (아이템, Forever 드롭, 던전·레이드, 제조법, 퀘스트, NPC 위치). | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | 단축키 하나로 물속·야외·실내·전투 상황에 맞는 드루이드 변신을 자동 선택하는 전투 안전 원버튼 변신 애드온. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D 던전·레이드 공략 경로, 던전 내 실시간 위치 추정·최단 경로 내비게이션, 드롭 필터, LFG 바로가기. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lua 오류·애드온 차단·경고를 깔끔한 창에 모아 원클릭으로 복사할 수 있는 경량 오류 수집기. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) | 원버튼 낚시, 자동 미끼·낚싯대 착용, 세션 통계, 어종 도감, 세계지도 낚시 포인트·물고기 떼 공유. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | 비행 조련사 대화 시 다른 애드온 아이콘 없이 목적지·요금·예상 비행 시간만 깔끔하게 보여주는 전용 비행 지도. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) **(현재 애드온)** | 게임 UI·채팅창·전투 숫자·이름표의 글꼴과 크기를 각각 자유롭게 바꾸는 다국어(한글/CJK 완벽 대응) 글꼴 변경기. | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | 기본 게임 UI 창을 드래그로 자유롭게 이동·저장하고 Ctrl+마우스 휠로 크기를 조절하는 전투 안전 창 이동기. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | 채팅 파티 모집 글 던전별 자동 정리, 모집 글 작성기, 관심·차단 플레이어 메모, 채팅 도배 없는 100% 무음 위상 이동. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | 오프라인 월드맵 몬스터·NPC·퀘스트·사냥꾼 야수 검색, 서식지 히트맵, 도로 경로 안내, 시체 웨이포인트 화살표. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | 전문 기술 창 옆에 배우지 않은 전문 기술 탭을 추가해 전체 제조법·획득처·재료 용도·부캐 보유 기술을 한눈에 확인. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | 퀘스트 추적기·지도 핀·자동 수락/완료(호위 보호), Forever Tier 0.5/1·언더마인 일일·PvP 허브·레벨업 성장 요약. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | 캐릭터·NPC·아이템·주문·퀘스트 통합 스타일 툴팁, 경매장 시세·7일 추세, 장비 점수·살펴보기, 부캐 보유 수량. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | 9개 언어(한·영·중·일·러·독·불·스) 실시간 채팅 번역, 와우 용어·게임 은어 사전 내장, 스팸 필터 지원. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | 내 캐릭터·대상·대상의 대상·주시·소환수·파티·공격대 통합 유닛프레임, 시전바, 위협 강조, 공격대 준비 점검 창. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | 물약·음식·귀환석·전문기술·직업 보조 스킬을 자동 분류해 보여주는 깔끔한 전투 안전 유틸리티 단축바. | `/bzub, /bzbar` |
