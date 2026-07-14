function gcloud-auth-ttl
    set res (curl -s "https://oauth2.googleapis.com/tokeninfo?access_token="(gcloud auth print-access-token --quiet || return))
    set exp (date -r (echo $res | jq -r .exp))
    set ttl_secs (echo $res | jq -r .expires_in)
    set ttl_mins (math "floor($ttl_secs / 60)")
    set ttl_rsecs (math "$ttl_secs - $ttl_mins*60")
    set email (echo $res | jq -r .email)
    printf $ttl_mins"m"$ttl_rsecs"s ($exp)\n$email\n"
end
