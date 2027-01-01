#!/usr/bin/perl
# Blood's packages stay behind our own interfaces (openspec design, "Structure"): each may be used in one module only.
# Blood has no import statement. A package is usable once a manifest names it, and is then used as `name.thing`.
use strict;
use warnings;
use File::Find;

# Package => the only paths that may use it. A module is a file with its tests, or a folder.
my %allowed = (
    md    => qr{^src/markdown[._/]},
    yaml  => qr{^src/content[._/]},
    toml  => qr{^src/content[._/]},
    regex => qr{^packages/highlight/},
    xml   => qr{^packages/highlight/},
    lua   => qr{^src/functions[._/]},
);
# The tools for our own checks are not part of the program. What the program tells people goes through one file, which replaces signs that could change the terminal.
my $terminal = 'src/terminal.blood';
# No program starts without an agreement: one file starts programs, and it takes only an `agreement.Agreed`, which only its own namespace can make.
my ($programs, $agreement) = ('src/programs.blood', 'src/agreement.blood');
# Our own packages may be used anywhere.
my %own = map { $_ => 1 } qw(highlight bloodbinder);

my $root = shift or die "usage: check-imports.pl FOLDER\n";
chdir $root or die "error: $root: $!\n";
my (@manifests, @sources);
find({ no_chdir => 1, wanted => sub {
    (my $path = $_) =~ s{^\./}{};
    if (-d $_ && $path =~ m{^(?:\.git|spikes|openspec|docs|out)$|(?:^|/)(?:\.blood|out)$}) { $File::Find::prune = 1; return }
    return unless -f $_ && $path =~ /\.blood$/;
    if    ($path =~ m{(?:^|/)package\.blood$}) { push @manifests, $path }
    # tools/built-in.pl makes the files in src/built_in, and its check refuses anything else there. They hold text only.
    elsif ($path ne 'workspace.blood' && $path !~ m{^src/built_in/}) { push @sources, $path }
} }, '.');
die "error: found no package.blood or no source files in $root\n" unless @manifests && @sources;

my $bad = 0;
sub complain { print "error: @_\n"; $bad = 1 }
sub lines_without_comments {
    my ($path) = @_;
    open my $in, '<', $path or die "error: $path: $!\n";
    my @lines = <$in>;
    s{^\s*//.*}{} for @lines;
    return @lines;
}
# Removes text and comments, and keeps the code in "${...}".
my $inner = qr/\$(?<code>\{(?:[^{}"]|"(?:\\.|\$(?&code)|[^"\\])*"|(?&code))*\})/;
sub code_of {
    my ($line) = @_;
    my $kept = sub { my ($text) = @_; my @codes = $text =~ /$inner/g; return ' ' . join(' ', map { code_of($_) } @codes) . ' ' };
    $line =~ s/'\\?.'/ /g;                                    # '"'
    $line =~ s/\br#"(.*?)"#/$kept->($1)/ge;
    $line =~ s/"#/ /g;                                       # the end of a longer raw text: what follows is code
    $line =~ s/"((?:\\.|$inner|[^"\\])*)"/$kept->($1)/ge;
    $line =~ s{//.*}{};
    return $line;
}

for my $path (sort @manifests) {
    my $text = join '', lines_without_comments($path);
    my $deps  = () = $text =~ /\bDep\s*\{/g;
    my @names = $text =~ /\bDep\s*\{[^"{}]*?\bname:\s*"([^"]+)"/g;
    complain("$path: could not read the name of every Dep; write `name` first") if $deps != @names;
    for my $name (@names) {
        next if $own{$name};
        if (!$allowed{$name}) { complain("$path: package '$name' is not on the list in tools/check-imports.pl") }
    }
}
for my $path (sort @sources) {
    my $number = 0;
    for my $line (lines_without_comments($path)) {
        $number++;
        $line = code_of($line);
        for my $name (sort keys %allowed) {
            next if $path =~ $allowed{$name};
            complain("$path:$number: package '$name' may not be used in this module") if $line =~ /(?<![\w.])$name\.\w/;
        }
        $line =~ s/\bneeds\s*\{[^{}]*\}//g;   # to pass the service on is no use of it
        next if $path =~ m{^tools/} || $path =~ /_tests\.blood$/;
        complain("$path:$number: only $agreement may be in the namespace 'agreement'") if $path ne $agreement && $line =~ /\bnamespace\s+agreement\b/;
        # The one call in the entry point starts nothing.
        $line =~ s/\bstd\.sys\.Process\.ignore_sigpipe\(\)// if $path eq 'src/main.blood';
        complain("$path:$number: only $programs may start or end a process") if $path ne $programs && $line =~ /\b(?:System)?Process\b|\bsys\.Command\b/;
        next if $path eq $terminal;
        complain("$path:$number: only $terminal may write to the terminal; use `say` or `complain`")
            if $line =~ /\bStdio\b|\bStdoutWriter\b|(?<!\w)(?:e?print(?:ln)?|dbg)\s*\(|\bstd\.os\.(?:write|STDOUT|STDERR)/;
    }
}
print "ok: ", scalar(@sources), " source files, ", scalar(@manifests), " manifests\n" unless $bad;
exit $bad;
