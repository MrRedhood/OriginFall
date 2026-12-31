# Protected input stock for repeat production

The existing manual-workshop **Repeat to stock target** panel now lets the player optionally select one exact input of the selected recipe and the amount to keep available before another automated batch starts. The actual recipe's entire normal input requirement is subtracted from current unreserved stock. An already reserved batch or local cache is not mistaken for available stock. If the chosen floor would be breached, the repeat rule reports the exact resource, available quantity, required input and retained floor and waits without creating a job or receipt.

This is a per-station, per-rule admission guard, not a newly reserved inventory pool, general market policy or a global lock. Other deliberate manual commands or independent systems may consume their own eligible resources. The existing production owner still owns the quote, input escrow, worker assignment, conversion, output capacity, cancellation and final receipt. The current maximum 24 repeat rules, existing deterministic order, shared output targets and resumable daily work budgets are unchanged.

Old repeat rules maintain their seven-field nested schema 1; schema 2 appears only if at least one explicit two-field reserve is present. The ordinary outer save schema remains unchanged. Restore validates that the chosen input actually belongs to the exact supported recipe, that the floor is an integral positive bounded quantity, and that the nested schema agrees with the presence of reserve fields. Existing manual and unguarded repeat rules continue without a new restriction.

## Actual Godot 4.8 host test

The focused ordinary-workshop test passed 96 checks. It harvested 240 actual finite oak logs, constructed two actual hearths and used the real touch panel to save a rule that retained 230. First repeat queued one normal 10-log batch; the second rule with a different output goal correctly waited after the first escrow depleted available timber. Actual checksummed save during the guarded partial pass restored at budgets 1/48 and matched exact production and policy states. Explicitly reducing the retained threshold to 220 allowed another batch and no third; final 220 logs, 10 green-firewood units and 4 bark units, valid ledger. Invalid input IDs, malformed floors, incomplete policy pairs and corrupted saved schema/guard were rejected. Removing the reserve returned to the original nested schema. Four further checks verified that updating a shared target propagates the target only, never another station’s independent retained floor or pause.

Existing full quota regression: 190/190 passed, including legacy schema 1, exact partial resume, touch-layout bounds, pause/stop, output saturation and actual refund. Total 286 checks, zero failures.

No physical Android performance certification is inferred from these host results.
