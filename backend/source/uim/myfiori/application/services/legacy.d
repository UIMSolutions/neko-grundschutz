/// Inventory and conversion of single-project legacy ledgers.
module uim.myfiori.application.services.legacy;

@safe:

import std.algorithm : canFind;
import std.array : split;
import std.conv : to;
import std.string : strip;
import uim.myfiori.application.services.csv : parseCsv, writeCsv;
import uim.myfiori.domain.exceptions : ValidationException;

enum ledgerHeader = "pool,sourceId,ID,projectId,name,kind,description,confidentiality,integrity,availability,protectionRationale";

private struct PoolRule {
  string decision;
  string[] kinds;
}

private PoolRule[string] poolRules() {
  PoolRule[string] rules;
  auto mapping = parseCsv(import("pools.csv"));
  foreach (rule; mapping[1 .. $])
    rules[rule[0]] = PoolRule(rule[3], rule[2].length ? rule[2].split("|") : []);
  return rules;
}

private string[][] ledgerRows(string content, string projectId) {
  auto rows = parseCsv(content);
  auto header = ledgerHeader.split(",");
  if (!projectId.strip.length || rows.length < 2 || rows[0] != header)
    throw new ValidationException("Expected a project and a non-empty legacy ledger with the documented header");

  foreach (i, row; rows[1 .. $]) {
    auto prefix = "Ledger record " ~ (i + 1).to!string ~ ": ";
    if (row.length != header.length)
      throw new ValidationException(prefix ~ "unexpected column count");
    if (row[3] != projectId)
      throw new ValidationException(prefix ~ "project mismatch");
    if (!row[1].strip.length || row[1].strip != row[1])
      throw new ValidationException(prefix ~ "missing or untrimmed sourceId");
  }
  return rows[1 .. $];
}

struct ReviewEntry {
  size_t record;
  string pool;
  string sourceId;
  string decision;
  string[] candidateKinds;
  string action;
  bool duplicate;
}

struct LegacyReview {
  string projectId;
  ReviewEntry[] records;
  size_t candidates;
  size_t classify;
  size_t manual;
  size_t unknown;
  size_t duplicateRows;
}

private string manualAction(string pool) {
  switch (pool) {
    case "bsi_organization": return "Verify the organization in the authenticated tenant";
    case "bsi_department": return "Verify the parent organization and department reference";
    case "bsi_person": return "Review directory match separately from account provisioning";
    case "bsi_information": return "Retain information owner and process associations";
    case "bsi_information_domain": return "Check the information domain against project scope";
    default: return "Review source provenance";
  }
}

/// One installation per ledger. Mark every occurrence of a repeated source key.
LegacyReview reviewLegacyObjects(string content, string projectId) {
  auto rows = ledgerRows(content, projectId);
  auto rules = poolRules();
  size_t[string][string] counts;
  foreach (row; rows) counts[row[0]][row[1]]++;

  LegacyReview result;
  result.projectId = projectId;
  foreach (i, row; rows) {
    auto entry = ReviewEntry(i + 1, row[0], row[1]);
    if (auto rule = entry.pool in rules) {
      entry.decision = rule.decision;
      entry.candidateKinds = rule.kinds;
    } else entry.decision = "unknown";
    switch (entry.decision) {
      case "candidate":
        result.candidates++;
        entry.action = entry.pool == "bsi_network"
          ? "Confirm network segment or hold for communication link review"
          : "Confirm object kind and protection assessment";
        break;
      case "classify":
        result.classify++;
        entry.action = "Select the system kind from inventory evidence";
        break;
      case "manual":
        result.manual++;
        entry.action = manualAction(entry.pool);
        break;
      default:
        result.unknown++;
        entry.action = "Verify the original pool before classification";
    }
    entry.duplicate = counts[entry.pool][entry.sourceId] > 1;
    if (entry.duplicate) {
      result.duplicateRows++;
      entry.action = "Reconcile duplicate source records first. " ~ entry.action;
    }
    result.records ~= entry;
  }
  return result;
}

string prepareLegacyObjects(string content, string projectId) {
  auto rows = ledgerRows(content, projectId);
  auto header = ledgerHeader.split(",");
  auto rules = poolRules();
  bool[string][string] sources;
  bool[string] targets;
  string[][] items;
  foreach (i, row; rows) {
    auto prefix = "Ledger record " ~ (i + 1).to!string ~ ": ";
    foreach (j; [2, 4, 5, 7, 8, 9]) {
      if (!row[j].strip.length || row[j].strip != row[j])
        throw new ValidationException(prefix ~ "missing or untrimmed " ~ header[j]);
    }
    auto rule = row[0] in rules;
    if (!rule || !["candidate", "classify"].canFind(rule.decision) || !rule.kinds.canFind(row[5]))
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
