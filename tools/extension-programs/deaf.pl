#!/usr/bin/perl
# Reads nothing of its input, or reads it only after it has written much.
alarm 30;
$| = 1;
open my $pids, '>', 'pids' or die; print $pids "$$\n"; close $pids;
my $what = shift // '';
close STDIN if $what eq 'closes';
print 'x' x 1023 . "\n" for 1 .. 4096;
if ($what eq 'late') { my $n = 0; $n += length while <STDIN>; print "$n\n" }
print "done\n";
