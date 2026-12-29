# Construction and service planning on Android

Choose Play → Start New to preview a campfire on a suggested site. Drag, tap the ground or open the planet map to scout another location. Reset site returns to the suggestion. The 18 m outline follows the terrain. Water and steep slopes block placement. The clock and workshop wait for confirmation. The fire casts warm light within 11 m. Its single shadowless light fades out at landscape scale.

Tap Place campfire to receive one opening shipment and 30 adult settlers (10 men and 20 women). Nearby settlers walk into camp on short dry approaches. They appear at their positions directly if an approach is unsuitable. This opening animation does not run again when loading a save or zooming back in. Tap Build → Camp to return there. Crew assignments to building, repair and production sites still change displayed positions directly. The separate OriginAI world keeps its five founders. Loading an existing independent save preserves its original population and stock.

The settlement advances through 11 ages as both days and completed buildings meet the thresholds in settler_camp.gd. The first transition needs day three and one completed non-route building. The catalog shows the next milestone. A building under repair still counts. The workshop determines age and knowledge for all new commands.

Tap Build and swipe horizontally. Search by name, category, era or ID. The catalog has 118 construction definitions with unlocked buildings first. A tap on a tile selects it and shows the standard material quote. Choose Preview site to review the live site, drag to move, tap terrain to recenter, pinch to change scale and rotate in quarter turns. Use Details for alternative materials and conditional sites. Only Plan submits a blueprint.

The 118 cards comprise 101 of the 2,146 checked building visual IDs, 15 separate campus models and two procedural routes. That leaves 2,045 indexed exteriors outside this construction catalog.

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

Run the headless Godot test game/tests/verify_colony_catalog.gd after staging and importing the normal building packs. The developer preview emulator test also taps Place campfire and checks the opening inventory and rendered roster before exercising the map. Physical devices still need visual review for text and gesture comfort.
