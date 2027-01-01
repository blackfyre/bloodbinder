#!/usr/bin/perl
# Runs a command in a terminal of its own, types what a person would, and prints what the terminal showed.
#   terminal.pl STEP... -- COMMAND...
# STEP is `type TEXT`, `slowly TEXT` for one sign every 30 ms, `wait TEXT` until the terminal shows TEXT, `file PATH` until this file is there, `quiet` until the command says nothing for half a second and has not ended, or `close` for the end of the input.
# TEXT can hold \n, \cC for Ctrl+C and \c\ for Ctrl+\. When the first step is `type`, the command starts only after the terminal has shown this text, or of a long one as much as it takes at once, and then nothing for 0.2 seconds. The exit code is that of the command, or 128 and the number of the signal that ended it.
use strict; use warnings;
use File::Temp; use IPC::Open2; use IO::Select;
$| = 1; $SIG{PIPE} = 'IGNORE';
$SIG{ALRM} = sub { print "\nterminal.pl: the command took too long\n"; exit 99 };
alarm 25;
my @steps; push @steps, shift while @ARGV && $ARGV[0] ne '--';
shift;
die "expected steps, -- and a command\n" unless @ARGV;
# `script` gives a command a terminal, and hands on what it reads.
my $line = join ' ', map { my $a = $_; $a =~ s/'/'\\''/g; "'$a'" } @ARGV;
my $is_early = @steps && $steps[0] eq 'type';
my $gate = File::Temp->newdir;
my $waits = $is_early ? "until [ -e '$gate/open' ]; do sleep 0.01; done; " : '';
my $pid = open2(my $out, my $in, 'script', '-qefc', "${waits}exec $line", '/dev/null');
my ($shown, $seen, $is_over) = ('', 0, 0);
# Takes what the terminal shows within so many seconds. False when nothing came.
sub more {
    return 0 if $is_over || !IO::Select->new($out)->can_read($_[0]);
    $is_over = 1 unless sysread $out, $shown, 65536, length $shown;
    $shown =~ s/\r\n/\n/g;
    return !$is_over;
}
while (@steps) {
    my $step = shift @steps;
    if ($step eq 'close') { close $in; next }
    if ($step eq 'quiet') { 1 while more(0.5); if ($is_over) { print "$shown\nterminal.pl: the command did not wait\n"; exit 98 } next }
    my $text = shift(@steps) =~ s/\\n/\n/gr =~ s/\\cC/\x03/gr =~ s/\\c\\/\x1c/gr;
    if ($step eq 'file') { more(0.05) until -e $text || $is_over; next }
    if ($step eq 'type') {
        syswrite $in, $text;
        if ($is_early) {
            more(25) or do { print "$shown\nterminal.pl: the terminal never showed the early text\n"; exit 96 };
            1 while more(0.2);
            open my $open, '>', "$gate/open" or die "$gate/open: $!\n";
            ($is_early, $seen) = (0, length $shown);
        }
        next;
    }
    if ($step eq 'slowly') { for (split //, $text) { syswrite $in, $_; select undef, undef, undef, 0.03 } next }
    die "unknown step $step\n" unless $step eq 'wait';
    my $at;
    while (($at = index $shown, $text, $seen) < 0) { more(25) or do { print "$shown\nterminal.pl: it never showed `$text`\n"; exit 97 } }
    $seen = $at + length $text;
}
more(60) until $is_over;
print $shown;
waitpid $pid, 0;
exit($? & 127 ? 128 + ($? & 127) : $? >> 8);
