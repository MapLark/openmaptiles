CREATE OR REPLACE FUNCTION refresh_osm_other_features()
RETURNS void AS
$$
DECLARE
    tbl record;
BEGIN
    IF to_regclass('public.osm_other_raw') IS NULL THEN
        RETURN;
    END IF;

    CREATE TEMP TABLE mapped_ids (
        osm_id bigint,
        geom_type text
    ) ON COMMIT DROP;

    -- Intentional simplification: discover mapped source tables dynamically so new
    -- layers are auto-included. If this becomes too slow at large scale, replace
    -- this scan with a curated table list generated at build time.
    FOR tbl IN
        SELECT t.schemaname, t.tablename
        FROM pg_tables t
        WHERE t.schemaname = 'public'
          AND t.tablename LIKE 'osm_%'
          AND t.tablename NOT LIKE 'osm_other_%'
          AND EXISTS (
            SELECT 1
            FROM information_schema.columns c
            WHERE c.table_schema = t.schemaname
              AND c.table_name = t.tablename
              AND c.column_name = 'osm_id'
          )
          AND EXISTS (
            SELECT 1
            FROM information_schema.columns c
            WHERE c.table_schema = t.schemaname
              AND c.table_name = t.tablename
              AND c.column_name = 'geometry'
          )
    LOOP
        EXECUTE format(
            'INSERT INTO mapped_ids (osm_id, geom_type) SELECT osm_id, ST_GeometryType(geometry) FROM %I.%I',
            tbl.schemaname,
            tbl.tablename
        );
    END LOOP;

    TRUNCATE TABLE osm_other_features;

    INSERT INTO osm_other_features (osm_id, geometry, class, subclass, name, tags)
    SELECT
        r.osm_id,
        r.geometry,
        CASE
            WHEN r.mapping_key <> '__any__' THEN r.mapping_key
            WHEN r.tags ? 'amenity' THEN 'amenity'
            WHEN r.tags ? 'emergency' THEN 'emergency'
            WHEN r.tags ? 'power' THEN 'power'
            WHEN r.tags ? 'natural' THEN 'natural'
            WHEN r.tags ? 'shop' THEN 'shop'
            WHEN r.tags ? 'tourism' THEN 'tourism'
            WHEN r.tags ? 'leisure' THEN 'leisure'
            WHEN r.tags ? 'office' THEN 'office'
            WHEN r.tags ? 'highway' THEN 'highway'
            WHEN r.tags ? 'man_made' THEN 'man_made'
            WHEN r.tags ? 'waterway' THEN 'waterway'
            WHEN r.tags ? 'landuse' THEN 'landuse'
            WHEN r.tags ? 'railway' THEN 'railway'
            WHEN r.tags ? 'route' THEN 'route'
            WHEN r.tags ? 'barrier' THEN 'barrier'
            WHEN r.tags ? 'aeroway' THEN 'aeroway'
            ELSE 'other'
        END AS class,
        COALESCE(
            NULLIF(NULLIF(r.mapping_value, '__any__'), ''),
            NULLIF(r.tags->'amenity', ''),
            NULLIF(r.tags->'emergency', ''),
            NULLIF(r.tags->'power', ''),
            NULLIF(r.tags->'natural', ''),
            NULLIF(r.tags->'shop', ''),
            NULLIF(r.tags->'tourism', ''),
            NULLIF(r.tags->'leisure', ''),
            NULLIF(r.tags->'office', ''),
            NULLIF(r.tags->'highway', ''),
            NULLIF(r.tags->'man_made', ''),
            NULLIF(r.tags->'waterway', ''),
            NULLIF(r.tags->'landuse', ''),
            NULLIF(r.tags->'railway', ''),
            NULLIF(r.tags->'route', ''),
            NULLIF(r.tags->'barrier', ''),
            NULLIF(r.tags->'aeroway', '')
        ) AS subclass,
        COALESCE(
            NULLIF(r.tags->'name', ''),
            NULLIF(r.tags->'operator', ''),
            NULLIF(r.tags->'brand', '')
        ) AS name,
        r.tags
    FROM osm_other_raw r
    WHERE NOT EXISTS (
        SELECT 1
        FROM mapped_ids m
        WHERE m.osm_id = r.osm_id
          AND m.geom_type = ST_GeometryType(r.geometry)
    );

    -- Planet-scale mode: keep only the de-duplicated output table.
    -- Rebuilds require a fresh OSM import to repopulate osm_other_raw.
    TRUNCATE TABLE osm_other_raw;
END;
$$ LANGUAGE plpgsql;

SELECT refresh_osm_other_features();