# Citizen presentation handoff (not native integration)

Use the checked visual registry and bounded presenter as a read-only consumer of
authoritative entity snapshots. The renderer must never create population,
names, relationships, inventory or health. Supply a lossless world/entity ID
and appearance seed as strings, explicit SPC species ID, visual body category
and age stage, display name, position and presentation action. Exact canonical
founder bindings are reserved for their identities. Unsupported fields are
reported rather than guessed.

OriginAI main 57006902510bafee3cd13be117769c34ccfc983e exposes bounded
v20 spatial view, display_name and human/genome queries. A reproductive role
is not a visual-sex field. Arbitrary synthetic species numbers are not the
approved 15-species SPC catalog. Explicit mapping and age-stage semantics are
required before binding native citizens. Names need not be globally unique;
identity must be. The existing synthetic workforce bridge is a separate
district scenario, not the canonical five-founder world's population registry.
Keep it intact and do not fabricate canonical citizens from its slots.

OriginAI spatial coordinates use 100 m cells in a planar address space;
OriginFall uses a spherical 10 trillion km² world. A deterministic versioned
geography/coordinate and terrain mapping is required. Shared seed alone does
not imply identical geography. Resource IDs, units, ownership, atomic transfer,
clock and save authority require explicit contracts. The visual renderer can be
tested independently without those contracts. Do not claim gameplay integration
or physical Android performance from the imported model QA.

## Tested ABI20 handoff (OriginAI main 88001c2a5193cd22e1d22a5ab51b93b9ff556398)

The new additive `originai_v20_citizen_view` exports bounded completed-day
records including real name, canonical founder ordinal, human life stage,
appearance seed and body-presentation category. Body category is a stable
art selection, not a biological sex or gender field. For generated humans
it uses the stored appearance seed, never reproductive role.
`originai_citizen_page_adapter.gd` checks the copied JSON records, rejecting
float IDs, duplicate IDs and spoofed founders. It maps only canonical
human species, adult (5) and child (3), and a supported body category to
the existing visual resolver. Other stages/species are explicitly unbound;
native cell coordinates are retained as metadata, not treated as OriginFall
world coordinates. Births, deaths, terrain, resources, work and time remain
owned by the actual simulation, not this adapter.

Actual compiled OriginAI release fixture `tools/integration/citizen_snapshot_fixture.c`
generated the retained `verification/citizens/native_view_fixture.json`.
It includes 5 canonical founders and 32 synthetic residents, paginated
from real native calls; 36 adults resolve with their original names and
stable distinct visual signatures, one elder is explicitly unbound.
Godot 4.8 `character_qa/verify_native_citizen_contract.gd`: **128 checks,
0 failures**; exact source fixture retained. This is a tested data handoff,
not a loaded native extension or gameplay integration. Newborn, young child,
adolescent and elder art and explicit nonhuman species mappings still need
their own acceptance; they must not be silently substituted.

## Follow-up: human elder support

Human native life stage 6 now resolves to a dedicated human elder group
(male-shaped/female-shaped, two independently modeled variants each).
No existing adult/child row or founder binding changed; canonical founders
must still arrive and be presented within their established adult stage.
No embryo, infant, young-child, adolescent or nonhuman elder fallback.
The original real 37-row native fixture now resolves all 37 names and
distinct visual signatures, including the elder, with 132 Godot checks
and zero failures. No simulation ageing changes. This supersedes only
the elder visual gap above; no native game integration has occurred.
The [local coordinate frame](originai_local_coordinate_contract.md) binds
presentation coordinates without assuming native and OriginFall terrain match.
