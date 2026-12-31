#!/usr/bin/env perl
# Takes the code blocks out of a page of the documentation, so that a check can use them as they are written there:
#   perl tools/docs/page.pl PAGE FOLDER [HEADING]
# A block with `file="NAME"` becomes FOLDER/files/NAME. The blocks of commands (`sh`) become FOLDER/1.sh, 2.sh and so on, and a block `text` directly
# after one becomes 1.txt: what the commands print. HEADING is an expression: only sections of level two whose title it fits are used.
# It runs nothing. The text can come from a copy that nobody has reviewed, so a name cannot lead out of FOLDER.
use strict;
use warnings;
use File::Basename 'dirname';
use File::Path 'make_path';

my ($page, $folder, $heading) = @ARGV;
die "usage: page.pl PAGE FOLDER [HEADING]\n" unless defined $folder;
die "error: $page: expected a file and not a link\n" if -l $page || !-f $page;
open my $in, '<', $page or die "error: $page: $!\n";
make_path($folder);
my ($count, $wanted, $after, $fence, $to) = (0, !defined $heading, 0);
sub writes { my ($name) = @_; make_path(dirname("$folder/$name")); open my $h, '>', "$folder/$name" or die "error: $folder/$name: $!\n"; return $h }
while (my $line = <$in>) {
    if (defined $fence) {
        if ($line =~ /^(`+)\s*$/ && length $1 >= length $fence) { undef $fence; undef $to; next }
        print {$to} $line if $to;
    } elsif ($line =~ /^(`{3,})(\w*)\s*(?:\{(.*)\})?\s*$/) {
        ($fence, my $language, my $attributes) = ($1, $2, $3 // '');
        next unless $wanted;
        if ($attributes =~ /\bfile="([^"]*)"/) {
            my $name = $1;
            die "error: $page:$.: the file name $name; expected a plain path\n" unless $name =~ m{^\w[\w-]*(?:[./]\w[\w-]*)*$}a;
            $to = writes("files/$name");
        } elsif ($language eq 'sh') { $to = writes(++$count . '.sh') }
        elsif ($language eq 'text' && $after) { $to = writes("$count.txt") }
        $after = $language eq 'sh';
    } elsif ($line =~ /^## (.*)/) { $wanted = $1 =~ /$heading/ if defined $heading }
}
die "error: $page: a block of code has no end\n" if defined $fence;
