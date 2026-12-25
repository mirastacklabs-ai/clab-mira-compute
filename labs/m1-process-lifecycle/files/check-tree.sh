#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-tree: tree_ok=1 when the saved tree matches the live one. Leaf PIDs are not
# compared (t2 replaces one); each leaf's ppid must be a live worker.
f=/root/results/m1-tree.txt
ok=0
if [ -r "$f" ]; then
	ok=$({
		ps -eo pid=,ppid=,comm= | awk '{print "live", $1, $2, $3}'
		tr -d '\r' <"$f"
	} | awk '
		$1 == "live" && NF == 4 {
			if ($4 == "m1-root") { root = $2 " " $3; nroot++ }
			if ($4 == "m1-worker") { worker[$2 " " $3] = 1; wpid[$2] = 1; nworker++ }
			next
		}
		{
			line = $0
			gsub(/[ \t]*=[ \t]*/, "=", line)
			split("", v)
			n = split(line, part, /[ \t]+/)
			for (i = 1; i <= n; i++) {
				eq = index(part[i], "=")
				if (eq) v[tolower(substr(part[i], 1, eq - 1))] = substr(part[i], eq + 1)
			}
			key = v["pid"] " " v["ppid"]
			if (v["comm"] == "m1-root") { froot++; if (key == root) rootok = 1 }
			if (v["comm"] == "m1-worker") { fworker++; if (key in worker) seen[key] = 1 }
			if (v["comm"] == "m1-leaf") { fleaf++; if (v["ppid"] in wpid) leafok++ }
		}
		END {
			for (k in seen) nseen++
			ok = nroot == 1 && nworker == 2 && froot == 1 && rootok && fworker == 2 && nseen == 2 && fleaf == 2 && leafok == 2
			print ok ? 1 : 0
		}')
else
	echo "no $f yet" >&2
fi
echo "tree_ok=$ok"
