# Migrating from uim-grundschutz

[Source snapshot](https://github.com/UIMSolutions/uim-grundschutz/tree/f9577ab85578305d54e6383ae61553ca5fdf2443) · [Pool mapping](pools.csv) · [Exchange implementation](../../backend/source/uim/myfiori/application/services/exchange.d)

The archived D library describes entity types. It contains no production records. Use the existing Neko backend for new projects. The CSV describes the nine constructor pool names, not an import payload. A pool is a source hint, not proof of the record type. Some constructors bypass the pool assignment.

## Decide what to carry forward

* **candidate** — Verify the record and project before creating a target object of the indicated kind. A network segment that actually represents a link needs separate review for `communicationLink`.
* **classify** — Choose exactly one of the pipe-separated system kinds from the inventory. Leave uncertain systems pending.
* **manual** — Review the information domain against the project's scope. Keep information assets and their process associations separately where the object model cannot express them. Resolve organizations, departments and people against ownership records. A person record grants no login or permissions.

The separate structure analysis classes contain a building candidate (`building`). The legacy file `room.d` declares `DBSIPerson`. Require independent evidence before assigning `room`. The two trees `data/` and `classes/entities/` contain duplicate definitions. Match records by source, scope and stable ID rather than importing a second copy by class name.

## Rehearse a transfer

1. Export and retain a backup. Inventory distinct source IDs per pool and record unresolved relationships. Confirm the target project's scope and write status.
2. Keep a source-to-target ID ledger. Supply the verified project ID, name, kind, description, confidentiality, integrity, availability and protection rationale. The exchange code defaults missing kind to `itSystem` and missing protection levels to `normal`. Stop for review if these values are unknown.
3. Run the existing entity import for `targetObjects` with `dryRun=true` against an isolated copy. Inspect failures and confirm that the inventory is unchanged. Before committing a reviewed batch, reconcile every source ID as mapped, merged with a documented duplicate, or held for review.
4. Compare the resulting project export with the ledger. Reassess requirements and risks in their own workflows. An object mapping does not establish compliance.

The source manifest declares MIT while the repository LICENSE contains Apache-2.0. Preserve the original notices and clarify the applicable terms before reusing code. No legacy implementation or old DUB dependency is bundled here.
