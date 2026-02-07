import { describe, expect, test } from "vitest";
import { normalizeArtistName, extractEmailDomain } from "../src/utils/normalize.js";

describe("normalizeArtistName", () => {
  test("trims, collapses spaces, and uppercases", () => {
    expect(normalizeArtistName("  blue   tag  ")).toBe("BLUE TAG");
  });
});

describe("extractEmailDomain", () => {
  test("extracts lowercase domain", () => {
    expect(extractEmailDomain("User@Demo.EDU")).toBe("demo.edu");
  });

  test("throws for invalid email", () => {
    expect(() => extractEmailDomain("invalid")).toThrow();
  });
});
