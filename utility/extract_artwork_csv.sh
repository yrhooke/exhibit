#!/usr/bin/env bash
#
# Export all Artworks to a CSV file, pulled directly from a Heroku Postgres
# database via `heroku pg:psql`.
#
# Usage:
#   scripts/extract_csv.sh <prod|test> [output_file]
#
# Column order matches the field declaration order in
# exhibit/catalogue/models/artwork.py's Artwork class, and column headers
# match each field's verbose_name (its first positional argument), except
# `series` and `location`, which are resolved to Series.name / Location.name
# instead of their raw foreign key ids.

set -euo pipefail

usage() {
    echo "Usage: $0 <prod|test> [output_file]" >&2
    exit 1
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage
fi

env="$1"
case "$env" in
    prod)
        app="sheltered-cove-37903"
        ;;
    test)
        app="guarded-headland-84192"
        ;;
    *)
        echo "Error: unknown environment '$env' (expected 'prod' or 'test')" >&2
        usage
        ;;
esac

output_file="${2:-artworks_${env}_$(date +%Y%m%d%H%M%S).csv}"

#  a.image AS \"Image\",

query="
SELECT
    a.title AS \"Title\",
    s.name AS \"Series\",
    a.year AS \"Year\",
    a.width_cm AS \"Width cm\",
    a.height_cm AS \"Height cm\",
    a.depth_cm AS \"Depth cm\",
    a.width_in AS \"Width in\",
    a.height_in AS \"Height in\",
    a.depth_in AS \"Depth in\",
    a.size AS \"Size Category\",
    a.medium AS \"Medium\",
    l.name AS \"Location\",
    a.rolled AS \"Rolled/Streched\",
    a.framed AS \"Framed\",
    a.status AS \"Status\",
    a.additional AS \"Additional info\",
    a.owner AS \"Owner\",
    a.sold_by AS \"Sold By\",
    a.price_nis AS \"Price in NIS\",
    a.price_usd AS \"Price in US Dollars\",
    a.sale_price AS \"Sale Price\",
    a.sale_currency AS \"Sale currency\",
    a.discount AS \"Discount\",
    a.sale_date AS \"Sale Date\"
FROM catalogue_artwork a
LEFT JOIN catalogue_series s ON a.series_id = s.id
LEFT JOIN catalogue_location l ON a.location_id = l.id
ORDER BY s.name, a.year, a.title
"

# Only stdout goes to the file -- pg:psql's "Connecting to..." notice goes to
# stderr and must not end up in the CSV.
heroku pg:psql -a "$app" -c "\\copy ($query) TO STDOUT WITH CSV HEADER" > "$output_file"

echo "Wrote $(($(wc -l < "$output_file") - 1)) artworks to $output_file" >&2
