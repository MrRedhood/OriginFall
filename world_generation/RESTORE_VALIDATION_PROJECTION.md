# Internal persistence reference walk
The actual construction and local rainwater/felt recovery validators used to
deep-copy the entire production job history (up to 50,000 jobs) and construction
also copied every reservation merely to inspect its ID. The authoritative
production owner now offers a separate internal validation request: a copied
job-ID array in original order, one fresh seven-scalar job reference at a time,
and a copied reservation-ID array. This is not the public workshop display
protocol; it is used exclusively during trusted local save cross-validation.
No internal mutable objects, reservation requirements, or private receipt IDs
are exposed by the job reference. Existing historical full snapshot, save
formats, receipts, production and water accounting are unchanged. The generic
construction provider fallback retains the old full snapshot validation.
Construction still validates every job/station, required service proof,
active crew, expected receipt and unreferenced construction reservation.
Water still rejects missing, mismatched, or unproven felt receipts/jobs.

Actual 317/317 production boundary assertions include 10,002 real jobs:
every one of the seven copied scalar fields exactly matches the original
validated full history, original iteration order, copy-only mutation rejection,
same reservation ID sequence and unchanged authoritative state. Equivalent JSON
bytes: prior full job history3,160,612; IDs170,029; at most159 bytes per
individual copied validation row in that fixture. This is serialized data
volume, not process RAM or a speed improvement guarantee. Actual per-row field
comparison over all10,002 rows108,938µs in one host observation (includes
test comparisons and JSON length). The validator never retains the whole
job-reference table in addition to the owner. Actual local water141/141,
save recovery55/55, and construction spatial1136/1136 passed. No physical
Android performance claim or OriginAI integration.
