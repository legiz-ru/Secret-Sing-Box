#!/bin/bash

mihomo_manifest_url="https://raw.githubusercontent.com/A-Zuro/Secret-Sing-Box/master/Config-Templates/mihomo-rulesets.list"

rulesetpath=$(grep "alias /var/www/" /etc/nginx/nginx.conf | head -n 1 | cut -d "/" -f 4)

# Mihomo self-hosted rule-sets (single source of truth: mihomo-rulesets.list)
manifest=$(wget -qO- "${mihomo_manifest_url}")
declare -A mihomo_files=()
while read -r name url
do
    [[ -z $name || -z $url ]] && continue
    mihomo_files[$name]=1
    wget -q -O /var/www/${rulesetpath}/${name}.1 "${url}" && mv -f /var/www/${rulesetpath}/${name}.1 /var/www/${rulesetpath}/${name} || rm -f /var/www/${rulesetpath}/${name}.1
done <<< "${manifest}"

# Sing-box geosite rule-sets (*.srs, fetched from SagerNet/sing-geosite)
ruleset_list=$(ls -A1 /var/www/${rulesetpath} | grep "\.srs$" | grep -v "^geoip-ru.srs$")
for ruleset in ${ruleset_list}
do
    [[ -n ${mihomo_files[$ruleset]} ]] && continue
    wget -q -O /var/www/${rulesetpath}/${ruleset}.1 https://raw.githubusercontent.com/SagerNet/sing-geosite/rule-set/${ruleset} && mv -f /var/www/${rulesetpath}/${ruleset}.1 /var/www/${rulesetpath}/${ruleset} || rm -f /var/www/${rulesetpath}/${ruleset}.1
done

wget -q -O /var/www/${rulesetpath}/torrent-clients.json.1 https://raw.githubusercontent.com/FPPweb3/sb-rule-sets/main/torrent-clients.json && mv -f /var/www/${rulesetpath}/torrent-clients.json.1 /var/www/${rulesetpath}/torrent-clients.json
wget -q -O /var/www/${rulesetpath}/geoip-ru.srs.1 https://raw.githubusercontent.com/SagerNet/sing-geoip/rule-set/geoip-ru.srs && mv -f /var/www/${rulesetpath}/geoip-ru.srs.1 /var/www/${rulesetpath}/geoip-ru.srs
chmod -R 755 /var/www/${rulesetpath}

# Additional optimization:
journalctl --vacuum-time=7days &> /dev/null
[[ $(systemctl is-active warp-svc.service) == "active" ]] && systemctl restart warp-svc.service
