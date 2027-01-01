#!/usr/bin/perl
# Writes its first argument to its output and its second to its error output, with \n, \e and names of variables in them, and ends with the code in the third.
alarm 30;
open my $pids, '>', 'pids' or die; print $pids "$$\n"; close $pids;
my ($out, $err, $code) = map { s/\\n/\n/gr =~ s/\\e/\e/gr =~ s/\$(\w+)/$ENV{$1}/gr } @ARGV;
print STDERR $err;
print $out;
exit $code;
