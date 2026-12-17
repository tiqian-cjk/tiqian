import assert from "node:assert/strict";
import test from "node:test";

// Keep this entry point in its own test file. Loading the paragraph engine first
// can hide an import cycle during construction of the default boundary groups.
import { BoundaryGroups } from "@tiqian/engine/org/tiqian/layout/BoundaryGroups";

test("boundary groups can load before the line breaker", () => {
  const empty = BoundaryGroups.Empty;
  assert.equal(empty.beforeMandatory.size(), 0);
  assert.equal(empty.beforeSpaces.size(), 0);
  assert.equal(empty.across(0), null);
});
