# Refined-metal stock visual resolver

12 alternate surfaces, **0 new primary assets**. Exact geometry reused from checked PRS-000182 cast-ingot stock with original oriented triangle coordinate hashes. Existing wrought-iron and titanium sponge representations remain mapped separately. Surface colors and roughness are illustrative art values, not measured characteristics or a material-identification reference. All runtime LODs retain their original mesh triangle counts. Real Blender reopen and Godot GLB import verified; actual physical Android FPS and resource gameplay remain unverified.

Resolve canonical resource IDs through the exact mapping before choosing R0, R1 or R2. Load only the selected material variant and LOD; do not instantiate every variant. Do not use default copper tint for aluminum, steels or other mapped metals. A resource's inventory identity and production recipe remain independent of visual reuse. Unknown IDs must be identified explicitly.

| Resource ID | Primary ID | R0 node |
|---|---|---|
| tin_ingot | PRS-000182 | PRS-000182_TIN_R0 |
| bronze_ingot | PRS-000182 | PRS-000182_BRONZE_R0 |
| cast_bronze | PRS-000182 | PRS-000182_BRONZE_R0 |
| pig_iron | PRS-000182 | PRS-000182_PIG_IRON_R0 |
| carbon_steel | PRS-000182 | PRS-000182_CARBON_STEEL_R0 |
| cast_iron | PRS-000182 | PRS-000182_CAST_IRON_R0 |
| stainless_steel | PRS-000182 | PRS-000182_STAINLESS_STEEL_R0 |
| tool_steel | PRS-000182 | PRS-000182_TOOL_STEEL_R0 |
| aluminum_ingot | PRS-000182 | PRS-000182_ALUMINUM_R0 |
| zinc_ingot | PRS-000182 | PRS-000182_ZINC_R0 |
| lead_ingot | PRS-000182 | PRS-000182_LEAD_R0 |
| nickel_ingot | PRS-000182 | PRS-000182_NICKEL_R0 |
| brass_ingot | PRS-000182 | PRS-000182_BRASS_R0 |
| refined_copper | PRS-000182 | PRS-000182_R0 |
| copper_ingot | PRS-000182 | PRS-000182_R0 |
| wrought_iron | PRS-000183 | PRS-000183_R0 |
| titanium_sponge | PRS-000184 | PRS-000184_R0 |

Tungsten carbide is unresolved as a material-specific visual: do not misrepresent it with cast ingot art.
