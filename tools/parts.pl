#!/usr/bin/perl
# The list of all parts in a program, as SPDX 2.3 in JSON. It runs in the build container, whose files name the versions and licences:
#   ./dev perl tools/parts.pl PROGRAM COMMIT TIME       prints the list; COMMIT is where the source comes from, TIME its time in seconds
#   ./dev perl tools/parts.pl --check LIST PROGRAM      fails when the program holds a part that the list does not have, or the list has one too many
# Sources: package.blood, package.lock and packages/grammars/origins.tsv of the project, Blood's folder, and what Debian says about its packages.
# --check first looks into the program without them: Blood keeps the source file of each place that can fail, and a grammar is there as text. Then it
# makes the list again and expects the same text, so that versions and licences are those of the sources too.
use strict;
use warnings;
use Digest::SHA;
use JSON::PP;
use POSIX 'strftime';
use Time::Local 'timegm';

my $blood = '/opt/blood';
my $repository = 'https://github.com/blackfyre/bloodbinder';

sub stop { my $text = "error: @_\n"; utf8::encode($text) if utf8::is_utf8($text); print STDERR $text; exit 1 }
sub text_of { my ($path) = @_; open my $in, '<:raw', $path or stop("$path: $!"); local $/; return scalar(<$in>) // '' }

# What the program itself shows. Packages of Blood are below .blood/pkgs, our own below packages, and Blood's library and runtime are in std.
# Each path stands there once and ends with a zero byte. The same path in a text, such as a licence, does not end so.
sub found_in {
    my ($program) = @_;
    my %found;
    $found{"blood-$1"} = 1 while $program =~ m{\.blood/pkgs/([a-z0-9_]+)/}g;
    $found{$1} = 1 while $program =~ m{\bpackages/([a-z0-9_]+)/src/}g;
    $found{bloodbinder} = 1 if $program =~ m{(?<![\w/])src/[a-z0-9_/]+\.blood\0};
    $found{'blood-std'} = 1 if $program =~ m{(?<![\w/])std/[a-z0-9_/]+\.blood\0};
    $found{"grammar $1"} = 1 while $program =~ m{<config>\s*<name>([^<]+)</name>}g;
    # musl's text for the error 0; other C libraries have another one.
    $found{musl} = 1 if $program =~ /\0No error information\0/;
    # The compiler of the start files writes its name and version.
    $found{'gcc-start-files'} = 1 if $program =~ /GCC: \(/;
    return %found;
}

if (@ARGV == 3 && $ARGV[0] eq '--check') {
    my (undef, $path, $file) = @ARGV;
    my $list = eval { JSON::PP->new->utf8->decode(text_of($path)) } or stop("$path: expected JSON");
    my $program = text_of($file);
    my %found = found_in($program);
    my (%listed, %contained);
    my %package = map { $_->{SPDXID} => $_ } @{ $list->{packages} };
    $listed{ $_->{name} } = $_ for values %package;
    $contained{ $package{ $_->{relatedSpdxElement} }{name} // '' } = 1 for grep { $_->{relationshipType} =~ /^(?:CONTAINS|DESCRIBES)$/ } @{ $list->{relationships} };
    my $bad = 0;
    my $complain = sub { print "error: $path: @_\n"; $bad = 1 };
    for (sort keys %found) { $complain->("the program contains '$_', which is not on the list as a part") unless $contained{$_} }
    for (sort keys %contained) { $complain->("'$_' is on the list as a part, but the program does not contain it") unless $found{$_} }
    for ('bloodbinder', 'blood-std', 'musl', 'gcc-start-files') { $complain->("expected '$_' in every program") unless $found{$_} }
    for (sort keys %listed) {
        my $licence = $listed{$_}{licenseDeclared} // '';
        $complain->("'$_' has no licence") if $licence eq '' || $licence eq 'NOASSERTION';
        $complain->("'$_' has no version") unless ($listed{$_}{versionInfo} // '') =~ /\d/;
    }
    my ($sum) = map { $_->{checksumValue} } grep { $_->{algorithm} eq 'SHA256' } @{ ($listed{bloodbinder} // {})->{checksums} // [] };
    $complain->('is not about this program: the checksum is another one') if ($sum // '') ne Digest::SHA::sha256_hex($program);
    my ($gcc) = $program =~ /GCC: \([^)]*?([\d.]+-[^)]*)\)/;
    $complain->("the program names GCC $gcc") if $gcc && ($listed{'gcc-start-files'}{versionInfo} // '') ne $gcc;
    my ($commit) = ($listed{bloodbinder}{sourceInfo} // '') =~ /^commit (.+)\z/;
    my @time = reverse(($list->{creationInfo}{created} // '') =~ /^(\d+)-(\d+)-(\d+)T(\d+):(\d+):(\d+)Z\z/);
    if (!defined $commit || @time != 6) { $complain->('expected a commit and a time') }
    else {
        $time[4]--;
        my ($text) = make($file, $commit, timegm(@time));
        $complain->('is not what tools/parts.pl makes from this program and the sources as they are now') if $text ne text_of($path);
    }
    print scalar(keys %found), ' parts in the program, ', scalar(grep { /^grammar / } keys %found), " of them grammars; all are on the list\n" unless $bad;
    exit $bad;
}
@ARGV == 3 && $ARGV[2] =~ /^\d+\z/ or do { print STDERR "usage: parts.pl PROGRAM COMMIT TIME | --check LIST PROGRAM\n"; exit 2 };
my ($made, $note) = make(@ARGV);
print STDERR $note;
print $made;

# The list as text, and what a person should know about it.
sub make {
my ($file, $commit, $time) = @_;
my $program = text_of($file);
my %found = found_in($program);

# The packages that the program is built from: what package.blood names, and what those need in turn.
sub manifest {
    my ($folder) = @_;
    my $text = text_of("$folder/package.blood") =~ s{//.*}{}gr;
    my ($version) = $text =~ /^\s*version:\s*"([^"]+)"/m or stop("$folder/package.blood: expected a version");
    my @deps;
    for my $dep ($text =~ /\bDep\s*\{(.*?\}?[^{}]*)\}/gs) {
        my ($name) = $dep =~ /\bname:\s*"([^"]+)"/ or stop("$folder/package.blood: expected a name in each Dep");
        my ($path) = $dep =~ /\.Path\s*\{\s*path:\s*"([^"]+)"/;
        push @deps, [$name, $path];
    }
    return ($version, @deps);
}
my %locked;
for (text_of('package.lock') =~ /LockedDep \{(.*?)\n    \}/gs) {
    my %entry = /^\s*(\w+): "([^"]*)"/mg;
    $entry{deps} = [/^\s*deps: \[(.*?)\]/m ? $1 =~ /"([^"]+)"/g : ()];
    $entry{$_} // stop("package.lock: expected '$_' for each package") for qw(name url version commit path);
    $locked{ $entry{name} } = \%entry;
}

# The names that Blood's notices use for licences.
my %known = ('Unicode License V3' => 'Unicode-3.0', 'MIT License' => 'MIT', 'BSD License' => 'BSD-3-Clause', 'Apache License 2.0' => 'Apache-2.0',
    'Apache License 2.0 with LLVM Exceptions or Boost Software License 1.0' => '(Apache-2.0 WITH LLVM-exception OR BSL-1.0)', 'LicenseRef-FDLIBM' => 'LicenseRef-FDLIBM');
# Licences are read, not written down here: from the texts that Blood and Debian deliver.
stop("$blood/LICENSE: expected the MIT licence; read it and correct tools/parts.pl") unless text_of("$blood/LICENSE") =~ /\AMIT License\n/;
my @notices;
my $third = text_of("$blood/THIRD-PARTY-NOTICES.md");
utf8::decode($third);
while ($third =~ /^## ([^\n]+)\n(.*?)(?=^## |\z)/gms) { push @notices, [$1, $2] }
my %extra;
# The licence of a folder of Blood, with those of the works in it that others wrote, and a comment that names these works.
my $licence_of = sub {
    my ($folder) = @_;
    # Files of tests are not part of a program. A folder with only such files in a bracket after it is not one either.
    my @used = grep { my $t = $_->[1] =~ s/`[^`]*\/` \((?:[\s,]|and\b|`[^`]*_tests\.blood`)*\)//gr =~ s/`[^`]*_tests\.blood`//gr; $t =~ /`\Q$folder\E/ } @notices;
    my %licences;
    for (@used) {
        my ($title, $text) = @$_;
        my ($licence) = map { $known{$_} } grep { $title =~ /(?:^|\x{2014} )\Q$_\E\z/ } sort keys %known;
        stop("$blood/THIRD-PARTY-NOTICES.md: '$title' has a licence that tools/parts.pl does not know; read it and add it") unless $licence;
        $licences{$licence} = 1;
        $extra{$licence} = $text if $licence =~ /^LicenseRef-/;
    }
    delete $licences{MIT};
    my @names = map { $_->[0] } @used;
    return (join(' AND ', 'MIT', sort keys %licences), @names ? { comment => "Blood's THIRD-PARTY-NOTICES.md names these works of others for files in $folder, which need not all be in the program: " . join('; ', @names) } : {});
};
sub debian {
    my ($package) = @_;
    my $line = `dpkg-query -W -f '\${Version}\\t\${source:Package}\\t\${source:Version}' $package`;
    stop("$package: Debian's package is not installed") if $?;
    return split /\t/, $line;
}

my (@packages, @relations);
sub id { return 'SPDXRef-' . ($_[0] =~ s/([^A-Za-z0-9.])/$1 eq ' ' || $1 eq '-' ? '-' : sprintf('-%02x-', ord $1)/ger) }
my $add = sub {
    my ($name, $version, $licence, $from, %more) = @_;
    # The text of a grammar was looked for before it comes here.
    my $inside = $found{$name} || $name =~ /^grammar /;
    my $comment = join '. ', grep { defined } delete $more{comment},
        $inside ? undef : 'The program is built from this package, but none of its code was found in the program';
    push @packages, { name => $name, SPDXID => id($name), versionInfo => $version, downloadLocation => $from, filesAnalyzed => JSON::PP::false,
        licenseConcluded => 'NOASSERTION', licenseDeclared => $licence, copyrightText => 'NOASSERTION', length $comment ? (comment => $comment) : (), %more };
    push @relations, { spdxElementId => id('bloodbinder'), relationshipType => $inside ? 'CONTAINS' : 'DEPENDS_ON', relatedSpdxElement => id($name) }
        if $name ne 'bloodbinder';
};

my ($version, @wanted) = manifest('.');
my $sum = Digest::SHA::sha256_hex($program);
$add->('bloodbinder', $version, 'MIT', $commit =~ /^[0-9a-f]{40}\z/ ? "git+$repository.git\@$commit" : 'NOASSERTION', packageFileName => $file =~ s{.*/}{}r,
    primaryPackagePurpose => 'APPLICATION', sourceInfo => "commit $commit", checksums => [{ algorithm => 'SHA256', checksumValue => $sum }]);
my (%done, $revision);
while (my $next = shift @wanted) {
    my ($name, $path) = @$next;
    next if $done{$name}++;
    if (defined $path) {
        my ($own, @more) = manifest($path);
        push @wanted, @more;
        $add->($name, $own, 'MIT', $commit =~ /^[0-9a-f]{40}\z/ ? "git+$repository.git\@$commit#$path" : 'NOASSERTION', comment => 'A part of this project');
        next;
    }
    my $entry = $locked{$name} // stop("package.lock: expected the package '$name'");
    push @wanted, map { [$_, undef] } @{ $entry->{deps} };
    $revision = $entry->{commit};
    my ($licence, $works) = $licence_of->("$entry->{path}/");
    $add->("blood-$name", $entry->{version}, $licence, "git+$entry->{url}\@$entry->{commit}#$entry->{path}", %$works);
}
my ($toolchain) = text_of('workspace.blood') =~ /^\s*toolchain:\s*"([^"]+)"/m or stop('workspace.blood: expected a toolchain');
my ($std_licence, $works) = $licence_of->('std/');
$add->('blood-std', $toolchain, $std_licence, "git+https://github.com/anomalyco/blood.git\@v$toolchain#std", comment => join '. ', "Blood's standard library and runtime", values %$works);

my ($musl, $source, $source_version) = debian('musl-dev');
my ($licence) = text_of('/usr/share/doc/musl-dev/copyright') =~ /^Files: \*\n(?:.+\n)*?License: (\S+)/m or stop('musl-dev: expected a licence for all files');
$add->('musl', $musl, $licence, "https://snapshot.debian.org/package/$source/$source_version/", comment => "The C library, from Debian's package musl-dev. Its file copyright names other permissive licences for single files");
(my $gcc, $source, $source_version) = debian('libgcc-14-dev');
stop('libgcc-14-dev: expected the GPL 3 with the runtime library exception 3.1; read its file copyright and correct tools/parts.pl')
    unless text_of('/usr/share/doc/libgcc-14-dev/copyright') =~ /gcc\/crtstuff\.c.*GCC RUNTIME LIBRARY EXCEPTION\s+Version 3\.1/s;
$add->('gcc-start-files', $gcc, 'GPL-3.0-or-later WITH GCC-exception-3.1', "https://snapshot.debian.org/package/$source/$source_version/", comment => "crtbegin and crtend from Debian's package libgcc-14-dev");

# A grammar that no command uses is not in the program, so it is not on the list either.
my ($chroma) = map { /chroma-([\d.]+)\.tsv\z/ } glob 'packages/grammars/chroma-*.tsv';
stop('packages/grammars: expected a file chroma-VERSION.tsv') unless $chroma;
my ($first, @rows) = split /\n/, text_of('packages/grammars/origins.tsv');
my $absent = 0;
for (@rows) {
    my ($path, $language, $licence, $notices, $origin) = split /\t/;
    stop("packages/grammars/origins.tsv: expected five columns for $path") unless defined $origin;
    if (index($program, text_of("packages/grammars/$path")) < 0) { $absent++; next }
    my $theirs = $path =~ m{^chroma/};
    utf8::decode($_) for $language, $origin;
    $add->("grammar $language", $theirs ? $chroma : $version, $licence,
        $theirs ? "git+https://github.com/alecthomas/chroma.git\@v$chroma" : 'NOASSERTION',
        comment => ($theirs ? "From Chroma: $path" : "From this project: $path") . ". Origin: $origin. Notices: " . join(', ', split / /, $notices));
}
my $text = JSON::PP->new->utf8->canonical->pretty->encode({
    spdxVersion => 'SPDX-2.3', dataLicense => 'CC0-1.0', SPDXID => 'SPDXRef-DOCUMENT', name => "bloodbinder-$version",
    documentNamespace => "$repository/spdx/bloodbinder-$version-$sum",
    creationInfo => { created => strftime('%Y-%m-%dT%H:%M:%SZ', gmtime $time), creators => ['Tool: bloodbinder-tools/parts.pl'] },
    packages => \@packages,
    relationships => [{ spdxElementId => 'SPDXRef-DOCUMENT', relationshipType => 'DESCRIBES', relatedSpdxElement => id('bloodbinder') }, @relations],
    %extra ? (hasExtractedLicensingInfos => [map { { licenseId => $_, extractedText => $extra{$_} } } sort keys %extra]) : (),
});
return ($text, $absent ? "$absent of " . @rows . " grammars are not in the program, because no command uses them yet\n" : '');
}
