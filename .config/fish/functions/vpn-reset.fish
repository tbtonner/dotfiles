function vpn-reset --description 'Restart GlobalProtect when it stalls (macOS only, drops the VPN)'
    if test (uname) != Darwin
        echo 'vpn-reset: only supported on macOS' >&2
        return 1
    end

    for service in pangps pangpa
        launchctl kickstart -k gui/(id -u)/com.paloaltonetworks.gp.$service
        or return 1
    end
end
