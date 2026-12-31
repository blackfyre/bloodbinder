#!/usr/bin/perl
# Every grammar file that we ship is in packages/grammars/origins.tsv with its language, licence, notices and origin, and every
# notice that the list names is there. Any other file in the folder is refused, so that nothing comes in without an origin.
use strict;
use warnings;
use File::Find;

my $root = shift or die "usage: check-grammars.pl FOLDER\n";
chdir $root or die "error: $root: $!\n";
my $list = 'origins.tsv';
# Licence => the notice that it asks for. For MIT and ISC that is the notice of the project itself, which a person has to choose.
my %text = ('BSD-2-Clause' => 'pygments', 'Apache-2.0' => 'apache-2.0');
my %known = map { $_ => 1 } qw(MIT ISC 0BSD CC0-1.0), keys %text;

my $bad = 0;
sub complain { print "error: packages/grammars/@_\n"; $bad = 1 }
sub text_of { my ($path) = @_; open my $in, '<', $path or return ''; local $/; return scalar(<$in>) // '' }

my (%listed, %language, %used);
open my $in, '<', $list or die "error: packages/grammars/$list: $!\n";
my $head = <$in> // '';
complain("$list:1: expected the columns file, language, licence, notices, origin") if $head ne "file\tlanguage\tlicence\tnotices\torigin\n";
while (<$in>) {
    chomp;
    my @cells = split /\t/, $_, -1;
    if (@cells != 5 || grep { !/\S/ } @cells) { complain("$list:$.: expected five columns, each with text"); next }
    my ($file, $language, $licence, $notices) = @cells;
    complain("$list:$.: $file is on the list twice") if $listed{$file}++;
    complain("$list:$.: the language $language is on the list twice") if $language{$language}++;
    my %notice = map { $_ => 1 } split / /, $notices;
    $used{$_} = 1 for keys %notice;
    for (split / AND /, $licence) {
        if (!$known{$_}) { complain("$list:$.: expected a licence out of ", join(', ', sort keys %known), ", got '$_'") }
        elsif ($text{$_} && !$notice{$text{$_}}) { complain("$list:$.: $_ needs the notice '$text{$_}'") }
    }
    complain("$list:$.: a file from Chroma needs the notice 'chroma'") if $file =~ m{^chroma/} && !$notice{chroma};
    if (!-f $file) { complain("$list:$.: there is no file $file"); next }
    my ($name) = text_of($file) =~ m{<name>(.*?)</name>};
    complain("$list:$.: $file is the grammar of '", $name // '', "', not of '$language'") if ($name // '') ne $language;
}
for (sort keys %used) { complain("notices/$_.txt: expected the notice that $list names") unless text_of("notices/$_.txt") =~ /\S/ }

find({ no_chdir => 1, wanted => sub {
    (my $path = $_) =~ s{^\./}{};
    return if -d $_ || $listed{$path} || $path =~ m{^(?:README\.md|origins\.tsv|chroma-[\d.]+\.tsv|tests/[^/]+\.(?:actual|expected))$};
    if ($path =~ m{^notices/([^/]+)\.txt$}) { complain("$path: no grammar in $list names this notice") unless $used{$1} }
    else { complain("$path: is not in $list, so its origin and licence are unknown") }
} }, '.');

print scalar(keys %listed), " grammar files, ", scalar(keys %used), " notices\n" unless $bad;
exit $bad;
