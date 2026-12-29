# Construction and service planning on Android

New independent worlds begin with 30 adults around a campfire. Tap Build → Camp to return there. The workshop assigns crew to building, repair and production sites. Positions reflect assigned work without simulating travel or autonomous professions. The separate OriginAI world keeps its five founders. Loading an existing independent save preserves its original population and stock.

The settlement advances through 11 ages as both days and completed buildings meet the thresholds in settler_camp.gd. The first transition needs day three and one completed non-route building. The catalog shows the next milestone. A building under repair still counts. The workshop determines age and knowledge for all new commands.

Tap Build and swipe horizontally. Search by name, category, era or ID. The catalog has 118 construction definitions with unlocked buildings first. A tap on a tile selects it and shows the standard material quote. Choose Preview site to review the live site, drag to move, tap terrain to recenter, pinch to change scale and rotate in quarter turns. Use Details for alternative materials and conditional sites. Only Plan submits a blueprint.

The 1600 × 1440 WebP sheet uses ten columns of 160 × 120 cells. IDs follow the exact order in colony_art.gd. Each image is a projected R0 exterior with the model's own texture or vertex colors. The two procedural routes use symbols. Native camp cards use the shelter and storage models supported by OriginAI. No independent construction command is sent to a native camp.

The translucent exterior uses the existing bounded asynchronous pack loader. While waiting for a model, the terrain outline remains usable. A colored grid follows the proposed footprint and interpolates the corner samples. It is a visual aid. Existing authoritative checks own placement. A cyan ribbon shows service planning distance. Distances are illustrative design choices in metres, measured to operational home centers. Roads, staffing, travel time and medical outcomes are outside this estimate.

| Service | Planning radius |
|---|---:|
| General hospital or ambulance depot | 200 m |
| Schoolhouse | 140 m |
| Restoration Infirmary | 180 m |
| Village meeting shelter | 120 m |
| Rainwater catchment | 70 m |
| Village latrine | 60 m |
| River or lake treatment works | 150 m |
| Arcane or applied science university | 200 m |

The three survey meshes are geometry-only R0 extracts from assets/runtime/buildings/priority/Priority_Civic_003.glb, models PBL-000039, PBL-000040 and PBL-000045. The schoolhouse unlocks in the Classical era, the hospital in Industrial and the ambulance depot in Modern. Before unlocking, these cards allow range surveys only. Afterwards their construction commands use staged materials, labor, wear, repairs and saved records. Construction and damage use tinted versions of the lower detail meshes. Medical treatment, ambulance dispatch and education effects remain outside the independent workshop.

Run the headless Godot test game/tests/verify_colony_catalog.gd after staging and importing the normal building packs. Physical devices still need visual review for text and gesture comfort.
