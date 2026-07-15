# Other

The `other` layer contains OSM features imported from an explicit set of keys into `osm_other_raw`, then filtered to keep only features not represented by existing OpenMapTiles source tables.

This layer is intended for:

- API consumers (osmgeojson-like endpoints) that need useful leftover features.
- Direct MVT publishing through Martin from the shared `osm_other_features` table/view.

## Fields

- `class`: coarse category for filtering/styling.
- `subclass`: specific tag-derived value, such as `bench` or `vending_machine`.
- `name`: preferred display label (`name`, fallback operator/brand in SQL refresh logic).
- `tags`: original imported hstore tags.
