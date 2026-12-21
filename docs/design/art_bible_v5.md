# Tide Archive v5.0 — Flagship Art Bible, Rendering Architecture & Audiovisual Fusion Blueprint

> **Document Owner**: `art-visionary` (Creative Director & Godot 4.7 Rendering Architect)  
> **Target Branch**: `v5-dark-gothic` | **Engine**: Godot 4.7.2 (`GL Compatibility`, Mobile `720×1280` 60 FPS, `perf_ui p95 < 25 ms`)  
> **Binding Authority For**: `@art-master` · `@live2d-tech` · `@ui-galgame` · `@audio-voice` · `@qa-verifier`

---

## 0. Executive Manifesto — The v5.1 Pure 2D Anime / VTuber Aesthetic Architecture

> **v5.1 MANDATORY STYLE LOCK (Per User Direct Visual Audit #73)**:
> - **Human Characters (`cast_*`, `npc_*` — all 38 sprites) & Title Key Visual (`ui_title_bg`)**: **100% PURE JAPANESE 2D ANIME / VTUBER SUBCULTURE ILLUSTRATION** directly matching the user's 8 uploaded reference plates (`media_1797778833888_424c240d.jpg`..`media_1797778846246_8e181fcd.jpg`). **STRICTLY BANNED on human characters**: `"Caravaggio"`, `"oil painting"`, `"semi-impasto"`, `"western comic hatching"`, sculpted realistic noses/lips, heavy wrinkles, or painted backgrounds!
> - **Gothic Scene Backgrounds (`rf_*`, `bg2_*`, `ui_pause_bg`), UI Frames (`ui_v5_*`), and Mythos Monsters (`mon_*`, `npc_bg_ghoul_king`)**: KEEP rich atmospheric Japanese dark-gothic anime film brushwork & dramatic chiaroscuro lighting so razor-sharp 2D anime VTuber standing sprites pop off the atmospheric gothic stage with iconic *Mahoutsukai no Yoru / Reverse: 1999 / Arknights / Nijisanji* contrast!

### Dual-Register Contrast Formula (Why Pure 2D Anime Sprites + Moody Gothic Stages = 1+1>10,000)
1. **Standing Characters (`cast_*`, `npc_*`) — Pure Japanese 2D Anime / VTuber Cel-Shaded Portraiture**:
   - Crisp ultra-clean thin dark ink lineart (`0.6–1.3px`, zero gritty cross-hatching or impasto texture on skin).
   - Smooth flat/soft cel-shaded porcelain anime skin (`#f2e6df` -> soft cool-lavender cel shadow `#cbbcc2`) with delicate dusty-rose blush beneath the eyes & cheeks.
   - **Minimalist 2D Anime Facial Geometry**: tiny anime dot/shadow-tick nose (ZERO realistic sculpted nose bridge/nostrils), subtle delicate anime mouth, **large wide-set half-lidded translucent jewel anime eyes** with thick crisp dark upper eyelashes, subtle crimson outer-corner liner, glossy iris gradient + crisp specular catchlight.
   - **Sleek Layered Anime Hair & Dark-Gothic Subculture / Neo-Victorian Fashion**: crisp cel-shaded hair clumps with sharp ribbon highlights; even male & older characters remain strictly **pure Japanese 2D anime bishounen / ikemen / anime-elder design** (clean sharp anime jaw, crisp cel shading — think *Bungo Stray Dogs / Persona / Arknights / Nijisanji*, NEVER western realistic comic!).
   - **Pure Solid `#FFFFFF` White Background & Live2D Standing Pose**: Every standing character sprite is rendered **front-facing or slight 3/4 thigh-up Live2D VTuber standing pose on a PURE SOLID `#FFFFFF` WHITE BACKGROUND** with clean white margin around head/shoulders/hair so `rembg` (`isnet-anime`) + edge color decontamination writes a **100% hair-strand-accurate transparent alpha cutout** into `art/maps/<id>_dn.png` `.a` (zero white halo, zero oval bubble!).
2. **Environments & Mythos Monsters (`rf_*`, `bg2_*`, `mon_*`) — Moody Atmospheric Dark-Gothic Stage**:
   - Low-key chiaroscuro value structure (`55% velvet obsidian : 30% cool-ash midtone : 15% luminous lantern/crimson/verdigris focal accents`) so bright porcelain 2D anime characters and translucent smoked-glass UI read with effortless luxury.
3. **True VTuber-Grade Per-Character Live2D Rigging (`rig_anchors.json` + 4-Pass GL Compatibility Pipeline)**:
   - OpenCV/CV-detected per-character facial anchors (`left_eye`, `right_eye`, `mouth`, `head_center`, `neck_y`, `shoulder_y`) drive **true upper-eyelid anime blink sweep**, **live anime iris/gaze tracking**, **real voice-synced anime mouth aperture lip-sync**, **head tilt pivoted at `neck_y`**, **hair-strand pendulum spring physics**, and **tall 70%-height Galgame standing-sprite framing** cleanly behind the translucent bottom dialogue box!

---

## 1. Visual Forensics & Academy Color Theory

### 1.1 Extraction from the 9 Reference Plates
Every illustration produced by `@art-master` MUST lock to these exact formal traits observed across the 9 reference plates:

| Visual Dimension | Reference Plate Signature | Adaptation Rule for Tide Archive v5.0 (CoC 7e Dark Gothic) |
|---|---|---|
| **Ink Linework** | Fine `0.6px–1.8px` warm obsidian/dark-sepia ink (`#141013`–`#21191d`), NEVER dead digital `#000000` | Surgical crispness on lashes, irises, fingers, collar ruffles, leather buckles, silver chains; dissolve linework into semi-impasto strokes on walls, drapery, and mist. |
| **Eye Emotion** | Low-lidded, hooded sanpaku/cool gaze; thick dark upper lash tapering into crimson outer-corner liner (`#8c242b`); dusty-rose lower-lid/cheek glaze (`#c98482`); luminous desaturated irises (absinthe-olive `#a9b478`, garnet `#b53b44`, pale amber `#c8a86b`, steel-silver `#8ea1ad`, heterochromia) with dark limbal ring + single bottom-crescent catchlight | **BANNED**: generic big-eyed moe sparkles, lifeless dead-center stares, muddy Western realistic eyes. Every investigator and NPC must carry psychological weight (fatigue, suspicion, obsession, quiet menace). |
| **Skin & Porcelain Chiaroscuro** | Cool alabaster/porcelain skin (`#dfd0c6`) stepping cleanly into lavender-ash halftones (`#9a8b8e`) and warm umber occlusion crevices (`#5c4749`) | Preserve distinct color-temperature shifts across shadow terminators — NEVER shade skin by sliding brightness down into grey/brown mud. |
| **Material Specularity** | Stark juxtaposition of matte charcoal fabric vs. high-gloss black leather (sharp cool-white specular ribbons) vs. cold brushed silver chains/rivets vs. oxidized antique brass | Translate gothic-subculture layering into **1920s–Neo-Gothic Occult Investigator** attire: tailored charcoal trench coats, silver-buckled harness straps, high-collared Victorian blouses, chained round spectacles, crimson cravats, oiled leather sea-coats, occult vestments. |
| **Spatial Framing** | Classical boiserie wall paneling, burgundy velvet drapes, mahogany bookcases, baroque framed paintings, amber glass decanters, emerald rugs, twilight blue-violet windows | Keep backgrounds narratively dense yet value-grouped 25%–35% darker/cooler behind the character's head so silhouettes read instantaneously at mobile scale. |
| **Strict Cleanliness** | Reference plates carry editorial posters/text | **ABSOLUTE ZERO TEXT RULE**: Strictly NO letters, NO words, NO numbers, NO band logos, NO watermarks, NO signatures anywhere in generated art. |

### 1.2 Master Value Structure (Chiaroscuro Ratio)
- **Key-to-Fill Ratio**: `4:1` (parlor/investigation scenes) to `8:1` (crypts, rituals, monster reveals).
- **Histogram Discipline**:
  - **55% Dark Mass (`L = 4%–26%`)**: Velvet obsidian, plum-charcoal, deep forest slate, wet basalt. Never clip large regions to flat RGB `(0,0,0)` — preserve micro-hue shifts (`#070609` to `#17131c`).
  - **30% Desaturated Midtones (`L = 32%–58%`)**: Weathered parchment-grey boiserie, oxidized verdigris, storm-slate mist, walnut wood. Saturation kept `<= 28%` so accents detonate cleanly.
  - **15% Focal Luminance & Jewel Accents (`L = 68%–94%`)**: Porcelain faces, silver hardware glints, gaslamp amber halos, arterial crimson slashes, arcane sigil cores.

### 1.3 Master Color Palette Tokens (`UiThemeBuilder` & Shaders)

| Token Name | Hex | Linear / Purpose |
|---|---|---|
| `VOID_OBSIDIAN` | `#070609` | Primary canvas ground, velvet shadow anchor |
| `SMOKED_GLASS` | `#0c0a10dc` | Translucent dialogue dock, floating cards, HUD ribbon |
| `PLUM_SHADOW` | `#16111a` | Elevated dark surfaces, inactive chip fill |
| `OXBLOOD_LACQUER` | `#3d1119` | Primary CTA fill, crisis banner base |
| `CRIMSON_GARNET` | `#9e242f` | Core gothic brand accent, HP critical, danger rim |
| `VERMILION_FLARE` | `#cf3442` | Active indicator bar, SAN hit spike, eclipse corona |
| `PORCELAIN_IVORY` | `#ede5d8` | Primary body copy (WCAG AAA contrast on `SMOKED_GLASS`) |
| `ASH_SILVER` | `#ada49a` | Secondary labels, timestamps, metadata |
| `COLD_SILVER` | `#8f97a3` | 1px gothic hairline dividers, specular rim highlights |
| `ANTIQUE_BRASS` | `#c29e62` | Key icon strokes, clue tags, corner filigree |
| `ILLUMINATED_GOLD` | `#e5c687` | Hover/focus highlight, Elder Sign glow, skill growth flash |
| `TARNISHED_BRONZE` | `#57462f` | Subtle recessed borders, scrollbar grabber |
| `ABYSSAL_VERDIGRIS` | `#2d6b69` | Innsmouth mood, MP bar, field-ward tint |
| `PHOSPHOR_TEAL` | `#5cc0b6` | Bioluminescent reef light, heal/trust highlights |
| `SAN_AMETHYST` | `#7d5296` | SAN bar, psychic distortion tint |
| `CARCOSA_OCHRE` | `#c89a3c` | Yellow Sign / Black Goat cult accents |
| `TINDALOS_VIOLET` | `#5e67c2` | Non-Euclidean angle smoke, astral perception spells |

### 1.4 Per-Case Color Scripts
- **Title / Archive Hub**: Obsidian `#070609` + Moonlight Cold Silver `#96a8ba` + Gaslamp Brass `#d9a452` + Crimson Twilight Fracture `#a82632`.
- **`reef_oath` (《暗礁之下·深潜者之誓》)**: Wet Basalt Slate `#0b1114` + Abyssal Verdigris `#2d6b69` + Phosphor Algae `#5cc0b6` + Tarnished Gold `#b89548` + Crimson Beacon `#b82935`.
- **`black_goat_sanatorium` (《黑山羊之院·黄衣残卷》)**: Alpine Frost Obsidian `#09090e` + Bone-Ash Boiserie `#888278` + Oxblood Velvet `#4d141d` + Carcosa Sickly Ochre `#c89a3c` + Tindalos Blue-Violet `#5e67c2`.
- **Legacy 8 Cases**: Unified under the same obsidian chiaroscuro post-grade (`filmic_post.gdshader`) with mood presets (`noir_mist`, `lantern_occult`, `abyssal_tide`, `carcosa_ochre`, `crimson_crisis`).

---

## 2. Custom Godot 4.7 GL Compatibility 4-Pass Rendering Pipeline Blueprint

> **Owner**: `@live2d-tech` (shaders + `Live2DRig` + `SpriteStage` + `UiTransition` + `SceneAtmosphere` + `FxLayer`)  
> **Integrator**: `@ui-galgame` (binds `_audio`, wires mood/pointer focus in `SceneView` / `TitleScreen` / `main.gd`)  
> **Hard Performance Budget**: Android `720×1280` GL Compatibility `p95 < 25.0 ms` (target `<= 16.6 ms` at 60 FPS), **0 NaN pixels**, **<= 60 active particles total**, **0 GPU cost when idle (`visible = false`)**.

### 2.1 Layer & Render Order Architecture

```
CanvasLayer 0 (Main Scene Tree)
 ├── Pass 1: _art_rect / _bg_rect [art/scene_parallax_25d.gdshader]
 ├── Pass 3a: SceneAtmosphere [art/volumetric_fog.gdshader] + RainGlass [art/rain_glass.gdshader]
 ├── Vignette Scrim & UiTransition [art/transition_ink.gdshader] (mode 0: ink bleed / mode 1: crimson eclipse)
 ├── Pass 2: SpriteStage -> up to 2x Live2DRig + MonsterSlot [art/live2d_portrait.gdshader]
 └── Galgame UI Column (HUD, Action Strip, Choices, Combat, DialogueBox)
CanvasLayer 20 (FxLayer)
 ├── SanityWarp [art/sanity_warp.gdshader] (only visible when SAN < 40% & tier == high)
 ├── Pass 3b: WeatherParticles (<= 36) + SpellCastFX [art/spell_cast_fx.gdshader] + SpellBurst (<= 24)
 ├── Pass 4: FilmicPost [art/filmic_post.gdshader] (ACES + selective halation + edge CA + vignette + grain)
 ├── LowHpVignette & ScreenFlash
 └── ToastAnchor & ChapterTitleCard (rendered crisp ABOVE FilmicPost!)
```

> **Crucial Architectural Rule**: Putting `FilmicPost` inside `FxLayer` (below Toasts/TitleCard, with `CA = 0` in the center 65% and selective bloom gated at `luma > 0.78`) guarantees CJK dialogue typography stays razor-sharp while unifying artwork, Live2D portraits, fog, and spell FX into a single silver-screen color space — AND replaces legacy `grain.gdshader` to avoid duplicate full-screen overdraw!

### 2.2 Pass 1 — 2.5D Depth-Heuristic Parallax Backdrop (`art/scene_parallax_25d.gdshader`)

Works on **any single-layer `768×512` scene or `720×1280` title backdrop** without an external depth map:
- **Uniforms**:
  - `uniform vec2 pointer_offset = vec2(0.0);` (normalized `[-1, 1]`, damped spring in GDScript)
  - `uniform vec2 drift_offset = vec2(0.0);` (slow sinusoidal Ken Burns drift)
  - `uniform float parallax_strength : hint_range(0.0, 0.05) = 0.022;`
  - `uniform float overscan : hint_range(0.0, 0.12) = 0.06;`
  - `uniform float music_bass : hint_range(0.0, 1.0) = 0.0;`
  - `uniform vec4 haze_color : source_color = vec4(0.09, 0.13, 0.16, 1.0);`
  - `uniform float haze_strength : hint_range(0.0, 0.35) = 0.08;`
  - `uniform int quality_tier = 2;` (`0=low, 1=medium, 2=high`)
- **Depth-Heuristic Math**:
  ```glsl
  vec2 base_uv = (UV - vec2(0.5)) * (1.0 - overscan - music_bass * 0.008) + vec2(0.5);
  // Analytic structural depth: lower foreground + peripheral room framing are closer (1.0), upper center horizon is far (0.0)
  float y_depth = smoothstep(0.16, 0.92, UV.y);
  float edge_depth = smoothstep(0.24, 0.78, length((UV - vec2(0.5, 0.40)) * vec2(1.15, 0.85)));
  float depth = clamp(mix(y_depth, edge_depth, 0.42), 0.0, 1.0);
  if (quality_tier >= 2) {
      vec3 probe = texture(TEXTURE, clamp(base_uv, vec2(0.002), vec2(0.998))).rgb;
      float luma = dot(probe, vec3(0.299, 0.587, 0.114));
      depth = clamp(depth + (1.0 - luma) * 0.22 - 0.08, 0.0, 1.0);
  }
  vec2 shift = (pointer_offset + drift_offset) * mix(0.22, 1.0, depth) * parallax_strength;
  vec2 sample_uv = clamp(base_uv + shift, vec2(0.001), vec2(0.999));
  vec4 col = texture(TEXTURE, sample_uv);
  // Atmospheric depth separation: far plane cools slightly into mood haze
  float far_mask = (1.0 - depth) * haze_strength * (1.0 + music_bass * 0.35);
  col.rgb = mix(col.rgb, haze_color.rgb, clamp(far_mask, 0.0, 0.35));
  COLOR = col * COLOR;
  ```
- **Performance**: `high` = 2 texture fetches; `medium` = 1 fetch; `low` = shader bypassed (`material = null` or `parallax_strength = 0.0`).

### 2.3 Pass 2 — Pristine Continuous-Mesh `Skeleton2D` + `Polygon2D` Live2D Engine (`scripts/ui/live2d_puppet.gd` + `art/puppets/<id>_atlas.png` + `_puppet.json`)

> **v5.3 ARCHITECTURE PIVOT (#121 — ZERO Face Destruction, 100% Museum-Grade Original Anime Art!)**: Destructive OpenCV heuristic face-chopping & Telea inpainting of flat 2D anime portraits is **permanently banned** — it smeared delicate lineart and risked uncanny eye/mouth misplacement. All Pure 2D Anime VTuber standing sprites now run on a **Pristine Continuous-Mesh `Skeleton2D` / `Bone2D` + Dense `Polygon2D` Deformable Mesh (`400–550` smooth triangles)** natively in Godot 4.7.2 (`GL Compatibility`, 60 FPS Android), preserving **100.0% of the artist's untouched razor-sharp face, eyes, glasses, hands, and costume lineart**!

#### A. Continuous-Mesh Layer & Skinning Architecture (`tools/build_live2d_puppet.py`)
- **Single Untouched Cutout (`00_body_pristine`)**: Full-resolution `isnet-anime` foreground RGBA matte with pure-interior (`alpha >= 0.92`) color decontamination + flat obsidian padding (`edge_p95L < 0.50`, ZERO white hair halo, ZERO shoulder tufts, ZERO neck holes, ZERO elbow grey bands).
- **Smooth Gaussian/Harmonic Skinning (`400–550` Triangles)**: Hierarchical `Skeleton2D` / `Bone2D` chain (`Root -> Hip -> Spine -> Chest -> [ArmL_U -> ArmL_L, ArmR_U -> ArmR_L, Neck -> Head -> [HairTop, HairSideL, HairSideR]]`). Face core maintains strict rigid-ish head-bone cohesion so eyes, glasses, nose, and mouth NEVER shear or smear!
- **Optional Artist-Drawn Diff Overlays ONLY**: `blink_overlay` / `mouth_overlay` hooks are supported strictly if **real artist-drawn expression/blink/mouth diff PNGs** exist — **NEVER** synthesized OpenCV red mouth ovals or shader eyelid smears!

#### B. Commercial VN Motion & Expression Restraint (*Mahoutsukai no Yoru / Arknights / Reverse: 1999*)
- Silky multi-frequency chest/shoulder breathing heave (`ParamBreath`), subtle graceful head tilt & nod pivoted at `neck_y` tracking pointer/touch (`ParamAngleX/Y/Z`), continuous soft hair-tip & coat-hem secondary spring sway (`ParamHairSide/Back`), natural VO-synced conversational cadence bounce (`AudioDirector.get_vo_amplitude()`), and dignified mood/expression chiaroscuro rim lighting + gentle cheek blush/brow shade overlays — **zero uncanny artifacts**!

#### C. 6 Expression States Matrix (`set_expression(char_id, expr)`)

| Expression | `eye_glow` | `rim_tint` | `posture_y` | `tremor` | `sat_shift` | `contrast` | Emotional Read |
|---|---|---|---|---|---|---|---|
| `neutral` | `0.00` | Scene Mood | `0.00` | `0.000` | `1.00` | `1.00` | Cool composed gothic stillness |
| `tense` | `0.10` | `#c87c42` (Amber) | `-0.006` | `0.001` | `0.94` | `1.08` | Guarded alertness, tightened chiaroscuro |
| `shock` | `0.28` | `#d8e4f0` (Cold Flash) | `-0.016` | `0.005` | `0.85` | `1.16` | Sudden recoil + hair spring impulse (`1.2`) |
| `smirk` | `0.16` | `#d4a259` (Warm Brass) | `+0.005` | `0.000` | `1.06` | `1.06` | Slight tilt `+0.22`, confident/sly allure |
| `mad` | `0.42` | `#c92838` (Arterial) | `-0.010` | `0.008` | `0.78` | `1.24` | SAN collapse, micro RGB split (`0.004`), violet-crimson rim |
| `whisper` | `0.05` | `#697b9e` (Moon Slate) | `+0.010` | `0.000` | `0.88` | `1.05` | Intimate lean-in (`scale 1.03`), hushed dim rim |

### 2.4 Pass 3 — Volumetric Atmosphere, Arcane Spell Sigils & Transitions

1. **`art/volumetric_fog.gdshader`** (`SceneAtmosphere` overlay, `blend_add` or premultiplied alpha):
   - Renders 2-octave smooth value-noise mist drifting across angled cathedral/lighthouse light shafts (`shaft_angle ≈ 0.36 rad`).
   - Uniforms: `fog_color`, `shaft_color`, `density` (`0.0–0.45`), `shaft_intensity` (`0.0–0.38`), `music_bass`, `music_high`, `drift_speed`.
   - Zero-cost idle gate: `visible = false` whenever `density <= 0.001` or `fx_tier == "low"`.
2. **`art/spell_cast_fx.gdshader`** (`FxLayer.play_spell_fx(spell_id: String, color: Color)`):
   - Pure analytic SDF (0 texture reads!) rendering:
     - Rotating outer arcane bezel ring with 24 dashed glyph ticks,
     - Inner geometric star (`5`-point Elder Sign for `elder_sign`/`banish`/`arcane_purge`, `6`-point ward hexagram for `flesh_ward`/`mind_shield`/`staunch_rite`, `8`-point offensive star for `shrivelling`/`radiant_bolt`/`fire_grip`/`soul_shock`),
     - Expanding radial shockwave crest (`progress: 0.0 -> 1.0`, `dur = 0.85s`) with bright additive white-gold core tinted by `spell_color`.
   - Paired with a transient burst of `<= 22` `CPUParticles2D` sparks; global particle cap `weather.amount + spell_burst.amount <= 60` strictly enforced!
3. **`art/transition_ink.gdshader`** (`UiTransition`):
   - Add `uniform int mode = 0;` (`0` = Sumi-Ink Paper Bleed with `#c29e62` thin burning-parchment leading edge; `1` = Crimson Eclipse Radial Iris Wipe with `#cf3442` glowing vermilion corona for combat/horror/chapter shifts).

### 2.5 Pass 4 — Cinema Filmic Post-Processing (`art/filmic_post.gdshader`)

Single unified post-process pass hosted inside `FxLayer` (`ColorRect` full-rect, `hint_screen_texture`):
- **Uniforms**:
  - `uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;`
  - `uniform int quality_tier = 2;` (`0=disabled/hidden, 1=medium, 2=high`)
  - `uniform float exposure : hint_range(0.75, 1.35) = 1.04;`
  - `uniform float tonemap_mix : hint_range(0.0, 1.0) = 0.52;`
  - `uniform float bloom_threshold : hint_range(0.40, 0.95) = 0.78;`
  - `uniform float bloom_intensity : hint_range(0.0, 0.65) = 0.22;`
  - `uniform vec3 halation_tint = vec3(1.0, 0.78, 0.64);`
  - `uniform float ca_strength : hint_range(0.0, 0.025) = 0.0012;`
  - `uniform float vignette_strength : hint_range(0.0, 0.85) = 0.34;`
  - `uniform vec3 vignette_color = vec3(0.025, 0.020, 0.035);`
  - `uniform float grain_strength : hint_range(0.0, 0.08) = 0.022;`
  - `uniform float music_bass : hint_range(0.0, 1.0) = 0.0;`
  - `uniform float music_pulse : hint_range(0.0, 1.0) = 0.0;`
  - `uniform float crisis_pulse : hint_range(0.0, 1.0) = 0.0;`
- **Reference Fragment Core (GL Compatibility Safe, Max 6 Taps on High / 1 Tap on Medium)**:
  ```glsl
  vec3 aces_filmic(vec3 x) {
      return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
  }
  void fragment() {
      vec2 uv = SCREEN_UV;
      vec2 centered = uv - vec2(0.5);
      float dist = length(centered * vec2(1.0, 0.88));
      vec3 base_col = texture(screen_tex, uv).rgb;
      vec3 col = base_col;

      if (quality_tier >= 2) {
          // 1. Edge-only radial chromatic aberration (ZERO blur on center dialogue/faces!)
          float ca_amt = (ca_strength + crisis_pulse * 0.007) * pow(clamp(dist * 1.45, 0.0, 1.0), 2.2);
          if (ca_amt > 0.00025) {
              vec2 dir = dist > 0.0001 ? normalize(centered) : vec2(1.0, 0.0);
              col.r = texture(screen_tex, clamp(uv + dir * ca_amt, vec2(0.001), vec2(0.999))).r;
              col.b = texture(screen_tex, clamp(uv - dir * ca_amt, vec2(0.001), vec2(0.999))).b;
          }
          // 2. 4-tap diagonal selective bloom + Kodak warm halation (luma > bloom_threshold ONLY)
          vec2 off = SCREEN_PIXEL_SIZE * 3.5;
          vec3 s1 = texture(screen_tex, clamp(uv + vec2( off.x,  off.y), vec2(0.001), vec2(0.999))).rgb;
          vec3 s2 = texture(screen_tex, clamp(uv + vec2(-off.x,  off.y), vec2(0.001), vec2(0.999))).rgb;
          vec3 s3 = texture(screen_tex, clamp(uv + vec2( off.x, -off.y), vec2(0.001), vec2(0.999))).rgb;
          vec3 s4 = texture(screen_tex, clamp(uv + vec2(-off.x, -off.y), vec2(0.001), vec2(0.999))).rgb;
          vec3 blur = (s1 + s2 + s3 + s4) * 0.25;
          float bluma = dot(blur, vec3(0.299, 0.587, 0.114));
          float knee = smoothstep(bloom_threshold, bloom_threshold + 0.22, bluma);
          col += blur * knee * halation_tint * (bloom_intensity + music_bass * 0.10 + music_pulse * 0.14);
      }

      // 3. Partial ACES Filmic Tone Mapping (velvet blacks + sculpted highlights, legible UI whites)
      vec3 mapped = aces_filmic(col * exposure);
      col = mix(col, mapped, tonemap_mix);

      // 4. Optical Vignette breathing with bass & crimson crisis
      float vig = smoothstep(0.32, 0.84, dist) * clamp(vignette_strength + music_bass * 0.07 + crisis_pulse * 0.24, 0.0, 0.82);
      vec3 vcol = mix(vignette_color, vec3(0.30, 0.03, 0.05), clamp(crisis_pulse, 0.0, 1.0));
      col = mix(col, vcol, vig);

      // 5. 35mm Silver-Halide Film Grain (14 fps stepped cinema cadence)
      float frame = mod(floor(TIME * 14.0), 120.0);
      vec3 p3 = fract(vec3((floor(FRAGCOORD.xy) + vec2(frame * 17.3, frame * 9.7)).xyx) * 0.1031);
      p3 += dot(p3, p3.yzx + 33.33);
      float g = fract((p3.x + p3.y) * p3.z) - 0.5;
      col += vec3(g * grain_strength * (0.75 + 0.25 * dist));

      COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
  }
  ```

---

## 3. 1+1>10,000 Audiovisual Synergy Matrix

> **Contract**: `@audio-voice` exposes `get_music_energy() -> {"bass", "mid", "high", "pulse"}` and `get_vo_amplitude() -> float` (both `0.0–1.0` smoothed, headless-safe returning zeros). `@live2d-tech` exposes `fx.bind_audio(audio)` / `sprite_stage.bind_audio(audio)` / `fx.trigger_impact(...)`. `@ui-galgame` binds `_audio` at setup and drives nameplate & title reactivity.

| Audio Signal / Event | Visual / Rendering Target | Exact Mapping & Timing | Aesthetic Payoff |
|---|---|---|---|
| `music.bass` (`20–160 Hz`) | `volumetric_fog.gdshader` + `filmic_post.gdshader` + `live2d_portrait.gdshader` + `title_screen.gd` | Fog shaft gain `+bass*0.45`; vignette breath `+bass*0.07`; portrait rim `+bass*0.28`; backdrop micro-zoom `+bass*0.008`; title crimson rule glow `+bass*0.35` | The entire cathedral/harbor breathes organically with cello drones & abyssal sub-bass |
| `music.mid` (`160–1800 Hz`) | `scene_parallax_25d.gdshader` + active choice card edge | Drift speed `1.0 + mid*0.25`; subtle brass border shimmer on primary CTA | Subtle hypnotic tension during investigative scoring |
| `music.high` (`1.8–8 kHz`) | `volumetric_fog` dust shimmer + `rain_glass` specular | High-frequency glint boost `+high*0.30` | Raindrops & floating candle-dust sparkle on harpsichord/piano notes |
| `music.pulse` (beat onset) | `filmic_post` halation + `live2d_rig` micro-impulse | Halation `+pulse*0.14`; combat/crisis hair spring `+pulse*0.08` | Percussive stabs physically ripple through light and hair |
| `vo_amplitude` (`0..1`) | `live2d_rig` + `dialogue_box` nameplate | Lip-sync mouth aperture (`attack 45ms / release 90ms`), micro chin-nod `+vo*0.0038`, speaker rim glow `+vo*0.35`, live 3-bar gothic waveform icon on nameplate | Spoken dialogue turns portraits into living actors; typewriter fallback cadence keeps silent lines alive |
| **SAN Loss / Mythos Horror** | `FxLayer` + `FilmicPost` + `Live2DRig` | `45ms` visual hit-stop -> CA spike `0.014` (`0.55s` decay) + `crisis_pulse = 0.85` + hair spring shock `±1.4` + `expr="shock"`/`"mad"` + `shake(10, 0.4)` | Visceral cinema trauma without cheap constant screen wobble |
| **Monster Combat Entrance** | `SpriteStage` + `FilmicPost` + `AudioDirector` | `monster_roar` + `UiTransition` crimson-eclipse flicker + portrait slam `scale 1.22 -> 1.00 (0.32s)` + `monster_mode = 1.0` + crimson/verdigris rim surge | Boss creatures tear straight into the viewport |
| **Spell Cast (`cast_spell`)** | `FxLayer.play_spell_fx` + `FilmicPost` + `SpriteStage` | `spell_cast` SFX + music duck + `bloom_threshold` dips `0.78 -> 0.48` for `0.65s` + SDF sigil & spark burst + matching spell rim color bathes characters for `0.9s` | Arcane ritual feels incandescent and sacred-terrible |
| **Psychology Check (`psych`)** | `SpriteStage` + `FilmicPost` + `AudioDirector` | `psych_ping` SFX + subtle portrait close-up (`scale 1.0 -> 1.045`) + cool-silver spotlight vignette; lie reveal flips NPC to `tense`/`smirk` | Tactile interrogation thriller tension |
| **Skill Growth (`+1d10`)** | `growth_screen.gd` + `FilmicPost` | `skill_up` SFX + antique-gold halation flare + crisp serif number surge | Celebratory, dignified museum-grade triumph |

---

## 4. Master Prompt Recipes for `@art-master`

### 4.1 Dual Style Anchors (v5.1 Pure 2D Anime VTuber Sprites vs. Gothic Environments/Monsters)

#### A. Standing Human Character Sprites (`cast_*`, `npc_*` — ALL 38 Sprites) & Title Key Visual (`ui_title_bg`)
> **VTuber / 2D Anime Style Prefix (STRICTLY USE THIS — ZERO `"oil painting"` / `"Caravaggio"` / `"semi-impasto"`!)**:  
> `Pure Japanese 2D anime VTuber Live2D character illustration (Pixiv / Nijisanji / Arknights dark-gothic subculture anime aesthetic), ultra-clean thin crisp black 2D anime lineart, smooth flat/soft cel-shaded pale porcelain anime skin with delicate soft pink-red under-eye blush, tiny minimal anime dot nose (NO realistic painted nose or lips), large wide-set half-lidded translucent jewel anime eyes with thick crisp dark eyelashes and subtle crimson outer eyeliner, sleek glossy cel-shaded layered anime hair, stylish Japanese dark-gothic subculture & gothic-Victorian fashion.`
>
> **Mandatory Standing-Sprite Composition & Background Rule (ALL 38 `cast_*` / `npc_*`)**:  
> `Front-facing or gentle 3/4 thigh-up Live2D VTuber standing character sprite, symmetrical clear head and shoulders centered cleanly inside frame with 12%–16% headroom and full arms/hair clear of left/right borders, isolated cleanly on a PURE SOLID FLAT WHITE (#FFFFFF) BACKGROUND with ZERO room background, ZERO drop shadow, ZERO props behind character.`
>
> **Mandatory Negative Tail**:  
> `Strictly NO oil painting, NO semi-impasto, NO Caravaggio brushwork, NO western comic cross-hatching, NO photorealism, NO 3D CGI, NO realistic sculpted nose or thick painted lips, NO heavy facial wrinkles, NO dark background or room scenery on sprites, NO text, NO letters, NO numbers, NO watermarks, NO signatures, NO deformed hands.`

#### B. Gothic Scene Backgrounds (`rf_*`, `bg2_*`, `ui_pause_bg`) & Mythos Monsters (`mon_*`, `npc_bg_ghoul_king`)
> **Gothic Environment / Monster Style Prefix**:  
> `Flagship Japanese dark-gothic anime film background / Lovecraftian horror engraving illustration, crisp dark ink linework with rich atmospheric chiaroscuro lighting (55% velvet obsidian shadow, 30% desaturated cool-ash midtone, 15% luminous lantern/verdigris/crimson focal accents). Strictly NO text, NO letters, NO watermarks, NO signatures.`

### 4.2 Pure-White Cutout Decontamination & `rig_anchors.json` Pipeline (`@art-master`)
- For all 38 pure-white-background 2D anime sprites:
  1. Run `rembg` (`isnet-anime` model) to generate pixel-accurate foreground alpha `A` (hair strands preserved!).
  2. **Mandatory Edge Color Decontamination**: On semi-transparent boundary pixels (`0.02 < A < 0.96`), replace white-bleed RGB via nearest-opaque-pixel color dilation (`cv2.inpaint` / foreground color bleed before saving the `512×686` sprite JPG or premultiplied dark fill outside `A < 0.05`!) so the dark hair silhouette NEVER shows a 1px chalky white fringe against midnight scenes!
  3. Run `tools/detect_anime_rig_anchors.py` (OpenCV anime face/eye/mouth/neck detector + visual verification overlay) to emit `art/maps/rig_anchors.json` covering all 38 human sprites (`left_eye`, `right_eye`, `eye_radius`, `mouth`, `mouth_radius`, `head_center`, `neck_y`, `shoulder_y`)!

### 4.3 Batch 1 — Key Visuals, UI 9-Patch Frames & 7 SVG Icons

1. **`art/ui_title_bg.jpg` (`720×1280` vertical `9:16` flagship key visual)**:
   - *Composition*: Upper 35% provides dramatic moonlit storm-sky & crimson cloud fracture negative space for the `"潮痕档案"` masthead; middle 35% frames our signature pale dark-gothic anime female investigator (dark layered wolf-cut hair, hooded pale absinthe-gold eyes with crimson outer liner, tailored charcoal gothic trench coat with silver buckles, crimson silk cravat, holding a glowing antique brass storm lantern) standing beside a tall rain-streaked gothic arch window overlooking a storm-tossed black harbor and drowned gothic bell-spire; lower 30% dissolves cleanly into deep velvet obsidian foreground shadows (antique mahogany desk edge, astrolabe silhouette) so menu buttons read with effortless contrast.
2. **`art/ui_pause_bg.jpg` (`720×1280` vertical `9:16`)**:
   - *Composition*: Direct tribute to Reference Plate 6 (`media_1797778841071_7c3d5e8d.jpg`) translated into CoC 7e: quiet candlelit occult parlor at midnight — empty deep oxblood-burgundy tufted leather wingback armchair centered beneath classical dark boiserie paneling and a baroque seascape oil painting; floor-to-ceiling mahogany bookshelves on right; tall twilight lancet window with heavy burgundy velvet curtains on left; extinguished smoking wax taper, antique brass pocket watch, and dark leather dossier on foreground table; worn dark emerald-patterned carpet. Cool moonlight silver meets single dying ember glow.
3. **`art/ui_v5_dialog.png` (9-patch RGBA frame — generate `16:9` / `1024×384` centered on pure solid `#FFFFFF` outer canvas)**:
   - *Prompt*: `Minimalist flagship Japanese dark-gothic visual novel dialogue box UI frame centered on a pure solid flat white (#FFFFFF) background. Sleek wide rectangular obsidian-black translucent plate (#0B0A0F) bordered by razor-thin double hairlines in oxidized brushed silver and antique brass, featuring delicate pointed gothic lancet-arch filigree and tiny crimson garnet accents ONLY at the four outer corners, keeping >= 85% of the interior completely clean solid dark obsidian with zero clutter, zero gradients outside the border, crisp orthographic flat 2D game UI asset, strictly no text, no letters, no shadows on the white exterior.`
   - *9-Patch Spec*: Flood-fill pure white exterior to alpha `0`, keep interior at `88%–92%` alpha obsidian so the scene breathes subtly behind text, tight-crop, measure exact `[patchL, patchT, patchR, patchB, padL, padT, padR, padB]` (target thin margins `<= 48px` on left/right, `<= 36px` top/bottom so text gets maximum room!).
4. **`art/ui_v5_card.png` (9-patch RGBA card frame — generate wide `4:1` / `1024×256` on pure `#FFFFFF` outer canvas)**:
   - *Prompt*: `Sleek dark-gothic Japanese visual novel choice/armory card UI frame centered on a pure solid flat white (#FFFFFF) background. Deep charcoal-obsidian rectangular plate (#100E15) edged by a crisp 1px oxidized silver-brass double hairline border, tiny angular gothic diamond corner brackets and a subtle vertical crimson lacquer accent stripe on the left edge, completely clean flat dark center, crisp 2D orthographic UI asset, strictly no text, no letters, no drop shadow on white exterior.`
5. **7 Gothic SVG Icons (`art/icons/*.svg`)**:
   - Match `art/icons/menu.svg` (`viewBox="0 0 24 24"`, `fill="none"`, `stroke="#c29e62"`, `stroke-width="1.75"`, `stroke-linecap="round"`, `stroke-linejoin="round"`):
     - `shop.svg`: antique apothecary balance scale / gothic satchel clasp
     - `bribe.svg`: stacked tarnished coins with wax-seal diamond glint
     - `spell.svg`: crisp 5-point Elder Star inscribed inside a slender circle
     - `psych.svg`: sharp hooded gothic eye with vertical pupil slit & subtle radiating insight ticks
     - `evac.svg`: compass-rose extraction beacon with upward directional chevron
     - `monster.svg`: stylized abyssal fanged crest / tentacled gothic skull silhouette
     - `growth.svg`: ascending gothic spire arrow flanked by twin diamond stars

### 4.4 Batch 2 — 12 Flagship Mythos Monster Portraits (`art/mon_*.jpg`, `512×686`)
Every monster MUST look like a museum-grade **Japanese dark-gothic engraving + anime horror key-art masterpiece** (think *Berserk* / *Bloodborne* / *Jujutsu Kaisen* dark ink elegance — NEVER cartoonish D&D sprites!):

1. **`mon_deep_one.jpg`**: Towering hunched amphibious Deep One warrior emerging from emerald-black surf into cold moonlight, glistening wet slate-verdigris scales, gill-slits pulsing faintly, unblinking pale gold fish-eyes, webbed talons gripping a barnacle-encrusted harpoon, chiaroscuro sea spray.
2. **`mon_deep_one_priest.jpg`**: Regal ancient Deep One High Priest draped in rotting obsidian-and-verdigris liturgical vestments, wearing a twisted cyclopean antique-gold coral tiara, luminous pale-teal eyes, raising an ornate sea-stone censer dripping abyssal phosphor.
3. **`mon_ghoul.jpg`**: Gaunt canine-snouted subterranean Ghoul crouching atop mossy crypt flagstones, rubbery ash-grey skin stretched over razor ribs, long dark stained claws, glowing hungry amber eyes peeking beneath tangled soot-black hair, warm lantern rim from below.
4. **`mon_byakhee.jpg`**: Skeletal interstellar Byakhee hovering mid-scream in alpine storm clouds, tattered bat-raven iridescent black wings, chitinous thorax, cold silver starlight raking across grotesque insectoid-vulture head, subtle violet cosmic dust.
5. **`mon_migo.jpg`**: Uncanny crustacean-fungoid Mi-Go floating inside a dark underground stone chamber, membranous folded wings, pinkish-grey ridged fungal dome head rippling with muted violet bioluminescent color-pulses, surgical brass-copper claws.
6. **`mon_shoggoth.jpg`**: Colossal surging tide of iridescent pitch-black protoplasmic Shoggoth filling a flooded basalt tunnel, dozens of luminous sickly-emerald and pale-gold eyes and half-formed mouths erupting across glossy tar-like folds, dramatic brass lantern rim cutting the gloom.
7. **`mon_hound.jpg`**: Gaunt hyper-angular Hound of Tindalos manifesting from a razor-sharp 120-degree stone corner amidst freezing blue-violet mist, impossible geometric sinew, hollow burning ice-blue eyes, long barbed translucent tongue, floor chalk-sigil crackling below.
8. **`mon_dark_young.jpg`**: Colossal cathedral-scale Dark Young of Shub-Niggurath rearing in a subterranean black-wood cavern, gnarled tar-black bark hide, writhing rope-like tentacles crowned with dripping green-black maw slits, glistening hooved trunks, scarlet lantern flare illuminating the lower mist.
9. **`mon_colour.jpg`**: Eerie incorporeal Colour Out of Space — a blazing impossible prismatic-magenta and sickly spectral-teal luminous nebula fracturing dry withered trees around a cracked stone well, casting uncanny iridescent rim glow against velvet pitch-black night.
10. **`mon_nightgaunt.jpg`**: Lean obsidian-skinned faceless Nightgaunt perched on a jagged gothic spire, completely smooth blank black face beneath curved inward horns, leathery bat wings arched dramatically against cold silver moonlight, barbed tail curling through mist.
11. **`mon_serpent.jpg`**: Aristocratic humanoid Serpent Person in tarnished antique crimson-and-black occult robes, sinuous emerald-black scales along a slender neck and hooded cobra-like profile, slit molten-gold eyes, clutching a jade-inlaid sacrificial dagger in candlelight.
12. **`mon_king_in_yellow.jpg`**: Tall, faceless sovereign figure of The King in Yellow draped in tattered weathered ochre-gold silk robes (`#c89a3c`) billowing in impossible wind, pale cracked porcelain mask hovering in deep hood shadow, twin eclipsed dark suns burning faintly in the violet haze behind.

### 4.5 Batch 3a & 3b — Direction for New Case Manifests (`rf_*` & `bg2_*`)
- **`case-innsmouth` (`#7`: 15 `rf_*` + 6 `npc_rf_*`)**: Enforce the **Innsmouth Color Script** (`#0b1114` wet basalt + `#2d6b69` verdigris + `#b89548` antique reef-gold + `#b82935` lighthouse crimson). Keep all 6 `npc_rf_*` portraits strictly in the 9-plate Japanese dark-gothic anime style: e.g. `npc_rf_evelyn` channels Plate 1/6 (dark-braided porcelain goth scholar, sharp amber eyes, burgundy velvet capelet); `npc_rf_mira` channels Plate 4/5 (fierce windswept dark hair with silver streak, oiled leather coat, crimson scarf); `npc_rf_silas` has unnervingly wide glassy pale-teal eyes & high stiff collar concealing faint gill-creases.
- **`case-carcosa` (`#8`: 15 `bg2_*` + 6 `npc_bg2_*`)**: Enforce the **Alpine Carcosa Color Script** (`#09090e` storm obsidian + `#888278` classical boiserie + `#4d141d` oxblood + `#c89a3c` Carcosa ochre + `#5e67c2` Tindalos violet). Give `bg2_angled_room` unmistakable **Piranesi non-Euclidean 120°/60° sharp corners**; give `npc_bg2_nurse` Clara Weiss the delicate porcelain scar + heavy-lashed haunted eyes of Reference Plate 2/8; give `npc_bg2_herald` uncanny serene violet-gold eyes behind a lowered cracked porcelain mask.

### 4.6 Batch 4 — Flagship Cast & Core NPC Unified Redraws (`512×686`)
Eliminate ALL legacy photorealistic/western oil mismatches by redrawing priority cast & NPCs into 100% cohesive Japanese dark-gothic anime portraiture:
- **All 8 Investigators (`cast_*`)**: `cast_gu_ye` (lean dark-haired detective, brow scar, charcoal leather trench, steel-grey hooded gaze), `cast_wen_yu` (pale dark-gothic archivist woman, crimson-black knit shawl over dark Victorian blouse, chained silver spectacles, sharp intelligent olive-amber eyes), `cast_lin_chao`, `cast_yu_shan`, `cast_he_zhou`, `cast_lu_mian`, `cast_tao_yan`, `cast_shen_ke` — each given a distinct silhouette, eye color, and dark-gothic wardrobe prop!
- **Flagship Case NPCs**: `npc_bt_*` (6 Bulltown leads elevated from sepia oil to dark-gothic anime neo-western), `npc_bg_*` (6 Beneath Ground leads including `npc_bg_ghoul_king`), and top 6 `thirteenth_bell` NPCs (`npc_lin_xiaoman`, `npc_shen_shouzhong`, `npc_chen_huaian`, `npc_zhou_wanshui`, `npc_lin_shoucheng`, `npc_luo_suqin`).

---

## 5. Editorial Layout, Typography & Motion Specs for `@ui-galgame`

### 5.1 Reclaiming the Stage (`720×1280` Portrait Mobile Grid)
1. **Top HUD Ribbon (`height <= 88px`, `SMOKED_GLASS #0c0a10cc`, bottom hairline `1px #c29e6244`)**:
   - Left: Back icon button (`>= 88×88` touch hit area), compact 2-line Case + Chapter title (`display.otf` `22px` + `interface.otf` `16px` `ASH_SILVER`).
   - Bottom-left/Inline micro-pills: HP (`CRIMSON_GARNET`), SAN (`SAN_AMETHYST`), MP (`ABYSSAL_VERDIGRIS`), LUCK (`ANTIQUE_BRASS`) — sleek pill capsules, NO clunky stacked boxes.
   - Right: Clock badge + **Objective Drawer (`evac`/`shop` badge)** + Menu icon button (`>= 88px` touch targets).
2. **Unobstructed Theater Canvas (Middle `~58%–62%`)**:
   - Live2D portraits stand tall (`height ~56%–64%` of stage), grounded cleanly behind the dialogue lip with NO giant onboarding block sitting on top of their chests (move onboarding tip to a sleek dismissible top toast pill!).
3. **Contextual NPC Action Strip** (visible ONLY when current scene has an active NPC / `shop` / `bribe` / `psychology`):
   - Floats cleanly along the lower-right or immediately above the dialogue box as 1–3 translucent obsidian-glass buttons (`>= 88px` touch target height on portrait!) with `@art-master`'s gothic SVG icons (`shop`, `bribe`, `psych`) + live wallet badge (`$cash`).
4. **Unified Bottom Dialogue Dock (`~26%–28%` viewport height)**:
   - Uses `@art-master`'s slim `art/ui_v5_dialog.png` (fallback: `SMOKED_GLASS #0b0a0ee0` + `1px #8f97a355` + `2px` top antique-brass accent).
   - **Asymmetric Speaker Nameplate**: Sits cleanly atop the left edge (`OXBLOOD_LACQUER #3d1119f2`, `2px` bottom `VERMILION_FLARE` underline, serif `24px` `ILLUMINATED_GOLD`), housing a **live VO 3-bar pulse indicator + replay tap button** whenever a scene has VO.
   - **Body Typography**: `interface.otf`, minimum `26px` (`>= 24px` hard floor everywhere), `PORCELAIN_IVORY #ede5d8`, `line_separation = 8`, subtle dark drop shadow (`#00000099`, offset `1px`) for crystalline readability.
   - **Integrated Slim QuickMenu**: Compact semi-transparent icon/label strip seamlessly flush with the top-right lip of the dialogue dock (no heavy black grid wall!).

### 5.2 Unified Button & Card Hierarchy (Title, Armory, Combat, Evacuation, Growth)
- **NEVER mix brocade-textured buttons and flat buttons on the same panel!**
- **Title Screen (`title_screen.gd`)**:
  - Remove the heavy opaque boxed `menu_panel` wall! Float the masthead (`"潮痕档案"` `76px` `display.otf` with crisp obsidian shadow + pulsing `2px` crimson-gold centerline rule) and sleek translucent smoked-glass action cards (`ui_v5_card.png` / `SMOKED_GLASS`) directly over the breathing 2.5D parallax `ui_title_bg.jpg`! Update count copy to `"选择委托（10 宗）"` and footer to `"Tide Archive v5.0  ·  CoC 7e 暗黑哥特互动调查"`.
- **Armory Free-Pick Shop (`armory_shop.gd`)**: Sticky credit-rating budget header (`信用等级 · 现金余额 · 已购数量`), crisp category tabs (`全部 / 武器 / 护具 / 专精工具`), each card showing `ui_v5_card.png`, clear Chinese purpose, `scene_tag` pill chip (`PHOSPHOR_TEAL`), tier badge (`普通 / 管制 / 黑市`), cost, and one-tap `购入` (`>= 88px`).
- **Objective & Multi-Route Evacuation Drawer (`objective_drawer.gd`)**: Split cleanly into `案件目标` (checkboxes with brass glow when done) + `撤离与收束路线` (helicopter / boat / tunnel / ritual cards displaying unlocked green-teal readiness OR exact missing `scene_tag` / credit / clue chips in crimson-amber + one-tap `执行撤离`).
- **Mythos Monster Combat (`combat_view.gd`)**: Monster `Live2DRig` towers in the upper stage with crimson-eclipse aura; compact combat dock shows Monster HP bar, `抗性/弱点` jewel chips (`抗凡俗` in `SAN_AMETHYST`, `弱火/弱法术` in `ILLUMINATED_GOLD`), `施放法术` button opening the Spellbook tray with MP/SAN preview and triggering `fx_layer.play_spell_fx(spell_id, color)`.
- **Skill Growth Ceremony (`growth_screen.gd`)**: Dignified dark-vellum dossier card rolling `1d100` sequentially per ticked skill (`0.28s` per card reveal), lighting successful improvements with `ILLUMINATED_GOLD` border pulse and `+N` badge!

### 5.3 Motion Language (Restrained Japanese Cinema Physics)
- Modal/Drawer Enter: `0.22s`, `TRANS_EXPO`, `EASE_OUT` (slide `16px` + fade `0 -> 1`).
- Choice Card Stagger: `35ms` per card, `scale 0.97 -> 1.0`.
- Hover/Press Feedback: `0.10s` spring press-scale `0.97` + border tint shift to `ILLUMINATED_GOLD` + `play_ui_sfx`.
- Delta Popups: Animated HP/SAN/MP floating numeric delta indicators (`+0.55s` upward drift & fade) on HUD change.
- Accessibility Compliance: When `motion == false`, ALL tweens snap cleanly to final state; when `fx_quality == "low"`, Pass 1/3/4 shaders disable completely (`visible = false`).

### 5.4 Goldilocks Smartphone Ergonomics & Multi-Aspect Zero-Overlap Matrix (`@ui-galgame` + `@qa-verifier`)
Every single screen MUST feel effortless, uncluttered, and comfortable on real modern phones across **all three portrait aspect classes** (`9:16` `720×1280`, `18:9` `720×1440`, `20:9` `540×1200` / `1080×2400`) plus safe-area notch/gesture insets (`top >= 24px` on Android notch, `bottom >= 18px` gesture inset):

| Control Class | `720×1280` (9:16 Ref) | `540×1200` (20:9 Narrow Tall) | Hard Min / Max Goldilocks Guard |
|---|---|---|---|
| **Primary CTA / Choice Card** | Height `92–112px`, pad `18×12px`, gap `12–16px` | Height `88–104px`, pad `14×10px`, gap `10–14px` | Never `< 88px` (cramped) or `> 132px` (bloated) |
| **Compact QuickBar / Tab Strip** | Height `68–84px`, gap `8–12px` | Height `68–80px`, gap `6–10px` | Single clean row, zero label wrap/clip |
| **HUD Top Ribbon** | Height `80–96px` (`<= 8.5%` viewport H) | Height `78–92px` (`<= 8.5%` viewport H) | Zero collision with top safe-area inset or portrait heads |
| **Body Dialogue Copy** | `26–28px`, `line_separation = 8` | `24–26px`, `line_separation = 6` | Hard floor `>= 24px`, zero ellipsis truncation |
| **Chips / Badges / Sub-labels** | `20–22px`, pad `10×6px` | `18–20px`, pad `8×5px` | Zero sibling bounding-box overlap |
| **Dialogue Dock Height** | `26%–29%` viewport H (`332–370px`) | `25%–28%` viewport H (`300–336px`) | Middle theater stage MUST preserve `>= 54%` unobstructed height |
| **Portrait Face Safe Zone** | Character eyes `y ∈ [18%, 44%]` of viewport | Character eyes `y ∈ [17%, 42%]` of viewport | **ZERO floating banners, onboarding bars, or choice cards covering character eyes/faces** |

**Automated Multi-Aspect Overlap Gate (mandatory in `tests/release_ui.gd` & `tests/ui_screenshots.gd`)**:
- Test every major screen (Title, Case Desk, Workshop/Loadout, Story Dialogue, Choices, Shop/Bribe, Spell Cast, Combat, Bestiary, Evac/Objectives, Pause) at **BOTH `720×1280` (9:16) AND `540×1200` (20:9)**:
  - Assert `0` pairwise bounding-box overlaps (`Rect2.intersection(other).get_area() <= 1.0`) among visible interactive buttons/chips/HUD/dialogue/choices in the same layer;
  - Assert `0` controls extending outside viewport bounds (`rect.position >= (-2,-2)` and `rect.end <= viewport_size + (2,2)`);
  - Assert all interactive touch targets satisfy Goldilocks bounds (`h ∈ [68, 140]` for compact/primary controls, primary choices `>= 88px`);
  - Export paired `720×1280` + `540×1200` screenshots for `tools/analyze_visuals_pixel.py` + `@art-visionary` `read_file` sign-off!

---

## 6. Strict Visual Review Gate Rubric (`@art-visionary` Audit)

Every raster batch from `@art-master` and every rendered screenshot from `@qa-verifier` will be inspected via `read_file` against these **10 Non-Negotiable Museum/Flagship Gates**. Failing ANY gate triggers an immediate concrete rejection & fix list:

1. **Zero Text / Watermark Contamination**: Zero stray letters, faux-English gibberish, numbers, logos, or signatures in any illustration or UI frame.
2. **Unified Japanese Dark-Gothic Anime DNA**: Consistent fine-nibbed ink linework, hooded expressive eyes, porcelain-to-obsidian tonal discipline across ALL cast, NPCs, monsters, and scenes (no photorealism, no muddy western oil clashes).
3. **Chiaroscuro Value Mastery**: Clear 3-tier value grouping (`dark mass / cool midtone / luminous accent`); zero muddy grey-brown midtone washout, zero flat front-lit flash look.
4. **Anatomical & Silhouette Integrity**: Accurate hands/fingers, natural shoulder/neck proportions, uncropped heads (`15%–20%` headroom), instant silhouette readability at `720×1280`.
5. **Zero Soot-Halo Compositing**: Portraits integrate into scenes via sculpted arch feathering + dynamic rim light — zero blurry black clouds against bright skies.
6. **Clean 9-Patch UI Precision**: `ui_v5_dialog.png` and `ui_v5_card.png` have zero white fringe pixels, zero corner stretching distortion, and slim margins preserving generous text space.
7. **Stage Breathing Room & Touch Ergonomics**: Unobstructed middle art canvas (`>= 55%` of screen on dialogue view), zero overlapping text/badges, `>= 88px` touch targets, `>= 24px` body copy.
8. **Filmic Cohesion & CJK Sharpness**: ACES tone mapping + halation elevates highlights & deepens blacks WITHOUT blurring Chinese text strokes.
9. **Audiovisual Reactivity Verified**: Live2D breathing/tilt/blink/expressions, monster entrance aura, spell SDF sigil glow, and audio-energy uniforms wired cleanly with zero NaN or artifacting.
10. **Performance & Stability**: Android-ready `720×1280` `perf_ui p95 < 25 ms`, active particles `<= 60`, `0` ObjectDB leaks, `importer="keep"` on all `.jpg.import` files.

---

## 7. Open-Source CV/ML True Depth, Normal & Saliency Map Pipeline (`@live2d-tech` + `@art-master`)

Authorized open-source Python stack (`opencv-python`, `numpy`, `Pillow`, `scipy`, `onnxruntime`, MiDaS/Depth-Anything/saliency ONNX or bilateral multi-scale CV estimator) upgrades Pass 1 and Pass 2 from heuristic-only to **Hybrid True-Map + Automatic Analytic Fallback**:

### 7.1 Compact Packed Auxiliary Map Specification (`art/maps/<art_id>_dn.png`)
- **Portraits & Monsters** (`art/maps/<portrait_id>_dn.png`, `192×256` RGBA8 PNG, ~14–24 KB each):
  - `R`: Sculpted Smooth Surface Normal `Nx * 0.5 + 0.5` (bilateral-smoothed depth gradient so rim lighting glides smoothly across hair/cheekbones without noisy ink-line aliasing).
  - `G`: Sculpted Smooth Surface Normal `Ny * 0.5 + 0.5` (`Nz = sqrt(max(0.0, 1.0 - nx*nx - ny*ny))` reconstructed in shader).
  - `B`: Continuous Foreground Depth (`1.0` = face/forehead/nearest limb, `0.5` = torso/shoulders, `0.0` = backdrop wall).
  - `A`: **Foreground Character Saliency Matte** (`1.0` = solid character silhouette, feathered `3–5px` edge, `0.0` = portrait background).
    - **Aesthetic Breakthrough**: When `has_aux_map == true`, `live2d_portrait.gdshader` multiplies the portrait alpha by `smoothstep(0.08, 0.85, aux.a)` blended with bottom-bust dissolve (`UV.y > 0.82`) — **100% surgical Live2D silhouette separation with ZERO soot-cloud halo** against even the brightest storm skies!
- **Hero Scenes & Title/Pause Backdrops** (`art/maps/<scene_id>_dn.png`, `256×170` or `180×320` RGB8 PNG, ~12–20 KB each):
  - `R, G`: Broad scene normal (`Nx, Ny`) for subtle directional lantern/moon bounce.
  - `B`: Real monocular depth (`1.0` = foreground archway/desk/pillar, `0.0` = distant horizon/moon/sky) driving occlusion-aware 2.5D parallax in `scene_parallax_25d.gdshader`.
- **Mandatory Zero-Failure Fallback**:
  - Both `scene_parallax_25d.gdshader` and `live2d_portrait.gdshader` declare `uniform bool has_aux_map = false;` and `uniform sampler2D aux_map : filter_linear;`.
  - When `ResourceLoader.exists("res://art/maps/%s_dn.png" % id)` is true, `Live2DRig` / `SceneView` binds it and sets `has_aux_map = true`; otherwise `has_aux_map = false` seamlessly runs Section 2's analytic depth + Sobel pseudo-normal + sculpted arch-vignette path.
  - Note: Keep `art/*.jpg.import` strictly `importer="keep"`; `art/maps/*.png` use standard Godot compressed VRAM textures (or `Image.load_from_file` if loaded dynamically) with 0 ObjectDB leaks on exit.

---

## 8. Quantitative Pixel-Level Visual & Animation QA Thresholds (`@qa-verifier` + `@art-visionary`)

Calibrated empirically against the **9 flagship reference plates** (measured at `512×686` target scale: `meanL = 0.21–0.38`, `dark (<0.30) = 44%–79%`, `mid = 19%–45%`, `hi (>=0.70) = 1%–10%`, `p95L - p05L = 0.46–0.67`, `satMean = 0.14–0.34`, `satP90 = 0.27–0.64`, `Laplacian Var = 420–1454`, `Shannon Entropy = 6.78–7.58 bits`).

### 8.1 Static Asset Pixel-Level Gates (`tools/analyze_visuals_pixel.py`)

| Asset Class | Resolution & Aspect | Chiaroscuro Luminance (`L`) | Contrast & Saturation | Sharpness & Entropy | Framing / Artifact Hard Gates |
|---|---|---|---|---|---|
| **2D Anime Standing Sprites** (`cast_*`, `npc_*` human) | Exact `512×686` (`±0px`) + `art/maps/<id>_dn.png` RGBA (`rembg isnet-anime`) + entry in `rig_anchors.json` | Foreground ROI (`aux.a > 0.5`): smooth cel-shaded porcelain & obsidian balance (`meanL ∈ [0.16, 0.58]`, `satMean ∈ [0.06, 0.44]`); decontaminated outer padding (`aux.a < 0.02`) filled with deep `#0b0a0e` after `8px` foreground color bleed | Zero chalky white hair fringe: semi-transparent edge pixels (`0.05 < aux.a < 0.70`) must NOT spike above `meanL > 0.55`; foreground coverage `∈ [22%, 76%]` | `Laplacian Var >= 140` inside foreground ROI; `Shannon >= 4.8 bits` | Head crown `y >= 0.05` unclipped, `left_eye`/`right_eye`/`mouth`/`neck_y` verified in `rig_anchors.json`, zero realistic oil-painted nose/wrinkles, zero text/watermarks |
| **Mythos Monsters** (`mon_*`, `npc_bg_ghoul_king`) | Exact `512×686` (`±0px`, ratio `0.746`) | `meanL ∈ [0.10, 0.46]`; `dark (<0.30) >= 35%`; `hi (>=0.70) <= 18%` | Dynamic range `p95-p05 >= 0.32`; `satMean ∈ [0.08, 0.44]`; `satP90 <= 0.76` | `Laplacian Var >= 160` (warn `< 260`); `Shannon >= 5.4 bits` | Upper-center focal mass centered (`x ∈ [0.28, 0.72]`, crown `y >= 0.05` not clipped); zero flat border bars; zero text/watermarks |
| **Scenes & CGs** (`rf_*`, `bg2_*`, legacy `*.jpg`) | Exact `768×512` (`ratio 1.50`) | `meanL ∈ [0.08, 0.50]`; `dark >= 30%`; `hi <= 22%` | `p95-p05 >= 0.30`; `satMean ∈ [0.07, 0.48]` | `Laplacian Var >= 90` (fog scenes allowed softer); `Shannon >= 5.0 bits` | Zero letterbox bars, zero solid flat corner patches, zero suspected text/watermark regions |
| **Title & Pause Key Visuals** (`ui_title_bg`, `ui_pause_bg`) | Exact `720×1280` (`9:16`) | `meanL ∈ [0.10, 0.38]`; upper-third (`y < 0.30`) `meanL <= 0.34` (masthead readability); bottom-third (`y > 0.68`) `meanL <= 0.26` (menu contrast) | `p95-p05 >= 0.36`; `satMean ∈ [0.08, 0.42]` | `Laplacian Var >= 140`; `Shannon >= 5.6 bits` | Focal subject sits cleanly inside middle band (`y ∈ [0.24, 0.70]`); zero text/watermarks |
| **9-Patch UI Frames** (`ui_v5_dialog.png`, `ui_v5_card.png`) | RGBA PNG, `w >= 640`, clean alpha | Interior center patch (`30%..70%`) `meanL <= 0.14` (deep obsidian), interior alpha `∈ [0.80, 0.96]` | Accent border chroma stays within brass/silver/crimson band | Zero outer white halo: pixels with `alpha ∈ (0.05, 0.70)` must have `meanL <= 0.42` (catches uncleaned white flood-fill fringes!) | 4 outer corners (`2px` border) `alpha == 0.0`; measured 9-patch margins strictly `<= 18%` of width/height so text space is preserved |
| **Gothic SVG Icons** (`art/icons/*.svg`) | Valid SVG `24×24`, rasterized `64×64` check | Non-empty alpha coverage `∈ [4%, 42%]`; stroke matches `#b8955a` / `#c29e62` family | Clean antialiasing, zero clipping against `0..24` viewBox edge | Crisp symmetric silhouette | Zero embedded `<text>` tags, zero raster data URIs |

### 8.2 Multi-Frame Animation Verification Gates (`tests/anim_frame_capture.gd` + `--animations`)

`tests/anim_frame_capture.gd` MUST capture **8–12 frames per animation** at deterministic timestamps (`720×1280` non-headless viewport) covering ALL 10 animation classes, and `tools/analyze_visuals_pixel.py --animations` MUST compute pixel metrics + stitch high-res labeled **horizontal contact sheets** (`contact_<anim_name>.png`) for mandatory `@art-visionary` `read_file` inspection:

| Animation Sequence | Frames | Pixel-Level Pass Criteria | What `@art-visionary` Audits on Contact Sheet |
|---|---|---|---|
| `live2d_idle_breath` | 8 frames over `3.2s` | Mean abs frame delta `∈ [0.0012, 0.035]` (alive, never frozen `== 0`, never jittering); `SSIM ∈ [0.94, 0.9985]`; zero NaN/magenta/black dropout frames | Smooth chest/shoulder heave, pinned torso base, zero head distortion |
| `live2d_blink_track` | 10 frames (`blink` + pointer `left -> center -> right`) | Distinct eye-band ROI delta during blink frame `>= 2.2×` idle delta; head-plane horizontal optical-flow centroid shifts cleanly across pointer sweep (`>= 4px`) | Natural eyelid compression (no smeared eyeballs), convincing 2.5D head parallax & hair spring follow-through |
| `live2d_speech_expr` | 10 frames (`vo_amp` pulse + `neutral/tense/shock/smirk/mad/whisper`) | Measurable rim-tint / luminance shift across all 6 expressions; mouth-zone micro delta active during speaking pulse | Each expression reads unmistakably emotionally; zero muddy halo against scene sky |
| `scene_parallax_25d` | 8 frames (pointer sweep + drift) | Differential optical flow: lower foreground shift `>= 1.4×` upper far-plane shift; `0px` clamped edge-stretching along all 4 screen borders | True multi-plane depth separation, zero border tearing |
| `atmosphere_weather_fx` | 8 frames (`volumetric_fog` + `rain_glass` + `embers`) | Continuous smooth frame delta; active particle count verified `<= 60`; luminance variance smooth (zero frame-to-frame strobe flicker `|ΔmeanL| < 0.06`) | Cathedral light shafts & rain streaks elevate mood without obscuring portrait faces |
| `spell_cast_vfx` | 10 frames over `0.9s` | Expanding radial bright peak (`radius` grows monotonically across frames `2..8`), clean dissipation by frame `10`; selective bloom halation visible without clipping text | Crisp geometric Elder Sign / star SDF rings, sacred-terrible luminance peak |
| `monster_entrance` | 8 frames over `0.8s` | Scale slam + chromatic split spike in frames `1..3` decaying smoothly by frame `8`; crimson/abyssal rim active | Visceral, intimidating horror arrival |
| `dice_roll_anim` | 8 frames | Clear numeric transition & final crisp legible result card | Tactile CoC 7e tension without obscuring vital HUD |
| `scene_transition` | 8 frames (`mode 0` ink bleed & `mode 1` crimson eclipse) | Monotonic coverage curve `0% -> 100% -> 0%`, zero stuck overlay alpha on final frame | Organic sumi-ink bleed & vermilion eclipse corona |
| `ui_bottom_sheet_motion` | 8 frames (Armory / Objective Drawer / Growth Screen) | Smooth monotonic Y-position slide & alpha ramp; final settled frame has `0` clipped Chinese text lines & `>= 88px` touch targets | Museum-grade editorial dark-gothic alignment, zero box clutter |

> **Zero-Tolerance Escalation Rule**: Any static asset OR animation contact sheet failing EITHER the automated Python pixel gate OR `@art-visionary`'s `read_file` visual inspection is immediately rejected back to its owning worker (`@art-master` / `@live2d-tech` / `@ui-galgame`) with exact file/metric/visual fix instructions until **100% PASS**.

