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
# What a file may use of the parts of Blood's library that reach the system. A name that is not here is refused, also one that a later Blood adds: some of them start a program, open a
# connection or call a function of the system. `*` stands for any file, and the names of services in `needs { ... }` are looked at like all others.
my @system = qw(
    sys.IoError sys.IoKind sys.io sys.Fs sys.Env sys.Stdio sys.Signals sys.Process sys.Clock sys.Tty sys.Random sys.DirEntry sys.set_file_mode sys.FileKind sys.MAX_FILE_LEN sys.home_dir
    sys.Stat sys.FileId sys.AtomicFile os.Fd os.Errno os.EXDEV os.ELOOP os.ENOTSUP os.ENOSYS os.current_euid os.args
);
my %system = (
    '*' => { map { $_ => 1 } @system },
    'src/main.blood' => { 'sys.Host' => 1 },
    # What `Tty.raw_mode` gives back. It starts nothing and opens nothing.
    $terminal => { 'sys.TtyMode' => 1 },
    $programs => { map { $_ => 1 } qw(sys.command sys.spawn_io sys.SpawnOptions sys.IoChild sys.IoDetachError sys.Exit sys.Signal sys.SignalWatcher perf.now_ns) },
    # Whose a folder is.
    $agreement => { map { $_ => 1 } qw(sys.stat_uid os.lstat os.Libc) },
);
# The parts of the library that reach nothing outside the program.
my %harmless = map { $_ => 1 } qw(Json bytes crypto cmp enc json math mem num path sort str tasks text time url u32 u64 i64 f64 Malformed Show);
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
    $line =~ s/"""/ /g;                                      # a text of several lines: what it holds counts as code too
    $line =~ s/"#/ /g;                                       # the end of a longer raw text: what follows is code
    $line =~ s/"((?:\\.|$inner|[^"\\])*)"/$kept->($1)/ge;
    $line =~ s{//.*}{};
    return $line;
}

for my $path (sort @manifests) {
    my $text = join '', lines_without_comments($path);
    # The program may ask the library's own functions of the system, and names none itself.
    (my $rights = $text) =~ s/\bffi:\s*Ffi\s*\{\s*\}// if $path eq 'package.blood';
    complain("$path: no function of the system may be declared or linked; expected nothing about `ffi`, and only `ffi: Ffi { }` in package.blood")
        if ($rights // $text) =~ /\b(?:ffi|Ffi|allow_ffi|allow_callbacks|Grant|Link|Archive)\b/;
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
    my $is_ours = $path !~ m{^tools/} && $path !~ /_tests\.blood$/;
    my @codes;
    for my $line (lines_without_comments($path)) {
        $number++;
        # A path of the terminal or of an open file reaches them without their service.
        complain("$path:$number: only $terminal may open the terminal by its name") if $is_ours && $path ne $terminal && $line =~ s{/+}{/}gr =~ m{/dev/(?:std|tty|fd|pts|console)|/proc/[^"]*/fd};
        $line = code_of($line);
        push @codes, $line;
        for my $name (sort keys %allowed) {
            next if $path =~ $allowed{$name};
            complain("$path:$number: package '$name' may not be used in this module") if $line =~ /(?<![\w.])$name\.\w/;
        }
        $line =~ s/\bneeds\s*\{[^{}]*\}//g;   # to pass the service on is no use of it
        next unless $is_ours;
        complain("$path:$number: only $agreement may be in the namespace 'agreement'") if $path ne $agreement && $line =~ /\bnamespace\s+agreement\b/;
        # The one call in the entry point starts nothing.
        $line =~ s/\bstd\.sys\.Process\.ignore_sigpipe\(\)// if $path eq 'src/main.blood';
        complain("$path:$number: only $programs may start or end a process") if $path ne $programs && $line =~ /\b(?:System)?Process\b|\bsys\.Command\b/;
        next if $path eq $terminal;
        complain("$path:$number: only $terminal may write to the terminal; use `say` or `complain`")
            if $line =~ /\bStdio\b|\bStdoutWriter\b|(?<!\w)(?:e?print(?:ln)?|dbg)\s*\(|\bstd\.os\.(?:write|STDOUT|STDERR)/;
    }
    next unless $is_ours;
    # A name can go on in the next line, so here the file is one text. `r#` can stand before each part of a name.
    my $code = join "\n", map { s/\n//r } @codes;
    my $line_at = sub { 1 + (substr($code, 0, $_[0]) =~ tr/\n//) };
    # What runs a program runs one: this is about what the compiler lets a file do, whatever the words around it are.
    while ($code =~ /(?<![\w.])(?:r#)?std\s*\.\s*(?:r#)?(\w+)(?:\s*\.\s*(?:r#)?(\w+))?/g) {
        my ($part, $name, $at) = ($1, defined $2 ? "$1.$2" : $1, $-[0]);
        next if $harmless{$part} || $system{'*'}{$name} || ($system{$path} && $system{$path}{$name});
        # The entry point gives the right to `Owners.System`, and uses it for nothing.
        next if $path eq 'src/main.blood' && $name eq 'os.Libc' && substr($code, 0, $at) =~ /\bprovide\s*\{[^{}]*$/;
        complain("$path:" . $line_at->($at) . ": `std.$name` is not on the list of what this file may use of the system, in tools/check-imports.pl; only $programs may start or end a process, and only $agreement may ask the system for more");
    }
    while ($code =~ /(?<![\w.])(?:r#)?std\b(?!\s*\.)/g) { complain("$path:" . $line_at->($-[0]) . ": Blood's library may have no second name here, which would hide what the file uses of it") }
    while ($code =~ /\bextern\b|\@(?:indirect|export|c_fn)\b|\bnamespace\s+(?:r#)?std\b/g) { complain("$path:" . $line_at->($-[0]) . ": `$&`: no function of the system may be declared, and nothing of ours may be a part of Blood's library") }
}
print "ok: ", scalar(@sources), " source files, ", scalar(@manifests), " manifests\n" unless $bad;
exit $bad;
