# LINSTOR reports capacity but not thin metadata usage. Publish a complete
# sample atomically; Grafana watches the file timestamp as well as the values.
export LC_ALL=C
cd /metrics || exit 1
while :; do
  if lvs --nolocking --noheadings --select 'lv_attr=~^t' -o vg_name,lv_name,data_percent,metadata_percent > sample &&
    awk '
      NF != 4 || $3 !~ /^[0-9.]+$/ || $4 !~ /^[0-9.]+$/ { exit 1 }
      { printf "node_lvm_thin_data_percent{vg=\"%s\",pool=\"%s\"} %s\n", $1,$2,$3
        printf "node_lvm_thin_metadata_percent{vg=\"%s\",pool=\"%s\"} %s\n", $1,$2,$4 }
      END { if (!NR) exit 1 }
    ' sample > pools.tmp
  then
    chmod 0644 pools.tmp && mv pools.tmp pools.prom
  fi
  sleep 60
done
