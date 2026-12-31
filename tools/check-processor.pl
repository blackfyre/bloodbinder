#!/usr/bin/perl
# Reads `objdump -d --no-show-raw-insn PROGRAM` and prints the first instructions that came after the first x86-64 processors: SSE3 to SSE4.2, AVX and
# FMA, whose names begin with v, and the smaller additions. `tzcnt` is not here, because an older processor runs it as `bsf`.
#
# One function of Blood's `std.crypto` may have some: SHA-256 for processors with instructions for it. The program has a second one without them, and asks
# the processor which it can run. So the function is accepted only when a single jump leads to it, from code that asks for all that it uses.
use strict;
use warnings;

my $newer = join '|', qw(
    v[a-z0-9]+ popcnt lzcnt movbe cmpxchg16b crc32[a-z]* andn bextr bls[a-z]+ bzhi mulx rorx sarx shlx shrx pdep pext adcx adox aes[a-z0-9]+
    sha(?:1|256)[a-z0-9]+ pclmul[a-z]* gf2p8[a-z0-9]+ k[a-z]+[bdqw] rdrand rdseed
    fisttp[a-z]* addsub[a-z]+ hadd[a-z]+ hsub[a-z]+ lddqu movddup movs[hl]dup pabs[bwd] palignr phadd[a-z]+ phsub[a-z]+ pmaddubsw pmulhrsw pshufb psign[bwd]
    blend[a-z]+ pblend[a-z]+ dpp[sd] extractps insertps movntdqa mpsadbw packusdw pcmpeqq pcmpgtq pcmp[ei]str[im] pextr[bdq] phminposuw pinsr[bdq]
    pmax(?:sb|sd|ud|uw) pmin(?:sb|sd|ud|uw) pmov[sz]x[a-z]+ pmuldq pmulld ptest round[ps][sd]);
$newer .= '|pextrw\s.*,[^,%]*\(.*';   # into memory; into a register is older
my $prefix = qr/(?:(?:lock|rep[a-z]*|data16|bnd|notrack|[cdefgs]s|rex[.A-Z]*) )*/;

# The program has no names. Blood fills the space between two functions with `int3`.
my (@functions, @lines);
my $read = 0;
while (my $line = <STDIN>) {
    next unless $line =~ /^ *([0-9a-f]+):\s+(.*?)\s*$/;
    $read++;
    if ($2 eq 'int3') { push @functions, [@lines] if @lines; @lines = () } else { push @lines, [$1, $2] }
}
push @functions, [@lines] if @lines;
$read or do { print "expected the instructions of a program\n"; exit 1 };

my @found;
for my $function (@functions) {
    my @new = grep { $_->[1] =~ /^$prefix(?:$newer)(?:\s|$)/ } @$function;
    push @found, @new unless !@new || is_sha256_that_asks($function, \@new);
}
print "$_->[0]: $_->[1]\n" for @found[0 .. ($#found < 2 ? $#found : 2)];
exit(@found ? 1 : 0);

sub is_sha256_that_asks {
    my ($function, $new) = @_;
    return 0 unless grep { $_->[1] =~ /^sha256rnds2\s/ } @$new;
    return 0 if grep { $_->[1] !~ /^(?:sha256(?:rnds2|msg1|msg2)|pshufb|palignr|pblendw)\s/ } @$new;
    my $start = $function->[0][0];
    my @callers = grep { grep { $_->[1] =~ /\b0x0*$start\b/ } @$_ } @functions;
    return 0 unless @callers == 1 && 1 == grep { $_->[1] =~ /\b0x0*$start\b/ } @{$callers[0]};
    # SSSE3 and SSE4.1 are the bits 9 and 19 of the first answer, and SHA is bit 29 of the second.
    my $text = join "\n", map { $_->[1] } @{$callers[0]};
    return $text =~ /^cpuid\nnot\s+%ecx\ntest\s+\$0x80200,%ecx\njne\s.*^cpuid\nand\s+\$0x20000000,%ebx$/ms;
}
