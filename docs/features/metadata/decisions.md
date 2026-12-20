# Metadata: decisions

Every decision about this feature, oldest first. Sources: [the architecture file](../../../.agents/ARCHITECTURE.md) and git history.

## D-18: Folder structure is the only metadata for now

Status: decided, 2026-12-19

**Before.** Nothing was built; this is part of the first design.

**Decision.** Plain folder structure is the only metadata for now; albums, tags and search come later. The alternatives and the reason are not recorded.

**Agreed.** At e391999 the architecture file added that the architecture must leave room for albums, tags and search. Where they would live was left as an open question.

**Done.** Nothing yet.

**Changed.** Nothing yet.

**Outcome.** Nothing yet.

## D-22: Albums, tags and search are stored as files under `.neo/` in the bucket

Status: decided, 2026-12-20

**Before.** The architecture file at e391999 said metadata would come later and that the architecture must leave room for it. Open question 2 asked where albums, tags and search live: with no server in direct mode, they would be files under `.neo/` in the bucket, with each client building a local index.

**Decision.** Albums, tags and search will be stored as files under `.neo/` in the bucket, not on the server. The alternatives and the reason are not recorded, except that they then work with no server and no account.

**Agreed.** Each client builds a local index from those files. The format of the files is still open and is to be worked out when albums, tags and search are built.

**Done.** Commit 217fcdc recorded the decision in the architecture file and in the bucket layout wording. Nothing is built.

**Changed.** The open question was replaced by the decision and by a narrower open question about the file format.

**Outcome.** Nothing yet.
