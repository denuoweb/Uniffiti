import { describe, expect, test } from "vitest";
import { haversineDistanceMeters } from "../src/utils/geo.js";

describe("haversineDistanceMeters", () => {
  test("returns zero for same coordinates", () => {
    expect(haversineDistanceMeters(10, 10, 10, 10)).toBeCloseTo(0, 6);
  });

  test("returns expected rough distance", () => {
    const distance = haversineDistanceMeters(37.7749, -122.4194, 37.7750, -122.4194);
    expect(distance).toBeGreaterThan(10);
    expect(distance).toBeLessThan(13);
  });
});
