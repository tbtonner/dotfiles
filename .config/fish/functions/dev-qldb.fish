# Run a read-only SQL++ query against the dev CP database via couchbase-cloud's cbc-qldb.
# Needs the port-forward up first: cbc-db dev 8098
function dev-qldb --description 'Query the dev CP database with cbc-qldb'
    cbc-qldb --url "$DEV_DB_URL" --user "$DEV_DB_USER" --password "$DEV_DB_PASS" $argv
end
