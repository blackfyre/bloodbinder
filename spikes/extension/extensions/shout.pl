#!/usr/bin/perl
# The same function as a separate program: one JSON message per line, in and out.
$| = 1;
while (<STDIN>) {
  my ($id) = /"id":(\d+)/;
  my ($text) = /"text":"((?:[^"\\]|\\.)*)"/;
  sleep 30 if $text eq "hang";
  exit 3 if $text eq "crash";
  print qq({"id":$id,"result":"@{[uc $text]}!","env":@{[scalar keys %ENV]}}\n);
}
