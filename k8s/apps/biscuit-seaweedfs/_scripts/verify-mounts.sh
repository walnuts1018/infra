# shellcheck shell=sh
awk '
  $4 == "/" && / - xfs / && $5 == "/meta" { meta = $3 }
  $4 == "/" && / - xfs / && $5 == "/data" { data = $3 }
  END { exit !(meta && data && meta != data) }
' /proc/self/mountinfo
mkdir -p /meta/master /meta/index /meta/filer /meta/admin
