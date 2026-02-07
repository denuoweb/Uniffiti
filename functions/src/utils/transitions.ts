import type { MarkStatus } from "../types.js";

export function isAllowedMarkStatusTransition(from: MarkStatus, to: "active" | "removed"): boolean {
  return (from === "active" && to === "removed") || (from === "removed" && to === "active");
}
