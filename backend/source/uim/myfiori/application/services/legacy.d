/// Convert a reviewed, single-project ledger into the regular create-only CSV.
module uim.myfiori.application.services.legacy;

@safe:

import std.algorithm : canFind;
import std.array : split;
import std.conv : to;
import std.string : strip;
import uim.myfiori.application.services.csv : parseCsv, writeCsv;
import uim.myfiori.domain.exceptions : ValidationException;

enum ledgerHeader = "pool,sourceId,ID,projectId,name,kind,description,confidentiality,integrity,availability,protectionRationale";

string prepareLegacyObjects(string content, string projectId) {
  auto rows = parseCsv(content);
  auto header = ledgerHeader.split(",");
  if (!projectId.strip.length || rows.length < 2 || rows[0] != header)
    throw new ValidationException("Expected a project and a non-empty legacy ledger with the documented header");

  string[][string] allowed;
  auto mapping = parseCsv(import("pools.csv"));
  foreach (rule; mapping[1 .. $]) {
    if (rule[3] == "candidate" || rule[3] == "classify")
      allowed[rule[0]] = rule[2].split("|");
  }

  bool[string][string] sources;
  bool[string] targets;
  string[][] items;
  foreach (i, row; rows[1 .. $]) {
    auto prefix = "Ledger record " ~ (i + 1).to!string ~ ": ";
    if (row.length != header.length)
      throw new ValidationException(prefix ~ "unexpected column count");
    foreach (j; [0, 1, 2, 3, 4, 5, 7, 8, 9]) {
      if (!row[j].strip.length || row[j].strip != row[j])
        throw new ValidationException(prefix ~ "missing or untrimmed " ~ header[j]);
    }
    if (row[3] != projectId)
      throw new ValidationException(prefix ~ "project mismatch");
    auto kinds = row[0] in allowed;
    if (!kinds || !(*kinds).canFind(row[5]))
      throw new ValidationException(prefix ~ "pool and kind require manual review");
    if (auto ids = row[0] in sources)
      if (row[1] in *ids)
        throw new ValidationException(prefix ~ "duplicate source identity");
    if (row[2] in targets)
      throw new ValidationException(prefix ~ "duplicate target ID");
    sources[row[0]][row[1]] = true;
    targets[row[2]] = true;
    items ~= row[2 .. $];
  }
  return writeCsv(header[2 .. $], items);
}
