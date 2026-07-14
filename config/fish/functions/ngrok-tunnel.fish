function ngrok-tunnel
    set -l port $1
    test -n "$port" || set -l port 4000
    set -l domain (ngrok api reserved-domains list 2>/dev/null | jq -r '.reserved_domains[0].domain')
    ngrok http $port --url $domain
end
