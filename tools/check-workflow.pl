#!/usr/bin/env perl
# Checks that the workflow "check" leaves nothing out: tools/check-workflow.pl FILE PARTS GROUPS, with the names from tools/check.sh --list and
# tools/test-tools.sh --list. GitHub asks only for the job `check` before a merge, and takes a skipped job or step for one that passed. Many small edits
# can therefore let a failure pass. So the whole file is compared with the text at the end of this one, where only the lists of names, the comments
# and the commits of actions are free. Who changes the workflow changes both.
use strict;
use warnings;
use File::Basename qw(basename dirname);

my ($file, $parts, $groups) = @ARGV;
my (@errors, @lines, %listed, $list);
open my $in, '<', $file or die "error: cannot read $file: $!\n";
while (my $line = <$in>) {
  next if $line =~ /^\s*(#|$)/;
  $list = $1 if $line =~ /^        (parts|groups):$/;
  if ($list && $line =~ /^          - ([a-z_ ]+)$/) { $listed{$list}{$_}++ for split ' ', $1; next }
  $line =~ s/\@[0-9a-f]{40} # v[0-9.]+$/\@COMMIT/;
  push @lines, [$., $line];
}
my @expected = <DATA>;
for my $i (0 .. ($#lines > $#expected ? $#lines : $#expected)) {
  my ($number, $got) = @{ $lines[$i] // ['at the end', "nothing\n"] };
  my $wanted = $expected[$i] // "nothing\n";
  next if $got eq $wanted;
  s/^\s+|\s+$//g for $got, $wanted;
  push @errors, "check.yml: line $number: expected '$wanted' as in tools/check-workflow.pl, got '$got'";
  last;
}

for (['part', $parts, 'parts'], ['group', $groups, 'groups']) {
  my ($kind, $names, $key) = @$_;
  my %count = %{ $listed{$key} // {} };
  for my $name (split ' ', $names) {
    my $got = delete $count{$name} // 0;
    push @errors, "check.yml: $kind '$name': expected it in exactly one job, got $got" if $got != 1;
  }
  push @errors, "check.yml: $kind '$_': there is none of this name" for sort keys %count;
}

# The rule for main knows the job only by its name.
for my $other (grep { basename($_) ne basename($file) } glob dirname($file) . '/*.y*ml') {
  open my $text, '<', $other or die "error: cannot read $other: $!\n";
  while (<$text>) { push @errors, basename($other) . ": line $.: expected another name than that of the job 'check'" if /^\s*(["']?)check\1\s*:|^\s*name:\s*(["']?)check\2\s*(#.*)?$/ }
}

print "error: .github/workflows/$_\n" for @errors;
print "the workflow runs every part and every group of cases once\n" unless @errors;
exit(@errors ? 1 : 0);
__DATA__
name: check
on:
  pull_request:
    branches: [main]
  push:
    branches: [main]
permissions:
  contents: read
concurrency:
  group: check-${{ github.event_name == 'pull_request' && github.ref || github.run_id }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}
jobs:
  parts:
    runs-on: ubuntu-26.04
    timeout-minutes: 30
    strategy:
      fail-fast: false
      matrix:
        parts:
    steps:
      - uses: actions/checkout@COMMIT
        with:
          persist-credentials: false
          fetch-depth: 0
      - name: Install OpenSpec
        run: |
          npm ci --prefix tools/openspec --ignore-scripts --no-audit --no-fund
          echo "$PWD/tools/openspec/node_modules/.bin" >> "$GITHUB_PATH"
      - name: Run the checks
        env:
          PARTS: ${{ matrix.parts }}
        run: tools/check.sh $PARTS
  cases:
    runs-on: ubuntu-26.04
    timeout-minutes: 30
    strategy:
      fail-fast: false
      matrix:
        groups:
    steps:
      - uses: actions/checkout@COMMIT
        with:
          persist-credentials: false
      - name: Install OpenSpec
        run: |
          npm ci --prefix tools/openspec --ignore-scripts --no-audit --no-fund
          echo "$PWD/tools/openspec/node_modules/.bin" >> "$GITHUB_PATH"
      - name: Make the mistakes
        env:
          CASES: ${{ matrix.groups }}
        run: tools/test-tools.sh $CASES
  check:
    needs: [parts, cases]
    if: always()
    runs-on: ubuntu-26.04
    timeout-minutes: 5
    steps:
      - name: Expect that every job passed
        env:
          RESULTS: ${{ join(needs.*.result, ' ') }}
        run: |
          echo "parts and cases: $RESULTS"
          [ "$RESULTS" = "success success" ]
