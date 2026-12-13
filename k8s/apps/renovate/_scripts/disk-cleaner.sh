#!/bin/sh

USE=$(df /tmp/renovate/cache | awk 'NR==2{print $5}')
IUSE=$(df -i /tmp/renovate/cache | awk 'NR==2{print $5}')

echo "Disk usage: $USE, Inode usage: $IUSE"

if [ "${USE%?}" -gt 75 ] || [ "${IUSE%?}" -gt 75 ]; then
  echo "Cleaning cache..."
  find /tmp/renovate/cache -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
fi
