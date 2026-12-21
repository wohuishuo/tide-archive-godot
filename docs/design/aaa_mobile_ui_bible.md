# Tide Archive — AAA Mobile UI Art Bible (v1.0)

> **Engine**: Godot 4.7.2 (`gl_compatibility`) · **Targets**: `1080×1920` (9:16, `720×1280` logical base) & `1080×2400` (9:20, `540×1200` tall test / `720×1600` expanded logical via `stretch/aspect="expand"`).
> **Quality Bar**: Top-grossing dark-gothic anime mobile games (*Reverse: 1999*, *Limbus Company*, *Path to Nowhere*, *Arknights*, *Mahoyo*).
> **Core Rule**: Every surface feels **physical** — hand-stitched obsidian leather, weathered archival vellum, tarnished antique-brass filigree, crimson lacquer, 3D melted wax, and feathered Japanese sumi ink.

---

## 1. Visual Language & Material Tokens

### 1.1 M3 Tonal Elevation Ladder & Diegetic Color Tokens
*Never use pure `#000000` or heavy border soup. Step surfaces via M3 tonal elevation fused with tactile leather/vellum textures:*

| Token | Hex | M3 Role / Material |
| --- | --- | --- |
| `SURFACE_BASE` | `#0d0c12` | M3 Base surface, sumi-ink scrim, stage fade (no pure `#000`) |
| `SURFACE_CONTAINER` | `#15131d` | M3 Container, primary obsidian folio & plaque substrate |
| `SURFACE_ELEVATED` | `#1e1b28` | M3 Elevated, raised dossier card, hover/selected pocket |
| `SURFACE_HIGHEST` | `#272334` | M3 Highest, active control cap, pressed modal sheet |
| `VELLUM_WARM` | `#e8dfd0` | Primary serif titles, crisp story dialogue, ledger headers |
| `VELLUM_MUTED` | `#9c938a` | Inline skill notes, time cost, captions, inactive tabs |
| `BRASS_ANTIQUE` | `#c8a566` | Filigree rules, hardware rivets, dial bezels, corner clasps |
| `BRASS_BRIGHT` | `#e2c68c` | Top-left chamfer specular, active tab stitch, hover rim |
| `BRASS_PATINA` | `#6e5935` | Recessed engraving, inactive bezel, watermark geometry |
| `LACQUER_CRIMSON` | `#9c1b2e` | Primary CTAs, speaker ribbon, Attack plate, wax seals |
| `LACQUER_BRIGHT` | `#c4283e` | Crimson rim highlight, danger edge, Boss HP meniscus |
| `LACQUER_DARK` | `#4f0d17` | Underside lacquer bevel, active bookmark fold |
| `INK_EMERALD` | `#3d8f72` | High odds (`>=70%`), safe evac seal, full HP state |
| `INK_GOLD` | `#c8a566` | Medium odds (`45-69%`), gold breakthrough wax seal |
| `INK_MYTHOS` | `#7d5ba6` | SAN vial tint, spell MP seal, occult watermark glow |

### 1.2 Surface Craft Rules (4-Material Stack)
1. **Obsidian Leather & Archival Vellum (`#0d0c11` / `#17141d`)**: Fine woven pebble/grain tooth, subtle edge burnishing (`vignette` darken 8–12%), recessed inner seam. Never a solid flat fill.
2. **Tarnished Antique-Brass Hardware (`#c8a566`)**: 3D heightfield normal-mapped bevels lit from upper-left (`~135°`), micro-pitting patina in crevices, delicate 1–2px hairline rules + gothic compass/diamond flourishes.
3. **Crimson Lacquer & 3D Melted Wax (`#9c1b2e`)**: Glossy oxblood center darkening at bevel rim, paired with existing `art/ui_materials/wax_seal_crimson.png` and `wax_seal_gold.png` (tilted `-4°` to `+6°` for organic stamp weight).
4. **Japanese Sumi Ink-Wash Edges**: Dialogue docks and upper headers feather organically into the artwork via painted ink clouds + `ink_wash_dock.gdshader` — **never** a hard straight rectangle slicing across characters or CGs.

### 1.3 4-Tier Material 3 Typography Scale
- **Display / Headline** (`res://art/display.otf`, **`30–34px`**): Title wordmark, modal folio titles, case banners, `1d100` numerals. Tracking `+1..2px`, soft `#000000cc` `(0,2)` ink drop shadow.
- **Title** (`res://art/display.otf` / `interface.otf`, **`24–26px`**): Speaker nameplates, active section headers, primary CTA labels.
- **Body** (`res://art/interface.otf`, **`22–28px`**, generous line-height `+6..8px`): Story prose, choice descriptions, ledger narrative, codex copy.
- **Label** (`res://art/interface.otf`, **`>= 18–20px` floor**): Inline muted hints (`侦查 · 15分`), captions, tabs, tooltips, status tags.
- **Formatting**: Single-line action buttons (no wrapping inside ribbons); zero noisy bracketed pills.

### 1.4 Hard Bans (Zero Tolerance)
- **NO** flat dark-mode iOS Settings / Notion / Discord modal cards (plain `#111` rounded rectangles with uniform 1px gray border).
- **NO** diagonal white laser/flashlight glare stripes sweeping across buttons or portraits.
- **NO** ugly wireframe corner-dot boxes or sci-fi neon cyan/magenta borders.
- **NO** bracketed PPT probability pills (`[44%]`, `[Q]`, `[OK]`) — use `UiProbArc` metallic dial & clean inline copy.
- **NO** `COLOR = col * COLOR` shader bug — every `.gdshader` captures `varying vec4 v_tint; void vertex() { v_tint = COLOR; }` and multiplies `v_tint` safely.
- **NO** chromatic aberration, bloom haze, or scanlines over body text.
- **NO** blocking headless tests — all `UiMotion` tweens are instant no-ops when headless; all freed-node callbacks guard with `get_instance_id()` / `instance_from_id()` (0 lambda errors).

---

## 2. Asset & Shader Manifest (Exact Contracts)

### 2.1 Tactile UI Textures — `art/ui_aaa/*.png` (20 PNGs, RGBA8, 4× Supersampled)
*Clean flat-grained 9-slice centers required wherever margins are listed. `ui-tex-1..4` report measured final `[L,T,R,B]` margins to `@ui-theme-core`.*

| Owner | Filename | W×H (px) | Type / Intended `[L,T,R,B]` Role |
| --- | --- | --- | --- |
| `ui-tex-1` | `title_cta_ribbon.png` | `760×132` | 9-slice crimson-lacquer & antique-brass gothic ribbon CTA, tapered end-notches (`~[96,24,96,24]`) |
| `ui-tex-1` | `title_sub_plaque.png` | `420×104` | 9-slice obsidian-leather & brushed-brass secondary plaque (`~[64,22,64,22]`) |
| `ui-tex-1` | `title_icon_bezel.png` | `128×128` | Circular dark-iron & filigree brass ring bezel for floating icons (non-sliced) |
| `ui-tex-1` | `divider_ornate.png` | `720×28` | Delicate antique-brass hairline with center gothic compass motif (H-stretch/keep aspect) |
| `ui-tex-1` | `corner_filigree.png` | `128×128` | Tarnished-brass L-corner flourish, transparent bg (rotate/flip for 4 corners) |
| `ui-tex-2` | `dialogue_ink_dock.png` | `1080×420` | Feathered sumi ink-wash bottom dock w/ vellum tooth & fine brass top rule (full-bleed X) |
| `ui-tex-2` | `speaker_banner_lacquer.png` | `360×76` | 9-slice asymmetric tapered oxblood-lacquer & brass nameplate (`~[56,16,72,16]`) |
| `ui-tex-2` | `choice_tarot_plate.png` | `680×128` | 9-slice dark obsidian-vellum tarot plate, double-etched brass side brackets (`~[64,24,64,24]`) |
| `ui-tex-2` | `choice_danger_plate.png` | `680×128` | 9-slice blood-crimson-edged danger/mythos choice plate (`~[64,24,64,24]`) |
| `ui-tex-2` | `hud_top_hardware.png` | `1080×160` | Seamless upper ink-wash header w/ subtle antique-brass filigree trim (full-bleed X) |
| `ui-tex-3` | `combat_deck_steel.png` | `480×120` | 9-slice brushed dark gunmetal & brass tactical plate w/ corner rivets (`~[48,24,48,24]`) |
| `ui-tex-3` | `combat_attack_plate.png` | `480×120` | 9-slice crimson-lacquer & burnished-iron primary strike plate, notched ends (`~[56,24,56,24]`) |
| `ui-tex-3` | `boss_bar_ornate.png` | `760×124` | Wrought-iron & crimson-brass boss frame w/ winged/thorn end-caps (`~[96,24,96,24]`) |
| `ui-tex-3` | `slot_socket_frame.png` | `240×240` | Recessed dark-leather & brass paper-doll equipment socket (`~[44,44,44,44]`) |
| `ui-tex-3` | `tab_ribbon_active.png` | `240×72` | 9-slice crimson-velvet bookmark tab, tapered bottom notch & gold stitch (`~[32,14,32,20]`) |
| `ui-tex-4` | `modal_folio_frame.png` | `720×960` | 9-slice dark-obsidian leather & brass archival folio w/ corner clasps (`~[72,72,72,72]`) |
| `ui-tex-4` | `armory_ledger_bg.png` | `720×220` | Antiquarian ledger header banner w/ watermark compass & brass rule |
| `ui-tex-4` | `grimoire_folio_bg.png` | `720×320` | Aged dark-parchment forbidden grimoire page w/ faint occult rings |
| `ui-tex-4` | `case_folder_cover.png` | `680×360` | Dark-manila/obsidian dossier folder frame w/ brass paperclip & notches (`~[56,56,56,56]`) |
| `ui-tex-4` | `stamp_classified.png` | `320×110` | Weathered crimson ink rubber stamp `'机密卷宗 · ARCHIVE'`, tilted `-4°`, transparent bg |

### 2.2 Animated Shaders — `art/ui_aaa/*.gdshader` (3 Shaders, GL Compatibility Safe)
- **`ink_wash_dock.gdshader`** (`ui-fx-1`): Organic breathing sumi-ink bottom wash. Soft feathered cloud top edge, subtle woven paper tooth, gentle alpha breath. Zero hard edge, zero tinting of child text, zero NaN. Core uniforms: `ink_color`, `breath_speed`, `feather_height`, `grain_amount`.
- **`antique_foil.gdshader`** (`ui-fx-2`): Localized anisotropic brushed-brass & lacquer micro-sheen for buttons/tarot plates. Radial sheen glides subtly with `hover_uv` / `hover_01`; warm brass rim lift on `press_01`. **Strictly no diagonal white glare stripe.**
- **`modal_bloom.gdshader`** (`ui-fx-3`): Organic radial ink-spread alpha reveal for modal/dossier open-close driven by `reveal_01` (`0.0..1.0`) with faint golden-ember frontier burn edge (`ember_color`, `noise_scale`).
- **Mandatory Shader Rule**: `varying vec4 v_tint; void vertex() { v_tint = COLOR; }` — never read vertex `COLOR` inside `fragment()`. Target frame budget `p95 < 20ms` on mobile GL Compatibility.

### 2.3 3D Heightfield Metallic Medallions — `art/ui_aaa/icons/*.png` (16 PNGs, `256×256` RGBA8)
*4× supersampled distance-transform heightfield normal-mapped Blinn-Phong relief matching `art/ui_items/item_*.png`. Display crisp at `128px`, `64px`, `44px`, and `32px`.*

| Owner | Filenames (all `256×256` transparent PNG) |
| --- | --- |
| `ui-icon-1` (Combat & Action) | `act_attack.png` (dagger+revolver), `act_dodge.png` (winged dash), `act_counter.png` (buckler+blade), `act_heal.png` (apothecary cross), `act_cover.png` (arch+shield), `act_range.png` (compass crosshair), `act_evac.png` (exit lantern+arrow), `act_spell.png` (Elder Sign astrolabe) |
| `ui-icon-2` (Nav & Archive) | `nav_cases.png` (wax-sealed folder), `nav_save.png` (brass quill+ledger), `nav_gallery.png` (frame+eye), `nav_settings.png` (escapement gear), `nav_bag.png` (detective satchel), `nav_notebook.png` (bound journal), `nav_map.png` (nautical chart), `nav_deduce.png` (lens+red thread pin) |

### 2.4 Existing Approved Materials & Motion Helpers (Reuse Directly)
- **Wax Seals**: `res://art/ui_materials/wax_seal_crimson.png`, `res://art/ui_materials/wax_seal_gold.png`
- **Item Medallions (13)**: `res://art/ui_items/item_{armor,blade,blunt,explosive,lantern,medical,occult,radio,revolver,rifle,shotgun,tool,valuable}.png`
- **Motion & Dial**: `UiMotion` (`scripts/ui/ui_motion.gd`: `attach_press_juice`, `cascade_children`, `animate_modal_in/out`, `slam_stamp`, dust/ember emitter) & `UiProbArc` (`scripts/ui/ui_prob_arc.gd`: `52×52`+ engraved radial brass probability gauge, emerald `>=70%` / antique-gold `45-69%` / crimson `<45%`).
- **Central Factory**: `UiAaaAssets` (`scripts/ui/ui_aaa_assets.gd`) + `UiThemeBuilder` (`scripts/ui/theme_builder.gd`).

---

## 3. Android M3 & Edge-to-Edge Ergonomics (`developer.android.com`)

### 3.1 Coordinate Space, `48dp` Touch Targets & `WindowInsets`
*Logical `720px` width = `2×` `360dp` baseline (`1dp = 2px` logical).*

| Aspect | Window / Physical | Logical Layout (`720` base) | Safe Top (`WindowInsets`) | Eye Stage | One-Hand Thumb Arc |
| --- | --- | --- | --- | --- | --- |
| 9:16 Standard | `1080×1920` (1.5×) | `720×1280` | `>= 24dp` (`48px`) + dynamic | `112..800` | `800..1240` |
| 9:20 Tall | `1080×2400` (2× `540×1200`) | `720×1600` (expanded) | `>= 24dp` (`48px`) + dynamic | `128..1040` | `1040..1560` |

- **Strict `48dp` Touch Target Rule**: Primary / Choice / Combat / Action buttons **`80–96px` logical (`40–48dp`)** height; icon visuals **`48px` (`24dp`)** inside **`>= 64–72px` (`32–36dp`)** circular hit targets with zero cramped collisions! (`48px` is only the legacy `release_ui.gd` floor.)
- **Android 15 Edge-to-Edge `WindowInsets` (`DisplayServer.get_display_safe_area()`)**:
  - **Outer horizontal margins**: **`32px` (`16dp`)** target (`24px` / `12dp` min) so edge buttons NEVER collide with Android back-swipe gestures.
  - **Bottom safe inset**: pad ALL bottom sheets, Title CTAs, Dialogue Docks, Combat Decks, & Modal footers by **`>= 40px` (`20dp`) + dynamic `safe_area` bottom inset** (when non-zero on Android) — zero controls under the gesture nav bar.
  - **Top safe inset**: clear notch/status bar via dynamic `safe_area` top inset on HUD & top-right Title icon bezels.
- **Spatial Grid**: Snap ALL gaps, paddings, and card spacing to **`8px` (`4dp`) / `16px` (`8dp`) / `24px` (`12dp`) / `32px` (`16dp`)** multiples (`8dp` baseline grid). Modal folios inset `24–32px` horizontally (`<= 672px`), cap height at `86%` with internal scroll — bottom CTAs never clip.
- **Tall-Screen Stretch**: Full-bleed art `PRESET_FULL_RECT`, HUD top `ANCHOR_TOP`, dialogue/choices/CTAs `ANCHOR_BOTTOM` — extra `+320px` on 9:20 tall displays opens vertical room for heroes/CGs, never dead space below buttons.

### 3.2 Per-Screen Spec (All 15 Screens)
1. **Title** (`scripts/ui/title_screen.gd`, `ui-hero-1`): Full-bleed 2K heroine & lantern unobstructed (`0..900` on 9:16, `0..1180` on 9:20). Top-right `title_icon_bezel` cluster (`64–72px` hit target, `48px` `nav_*` glyph) cleared below top `safe_area`. Bottom thumb arc (`>=40px` + bottom inset): dust motes, `title_cta_ribbon` primary CTA (`88–96px` high, `antique_foil` + `UiMotion`), paired asymmetric `title_sub_plaque` buttons (`80px` high). Zero login card.
2. **Case Desk** (`scripts/case_desk.gd`, `ui-hero-2`): Selected case hero framed in `case_folder_cover.png` w/ 2K cover, tilted `wax_seal_crimson.png` (`-6°`), and `stamp_classified.png`. `divider_ornate.png` separator (`16px` gap). Scrollable dossier list w/ `tab_ribbon_active.png` & `UiMotion.cascade_children`. Bottom embark CTA pinned above safe inset (`80–88px`).
3. **HUD** (`scripts/ui/hud.gd`, `ui-hero-3`): Compact top strip (`<=120px` + top `safe_area`) backed by `hud_top_hardware.png` (2 rows max, zero clipping). Left: `GothicPocketWatch` + animated liquid HP/SAN vials. Right: `title_icon_bezel` buttons (`64px` hit target, `48px` icon visual) for `nav_bag`, `nav_notebook`, `nav_settings`.
4. **Dialogue** (`scripts/ui/dialogue_box.gd` + `quick_menu.gd`, `ui-hero-4`): Bottom-anchored `dialogue_ink_dock.png` + `ink_wash_dock.gdshader` (`>=40px` + bottom `safe_area` padding; zero hard top seam). Left-overlapping `speaker_banner_lacquer.png` (`56px` high, `24–26px` Title text). Feather/diamond advance cursor; VO waveform **only** while speaking; 2-line ellipsis quote in choice mode; translucent `quick_menu.gd` strip above dock (hidden during choices).
5. **Choices** (`scripts/ui/choice_list.gd` + `scene_view.gd`, `ui-hero-5`): Bottom-anchored stack above compact quote (never covers eyes). `choice_tarot_plate.png` / `choice_danger_plate.png` w/ `antique_foil` & `UiMotion.cascade_children` (`0.045s` step), **`80–88px` height** (`8px`/`16px` gaps), inline muted skill/time copy (zero pills). Eye-slash `识破谎言` cut-in; `MonsterStage` strictly below Boss HP bar; seamless `CaseMap`/`EvidenceInspector`/`HotspotLayer`/`DeductionBoard`.
6. **Combat** (`scripts/ui/combat_view.gd`, `ui-hero-6`): Full-stage boss theatre. Upper safe zone (below top `safe_area`): liquid Boss HP vial in `boss_bar_ornate.png` (`88–96px`). Lower thumb zone (`>=40px` + bottom `safe_area`): brass bullet chamber dots + 2-column grid (`16px` gap, **`80–96px` tiles**) — `combat_attack_plate.png` (**Attack ONLY**) + `combat_deck_steel.png` (other actions), forged `act_*.png` (`48px` glyph) + `UiProbArc` (`52×52`) + single-line label.
7. **3D Dice** (`scripts/dice_panel.gd`, `ui-hero-7`): Dark sumi scrim + `modal_folio_frame.png` velvet/brass altar (`~620px` tall). Houses 3D tumbling `PolyDiceWidget`, `divider_ornate.png`, and bottom `title_cta_ribbon` / `title_sub_plaque` buttons for `燃运改命` & `孤注一掷` (`80px` high, `>=40px` bottom inset).
8. **Armory** (`scripts/ui/armory_shop.gd`, `ui-panel-1`): `modal_folio_frame.png` w/ single `armory_ledger_bg.png` header, `tab_ribbon_active.png` tabs (incl. Credit Rating `变现`), `divider_ornate.png` rows, forged `item_*.png` (`48–56px`, lantern before explosive), sculpted crimson price CTAs (`$45`, `>=80px` row hit height / `64px` button).
9. **Loadout** (`scripts/loadout_panel.gd`, `ui-panel-2`): Visual top Weapon & Armor sockets in `slot_socket_frame.png` (`128–144px` square, live `item_*.png` + brass caption). Hairline leather-folio inventory list w/ direct quick-equip buttons (`>=64–80px` hit target) & `UiMotion` feedback.
10. **Spellbook** (`scripts/ui/spellbook_modal.gd`, `ui-panel-3`): `modal_folio_frame.png` + `grimoire_folio_bg.png` header, `divider_ornate.png` rules, glowing `act_spell.png` (`48px`), antique-gold `MP` / violet `SAN` ink seals, crimson `施放` button (`>=64–80px`).
11. **Case Notebook** (`scripts/ui/objective_drawer.gd`, `ui-panel-4`): 4-tab folio (`破案目标` | `撤离路线` | `推理板` | `案发舆图`) in `modal_folio_frame.png` + `tab_ribbon_active.png` (`>=56–64px` tab height). `nav_notebook` / `nav_deduce` / `nav_map` icons, UV `证物透视` CTA, ink checks, evac seal, bottom close button cleared above safe inset.
12. **Workshop** (`scripts/investigator_workshop.gd`, `ui-panel-5`): 3-step wizard (`1. 职业` | `2. 属性技能` | `3. 信用配装`) in `modal_folio_frame.png`, `stamp_classified.png` header, `tab_ribbon_active.png` stepper, brass attribute bars, occupation plaques (`>=18–20px` labels), sticky bottom Prev/Next bar (`80px` high, `>=40px` bottom inset).
13. **Character Sheet & Growth** (`scripts/character_panel.gd` + `growth_screen.gd`, `ui-panel-6`): Sheet shows portrait emblem, `stamp_classified.png`, `divider_ornate.png`, brass/emerald/violet stat bars. Growth reveals post-case `1d100` breakthroughs via `wax_seal_gold.png` + `UiMotion.slam_stamp`.
14. **Gallery** (`scripts/ui/gallery.gd`, `ui-panel-7`): 4 `tab_ribbon_active.png` tabs (`剧照` | `图鉴` | `档案` | `留声机`): 10 `cg_v5_*` 16:9 thumbnails + fullscreen viewer, 18-monster codex, Veteran Hall, and 21-track Phonograph Jukebox w/ live 8-bar `AudioDirector.get_music_energy()` spectrum.
15. **System Modals & Nav** (`pause_menu`, `save_load_screen`, `backlog`, `rules_reference`, `briefing_card`, `nav_bar`, `ui-panel-8`): `modal_folio_frame.png` + `corner_filigree.png` + `divider_ornate.png`, `stamp_classified.png` & `wax_seal_crimson.png` on Briefing Card & Save Slots, `80px` primary pause/save/confirm buttons, `nav_bar.gd` touch targets `>=64–72px` padded above bottom `safe_area`.

---

## 4. Integration Checklist (For `ui-theme-core`, Screens & Critics)
- Import gate: run `Godot --headless --editor --import --quit` after all `art/ui_aaa/**/*.png` land so `ResourceLoader` loads every texture cleanly.
- `UiAaaAssets` exposes `plate_stylebox(key)`, `medallion(name)`, `ornament(name)`, `apply_foil(ctrl)`, `apply_ink_dock(ctrl)`, `apply_modal_bloom(ctrl)` — zero duplicated paths in screen scripts.
- Safe-area helper: expose `UiThemeBuilder.safe_insets()` wrapping `DisplayServer.get_display_safe_area()` (`>=24dp` top / `>=20dp` (`40px`) bottom floor, `32px` side margin).
- Preserve **all** existing button texts, node names, and test selectors asserted by `tests/release_ui.gd`.
- Final sign-off requires `--check-only EXIT=0`, `tests/release_ui.gd -- --portrait` & `--tall` (`0` lambda errors, `PASS=true`), and M3/edge-to-edge visual audit at `1080×1920` and `1080×2400`.
