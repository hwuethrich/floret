#!/bin/bash
# Prints the largest RSS (MB) among Playwright-launched Chrome processes every second.
while true; do
  ps -axo pid=,rss=,command= | grep "playwright_chromiumdev_profile" | grep -v grep | awk '{ if ($2 > m) m = $2 } END { printf "rss_max_mb=%d\n", m/1024 }'
  sleep 1
done
