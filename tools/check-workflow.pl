#!/usr/bin/env perl
# Checks that the workflow "check" leaves nothing out: tools/check-workflow.pl FILE PARTS GROUPS, with the names from tools/check.sh --list and
# tools/test-tools.sh --list. GitHub asks only for the job `check` before a merge, and takes a skipped job for one that passed. So that job has to
# wait for all others and has to run always. This reads the lines of our one file; it does not understand YAML in general.
use strict;
use warnings;

my ($file, $parts, $groups) = @ARGV;
open my $in, '<', $file or die "error: cannot read $file: $!\n";
my (%text, @jobs, $inside, @errors);
my $head = '';
while (my $line = <$in>) {
  next if $line =~ /^\s*(#|$)/;
  push @errors, "line $.: expected no continue-on-error, with which a job that failed counts as passed" if $line =~ /continue-on-error/;
  push @errors, "line $.: expected no pull_request_target, which gives a stranger's pull request more rights" if $line =~ /pull_request_target/;
  $inside = $line =~ /^jobs:/ if $line =~ /^\S/;
  if (!$inside) { $head .= $line; next }
  push @errors, "line $.: expected no rights, secrets or cache in a job" if $line =~ /permissions|secrets|cache/;
  if ($line =~ /^  (\S+):\s*$/) { push @jobs, $1; next }
  $text{ $jobs[-1] } .= $line if @jobs;
}

push @errors, 'expected only the right to read, for all jobs' unless "$head\n" =~ /^permissions:\n  contents: read\n(?! )/m;

my @others = grep { $_ ne 'check' } @jobs;
my $last = $text{check} // '';
my $needs = 'needs: [' . join(', ', @others) . ']';
push @errors, "job 'check': expected $needs" unless $last =~ /^    \Q$needs\E$/m;
push @errors, "job 'check': expected if: always()" unless $last =~ /^    if: always\(\)$/m;
my $all = join ' ', ('success') x @others;
push @errors, "job 'check': expected the comparison with '$all'" unless $last =~ /= "\Q$all\E" \]$/m;
for my $job (@others) {
  push @errors, "job '$job': expected no condition, because a step that is skipped counts as passed" if $text{$job} =~ /^[\s-]*if:/m;
}

for (['part', $parts, 'parts', 'tools/check.sh $PARTS'], ['group', $groups, 'cases', 'tools/test-tools.sh $CASES']) {
  my ($kind, $names, $job, $command) = @$_;
  my $text = $text{$job} // '';
  push @errors, "job '$job': expected the command $command" unless $text =~ /^\s+(- )?run: \Q$command\E$/m;
  my %count;
  $count{$_}++ for map { split ' ' } $text =~ /^          - (.*)$/mg;
  for my $name (split ' ', $names) {
    my $got = delete $count{$name} // 0;
    push @errors, "$kind '$name': expected it in exactly one job, got $got" if $got != 1;
  }
  push @errors, "$kind '$_': there is none of this name" for sort keys %count;
}

print "error: .github/workflows/check.yml: $_\n" for @errors;
print scalar(@jobs), " jobs run every part and every group of cases once\n" unless @errors;
exit(@errors ? 1 : 0);
