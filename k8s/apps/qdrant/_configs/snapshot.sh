# Single replica: a collection snapshot covers this node's full collection.
set -eu
cd /work
api=http://qdrant:6333
case "$1" in
  export)
    mkdir -p data
    curl -fsS "$api/collections" -o data/collections.json
    curl -fsS "$api/aliases" -o data/aliases.json
    jq -e '.status == "ok" and (.result.aliases | type == "array")' data/aliases.json >/dev/null
    jq -e '.status == "ok" and (.result.collections | type == "array") and all(.result.collections[]; .name | test("^[A-Za-z0-9_-][A-Za-z0-9_.-]*$"))' data/collections.json >/dev/null
    jq -r '.result.collections[].name' data/collections.json > names
    while IFS= read -r name; do
      curl -fsS -X POST "$api/collections/$name/snapshots?wait=true" -o "$name.json"
      snap=$(jq -er '.result.name | select(test("^[A-Za-z0-9_-][A-Za-z0-9_.-]*[.]snapshot$"))' "$name.json")
      sha=$(jq -er '.result.checksum | select(test("^[a-fA-F0-9]{64}$"))' "$name.json")
      curl -fsS "$api/collections/$name/snapshots/$snap" -o "data/$name.snapshot"
      printf '%s  %s\n' "$sha" "data/$name.snapshot" | sha256sum -c -
    done < names
    ;;
  cleanup)
    # Only snapshots created by this exact Job, and only after off-node verification.
    while IFS= read -r name; do
      snap=$(jq -er '.result.name | select(test("^[A-Za-z0-9_-][A-Za-z0-9_.-]*[.]snapshot$"))' "$name.json")
      curl -fsS -X DELETE "$api/collections/$name/snapshots/$snap?wait=true" | jq -e '.status == "ok" and .result == true' >/dev/null
    done < names
    ;;
  *) exit 2 ;;
esac
