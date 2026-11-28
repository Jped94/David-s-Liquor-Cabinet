import { describe, expect, it } from "vitest";
import { placeName, placement } from "../web/src/model.js";

describe("places", () => {
  it("folds open-bottle locations into their place, like CellarKit", () => {
    expect(placeName("Estancia Open")).toBe("Estancia");
    expect(placeName("Open in Owl's perch")).toBe("Owl's Perch");
    expect(placeName("194 Opened")).toBe("194 Opened");
    expect(placeName("Cellar")).toBe("Cellar");
    expect(placement("Estancia Open", undefined)).toBe("Estancia");
    expect(placement("Open in Owl's perch", "Cabinet 1")).toBe("Bedford · Owl's Perch · Cabinet 1");
  });
});
