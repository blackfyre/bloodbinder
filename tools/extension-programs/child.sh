#!/bin/sh
# Starts another program that keeps both outputs open and ignores what can be ignored, says that it is done, and ends or stays. With `group`, the other is in a group of its own.
if [ "$1" = group ]; then
  timeout 30 sh -c 'echo $$ > inner; exec sleep 30' &
  while [ ! -s inner ]; do sleep 0.01; done
  printf '%s\n' $! "$(cat inner)" > pids
else
  (trap '' HUP INT TERM; exec sleep 30) &
  printf '%s\n' $$ $! > pids
fi
echo done
[ "$1" != stays ] || sleep 30
