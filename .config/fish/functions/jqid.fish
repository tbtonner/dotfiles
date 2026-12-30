function jqid --description 'Print and copy the id field of every object in a JSON file (array or single object)'
    if test (count $argv) -ne 1
        echo 'usage: jqid <file.json>' >&2
        return 1
    end

    set -l ids (jq -r '(if type == "array" then .[] else . end) | .id' $argv[1])
    or return

    # pbcopy is shimmed to wl-copy / win32yank.exe on Arch in config.fish
    printf '%s\n' $ids | pbcopy
    printf '%s\n' $ids
end
