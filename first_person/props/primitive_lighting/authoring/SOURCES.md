# Five original primitive lighting props — first-person candidate variants
All are existing visual IDs from the authorized source pack `assets/runtime/lighting/Lighting_Primitive_001.glb`, SHA-256 `18648f911c1e99426d1a4b9224b1f9111d58dc6b11d77bca02a3216f34b2e70b`. Original lit/off R0 meshes were actually extracted and examined. The authoring script records exact original off body bounds and lit flame extents; only ground height is corrected, preserving horizontal pivot and state-independent body positions.

- LGT-000007: covered terracotta ember carrier, dark closed ceramic cover, curved pale timber carrying loop, six recessed decorative amber panels.
- LGT-000008: distinct pale stone shallow oval saucer, dark scenic wick and actual concavity.
- LGT-000009: asymmetric fluted ivory shell, natural ridged shell interior and actual shallow concavity.
- LGT-000013: salmon fired clay open bowl and spout, sculpted dark wick detail.
- LGT-000014: round warm bronze basin, green-patinated elongated spout and high curved carry loop.

Each ID has editable lit/off Blender masters and six actual independent GLBs (R0/R1/R2 × lit/off). State variants do not count as separate primary assets. Geometry of each pair is exactly identical for its body; only the decorative emissive panels or small flame mesh appear in lit mode. Neither state contains dynamic light nodes, physics, real combustion systems, or invented animation. Normal and roughness maps use original procedural materials at 512/256/128 maximum runtime map sizes. Actual GLB geometry rays check 12 real bowl cavities per state pair and the closed ember carrier cover, with six separate decorative recessed emissive groups. CI verifies exact triangle geometry hashes across all 15 state pairs and 30 imported GLBs. Existing city-builder asset packs and gameplay remain untouched. No physical Android or gameplay integration claim.
