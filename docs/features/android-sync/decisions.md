# Android sync: decisions

Every decision about this feature, oldest first. Sources: [the architecture file](../../../.agents/ARCHITECTURE.md) and git history.

## D-26: Android sync is one-way, phone to storage

Status: decided, 2026-12-20 (was P-08, proposed 2026-12-19)

**Before.** The architecture file at e391999 said under "What the app does": "Not confirmed, `[proposed]`: sync is one-way, phone to storage. Deleting a photo on the phone does not delete it from the storage." The log row was P-08, and the Android rules asked to check with the owner before relying on the opposite. Open question 6 asked "Is Android sync one-way?".

**Decision.** Sync is one-way, phone to storage. Deleting a photo on the phone keeps the file in the storage. The alternatives and the reason are not recorded, except that the storage acts as a backup.

**Agreed.** Never delete from the storage because a photo disappeared from the phone. Commit 217fcdc rewrote the existing Android rule on sync direction to say so, citing D-26.

**Done.** Commit 217fcdc moved the row from P-08 to D-26, rewrote the "Sync direction" bullet as decided, updated the Android rules and removed open question 6. Sync itself is not built.

**Changed.** The architecture file and the Android rules now treat the direction as decided, not as a proposal.

**Outcome.** Nothing yet.
