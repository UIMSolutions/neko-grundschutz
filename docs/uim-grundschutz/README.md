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


## Review a mixed inventory

Run `grundschutz legacy-review --project project-1 --input inventory.csv` with
the header below. Supply one source installation and one existing project per
file. Only sourceId and projectId are required for each row. Leave uncertain
fields empty, retaining the delimiters. A missing pool is reported as unknown.

The JSON report lists the source key, 1-based data record, pool decision,
candidate kinds and review action. It omits names, descriptions and assessment
text. Treat the remaining identifiers as sensitive. Decision counts include
all rows. The separate duplicateRows counter includes every occurrence of a
repeated (pool, sourceId) pair. Resolve these before preparing the ledger.
A successful review command means the report was generated. Only the subsequent
preview validates target IDs, classifications and protection levels.

## Preview a reviewed ledger

Use one UTF-8 comma-separated file per source system and project. Keep the
original ledger for reconciliation. The first two columns identify the source
within that scope. Assign a unique target ID explicitly. Example:

```csv
pool,sourceId,ID,projectId,name,kind,description,confidentiality,integrity,availability,protectionRationale
bsi_system,0007,asset-7,project-1,Controller,icsSystem,,normal,high,normal,Production dependency
```

With the full ID of an existing project, run this against a disposable copy
of the data. Use a fresh output path to avoid truncating an existing file.

```sh
grundschutz legacy-preview --project project-1 --input reviewed.csv > preview.csv
grundschutz import targetObjects --input preview.csv --format csv --mode create --dry-run
```

The preview checks the entire ledger against the embedded pool mapping and
runs the existing create-only import with rollback. It writes target CSV only
after success. Keep manual and ambiguous cases in a separate review queue.
Do not use the project override when importing the reviewed CSV. Review IDs
and take a backup before explicitly committing via the normal import command.

For manual ownership reconciliation, use the existing
[UIM Domains identity types](https://github.com/UIMSolutions/uim-domains/tree/1d116edd27cdb7f3712047b824d0da4dc6f9db92/packages/domain/source/uim/domains/domain/types/ids)
in downstream adapters. Preserve tenant and organization context separately.
