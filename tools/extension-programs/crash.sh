#!/bin/sh
# Ends with the code 3 in the middle of a line, or by a signal.
echo $$ > pids
echo one
printf '{"page": {"pa'
echo "Traceback" >&2
echo "  something went wrong" >&2
[ "${1:-}" = signal ] && kill -TERM $$
exit 3
