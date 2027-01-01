module legacy_test;

version (GrundschutzUnittest):

import std.exception : assertThrown;
import std.string : replace;
import uim.myfiori.application.dtos;
import uim.myfiori.application.services.legacy;
import uim.myfiori.bootstrap;
import uim.myfiori.domain.exceptions;

private enum row = "bsi_system,0007,target-7,p1,Controller,icsSystem,,normal,high,normal,Production dependency\n";

unittest {
  auto app = DApplicationContainer.inMemory;
  auto p = app.projects.create(CreateProjectInput("Example", "", "Scope", "Owner")).ID;
  auto csv = prepareLegacyObjects(ledgerHeader ~ "\n" ~ row.replace(",p1,", "," ~ p ~ ","), p);
  auto report = app.exchange.importEntities("targetObjects", "csv", csv, "create", true, p);
  assert(!report.committed && report.failed == 0 && report.created == 1);
  assert(app.targetObjects.list(p).length == 0);
  assert(app.exchange.importEntities("targetObjects", "csv", csv).committed);
  assert(app.targetObjects.get("target-7").kind == "icsSystem");
  assert(app.exchange.importEntities("targetObjects", "csv", csv, "create", true, p).failed == 1);
}

unittest {
  foreach (bad; [row.replace("bsi_system", "bsi_person"), row.replace("bsi_system", "unknown"),
      row.replace("icsSystem", "application"), row.replace("icsSystem", ""),
      row.replace("high", ""), row.replace("p1", "p2"), row.replace("target-7", ""),
      row ~ row.replace("target-7", "target-8"), row ~ row.replace("0007", "0008")])
    assertThrown!ValidationException(prepareLegacyObjects(ledgerHeader ~ "\n" ~ bad, "p1"));
}

unittest {
  import uim.myfiori.application.services.csv : writeCsv;
  import std.array : split;
  string[][] rows;
  foreach (pool; ["bsi_person", "bsi_department", "bsi_information", "bsi_information_domain",
      "bsi_organization", "bsi_system", "bsi_process", "bsi_network", "bsi_applications",
      "unknown", "bsi_person"])
    rows ~= [pool, "0007", "", "p1", "", "", "", "", "", "", ""];
  auto csv = writeCsv(ledgerHeader.split(","), rows);
  auto review = reviewLegacyObjects(csv, "p1");
  assert(review.records.length == 11 && review.duplicateRows == 2);
  assert(review.records[0].duplicate && review.records[10].duplicate);
  assert(!review.records[1].duplicate && review.records[1].sourceId == "0007");
  assert(review.manual == 6 && review.classify == 1 && review.unknown == 1 && review.candidates == 3);
  assert(review.records[5].candidateKinds == ["itSystem", "icsSystem", "iotSystem"]);
  assert(review.records[9].decision == "unknown");
  assertThrown!ValidationException(reviewLegacyObjects(csv, "p2"));
  assertThrown!ValidationException(reviewLegacyObjects(csv.replace("0007", ""), "p1"));
  assertThrown!ValidationException(prepareLegacyObjects(csv, "p1"));
}
