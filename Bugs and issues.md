# OriginFall — Repository Bugs, Issues & Technical Debt Audit

This file catalogs findings from static code analysis, asset inventory audits (`AG-A01` through `AG-A10`), resource/recipe gap analysis (`AG-A05`, `AG-F20`, `AG-F28`), and geometry pipeline checks (`AG-A07`, `AG-A09`, `AG-A10`). Prepared by Antigravity for Dot's review and resolution.

---

## 1. Geometry & LOD Budget Deficits
- **Finding (AG-A07 - Citizen LODs):** 
  - 138 historical citizen archetypes lack `R2` LOD tiers.
  - 194 historical tiers exceed mobile polygon budgets (`R0` > 2,200 tris, `R1` > 650 tris).
  - 11,256 small-area triangle observations detected in historical meshes.
- **Finding (AG-A09 - Vehicle LODs):**
  - 90 civilian vehicle IDs lack `R2` LOD tiers.
  - 35 legacy/priority vehicle models exceed the `R2 <= 200` triangle budget.
- **Resolution Plan:**
  - Execute approved Antigravity Blender generator pipelines (e.g., `ag_a09_blender_generate_vehicle_r2.py` and animal/flora equivalents) on Dot's cloud environment to generate non-destructive, budget-compliant R2 meshes while preserving skinning, UVs, and animation attachments.

---

## 2. Resource Acquisition & Botanical Gaps
- **Finding (AG-A05 / AG-F20 - Botanical Logs):**
  - 6 out of 7 specialized botanical log inputs (`english_oak_log`, `sessile_oak_log`, `white_oak_log`, `northern_red_oak_log`, `eastern_white_pine_log`, `lodgepole_pine_log`) lack authored `PLT` plant ecology profiles in the repository (`scots_pine_log` has a matching visual form witness `PLT-000155` but needs explicit harvest binding).
- **Finding (Advanced Metallurgy & Chemistry):**
  - Certain advanced industrial chains (e.g., aluminum bauxite extraction, specialized chemical inputs) require finite geological source definitions rather than generic substitutions.
- **Resolution Plan:**
  - Add explicit authoring entries for missing botanical species in plant collection catalogs and establish finite source acquisition rules rather than generic fallback proxies.

---

## 3. Reference-Only Plan Promotion & Catalog Gating
- **Finding (AG-A03 / AG-A02):**
  - Over 1,500 plans remain in reference-only status. Blanket promotion risks bypassing construction worker property checks, finite storage custody, or era prerequisite gates.
- **Resolution Plan:**
  - Adjudicate reference plans through closed-loop review ledgers (`antigravity/integration_proposals/AG-A03-reviewed/`), ensuring every promoted building links to real valid producers, finite storage capacity, and appropriate research/era gates.

---

## 4. Building Foundation & Transform Alignment
- **Finding (AG-A10 - Building Alignments):**
  - 3,402 meshes sit below ground (`Y_min < 0`) and 316 above ground (`Y_min > 0.001`), with 2,626 centered offsets across 96 packs. While many represent intentional foundations, wetlands, or stilts, some require origin normalization.
- **Resolution Plan:**
  - Verify intentional foundation tags and correct any non-intentional origin offsets during stage export and model ingestion.

---

## 5. Summary of Future Work & Validation Tools
- Added static validation tools for research DAGs (`AG-F27`) and recipe production networks (`AG-F28`) under `future_work/antigravity/ag_f27_f28/` with full test coverage (`python3 future_work/antigravity/ag_f27_f28/test_validators.py`).
- Added post-V1 catalog role worksheets (`AG-F01`) and raw resource acquisition-gap worksheets (`AG-F20`) under `future_work/antigravity/ag_f01_f20/`.
