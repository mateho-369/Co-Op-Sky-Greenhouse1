# PHASE 0 — សវនកម្ម និងបញ្ជីរូបភាព

**វិសាលភាព៖** អានឯកសារ និងស្គ្រីបប៉ុណ្ណោះ។ មិនបានកែស្គ្រីបហ្គេម ឬ `default.project.json` ទេ។ ពិន្ទុគុណភាពជាការវាយតម្លៃពីរចនាសម្ព័ន្ធ និងកូដដែលបានអាន មិនមែនជាលទ្ធផលពី Roblox Studio។ រូបភាពក្នុង `roblox-repo/assets/` មិនត្រូវបានចាត់ទុកជារូបថតបញ្ជាក់ពីហ្គេមកំពុងដំណើរការទេ។

## ១. រចនាសម្ព័ន្ធ និងរបៀបបង្កើតពិភព

- `roblox-repo/` ជាគម្រោង Roblox ចម្បង។ `default.project.json` ភ្ជាប់ `ReplicatedStorage`, `ServerScriptService` និង `StarterPlayerScripts` ទៅឯកសារ Luau ក្រោម `roblox-repo/src/`។
- `roblox-repo/SkyGreenhouse.rbxlx` មាន ៣៦ instances តាមការរាប់ XML៖ ស្គ្រីប និងសេវា Roblox ជាចម្បង ហើយ Workspace មាន `CloudSeaFloor` តែប៉ុណ្ណោះ។ ដូច្នេះ កោះ សំណង់ និងរូបភាពភាគច្រើនត្រូវបានបង្កើតពេល server ចាប់ផ្តើម មិនមែនរក្សាទុកជាម៉ូដែលពេញក្នុង place នេះទេ។
- ពិភពកសិដ្ឋាន សួនកញ្ចក់ និងពន្លឺចម្បង៖ `roblox-repo/src/ServerScriptService/FarmManager.server.luau` (`ensureIsland`, `ensurePlots`, `ensureGreenhouseRoof`)។
- កន្លែងជួបជុំ និង World Store៖ `WorldManager.server.luau` (`buildLobby`, `buildBridge`, `buildWorldStore`, `buildTradePosts`)។ Weather Shop៖ `WorldStoreManager.server.luau`។
- ដីបន្ថែម៖ `LandManager.server.luau` (`buildRegion`, `buildPath`, `applyTierVisuals`)។ វីឡា និងពិភពសាធារណៈ៖ `WorldVisitManager.server.luau` (`constructVillaModel`, `buildPublicWorlds`)។ Quarry និង Forge៖ `MiningCraftingManager.server.luau` (`buildQuarryWorld`, `createOreNode`)។ Boss Citadel និង boss models៖ `BossManager.server.luau` (`buildArenaWorld`, `buildCrystalGolem`, `buildIgnisWyrmBoss`, `buildVoidOverlord`)។
- ដំណាំជារូបភាព client-side ក្នុង `StarterPlayerScripts/FarmVisuals.client.luau` (`buildCropModel`, `updateVisual`)។ ភ្លៀង និង weather visuals ក្នុង `WeatherVisuals.client.luau`។ HUD និង modal UI ត្រូវបានបង្កើតដោយកូដក្នុង `MainHUD.client.luau`។
- `src/` ជា React/Three.js preview បន្ថែម; មិនមែនជា Roblox world runtime ទេ។

## ២. បញ្ជីរូបភាពដែលបានរកឃើញ

ពិន្ទុ ១–១០៖ ១០ ជាទិសដៅគុណភាពខ្ពស់។ Weakness គឺជាចំណុចធំបំផុតដែលមើលឃើញពីកូដ ឬដែលត្រូវពិនិត្យក្នុង Studio។

| រូបភាព/តំបន់ | ទីតាំងក្នុងកូដ និងមុខងារ | រូបរាងបច្ចុប្បន្នតាមកូដ | ពិន្ទុ | ចំណុចខ្សោយសំខាន់ |
|---|---|---|---:|---|
| កោះកសិដ្ឋាន និងគែម/ផ្នែកខាងក្រោម | `FarmManager.server.luau` — `ensureIsland` | វាលស្មៅរាងការ៉េ មានជាន់ថ្ម, រង្វង់ថ្មតាមគែម, ពពកខាងក្រោម, ផ្លូវ និងសួនតូចៗ។ | ៦ | ប្លង់មូលដ្ឋាននៅតែជាប្លុករាបការ៉េ; ក្លីហ្វមិនទាន់មានទម្រង់ស្រទាប់ធម្មជាតិច្បាស់។ |
| Conservatory / Greenhouse | `FarmManager.server.luau` — `ensureGreenhouseRoof` | ស៊ុមដែក, ដំបូលកញ្ចក់ជម្រាល, បង្គោលថ្ម, ពន្លឺចង្កៀង និងរបងជុំវិញដីដាំ។ | ៧ | គ្រោងមានលម្អិតល្អ ប៉ុន្តែគ្មានជញ្ជាំងកញ្ចក់ពេញ ឬរូបរាងផ្នែកខាងក្នុងដែលបិទជិតដូចផ្ទះកញ្ចក់ពេញលេញ។ |
| Planters / ដីដាំ | `FarmManager.server.luau` — `ensurePlots`; `LandManager.server.luau` — `buildSkyPlot`; `WorldVisitManager.server.luau` — `buildVillaPlot` | ដីរាងចតុកោណ មានស៊ុមឈើ ឬថ្មម៉ាប និងចុងមូលពណ៌មាស។ | ៦ | ស៊ុមមានលម្អិត ប៉ុន្តែដីនៅជាប្លុករាបៗ; មិនទាន់មានភាពខុសគ្នាច្រើនរវាងប្រភេទ planter។ |
| ដំណាំ និងដំណាក់កាលលូតលាស់ | `FarmVisuals.client.luau` — `buildCropModel`, `cropFamily`, `updateVisual` | ម៉ូដែល Part/Wedge បង្កើតតាមប្រភេទ crop និង stage, មាន mutation, progress ring និង effect ពេលដាំ/ប្រមូល។ | ៦ | រាល់រូបភាពកើតពី primitive parts; ត្រូវពិនិត្យក្នុង Studio ថាទម្រង់ ២០ ប្រភេទអាចសម្គាល់បាន និងមិនកកស្ទះលើអេក្រង់ទូរស័ព្ទ។ |
| កោះបន្ថែម និងផ្លូវភ្ជាប់ | `LandManager.server.luau` — `buildRegion`, `buildPath`, `applyTierVisuals` | វាលស្មៅអណ្តែត មានថ្មក្រោម ដុំគ្រីស្តាល់ និងស្ពានថ្ម។ | ៥ | ជាន់កោះនៅតែមានទម្រង់ប្រអប់ធរណីមាត្រសាមញ្ញ; ភាពខុសគ្នានៃគែម/ផ្នែកក្រោមមិនសូវមាន។ |
| Sanctuary / ទីតាំងពិសេស | `GameConfig.luau` — `PublicWorlds`; `WorldVisitManager.server.luau` — `buildPublicWorlds`; `constructVillaModel` | មានទិន្នន័យពិភព “Far East Sanctuary”, គ្រីស្តាល់, plaza និង obelisks; ក៏មានស្ថានីយ Pet Sanctuary ក្នុងវីឡាកម្រិតខ្ពស់។ | ៤ | មិនឃើញអគារ/វិមាន Sanctuary ដាច់ដោយឡែកដែលសមនឹងតួនាទីជាកន្លែងសំខាន់ទេ; បច្ចុប្បន្នវាមើលទៅដូច platform និង obelisks ទូទៅ។ |
| Sky Juicer | `DeliveryCartManager.server.luau` — `ensureMixer` | ម៉ាស៊ីនធ្វើទឹកផ្លែឈើ/ផលិតផល មានផ្នែក bowl, gear, light, sign និង prompt។ | ៦ | មើលឃើញតាមផ្នែកច្រើន ប៉ុន្តែវត្ថុជាច្រើននៅជាប្លុក; ត្រូវពិនិត្យទំហំ និងភាពងាយយល់ពីចម្ងាយ។ |
| Delivery Cart និង Cloud Market | `DeliveryCartManager.server.luau` — `ensureCart`, `ensureMarket`, `spawnFireworks` | រទេះមានដងកង់, កន្លែងដាក់ទំនិញ និងផ្លូវ/ទីតាំងលក់មានសញ្ញា និងអំពូល។ | ៦ | រូបរាងរទេះបង្កើតពី parts ច្រើន ហើយរង្វង់កង់/ការមើលឃើញពេលរត់ត្រូវសាកល្បងជាក់ស្តែង។ |
| Lobby, World Store និង Trade Posts | `WorldManager.server.luau` — `buildLobby`, `buildWorldStore`, `buildTradePosts` | កន្លែងជួបជុំលើ platform, ហាង awning ឈើ, portal, lock និងកន្លែង trade។ | ៦ | រូបរាងមានធាតុសម្គាល់ជាច្រើន ប៉ុន្តែផ្ទៃទីតាំងទូលាយ និងផ្នែកសំណង់ជាចតុកោណអាចធ្វើឱ្យមើលទៅសាមញ្ញ។ |
| Quarry, ore និង Forge | `MiningCraftingManager.server.luau` — `buildQuarryWorld`, `createOreNode` | កោះជីករ៉ែ, ថ្ម Basalt, គ្រីស្តាល់ភ្លឺ, particles និង Forge ពណ៌ក្តៅ។ | ៧ | ផ្នែក ore មាន silhouette ច្បាស់ជាងគេ; ចំនួនគ្រីស្តាល់ និងពន្លឺ/particles ត្រូវវាយតម្លៃលើទូរស័ព្ទ។ |
| Boss Citadel និង bosses | `BossManager.server.luau` — `buildArenaWorld`, `spawnBoss`, ម៉ូដែល boss ទាំងបី | arena ថ្ម និង boss បង្កើតពី parts/Wedge មាន core, glow និង effects។ | ៧ | លម្អិតច្រើន ប៉ុន្តែបង្កើតជាច្រើនផ្នែក និងមាន effects; មិនទាន់បានវាស់ performance ឬមើលក្នុង Studio។ |
| Pets / dragons | `PetManager.server.luau` — `buildDragonRig`, `buildCompanionRig`, `buildPetModel` | តួ companion កសាងពី parts, ស្លាប/កន្ទុយធ្វើចលនាតាម code, មានពន្លឺនិង particle។ | ៦ | មើលឃើញថាមាន rig តាមកូដ ប៉ុន្តែមិនមាន asset mesh ឬ animation asset ដែលបានឃើញ; ត្រូវពិនិត្យរូបរាង និងថ្លៃ render ពេលមានច្រើន។ |
| វីឡាផ្ទាល់ខ្លួន | `WorldVisitManager.server.luau` — `constructVillaModel` | វីឡាកើនកម្រិតពី gazebo ទៅ atrium/manor និង dome/halo មានសសរ, កញ្ចក់, ចង្កៀង, ស្ថានីយ និងកសិដ្ឋាន។ | ៧ | កម្រិតខ្ពស់អាចបង្កើត parts និងពន្លឺច្រើន; ត្រូវពិនិត្យភាពច្បាស់នៃ silhouette នៅចម្ងាយ និងលើ mobile។ |
| HUD, modals និង notification | `MainHUD.client.luau` — `ScreenGui`, `buildShop`, `buildRobuxStore`, `buildTrade` និងមុខងារ modal ផ្សេងៗ; `FloatingPopup.luau` | UI បង្កើតដោយ code មាន HUD, shop, store, trade, upgrades, boss, quest, tooltip/toast និង popups លើពិភព។ | ៦ | ឯកសារ UI ធំមួយ (ជិត ៣,០០០ បន្ទាត់); មិនអាចបញ្ជាក់ការរៀបចំលើទំហំអេក្រង់ទាំងអស់ដោយមិនបើក Studio។ |
| Weather visuals និង ambience | `WeatherVisuals.client.luau` — butterflies/rain/starfall/sun; `WeatherManager.luau` — state | មានភ្លៀង, ផ្កាយធ្លាក់, ព្រះអាទិត្យបែប glow និងមេអំបៅ។ | ៥ | ផ្នែកភ្លៀងបង្កើត Parts ជាបន្តបន្ទាប់តាម loop; គួរតែពិនិត្យថាមិនប៉ះពាល់ performance។ |
| Lighting និង atmosphere | `FarmManager.server.luau` — `ensureIsland` កំណត់ Lighting និង effects; `WeatherVisuals.client.luau` — `applyLightingAtmosphere` tween Lighting | មានពន្លឺពេលថ្ងៃកក់ក្តៅ, Sky, Bloom, SunRays, ColorCorrection, DOF និង Atmosphere; weather កែ ClockTime/ពណ៌/អ័ព្ទពី client។ | ៥ | ការកំណត់ពន្លឺមានច្រើនទីតាំង៖ `GameConfig.Visual.lighting` មានតម្លៃ ប៉ុន្តែ `ensureIsland` កំណត់ `Brightness = 2.35` ផ្ទាល់; weather ក៏ប្ដូរតម្លៃជាបន្ថែម។ ត្រូវការប្រភពតែមួយ។ |
| សំឡេង | `ReplicatedStorage/Modules/ClientAudio.luau` | មាន helper សម្រាប់ sound/music ប៉ុន្តែ comment និងលក្ខខណ្ឌកូដបង្ហាញថា ID មិនត្រឹមត្រូវ/ទទេធ្វើឱ្យស្ងាត់។ | ២ | មិនឃើញ SoundId ដែលបានកំណត់ជាក់ស្តែង; ambient music និង SFX មិនអាចបញ្ជាក់ថាមានសំឡេងក្នុងហ្គេម។ |
| Icon, thumbnail និងរូបភាពផ្សព្វផ្សាយ | `public/roblox-assets/`, `roblox-repo/assets/` | មាន icon, thumbnail និងរូបភាព preview/visual demo ក្នុង repo។ | ៥ | ឯកសាររូបភាពមានពិត ប៉ុន្តែមិនអាចបញ្ជាក់ពីការបង្ហោះ ឬភាពដូចគ្នានឹង Roblox runtime បាន; មួយចំនួនបង្ហាញស្លាក/ទម្រង់ដែលមិនមែនជាភស្តុតាងក្នុង Studio។ |

## ៣. ប៉ាឡែតដែលមានក្នុងកូដ

`GameConfig.Visual` ជាប្រភពពណ៌សំខាន់បច្ចុប្បន្ន ប៉ុន្តែមានពណ៌បន្ថែមកំណត់ផ្ទាល់ក្នុង scripts។ តម្លៃដែលរកឃើញ៖

- **Forest/grass:** grass `RGB(78,168,93)`, grassDark `RGB(58,134,72)`, leaf `RGB(68,156,84)`។
- **Slate/stone:** stone `RGB(205,210,214)`, stoneDark `RGB(130,138,146)`។
- **Berry:** blush `RGB(156,76,99)`។
- **Ivory:** cream `RGB(250,248,243)`។
- **Warm trim:** wood `RGB(142,92,52)`, gold `RGB(214,168,78)`។
- Glass, flowers, crystal និង rainbow មានជាក្រុមពណ៌បន្ថែមក្នុង `GameConfig.Visual`។

**ចំណុចសង្កេត៖** កូដមានប៉ាឡែតកណ្ដាលហើយ ប៉ុន្តែមិនទាន់ជាប្រភពតែមួយពេញលេញទេ ព្រោះពណ៌មួយចំនួនកំណត់ផ្ទាល់ក្នុង scripts ផ្សេងៗ។

## ៤. ការប៉ាន់ស្មានចំនួនធាតុក្នុងតំបន់

ចំនួនខាងក្រោមជាការប៉ាន់ស្មានពី loops និងការហៅបង្កើត objects ក្នុងកូដ មិនមែនជាការវាស់ instance count ពេលហ្គេមដំណើរការ។ វាអាចប្រែប្រួលតាម plots, villa tiers, players និង weather។

| តំបន់ | Parts/objects ស្ថិតស្ថេរ ប្រហែល | Lights ប្រហែល | ចំណាំ performance |
|---|---:|---:|---|
| កោះសំខាន់ + សួនកញ្ចក់ + planters | ៣៥០–៥៥០ មិនរាប់ដំណាំដែល client បង្កើត | ១០–១៦ | របង/បង្គោល/គ្រឿងសួន និង planter rails ជាផ្នែកច្រើន; ដំណាំបន្ថែមជាច្រើន parts តាម plot។ |
| Lobby និងហាង | ៨០–១៦០ | ៣–៨ | អាស្រ័យលើ trade posts, world store និង weather console។ |
| Quarry/Forge | ៦០–១២០ + ore nodes | ១–៥ + ១/node | ore node មានគ្រីស្តាល់, particle និង light; count អាស្រ័យលើ node count។ |
| Boss Citadel | ៨០–១៨០ + boss model | ០–៦ | boss មួយមានផ្នែកច្រើន, light និង emitter។ |
| Villa មួយ | ៧០–១៨០+ | ប្រហែល ៤–១២ | អាស្រ័យលើកម្រិតផ្ទះ និងស្ថានីយ; អ្នកលេងច្រើនអាចមាន villas ច្រើន។ |
| Sky Juicer + delivery zone/cart | ៦០–១៤០ | ២–៨ | carts, market decorations និង lights ប្រែប្រួលតាមការបង្កើត។ |
| Weather effects | មិនមានចំនួនថេរ; ភ្លៀងបង្កើត droplets ជាបន្តបន្ទាប់ | ០ | Rain loop បង្កើត ១២០ droplets/វិនាទីតាមកូដ (`12` រាល់ `0.1s`), បូក weather effect ផ្សេងៗ; ត្រូវសាកល្បងនិងកំណត់ budget។ |

## ៥. អ្វីដែលខ្វះ ឬមិនទាន់អាចបញ្ជាក់

- មិនឃើញ `MeshPart`, `SurfaceAppearance`, texture/decal assets ឬ animation asset ក្នុង source Luau ដែលបានពិនិត្យទេ; រូបរាងសំខាន់ៗត្រូវបានបង្កើតពី Roblox `Part`, `WedgePart`, shapes និង materials។
- មិនឃើញ audio asset ID ដែលបានកំណត់ក្នុង `ClientAudio.luau`; សំឡេងពិតមិនទាន់មានការបញ្ជាក់។
- មិនឃើញការកំណត់ `StreamingEnabled` នៅក្នុង `default.project.json`។ ក្នុង XML របស់ place មិនមាន property នេះក្រោម `Workspace` ផងដែរ; តម្លៃនៅ Studio ត្រូវពិនិត្យដោយផ្ទាល់។
- មិនឃើញ Sanctuary monument ដាច់ដោយឡែកដែលសាងសង់ជាចំណុចសំខាន់ទេ។ មានតែតំបន់ public world ដែលហៅ Sanctuary និងស្ថានីយ pet ក្នុងវីឡា។
- គ្មានរូបថតដែលបានថតពី Roblox Studio ក្នុងការត្រួតពិនិត្យនេះ; រូបភាព `assets/` មិនអាចប្រើជាការផ្ទៀងផ្ទាត់ runtime បាន។
- មិនអាចវាស់ frame rate, memory, visual quality ពេលយប់/អាកាសធាតុ ឬទំហំទូរស័ព្ទបានទេ ព្រោះមិនបានដំណើរការ Roblox Studio។

## ៦. បញ្ហាសំខាន់ៗ ១០ និងលំដាប់ស្នើ

1. **Lighting មានការកំណត់ច្រើនកន្លែង** — បង្កើតប្រភពតែមួយ និងកាត់បន្ថយការប៉ះទង្គិចរវាង `GameConfig`, `FarmManager` និង `WeatherVisuals`។
2. **Greenhouse ជាវីរូបភាពសំខាន់** — រក្សាគ្រោងដែក/ដំបូលកញ្ចក់ បន្ថែមភាពពេញលេញ និងអត្តសញ្ញាណពីចម្ងាយ ដោយមិនបន្ថែម asset ខាងក្រៅ។
3. **Planters និងដំណាំ** — ធ្វើឱ្យរាង planter និង crop stages ខុសគ្នាច្បាស់; កំណត់ part budget។
4. **Weather performance** — ពិនិត្យ loop បង្កើត rain parts និងការសម្អាត tasks/parts; កំណត់ចំនួនអតិបរមាសមស្របសម្រាប់ mobile។
5. **Sky islands** — កាត់បន្ថយទម្រង់ប្លុកធំៗ និងកែលម្អស្រទាប់គែម/ខាងក្រោម ដោយប្រើ parts តិច។
6. **Sanctuary landmark** — បច្ចុប្បន្នមិនឃើញវិមានដាច់ដោយឡែក; គួររៀបចំជារូបភាពសំខាន់ បន្ទាប់ពីមានការយល់ព្រមលើ Phase 1។
7. **Sky Juicer និង delivery cart** — បង្កើន silhouette និងភាពអានបាននៅពេលលេងចល័ត។
8. **HUD និង modal UI** — ពិនិត្យសមាមាត្រ, safe area និងការប្រើប្រាស់លើទូរស័ព្ទច្រើនទំហំ។
9. **Pets និង dragons** — រក្សាជាកិច្ចការរូបភាពដាច់ដោយឡែក; វាមានប្រព័ន្ធ rig រួចហើយ ដូច្នេះគួរពិនិត្យ silhouette និងចំនួន pet ក្នុង server មុនបន្ថែមលម្អិត។
10. **Icon/thumbnail និង audio** — ផ្ទៀងផ្ទាត់រូបភាពដែលចង់ប្រើ និងបញ្ជាក់អាជ្ញាបណ្ណ/ប្រភព; មិនបន្ថែម ឬផ្លាស់ប្ដូរ asset/audio ដោយគ្មានការជ្រើសរើសពីម្ចាស់។

## ៧. លទ្ធផលផ្ទៀងផ្ទាត់ក្នុង Phase 0

- **VERIFIED:** អាន `default.project.json`, `package.json`, README, បញ្ជី files និងស្គ្រីប visual builders សំខាន់ៗ។
- **VERIFIED:** XML របស់ `SkyGreenhouse.rbxlx` អាចអានបាន; មាន ៣៦ instances និង world geometry តិចតួចក្នុង Workspace។
- **VERIFIED:** កូដមាន builders សម្រាប់ greenhouse, crops, islands, juicer/cart, pets, bosses, HUD និង weather effects។
- **NOT VERIFIED:** មិនបានបើក Roblox Studio ឬចូលលេង ដូច្នេះមិនអាចបញ្ជាក់រូបរាង runtime, lighting ពិត, mobile layout, performance, ឬ StreamingEnabled setting ក្នុង experience បានទេ។
- **NOT VERIFIED:** មិនបានរត់ Rojo build ឬ Luau analyzer ក្នុង Phase 0 ព្រោះនេះជាការសវនកម្មរូបភាព read-only; ស្ថានភាព build/lint មិនត្រូវបានអះអាង។

**សំណើលំដាប់ Phase 1:** Foundation (ប៉ាឡែត និងប្រភព Lighting តែមួយ) → Greenhouse → Planters/Crops → Sky islands → Sanctuary → Juicer/Cart → HUD → Weather → Icon/thumbnail។ កិច្ចការនេះជាសំណើប៉ុណ្ណោះ; មិនបានចាប់ផ្តើម Phase 1 ទេ។
