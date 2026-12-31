#!/bin/sh
# Runs commands that tools/docs/page.pl took out of a page, inside a container: run.sh FOLDER NUMBER..., in the present folder.
# Each block has to end well and to print what the page shows, if it shows something.
set -eu
from=$1; shift
for number; do
  code=0
  sh -eu "$from/$number.sh" > /tmp/log 2>&1 || code=$?
  if [ "$code" != 0 ] || { [ -f "$from/$number.txt" ] && ! cmp -s "$from/$number.txt" /tmp/log; }; then
    echo "these commands ended with $code:"; sed 's/^/  /' "$from/$number.sh"
    echo 'and printed:'; sed 's/^/  /' /tmp/log
    [ ! -f "$from/$number.txt" ] || { echo 'expected from the page:'; sed 's/^/  /' "$from/$number.txt"; }
    exit 1
  fi
done
