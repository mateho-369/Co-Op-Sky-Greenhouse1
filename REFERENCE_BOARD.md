# បន្ទះរូបយោង — Co-Op Sky Greenhouse

## ប្រភពរូប និងព្រំដែន

- បានពិនិត្យរូបក្នុង `roblox-repo/assets/` និង `public/roblox-assets/`។ ថត `public/assets/aistudio/` មិនមានក្នុង checkout នេះទេ។
- រូប `Co-Op-Sky-Greenhouse-gameplay.png`, `Co-Op-Sky-Greenhouse-poster.png`, `preview-boss-citadel.jpg`, `preview-lobby-weather.jpg`, `preview-pets-islands.jpg`, `preview-items-catalog.jpg`, `roblox-game-icon-512.png` និង `roblox-thumbnail-16x9.png` ជារូប concept/preview មិនមែនភស្តុតាងថា Roblox runtime មានរូបរាងដូចគ្នាទេ។
- មិនចម្លងតួអង្គ ឬ asset ពីហ្គេមផ្សេង។ បន្ទះនេះប្រើរូបគំនិតរបស់ម្ចាស់ និងការពិពណ៌នាវត្ថុពិត (Victorian glasshouse, wood joinery, basalt, marble, wrought iron) ប៉ុណ្ណោះ។
- គោលដៅគឺរក្សាសមាមាត្រស្អាត និងអាចអានបានលើទូរស័ព្ទ។ ភាពរលោងពិតនៃរូប concept ត្រូវការ Mesh/PBR asset; Parts តែមួយមុខមិនអាចធានាភាពដូច ៨៥% ទេ។

## ប៉ាឡែតតែមួយ និងអារម្មណ៍ពន្លឺ

ប្រភពតែមួយ៖ `roblox-repo/src/ReplicatedStorage/Config/GameConfig.luau` (`GameConfig.Palette`, `GameConfig.Visual.lighting`)។ `GameConfig.Visual` ជា alias សម្រាប់កូដចាស់; តម្លៃពណ៌មូលដ្ឋានត្រូវយោងត្រឡប់ទៅ `GameConfig.Palette` មិនបង្កើតប៉ាឡែតទីពីរ។

| Token | តម្លៃ | ការប្រើប្រាស់ |
|---|---|---|
| `forestGreen` | `#4EA85D` | ស្មៅ និងចំណុចពណ៌ធម្មជាតិ |
| `forestGreenDeep` | `#3A8648` | ស្រមោលស្លឹក និងគែមបៃតង |
| `slate` | `#828A92` | ថ្មមេ និងផ្លូវ |
| `berry` | `#C83773` | ផ្កា/dragon accent ពណ៌ Berry |
| `ivory` | `#FAF8F3` | ថ្មស្រាល កញ្ចក់បញ្ចេញពន្លឺ និងអក្សរ |
| `warmGold` | `#D6A84E` | brass trim, finials និងគែម UI |
| `soil` | `#523622` | ដីដាំ |
| `wood` | `#8E5C34` | គ្រឿងឈើ និង planter |
| `glass` | `#C3ECFC` | កញ្ចក់ពន្លឺត្រជាក់ |
| `glassTint` | `#A5DEF6` | កញ្ចក់ផ្ទះកញ្ចក់ |
| `leaf` | `#449C54` | ស្លឹក និងរុក្ខជាតិ |
| `leafDeep` | `#2C723E` | ស្រមោលស្លឹក |
| `ironDeep` | `#29362E` | ស៊ុមដែកពណ៌បៃតងខ្មៅ |
| `ink` | `#14221A` | ផ្ទៃសញ្ញា/ផ្ទៃ UI ងងឹត |
| `warmGlow` | `#FFE0A5` | ពន្លឺ lantern និង highlight កក់ក្តៅ |
| `skyBlue` | `#73BAF8` | មេឃ និងអាកាស |
| `cloudIvory` | `#F6F9FD` | ពពក និងពន្លឺទន់ |
| `crystalCyan` | `#76E0FF` | គ្រីស្តាល់/portal ត្រជាក់ |
| `crystalViolet` | `#BA62FF` | គ្រីស្តាល់ Citadel |
| `ember` | `#FF842A` | ភ្លើង forge និងកម្ដៅ |

**អារម្មណ៍ពន្លឺតែមួយ៖** ថ្ងៃកក់ក្តៅប្រហែលម៉ោង ២ រសៀល; មេឃខៀវ, haze ស្រាល, ពន្លឺ ivory/gold លើកញ្ចក់ និងស្រមោលទន់។ តម្លៃ baseline ដែលមានក្នុង `GameConfig.Visual.lighting`: `clockTime=14`, `brightness=2.75`, `shadowSoftness=0.25`, `environmentDiffuseScale=0.72`, `environmentSpecularScale=0.85`, Bloom `0.22/22/1.05`, SunRays `0.09/0.25`, Atmosphere `density=0.22`, `haze=1.35`។ Bloom តិច ដើម្បីកុំឱ្យបាត់ព័ត៌មានលើអេក្រង់តូច។ Weather អាចប្ដូរមេឃតាម gameplay ដោយយោងពី baseline តែមួយ។ មិនប្ដូរ `Lighting.Technology` ទៅ `Future` ដោយគ្មានការសម្រេចរបស់ម្ចាស់។

## ០ — ប៉ាឡែត និង Lighting Foundation

- **Silhouette:** contrast ច្បាស់រវាងកោះបៃតង, សំណង់កញ្ចក់ និងពពកខាងក្រោយ; មិនបង្កើតវត្ថុច្រើនជាន់បិទគ្នា។
- **Proportions:** ពន្លឺទូលាយស្មើៗ មិនឱ្យ highlight ឬ bloom ធំជាងតួអង្គ/សំណង់។
- **Materials:** Grass, Slate, Wood, Glass, Metal និង Marble តាមមុខងារវត្ថុ; មិនប្រើ Neon ជាសម្ភារៈទូទៅ។
- **Palette:** ប្រើ token ខាងលើ; ពណ៌ពិសេសរបស់ boss/crop ត្រូវកំណត់ជា accent មានឈ្មោះក្នុង config។
- **Detail density:** មធ្យម; រក្សាចំណុចសំខាន់ឱ្យមើលច្បាស់លើទូរស័ព្ទ។
- **Lighting mood:** golden daylight ទន់ និងមេឃខៀវ-ivory មាន depth ស្រាល។
- **Signature details:** glints តិច, ពន្លឺកក់ក្តៅតូចៗ និង haze ឆ្ងាយ។

## ១ — Conservatory / Greenhouse (វត្ថុសំខាន់)

- **Silhouette:** Victorian glasshouse ដែលអាចសម្គាល់បានភ្លាម៖ ដំបូលកោងមាន ridge, ជញ្ជាំងកញ្ចក់ និងស៊ុមដែក។
- **Proportions:** ដំបូលខ្ពស់ជាងជញ្ជាំង; ចន្លោះបង្គោលស្មើ ប៉ុន្តែមានទំហំខុសគ្នាតាម facade; ទ្វារចូល និងផ្លូវដាំទុកចំហ។
- **Materials:** wrought iron, glass panes, brass trim និងបាតថ្ម។
- **Palette:** `ironDeep`, `glass`, `glassTint`, `ivory`, `warmGold`, Forest Green ពីប៉ាឡែត។
- **Detail density:** ខ្ពស់បំផុតសម្រាប់វត្ថុ hero; glazing bars, finials, transoms និង mullions តែចំនួនសមរម្យ។
- **Lighting mood:** ពន្លឺថ្ងៃឆ្លងកាត់កញ្ចក់; highlight ស្រាល មិនប្រើ PointLight ច្រើន។
- **Signature details:** ដំបូលផ្នែកកោង, កញ្ចក់ជាចម្រៀក និងស្លឹក/ដំណាំមើលឃើញតាមកញ្ចក់។
- **Real-world cue:** Victorian conservatory ជាមួយ wrought-iron frame និង glazing bars។

## ២ — Planters និងដំណាក់កាលដំណាំ

- **Silhouette:** planter ជាប្រអប់ឈើមានគែម និងជ្រុងបញ្ចប់ស្អាត; ដំណាំត្រូវមានទម្រង់ស្គាល់បានពីចម្ងាយ។
- **Proportions:** កម្ពស់ planter ក្រោមជង្គង់ avatar; ស្លឹកលូតលាស់ពីតូចទៅធំតាម stage មិនលោតទំហំភ្លាមៗ។
- **Materials:** Wood/wood planks, soil និងស្លឹករុក្ខជាតិ; កុំធ្វើឱ្យដីមើលដូចប្លាស្ទិករលោង។
- **Palette:** Wood, soil, Forest Green, Berry, Ivory និងពណ៌ crop ផ្ទាល់ក្នុង GameConfig។
- **Detail density:** ពីរបីលម្អិតក្នុងមួយ planter; stage ដំបូងមានស្លឹកពីរតូច; stage ចុងមានផលឈើ/ផ្កាជាចំណុចសំខាន់។
- **Lighting mood:** daylight កក់ក្តៅ; mutation glow តិច និងមានតែពេល mutation។
- **Signature details:** គែមឈើ និង finials មាស, ស្លឹកពីរនៅដំណាក់កាលដំបូង, silhouette ខុសគ្នាតាម crop family។
- **Real-world cue:** glazed ceramic/wood planters និងគ្រែដាំក្នុងសួនអភិរក្ស។

## ៣ — Sky Islands, cliffs, edges និង underside

- **Silhouette:** កោះអណ្ដែតមានផ្ទៃលើស្មៅ និងខាងក្រោមថ្មជាស្រទាប់; ពីចម្ងាយមើលឃើញទម្រង់កោះ មិនមែនប្រអប់ស្មើ។
- **Proportions:** ស្រទាប់ថ្មស្ដើងជាងផ្ទៃដី; កុំប្ដូរទំហំ/ចំនួនដីដែលមាន gameplay។
- **Materials:** Grass, Slate, Basalt, soil; Terrain ឬ custom mesh សម្រាប់ cliff ត្រូវការផែនការនិងសាកក្នុង Studio។
- **Palette:** Forest Green លើ, Slate/Basalt/soil ខាងក្រោម, Moss accents តិច។
- **Detail density:** ខ្ពស់តាមគែម; ទាបក្រោមកោះ ដើម្បីសន្សំ draw calls/parts។
- **Lighting mood:** ពន្លឺថ្ងៃលើស្មៅ, cool shadow នៅ underside; waterfalls ជា signature បើមាន resource budget។
- **Signature details:** rock strata, moss patches, floating stones និង cloud gap។
- **Real-world cue:** wet basalt cliff strata ជាមួយ moss និងស្រទាប់ដី។

## ៤ — Sanctuary Monument

- **Silhouette:** landmark អានបានពី plaza; ដំណាក់ថ្ម, សសរ, lintel និងគ្រីស្តាល់កណ្ដាល។
- **Proportions:** មូលដ្ឋានទូលាយជាងកំពូល; មិនបិទផ្លូវត្រឡប់ ឬដំណាំ។
- **Materials:** ivory marble/stone, slate shadow, metal trim និង crystal ជាចំណុច focal។
- **Palette:** Ivory, Slate, Warm Gold និង Crystal Cyan/Violet តិច។
- **Detail density:** មធ្យម-ខ្ពស់នៅកណ្ដាល; គ្មានគ្រឿងតូចច្រើនដែលមើលមិនឃើញលើ mobile។
- **Lighting mood:** daylight ស្អាត; crystal emissive តិច, មិនបន្ថែម Light ច្រើន។
- **Signature details:** គ្រីស្តាល់កណ្ដាល និងសសរជាគូ។
- **Real-world cue:** sanctuary/temple stone portico, មិនចម្លងសំណង់ហ្គេមផ្សេង។

## ៥ — Sky Juicer និង Delivery Cart

- **Silhouette:** Juicer មាន bowl និង press/boiler; cart មាន canopy, កង់ និងកន្លែងដាក់ jars ទំនិញ។
- **Proportions:** cart កម្ពស់ប្រហែលចង្កេះ avatar; handles និង wheels អាចយល់បាន; jars មានទំហំអានបាន។
- **Materials:** Wood, painted metal, glass jars និង brass fittings។
- **Palette:** Forest Green, Warm Gold, Berry និង Ivory; ផលិតផលនីមួយៗមានពណ៌កំណត់។
- **Detail density:** មធ្យម-ខ្ពស់ជុំវិញម៉ាស៊ីន; ទាបលើផ្ទៃ cart ដើម្បីឱ្យទំនិញមើលច្បាស់។
- **Lighting mood:** daylight និង warm highlights លើទឹកផ្លែឈើ; គ្មាន glow មិនចាំបាច់។
- **Signature details:** pinstripes canopy, jars មានពណ៌ fruit, rim/handle លោហៈ។
- **Real-world cue:** copper boiler, riveted bands, pressure gauge និង market handcart។

## ៦ — Pets និង Dragons

- **Silhouette:** dragon តូច cute មានក្បាលអានបាន, ខ្លួន compact, កន្ទុយ និងស្លាបធំ; ប្រភេទផ្សេងមាន silhouette ខុសគ្នា។
- **Proportions:** ក្បាលធំជាងខ្លួនបន្តិចតាម art direction; តួមិនបាំង avatar ឬ view លើទូរស័ព្ទ។
- **Materials:** Smooth organic forms, translucent wing membrane តែសម្រាប់ប្រភេទសមស្រប, metal/gold ជាចំណុចតូច។
- **Palette:** Dragon Berry/rose, gold និង Ivory; pet ផ្សេងមានពណ៌សម្គាល់របស់ខ្លួន តែប្រើសមាមាត្រពណ៌ស្របគ្នា។
- **Detail density:** មធ្យម; eyes, cheeks, belly, wings និង tail ជាចំណុចធំៗ; មិនបន្ថែម emitters ច្រើន។
- **Lighting mood:** soft warm fill និង eye catchlights; glow តិចប៉ុណ្ណោះ។
- **Signature details:** ភ្នែកមាន catchlight តូច, ស្លាបរាលពណ៌ និង dragon ស្រមោលក្រហមផ្កាឈូក។
- **Real-world cue:** stylized baby-dragon anatomy និង bat/fairy wing structure; រក្សា rig/follow/stats។

## ៧ — Villas, market, store, trade posts, quarry, forge, boss arena និងអគារផ្សេង

- **Silhouette:** តំបន់នីមួយៗមាន landmark ប្លែក៖ villa/atrium, market awning, quarry crystal, forge chimney, boss citadel towers។
- **Proportions:** ទ្វារ/តុ/ស្ថានីយសមនឹង avatar; main paths ទូលាយ; landmark ខ្ពស់មិនបិទ UI/camera។
- **Materials:** Wood/Canvas/Glass/Marble សម្រាប់ផ្ទះនិងហាង; Slate/Basalt សម្រាប់ quarry/citadel; Metal សម្រាប់ forge។
- **Palette:** ប្រើ Forest Green/Slate/Berry/Ivory/Gold ជាមូលដ្ឋាន; accent cyan សម្រាប់រ៉ែ និង violet សម្រាប់ Void/Boss។
- **Detail density:** ខ្ពស់តែជុំវិញ focal point; props តិចតួច (crates, tools, signs) និងមិនបន្ថែម repeated parts ដោយគ្មានតម្រូវការ។
- **Lighting mood:** global daylight មួយ; forge ember និង citadel crystal ជា local accent តិច។
- **Signature details:** market canopy, trade posts, ore cluster, anvil/forge, rune pillars និង villa tier trims។
- **Real-world cue:** alpine floating farm buildings, blacksmith forge, stone quarry, classical marble porch។

## ៨ — HUD, Store modals, icons, tooltips, notifications និង mobile layout

- **Silhouette:** HUD ជាក្រុមបង្រួម; modal មានផ្ទាំងច្បាស់ និងប៊ូតុងអាចចុចបាន; tooltip មិនបាំងគោលដៅ។
- **Proportions:** safe area ទូរស័ព្ទ; អក្សរអាចអានបាន; touch targets ធំ; panel មិនគ្រប់កណ្ដាលអេក្រង់ទាំងមូល។
- **Materials:** UI flat/soft-card appearance ជាមួយ border និង subtle gradient; កុំក្លែង 3D ធ្ងន់។
- **Palette:** dark forest/ink background, Ivory text, Warm Gold primary, cyan/berry សម្រាប់ status/accent។
- **Detail density:** មធ្យម; rarity border/icon detail មានតែពេលជួយអានព័ត៌មាន។
- **Lighting mood:** មិនអាស្រ័យលើ world lighting; contrast ខ្ពស់ និង consistent។
- **Signature details:** resource capsule, readable crop/gear icons, visible state/feedback, responsive scale។
- **Real-world cue:** premium botanical field journal / conservatory signage, មិនប្រើ UI copy ពីហ្គេមផ្សេង។

## ៩ — Weather, VFX, atmosphere និង audio hooks

- **Silhouette:** weather effect អានបានពីចម្ងាយ ប៉ុន្តែមិនបាំង crop/avatar; rain streaks ស្ដើង, starfall ចំនួនតិច។
- **Proportions:** VFX មានទំហំតាមពិភព; rain មិនធ្វើជាដុំធំ; emissive មិនបំភ្លឺ scene ទាំងមូល។
- **Materials:** Glass/Neon តិចសម្រាប់ droplets/crystals; Particles/Beams មានកំណត់; audio ID មិនដាក់មុនម្ចាស់ជ្រើស licensed sound។
- **Palette:** sky-blue/ivory សម្រាប់ពពក, bridge rainbow ពណ៌ទន់, cyan/violet/gold តាមប្រភេទ weather។
- **Detail density:** ទាប-មធ្យម, កំណត់ rate និង lifetime; pooling ឬ ParticleEmitter ជំនួសការបង្កើត hundreds of Parts ក្នុងមួយវិនាទី។
- **Lighting mood:** ប្រើ baseline shared lighting រួច tween ជា weather variant; កុំបង្កើត profile ទីពីរ។
- **Signature details:** rain streaks, soft cloud haze, starfall បន្តិច, sun glow តូច និង sound hook ទទេរហូតដល់មានសិទ្ធិ។
- **Real-world cue:** soft rain/high-altitude cloud light, មិនប្រើភ្លើង neon គ្រប់ទីកន្លែង។

## ១០ — Game icon និង thumbnails

- **Silhouette:** icon បង្ហាញ greenhouse + island + dragon ឱ្យអានបាននៅទំហំតូច; thumbnail បង្ហាញ main farm កណ្ដាល និង quarry/citadel/market ជុំវិញ។
- **Proportions:** icon square; thumbnail 16:9; UI/text មិនបាំង hero silhouettes។
- **Materials:** ផ្សព្វផ្សាយត្រូវស្របនឹង material ដែលមានក្នុង runtime; មិនប្រើ PBR/asset ដែលមិនបាន import និងសាក។
- **Palette:** blue sky, cloud ivory, lush green, rainbow accents, berry dragon និង dark-violet citadel។
- **Detail density:** icon សាមញ្ញមាន focal point មួយ; thumbnail មាន world breadth តែរក្សា greenhouse ជាចំណុចសំខាន់។
- **Lighting mood:** golden daylight/cinematic soft clouds; boss/lobby alternate mood ត្រូវបង្ហាញតែបើស្របនឹងរូប runtime។
- **Signature details:** curved glasshouse, floating-island edge, dragon wing silhouette, rainbow bridge។
- **ព្រំដែន:** រូបដែលមានស្រាប់មិនមែន Studio screenshots ដែលបានផ្ទៀងផ្ទាត់។ មិនកែ/បង្ហោះ ឬបញ្ចូល custom asset ដោយគ្មានការពិនិត្យ និងការអនុញ្ញាត។

## កម្រិត និងការផ្ទៀងផ្ទាត់

- **កម្រិតបច្ចុប្បន្ន VERIFIED:** procedural Roblox Parts, shared Color3 palette, Lighting/PostEffect configuration និង UI code។ បានបង្កើត OBJ geometry សម្រាប់ greenhouse ដោយ Python: ស៊ុម `4,688 tris`, glazing `288 tris`; ប៉ុន្តែមិនទាន់ import ជា Roblox MeshParts។
- Blender Python package `bpy 4.5.17` បានទាញយក ប៉ុន្តែមិនអាចបើកក្នុង sandbox ព្រោះ OS ខ្វះ X/GL shared libraries។ គ្មាន `.blend`/`.fbx`; មាន `prepare_in_blender.py` សម្រាប់ Blender desktop និង spec នៅ `assets_export/greenhouse/`។
- **មិនទាន់ប្រើក្នុងហ្គេម:** Terrain សម្រាប់ cliffs, MaterialVariant/PBR textures និង imported MeshParts។ `SurfaceAppearance` ត្រូវការសមាសធាតុ mesh; មិនភ្ជាប់វាលើ Part ធម្មតាដោយស្មាន។
- **NOT VERIFIED:** fidelity score, runtime light/shadow, 3-distance/day-night screenshots, mobile FPS, collision និងរូបរាងក្នុង Studio។ មិនបង្កើតពិន្ទុភាគរយមុនមាន screenshots។
