-- Whether each bottle is open, set by the owner. Keyed by CellarTracker's
-- per-bottle iInventory, so it survives syncs. Bottles without a row fall
-- back to their location's name ("Open in Owl's perch").
CREATE TABLE bottle_status (
  inventory_id TEXT PRIMARY KEY,
  opened INTEGER NOT NULL,
  updated_at TEXT NOT NULL
);
