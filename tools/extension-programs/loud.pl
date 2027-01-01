#!/usr/bin/perl
# Writes so many megabytes to its error output, and then answers.
alarm 30;
open my $pids, '>', 'pids' or die; print $pids "$$\n"; close $pids;
my $line = 'e' x 1023 . "\n";
for (1 .. shift) { print STDERR $line x 1024 }
print STDERR "the end\n";
print "done\n";
