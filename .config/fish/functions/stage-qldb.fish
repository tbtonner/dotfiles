# Run a read-only SQL++ query against the stage CP database via couchbase-cloud's cbc-qldb.
# Needs the port-forward up first: cbc-db stage 8097
function stage-qldb --description 'Query the stage CP database with cbc-qldb'
    cbc-qldb --url "$STAGE_DB_URL" --user "$STAGE_DB_USER" --password "$STAGE_DB_PASS" $argv
end
