#!/usr/bin/perl
# Writes without end. With the argument "lines" there are line breaks in it, and with "errors" it goes to the error output.
alarm 30;
open my $pids, '>', 'pids' or die; print $pids "$$\n"; close $pids;
my $what = shift // '';
my $text = $what eq 'lines' ? ('x' x 999 . "\n") x 8 : 'x' x 8000;
my $to = $what eq 'errors' ? \*STDERR : \*STDOUT;
1 while print $to $text;
