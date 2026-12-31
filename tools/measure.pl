#!/usr/bin/env perl
# Measures time and memory of the finished program: tools/measure.pl [PROGRAM], by default out/release/bloodbinder-linux-x86_64 from tools/release.sh.
# It builds docs/site and folders of made pages: once from nothing, once more with nothing to do, and once with one page changed.
#   --sizes 500,1000    how many pages; by default 250,500,1000,2000, so that a time that grows faster than the pages shows
#   --flat              put all pages into one folder; otherwise each folder has 50
#   --turns 5           how often each build is repeated; the table has the middle value, and the smallest and largest time
#   --pages N FOLDER    only makes N pages in the new folder FOLDER; the last option
# The program runs without a container. Everything is made in a new folder in ~/.cache/bloodbinder, which is removed at the end. Linux x86-64 only.
use strict;
use warnings;
use Cwd qw(abs_path);
use File::Basename qw(dirname);
use File::Path qw(make_path remove_tree);
use File::Temp qw(tempdir);
use Time::HiRes qw(time);

my $root = dirname(dirname(abs_path($0)));
my ($program, @sizes, $turns, $flat) = ("$root/out/release/bloodbinder-linux-x86_64");
while (@ARGV) {
  my $a = shift;
  if ($a eq '--pages') { my ($n, $to) = @ARGV; die "expected --pages N FOLDER, and a folder that is not there yet\n" if !$to || -e $to; pages($n, $to); exit 0 }
  elsif ($a eq '--sizes') { @sizes = split /,/, shift // '' }
  elsif ($a eq '--flat') { $flat = 1 }
  elsif ($a eq '--turns') { $turns = shift }
  else { $program = abs_path($a) }
}
@sizes = (250, 500, 1000, 2000) unless @sizes;
$turns //= 5;
-x $program or die "$program: expected the finished program; tools/release.sh makes it\n";

# Text without a meaning, from a fixed list of words and a counter: the same pages each time and everywhere.
my (@words, @code, $state);
sub number { my $below = shift; $state = ($state * 1103515245 + 12345) % 2147483648; return int($state / 65536) % $below }
sub words { my $n = shift; return join ' ', map { $words[ number(scalar @words) ] } 1 .. $n }
sub sentence { my $s = ucfirst words(6 + number(12)); return "$s." }

sub page {
  my ($i, $n) = @_;
  $state = 7919 * $i + 1;
  my $out = "---\ntitle: Page $i, " . words(3) . "\ndescription: " . sentence() . "\n---\n\n" . join(' ', map { sentence() } 1 .. 4) . "\n";
  for my $section (1 .. 6) {
    $out .= "\n## " . ucfirst(words(3)) . "\n\n" . join(' ', map { sentence() } 1 .. 5) . "\n";
    my $other = 1 + number($n);
    $out .= "\nRead [" . words(2) . "](" . ($flat ? '' : '../') . place($other) . "), or **" . words(2) . "** and `" . words(1) . "`.\n";
    $out .= "\n- " . sentence() . "\n- " . sentence() . "\n\n### " . ucfirst(words(2)) . "\n\n" . sentence() . "\n" if $section % 2;
    # Three blocks of code on each page, in three of the languages.
    if ($section % 2 == 0) { my ($language, $text) = @{ $code[ ($i + $section / 2) % @code ] }; $out .= "\n```$language\n$text```\n" }
  }
  return $out;
}

# The path of a page in the site.
sub place { my $i = shift; return ($flat ? '' : sprintf('part-%03d/', int(($i - 1) / 50) + 1)) . sprintf('page-%05d.md', $i) }

sub pages {
  my ($n, $to) = @_;
  texts() unless @words;
  make_path($to);
  put("$to/index.md", "# Measured pages\n\n" . "Start with [the first](" . place(1) . ").\n");
  for my $i (1 .. $n) {
    my $file = "$to/" . place($i);
    mkdir dirname($file) unless -d dirname($file);
    put($file, page($i, $n));
  }
}

sub put { my ($file, $text) = @_; open my $f, '>', $file or die "$file: $!\n"; print $f $text; close $f or die "$file: $!\n" }

sub texts {
  @words = qw(wood saw bench nail plane grain joint edge board glue clamp drill measure mark cut sand paint dry store shelf lamp light door frame handle hinge
    screw oak ash pine birch the a one two of in on with for and or before after always never first last small large);
  @code = (
    [go => "package main\n\nimport \"fmt\"\n\n// Prints the boards.\nfunc main() {\n\tfor i, b := range []string{\"oak\", \"ash\"} {\n\t\tfmt.Printf(\"%d: %s\\n\", i, b)\n\t}\n}\n"],
    [python => "import sys\n\ndef boards(names: list[str]) -> int:\n    \"\"\"Counts the boards.\"\"\"\n    return sum(1 for n in names if n != \"nail\")\n\nprint(boards(sys.argv[1:]), end=\"\\n\")\n"],
    [rust => "use std::fmt;\n\nstruct Board { length: u32 }\n\nimpl fmt::Display for Board {\n    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {\n        write!(f, \"{} mm\", self.length) // no unit\n    }\n}\n"],
    [javascript => "const boards = new Map([[\"oak\", 12], [\"ash\", 7]]);\n\nexport function price(name) {\n  const p = boards.get(name) ?? 0;\n  return `\${name}: \${p.toFixed(2)}`; // text\n}\n"],
    [html => "<!doctype html>\n<html lang=\"en\">\n  <head><title>Boards</title></head>\n  <body><p class=\"note\">Oak &amp; ash</p><!-- more --></body>\n</html>\n"],
    [css => ".board > a:hover {\n  color: #0969da;\n  margin: 0 auto 1.5rem; /* below */\n}\n\@media (min-width: 40em) { .board { display: grid } }\n"],
    [bash => "#!/bin/bash\nset -eu\nfor board in oak ash; do\n  if [ -f \"\$board.txt\" ]; then echo \"\$board: \$(wc -l < \"\$board.txt\")\"; fi\ndone\n"],
    [json => "{\n  \"boards\": [\n    { \"name\": \"oak\", \"length\": 1200, \"dry\": true },\n    { \"name\": \"ash\", \"length\": 800, \"dry\": null }\n  ]\n}\n"],
    [yaml => "boards:\n  - name: oak\n    length: 1200 # mm\n  - name: ash\n    length: 800\nglue: \"white\"\n"],
    [sql => "SELECT b.name, COUNT(*) AS pieces\nFROM boards AS b\nJOIN cuts AS c ON c.board = b.id\nWHERE b.length > 800 -- mm\nGROUP BY b.name;\n"],
  );
}

# One run in a process of its own, so that the largest memory is that of this run. Gives seconds, seconds of the processor and MiB.
sub run {
  my ($folder, $expected) = @_;
  pipe my $from, my $to or die "pipe: $!\n";
  my $pid = fork // die "fork: $!\n";
  if (!$pid) {
    open STDOUT, '>', "$folder.log" or die; open STDERR, '>&', \*STDOUT or die;
    my $begin = time;
    my $code = system { $program } $program, 'build', $folder, '--strict', '--out', "$folder-site";
    my $seconds = time - $begin;
    my $usage = "\0" x 144;
    syscall(98, -1, $usage); # getrusage for the children: two times of two numbers each, then the largest memory in KiB
    my @u = unpack 'q5', $usage;
    syswrite $to, join(' ', $code, $seconds, $u[0] + $u[1] / 1e6 + $u[2] + $u[3] / 1e6, $u[4] / 1024);
    require POSIX; POSIX::_exit(0);
  }
  close $to;
  my ($code, @result) = split ' ', <$from> // '1';
  waitpid $pid, 0;
  open my $log, '<', "$folder.log" or die; my $text = join '', <$log>;
  die "$folder: expected a build with '$expected', got:\n$text" if $code || $text !~ /$expected/;
  return \@result;
}

sub middle { my @s = sort { $a <=> $b } @_; return $s[ @s / 2 ] }
sub row {
  my ($site, $build, @runs) = @_;
  my @t = sort { $a <=> $b } map { $_->[0] } @runs;
  printf "| %s | %s | %.3f s | %.3f to %.3f s | %.2f s | %.0f MiB |\n", $site, $build, middle(@t), $t[0], $t[-1], middle(map { $_->[1] } @runs), middle(map { $_->[2] } @runs);
}

sub load { open my $f, '<', '/proc/loadavg' or return '?'; return join ' ', (split ' ', <$f>)[0 .. 2] }

my $cache = ($ENV{XDG_CACHE_HOME} || "$ENV{HOME}/.cache") . '/bloodbinder';
make_path($cache);
my $work = tempdir('measure.XXXXXX', DIR => $cache, CLEANUP => 1);
$SIG{INT} = $SIG{TERM} = sub { exit 1 };
$| = 1;

my @sites = (['docs/site', "$work/docs"], map { [$flat ? "$_ made pages in one folder" : "$_ made pages", "$work/$_"] } @sizes);
system('cp', '-r', "$root/docs/site", "$work/docs") == 0 or die "cannot copy docs/site\n";
pages($_, "$work/$_") for @sizes;

printf "Load before: %s\n\n| Site | Build | Time, middle | Smallest and largest | Processor | Memory |\n|---|---|---|---|---|---|\n", load();
for (@sites) {
  my ($name, $folder) = @$_;
  my (@first, @second, @changed);
  my $page = $name eq 'docs/site' ? "$folder/content.md" : "$folder/" . place(1);
  for my $turn (1 .. $turns) {
    remove_tree("$folder-site", "$folder/.bloodbinder");
    push @first, run($folder, ' written, 0 unchanged');
    push @second, run($folder, ': 0 files written');
    open my $f, '>>', $page or die "$page: $!\n"; print $f "\nChange $turn.\n"; close $f;
    push @changed, run($folder, ': 1 file written');
  }
  my ($files, $bytes) = (0, 0);
  require File::Find;
  File::Find::find({ no_chdir => 1, wanted => sub { if (-f $_) { $files++; $bytes += -s _ } } }, "$folder-site");
  row($name, 'first', @first); row($name, 'nothing to do', @second); row($name, 'one page changed', @changed);
  printf STDERR "%s: %d files, %.1f MiB of output\n", $name, $files, $bytes / 1048576;
}
printf "\nLoad after: %s\n", load();
