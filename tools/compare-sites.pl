#!/usr/bin/env perl
# Compares all files of two sites: tools/compare-sites.pl BEFORE AFTER prints a line for each difference, such as `changed:guide/index.html`; the other
# words are `added` and `missing`. Exit code: 0 the same files with the same bytes, 1 differences, 2 the folders cannot be compared.
# AFTER can come from a program that nobody has reviewed. No link is followed, only files are opened, and a name is printed with `?` for each character
# that is not a letter, a digit or one of ._/- , because the names go into an issue.
use strict;
use warnings;

my $most = 100_000;
sub stop { print STDERR "error: $_[0]\n"; exit 2 }
sub plain { my $name = shift; $name =~ s{[^A-Za-z0-9._/-]}{?}g; return substr $name, 0, 200 }

sub files {
  my $top = shift;
  my (%size, @folders);
  my $count = 0;
  stop('expected two folders, without links') if -l $top || !-d _;
  @folders = ('');
  while (defined(my $folder = shift @folders)) {
    opendir my $d, "$top/$folder" or stop('cannot read the folder ' . plain($folder) . ": $!");
    for my $name (sort readdir $d) {
      next if $name eq '.' || $name eq '..';
      my $path = "$folder$name";
      my @is = lstat "$top/$path" or stop('cannot read ' . plain($path) . ": $!");
      if (-d _) { push @folders, "$path/" }
      elsif (-f _) { $size{$path} = $is[7] }
      else { stop(plain($path) . ': expected a file or a folder') }
      stop("expected at most $most files and folders") if ++$count > $most;
    }
  }
  return \%size;
}

sub same {
  open my $a, '<:raw', $_[0] or stop('cannot read ' . plain($_[2]) . ": $!");
  open my $b, '<:raw', $_[1] or stop('cannot read ' . plain($_[2]) . ": $!");
  while (1) {
    my $x = read $a, my $left, 65536;
    my $y = read $b, my $right, 65536;
    stop('cannot read ' . plain($_[2]) . ": $!") if !defined $x || !defined $y;
    return 0 if $left ne $right;
    return 1 if !$x;
  }
}

@ARGV == 2 or stop('usage: tools/compare-sites.pl BEFORE AFTER');
my ($before, $after) = @ARGV;
my ($old, $new) = (files($before), files($after));
%$old or stop('expected at least one file in the first folder');
my $count = 0;
for my $path (sort keys %{ { %$old, %$new } }) {
  my $what = !exists $new->{$path} ? 'missing' : !exists $old->{$path} ? 'added'
    : $old->{$path} == $new->{$path} && same("$before/$path", "$after/$path", $path) ? next : 'changed';
  print "$what:", plain($path), "\n";
  $count++;
}
exit($count ? 1 : 0);
