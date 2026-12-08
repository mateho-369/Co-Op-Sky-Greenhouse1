# PHASE 1 — គោលការណ៍ណែនាំ Icon និង Thumbnail

## គោលបំណង

ឱ្យអ្នកមើលយល់ភ្លាមថា នេះជាហ្គេមកសិកម្មសហការលើកោះអណ្ដែត ហើយ Conservatory/Greenhouse ជាចំណុចសំខាន់។ រូបផ្សព្វផ្សាយគួរតែត្រូវនឹងអ្វីដែលអ្នកលេងពិតជាឃើញក្នុង Roblox Studio។

## ឯកសារដែលមានស្រាប់

- `public/roblox-assets/roblox-game-icon-512.png` — **VERIFIED:** `512×512` pixels។ បង្ហាញ greenhouse, កោះ និង dragon companion ជាតួសំខាន់។
- `public/roblox-assets/roblox-thumbnail-16x9.png` — **VERIFIED:** `1920×1080` pixels។ បង្ហាញ greenhouse នៅកណ្ដាល និងកោះ/តំបន់ផ្សេងៗជុំវិញ។
- ឯកសារដូចឈ្មោះក្នុង `roblox-repo/assets/` មានទំហំដូចគ្នា។
- **NOT VERIFIED:** មិនបានបញ្ជាក់ថារូបទាំងនេះជារូបថតពី Roblox runtime ឬថាមានសិទ្ធិបង្ហោះក្នុង Roblox experience ទេ។ ដូច្នេះ មិនបានកែ ឬបង្ហោះរូបទាំងនេះ។

## គោលការណ៍ Icon

- ទុក greenhouse និងកោះឱ្យធំ និងនៅកណ្ដាល; តួអង្គបន្ថែមអាចជួយបង្ហាញភាពរស់រវើក ប៉ុន្តែមិនគួរបាំងរូបអគារ។
- សាកមើលនៅទំហំតូច ដើម្បីឱ្យទម្រង់ផ្ទះកញ្ចក់ និងពណ៌កសិដ្ឋាននៅតែអាចសម្គាល់បាន។
- កុំដាក់អក្សរច្រើន, តម្លៃ, ឬសេចក្តីសន្យាដែលមិនអាចផ្ទៀងផ្ទាត់ពីក្នុងហ្គេម។
- ប្រើពណ៌ `Forest Green`, `Slate`, `Berry`, `Ivory` និងមាសកក់ក្តៅឱ្យស្របនឹង `GameConfig.Palette`។

## គោលការណ៍ Thumbnail

- ប្រើរូបពី Roblox Studio បន្ទាប់ពី owner test ដើម្បីឱ្យរូបផ្សព្វផ្សាយត្រូវនឹងពិភពពិត។
- បង្ហាញ greenhouse និងដំណាំជាចំណុចសំខាន់; អាចដាក់អ្នកលេងសហការដាំ ឬប្រមូលផលជាចំណុចបន្ថែម។
- ទុកកោះផ្សេងៗ, Quarry ឬ Citadel ជាផ្ទៃខាងក្រោយប៉ុណ្ណោះ លុះត្រាតែវាមានក្នុង build ដែលបានសាកល្បង។
- ពិនិត្យថា UI មិនបាំងមុខតួអង្គ, greenhouse ឬចំណុចសំខាន់។ កុំប្រើឈ្មោះហ្គេមផ្សេង, ស្លាកផ្សេង ឬរូបដែលធ្វើឱ្យអ្នកលេងយល់ថាមានមុខងារមិនទាន់មាន។

## Item 10 audit — current local art (2026-12-07)

No image files were edited, replaced, or uploaded. The existing files were inspected visually and their PNG dimensions checked from the file headers:

| Asset | Dimensions | Visual-fit notes |
|---|---:|---|
| `public/roblox-assets/roblox-game-icon-512.png` | 512×512 | Square crop keeps the glasshouse and floating island central; the dragon is a clear secondary hero. Rainbow, glow, and fine garden details make it lively, though the detailed illustration may simplify at very small display sizes. |
| `public/roblox-assets/roblox-thumbnail-16x9.png` | 1920×1080 | 16:9 composition puts the greenhouse island in the center and gives quarry, market, and citadel supporting positions around it. The large dragon and bright rainbow compete somewhat for attention; small props will be lost at mobile preview size. |

The matching copies under `roblox-repo/assets/` are byte-identical to the files under `public/roblox-assets/`. They are concept/promo illustrations, **not verified Roblox Studio screenshots**. The build’s runtime appearance, depiction of every structure, source/artist provenance, and rights for Roblox publication remain unverified. A local download link or a “publish” guide entry is not approval to upload.

## Before any Roblox upload

1. Test the current experience in Roblox Studio and capture the actual build; compare greenhouse, islands, dragon, quarry, market, and citadel silhouettes against the artwork.
2. Check the current Creator Dashboard image requirements at upload time.
3. Confirm source and publication rights for every depicted image/character; if unclear, do not upload.
4. Review both assets at small/mobile sizes and obtain the owner’s explicit approval before changing or publishing them.
