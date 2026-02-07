import { describe, expect, test } from "vitest";
import { isAllowedMarkStatusTransition } from "../src/utils/transitions.js";

describe("isAllowedMarkStatusTransition", () => {
  test("allows active to removed", () => {
    expect(isAllowedMarkStatusTransition("active", "removed")).toBe(true);
  });

  test("allows removed to active", () => {
    expect(isAllowedMarkStatusTransition("removed", "active")).toBe(true);
  });

  test("blocks expired transitions", () => {
    expect(isAllowedMarkStatusTransition("expired", "active")).toBe(false);
  });
});
