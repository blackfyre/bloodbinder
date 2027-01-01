#!/usr/bin/perl
# Tells what it got: its variables, folder, open files, session and terminal, and the signals that it ignores or cannot get.
alarm 30;
open my $pids, '>', 'pids' or die; print $pids "$$\n"; close $pids;
use Cwd;
print "variable $_=$ENV{$_}\n" for sort keys %ENV;
print 'folder ', getcwd(), "\n";
print "argument $_\n" for @ARGV;
opendir my $d, '/proc/self/fd' or die;
for (sort { $a <=> $b } grep { /\d/ } readdir $d) { my $to = readlink "/proc/self/fd/$_"; print "file $_ $to\n" if defined $to && $to !~ m{^/proc/|^pipe:} }
open my $s, '<', '/proc/self/stat' or die;
my @f = split ' ', (<$s> =~ s/.*\)//r);
print 'session ', ($f[3] == $$ ? 'its own' : 'of another'), "\nterminal $f[4]\n";
print open(my $tty, '<', '/dev/tty') ? "asks\n" : "cannot ask\n";
open my $t, '<', '/proc/self/status' or die;
while (<$t>) { print "$1 $2\n" if /^(SigIgn|SigBlk):\s*(\w+)/ }
print "done\n";
