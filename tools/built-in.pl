#!/usr/bin/perl
# Turns the files that are part of the program into Blood source, because Blood 0.0.28 has no way to embed a file:
#   tools/built-in.pl           writes src/built_in/*.blood; run it after an edit in packages/grammars or built-in, and commit the result
#   tools/built-in.pl --check   writes nothing, and fails when the result is out of date
# A folder as the last argument is another copy of the project. src/built_in.blood hands the content to the program.
use strict;
use warnings;
use File::Find;

# A folder that cannot be read is only a warning for File::Find, and its files would be missing.
local $SIG{__WARN__} = sub { die "error: @_" };

my $check = @ARGV && $ARGV[0] eq '--check' ? shift : '';
my $root = shift // $0 =~ s{[^/]*$}{..}r;
die "usage: built-in.pl [--check] [FOLDER]\n" if @ARGV || $root =~ /^-/;
chdir $root or die "error: $root: $!\n";
my $target = 'src/built_in';

sub text_of {
    my ($path) = @_;
    open my $in, '<:raw', $path or die "error: $path: $!\n";
    local $/;
    my $text = <$in> // '';
    my $copy = $text;
    # Perl also decodes surrogates and what is above U+10FFFF, which Blood refuses.
    die "error: $path: expected text in UTF-8\n" if $text =~ /\0|\xED[\xA0-\xBF]|\xF4[\x90-\xBF]|[\xF5-\xFF]/ || !utf8::decode($copy);
    return $text;
}

# A raw text ends at a quote with as many signs as it began with, so it gets one more than any quote inside has.
sub raw {
    my ($text) = @_;
    my $longest = 0;
    for ($text =~ /"(#*)/g) { $longest = length if length > $longest }
    my $signs = '#' x ($longest + 1);
    return qq{r$signs"$text"$signs};
}

sub source {
    my ($from, $about, $name, $type, @entries) = @_;
    my $count = @entries;
    return "// Made by tools/built-in.pl from $from. Do not edit it here.\nnamespace built_in\n\n/// $about\n"
        . "priv const $name: [$type; $count] = [\n" . join('', map { "    $_,\n" } @entries) . "]\n";
}

my (@grammars, %languages);
open my $list, '<', 'packages/grammars/origins.tsv' or die "error: packages/grammars/origins.tsv: $!\n";
<$list>;
while (<$list>) {
    chomp;
    my ($file, $language, undef, $notices) = split /\t/;
    die "error: packages/grammars/origins.tsv:$.: expected a file, a language, a licence and notices\n" unless defined $notices;
    push @grammars, $file;
    push @{ $languages{$_} }, $language for split / /, $notices;
}
my @notices = sort keys %languages;

my @look;
find({ no_chdir => 1, wanted => sub {
    return if -d $_ && !-l $_;
    (my $path = $_) =~ s{^built-in/}{};
    return if $path eq 'README.md';
    die "error: built-in/$path: expected a file, not a link\n" if -l $_;
    die "error: built-in/$path: expected a file in templates or style, with a name of small letters, digits, '.', '_' and '-'\n"
        unless $path =~ m{^(?:templates|style)(?:/[a-z0-9_][a-z0-9._-]*)+\z};
    push @look, $path;
} }, 'built-in');

my %made = (
    'grammars.blood' => source('packages/grammars', 'The path of each grammar in `packages/grammars`, and its text.', 'GRAMMARS', '(str, str)',
        map { '(' . raw($_) . ', ' . raw(text_of("packages/grammars/$_")) . ')' } sort @grammars),
    'notices.blood' => source('packages/grammars', 'The name of each notice, the languages whose grammars need it, and its text.', 'NOTICES', '(str, str, str)',
        map { '(' . raw($_) . ', ' . raw(join ', ', @{ $languages{$_} }) . ', ' . raw(text_of("packages/grammars/notices/$_.txt")) . ')' } @notices),
    'look.blood' => source('built-in', 'The path of each file in `built-in`, and its text.', 'LOOK', '(str, str)',
        map { '(' . raw($_) . ', ' . raw(text_of("built-in/$_")) . ')' } sort @look),
);

my $bad = 0;
if (!$check) { -d $target or mkdir $target or die "error: $target: $!\n" }
for my $name (sort keys %made) {
    my $path = "$target/$name";
    if ($check) {
        next if -f $path && text_of($path) eq $made{$name};
        print "error: $path: is not what tools/built-in.pl makes from the files as they are now; run it and commit the result\n";
        $bad = 1;
        next;
    }
    open my $out, '>:raw', $path or die "error: $path: $!\n";
    print $out $made{$name} or die "error: $path: $!\n";
    close $out or die "error: $path: $!\n";
}
for my $path (glob "$target/*") {
    next if $made{ $path =~ s{.*/}{}r };
    print "error: $path: tools/built-in.pl does not make this file; expected code in src/built_in.blood\n";
    $bad = 1;
}
print scalar(@grammars), ' grammars, ', scalar(@notices), ' notices, ', scalar(@look), " files of the look\n" unless $bad;
exit $bad;
