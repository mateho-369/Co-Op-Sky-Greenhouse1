# លក្ខណៈគំរូ Blender — Victorian Sky Conservatory

## ស្ថានភាព និងឯកសារដែលបានបង្កើត

- **VERIFIED:** បានបង្កើត geometry OBJ ពិតដោយ Python generator ក្នុងថតនេះ ដោយមិនពឹងលើ Blender runtime។
  - `Conservatory_Frame.obj` + `.mtl` — ស៊ុមដែក/មូលដ្ឋាន/មាស, `4,688 triangles`, ប្រហែល `127 KB`។
  - `Conservatory_Glazing.obj` + `.mtl` — ផ្ទាំងកញ្ចក់ជាចម្រៀក, `288 triangles`, ប្រហែល `21 KB`។
  - សរុប `4,976 triangles`, នៅក្រោម budget `10,000` សម្រាប់ greenhouse hero។
- បានទាញយក Python package `bpy 4.5.17` ពី PyPI (`372.8 MB`) ប៉ុន្តែ **NOT VERIFIED / មិនអាចរត់បាន** ព្រោះ container ខ្វះ shared libraries ដូចជា `libXrender.so.1`, `libGL.so.1`, `libICE.so.6`, `libSM.so.6`, `libXi.so.6` និង `libxkbcommon.so.0`។ ដូច្នេះមិនបានបង្កើត `.blend` ឬ `.fbx` ក្នុងបរិស្ថាននេះ។
- `build_conservatory_obj.py` បង្កើត OBJ/MTL; `prepare_in_blender.py` អាចដំណើរការជា Blender desktop script ដើម្បីរៀបចំ PBR materials, រក្សា `.blend` និងព្យាយាម export FBX។
- មិនមាន asset ID ឬឯកសារដែលបានបង្ហោះ។ កុំបញ្ចូល MeshPart ក្នុង Roblox រហូតដល់ម្ចាស់ import, ពិនិត្យ និងអនុញ្ញាត។ Roblox procedural version នៅតែជារូបបង្ហាញក្នុងហ្គេម; custom OBJ គឺជា handoff សម្រាប់ម្ចាស់ import/validate។

## ទំហំ និងសមាមាត្រ

- **Units:** 1 Blender unit = 1 Roblox stud; apply transforms មុន export។
- **Footprint:** ទទឹង `48 studs` តាមអ័ក្ស X; ជម្រៅ `24 studs` តាមអ័ក្ស Z។
- **Eaves:** ប្រហែល `9.5 studs` ខ្ពស់ពីដីដាំ; ridge/apex សរុបប្រហែល `13.7 studs` ខ្ពស់ពីផ្ទៃដី។
- **Side rhythm:** បែងជា 3 bays តាមប្រវែង; បង្គោលសំខាន់ៗតាម X ប្រហែល `-24, -9, 9, 24`។ ទ្វារកណ្ដាលនិងផ្លូវដាំទុកចំហ។
- **Rib rhythm:** ribs កោងស្ដើងតាមទទឹង; spacing ប្រហែល `10–12 studs` តាមបណ្ដោយ។ កុំធ្វើដំបូលជាផ្ទាំងធំគ្មាន glazing bars។
- **Avatar scale check:** ទ្វារចូលត្រូវធំជាង character height; sill និងផ្លូវមិនបង្កជាជំហានខ្ពស់រាំងចលនា។

## សមាសធាតុ modular

1. `Conservatory_Frame_Module`: ស៊ុម wrought-iron បៃតងខ្មៅ, eave posts, curved ribs, ridge beam និង brass collars។
2. `Conservatory_Glass_Module`: glazing panels ដាច់ដោយឡែក និងអាចជំនួសបាន; គែមមិនលើសស៊ុម; transparency មធ្យម ដើម្បីឃើញដំណាំខាងក្នុង។
3. `Conservatory_Base_Module`: plinth ថ្ម Slate/Ivory និងបន្ទះ brass តិចៗ។
4. `Conservatory_Door_Module`: ទ្វារកណ្ដាលទុកចំហ/រចនាឱ្យច្បាស់, មិនភ្ជាប់ hitbox ដែលប៉ះ gameplay។
5. `Conservatory_Trim_Module`: crest, finials និង mullions ជា mesh ឬ Roblox Parts ដាច់ៗតាមតម្រូវការ; កុំបង្កើត bolts តូចៗរាប់រយ។

## ថវិកាគំរូ និង texture

- **Hero item total:** គោលដៅក្រោម `10,000 tris`; frame ប្រហែល `4,000 tris`, glass/base/trim សរុបប្រហែល `6,000 tris`។ កាត់បន្ថយជាងនេះ បើ silhouette មិនបាត់។
- **Texture:** អតិបរមា `1024×1024`; ប្រើ tileable PBR maps តែមួយ set ប្រសិនបើ importer អាចភ្ជាប់ត្រឹមត្រូវ។
- **Maps:** base color, normal និង roughness; metalness សម្រាប់ iron/brass; glass ប្រើ Roblox Glass material ប្រសិនបើ MeshPart glass មិនបង្ហាញត្រឹមត្រូវ។
- **LOD:** hero near-view mesh និង simplified far-view mesh; កុំបង្កើត LOD ច្រើនដោយគ្មានការវាស់ performance។
- **Collision:** collision mesh សាមញ្ញ ឬ existing floor/path; កុំឱ្យ frame/glass ទប់ avatar។ MeshPart `CollisionFidelity`/`RenderFidelity` ត្រូវជ្រើសក្នុង Studio តាម test មិនសន្មតតម្លៃ។

## Material / palette direction

- Iron: `ironDeep` (#29362E) ជាស៊ុមមេ; `metal` (#ACB6BE) តិចសម្រាប់ joint highlights។
- Glass: `glass` (#C3ECFC) និង `glassTint` (#A5DEF6); transparency ត្រូវសាកក្នុង Studio ជាមួយមេឃថ្ងៃ និងយប់។
- Stone: `slate` (#828A92) និង `ivory` (#FAF8F3) សម្រាប់ plinth។
- Brass: `warmGold` (#D6A84E) ជាចំណុចតូចលើ collar/crest; មិនលាបមាសគ្រប់ frame។
- រូបយោង៖ Victorian glasshouse មាន curved roof, wrought-iron frame, glazing bars និងពន្លឺថ្ងៃឆ្លងកញ្ចក់; កុំចម្លង asset ពីហ្គេមផ្សេង។

## Export checklist សម្រាប់អ្នកបង្កើតគំរូ

1. Apply scale/rotation; origin នៅកណ្ដាលបាត greenhouse; axes ត្រូវនឹង X=ទទឹង, Z=ជម្រៅ, Y=ឡើង។
2. Naming: `Conservatory_Frame_v01.fbx`, `Conservatory_Glass_v01.fbx`, `Conservatory_Collision_v01.fbx`; texture មាន prefix ដូចគ្នា។
3. Export FBX ជា modules ដាច់ៗ ឬ `.obj` តែពេល material/UV មិនបាត់; ពិនិត្យ normals និង scale។
4. Import នៅ Studio, ពិនិត្យ transparency/collision/LOD និង performance លើ mid-range phone។
5. ផ្តល់ Roblox asset IDs តែបន្ទាប់ពី owner import និងអនុម័ត; រក្សា IDs ទទេឱ្យ fallback procedural នៅតែដំណើរការ។
