#!/bin/sh
# Starts another program and then sends a signal to the program that started it, as a person or the system does.
sleep 30 &
printf '%s\n' $$ $! > pids
echo one
kill -s "$1" $PPID
wait
