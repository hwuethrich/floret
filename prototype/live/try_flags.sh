try_flags () {
	local label="$1" args="$2" n="$3"
	cp prototype/live/app.js.orig public/assets/app.js
	python3 - "$args" <<'EOF'
import sys
p="public/assets/app.js"; s=open(p).read()
old='new Popcorn({ workerUrl: new URL("worker.mjs", assetsUrl) })'
s=s.replace(old,'new Popcorn({ workerUrl: new URL("worker.mjs", assetsUrl), beam: { emulatorArgs: %s } })' % sys.argv[1])
open(p,"w").write(s)
EOF
	(
		prototype/live/rss.sh > prototype/live/rss_flag.log 2>&1 &
	)
	out=$(node prototype/live/none.mjs $n none ${4:-16} default 2>&1 | grep -v "^$" | tail -2 | tr '\n' ' ')
	pkill -f "prototype/live/rss.sh"
	echo "[$label n=$n] $out"
	echo "   rss: $(tr '\n' ' ' < prototype/live/rss_flag.log | sed 's/rss_max_mb=//g')"
}
