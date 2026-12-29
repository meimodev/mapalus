#!/usr/bin/env bash
# Loads the sample data of demo_partner.sql into the local database, with ID photos for the couriers who wait for
# approval. Run it again to start the sample fresh. Never touches the hosted project.
set -euo pipefail
cd "$(dirname "$0")/.."

docker exec -i supabase_db_mapalus psql -q -U postgres -d postgres -v ON_ERROR_STOP=1 < supabase/demo_partner.sql > /dev/null

url=http://127.0.0.1:56321
key=$(supabase status -o env 2>/dev/null | sed -n 's/^SERVICE_ROLE_KEY="\(.*\)"$/\1/p')
photo() { # courier, which photo, any picture to stand in for it
  curl -sSf -o /dev/null -H "Authorization: Bearer $key" -H 'x-upsert: true' -H 'Content-Type: image/jpeg' \
    --data-binary "@apps/mapalus/assets/images/$3" "$url/storage/v1/object/courier-ids/$1/$2.jpg"
}
photo demo-kurir-menunggu ktp category-sayuran.jpeg
photo demo-kurir-menunggu selfie category-buah.jpeg
photo demo-antre-1 ktp category-bumbu-dapur.jpeg
photo demo-antre-1 selfie category-lauk-pauk.jpeg
photo demo-antre-2 ktp category-bahan-kue.jpeg
echo "Sample data loaded."
