NODE=$1
for sha in $(talosctl --talosconfig=/home/denis/talos/talosconfig -e 141.76.40.243 -n 10.0.0.$NODE image ls | grep -i "nginx" | awk -F"nginx" "{print \$2}" | awk "{print \$1}" | sort -u); do talosctl --talosconfig=/home/denis/talos/talosconfig -e 141.76.40.243 -n 10.0.0.$NODE image remove "docker.io/library/nginx$sha"; done
