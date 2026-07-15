CREATE TABLE IF NOT EXISTS osm_other_features (
    osm_id bigint,
    geometry geometry,
    class text,
    subclass text,
    name text,
    tags hstore
);

CREATE INDEX IF NOT EXISTS osm_other_features_geom_idx ON osm_other_features USING gist (geometry);
CREATE INDEX IF NOT EXISTS osm_other_features_class_idx ON osm_other_features (class);
CREATE INDEX IF NOT EXISTS osm_other_features_subclass_idx ON osm_other_features (subclass);

-- etldoc: layer_other[shape=record fillcolor=lightpink, style="rounded,filled",
-- etldoc:     label="layer_other | <z14_> z14+" ] ;
CREATE OR REPLACE FUNCTION layer_other(bbox geometry, zoom_level integer)
RETURNS TABLE
        (
            osm_id bigint,
            geometry geometry,
            class text,
            subclass text,
            name text,
            tags hstore
        )
AS
$$
SELECT
    osm_id,
    geometry,
    class,
    subclass,
    name,
    tags
FROM osm_other_features
WHERE zoom_level >= 14
  AND geometry && bbox;
$$ LANGUAGE SQL STABLE PARALLEL SAFE;
