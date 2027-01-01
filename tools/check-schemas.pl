#!/usr/bin/env perl
# Checks the messages of extensions: tools/check-schemas.pl FOLDER, with the folder of the project.
#   1. Each example in schemas/ is allowed or not allowed by its schema, as the name of its folder says (schemas/README.md).
#   2. Each schema still keeps what the last release promised. That release is the highest tag vX.Y.Z of the repository in FOLDER. Where that tag is the
#      present commit, the one before counts too.
# The rules are in openspec/changes/archive/2027-01-01-extensions/design.md, decision 4. They differ by direction: an extension relies on everything that it gets,
# so there only new fields and fields that are always there now may differ. What an extension gives may become wider. For that this tool looks for a
# proof that each message which was valid still is. Where it finds none it fails, also when a person can see that the change is harmless. A wider
# pattern can be written as anyOf with the old pattern and the new one.
# It knows only the parts of JSON Schema that our schemas use and fails on every other, so that none is passed over in silence.
use strict;
use warnings FATAL => 'all';
no warnings 'recursion';
use Encode ();
use File::Find;
use Scalar::Util qw(refaddr);

# The messages of each kind of extension, and whether the extension gets or gives them.
my %messages = (
  'content-source' => { request => 'gets', answer => 'gives' },
  'functions' => { arguments => 'gets', result => 'gives' },
);

my $root = shift // die "usage: check-schemas.pl FOLDER\n";
my ($bad, $examples) = (0, 0);
# What leaves nothing to check ends the tool.
sub stop { complain(@_); exit 1 }
sub complain { print map { Encode::encode('UTF-8', $_) } 'error: ', @_, "\n"; $bad = 1 }

# --- JSON. A reader of our own, because JSON::PP takes the last of two equal names and turns a long number into text.
# Text is a plain scalar, null is undef, objects and lists are references, numbers and true or false are blessed.
sub read_json {
  my ($bytes) = @_;
  my $text = eval { Encode::decode('UTF-8', $bytes, Encode::FB_CROAK) } // die "expected UTF-8\n";
  my $value = json_value(\$text);
  $text =~ /\G[ \t\r\n]*/gc;
  die 'expected nothing behind the value, at character ' . (pos($text) + 1) . "\n" if pos($text) < length $text;
  return $value;
}
sub json_value {
  my ($t) = @_;
  $$t =~ /\G[ \t\r\n]*/gc;
  return json_text($t) if $$t =~ /\G"/gc;
  return undef if $$t =~ /\Gnull/gc;
  return bless { true => $1 eq 'true' }, 'Bool' if $$t =~ /\G(true|false)/gc;
  return bless { text => $1 }, 'Number' if $$t =~ /\G(-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][-+]?[0-9]+)?)/gc;
  if ($$t =~ /\G\[[ \t\r\n]*/gc) {
    my @list;
    return \@list if $$t =~ /\G\]/gc;
    while (1) {
      push @list, json_value($t);
      return \@list if $$t =~ /\G[ \t\r\n]*\]/gc;
      $$t =~ /\G[ \t\r\n]*,/gc or json_stop($t, 'a comma or ]');
    }
  }
  if ($$t =~ /\G\{[ \t\r\n]*/gc) {
    my %map;
    return \%map if $$t =~ /\G\}/gc;
    while (1) {
      $$t =~ /\G[ \t\r\n]*"/gc or json_stop($t, 'a name');
      my $name = json_text($t);
      die "the name '$name' is there twice\n" if exists $map{$name};
      $$t =~ /\G[ \t\r\n]*:/gc or json_stop($t, 'a colon');
      $map{$name} = json_value($t);
      return \%map if $$t =~ /\G[ \t\r\n]*\}/gc;
      $$t =~ /\G[ \t\r\n]*,/gc or json_stop($t, 'a comma or }');
    }
  }
  json_stop($t, 'JSON');
}
sub json_text {
  my ($t) = @_;
  my %short = (b => "\b", f => "\f", n => "\n", r => "\r", t => "\t", '"' => '"', '\\' => '\\', '/' => '/');
  my $out = '';
  while (1) {
    if ($$t =~ /\G([^"\\\x00-\x1f]+)/gc) { $out .= $1 }
    elsif ($$t =~ /\G"/gc) { return $out }
    elsif ($$t =~ /\G\\([bfnrt"\\\/])/gc) { $out .= $short{$1} }
    elsif ($$t =~ /\G\\u([dD][89abAB][0-9a-fA-F]{2})\\u([dD][c-fC-F][0-9a-fA-F]{2})/gc) { $out .= chr(0x10000 + ((hex($1) - 0xd800) << 10) + hex($2) - 0xdc00) }
    elsif ($$t =~ /\G\\u(?![dD][89a-fA-F])([0-9a-fA-F]{4})/gc) { $out .= chr hex $1 }
    else { json_stop($t, 'text up to "') }
  }
}
sub json_stop { my ($t, $wanted) = @_; die "expected $wanted at character " . ((pos($$t) // 0) + 1) . "\n" }

# 1, 1.0 and 10e-1 are one number, and a whole one.
sub number {
  my ($sign, $whole, $part, $power) = $_[0]{text} =~ /^(-?)([0-9]+)(?:\.([0-9]+))?(?:[eE]([-+]?[0-9]+))?$/;
  my $digits = $whole . ($part // '');
  $power = ($power // 0) - length($part // '');
  $digits =~ s/^0+//;
  return '0e0' if $digits eq '';
  $power += length $1 if $digits =~ s/(0+)$//;
  return "$sign${digits}e$power";
}
# Two values are equal when these texts are.
sub canonical {
  my ($v) = @_;
  return 'null' unless defined $v;
  return 'text ' . length($v) . ":$v" unless ref $v;
  return $v->{true} ? 'true' : 'false' if ref $v eq 'Bool';
  return number($v) if ref $v eq 'Number';
  return '[' . join(',', map { canonical($_) } @$v) . ']' if ref $v eq 'ARRAY';
  return '{' . join(',', map { canonical($_) . '=' . canonical($v->{$_}) } sort keys %$v) . '}';
}

# --- Schemas. Each value has exactly one of these types; `number` in a schema means the last two.
my @types = qw(null boolean object array string integer fraction);
my %type_names = (number => ['integer', 'fraction'], map { $_ => [$_] } @types[0 .. 5]);
sub type_of {
  my ($v) = @_;
  return 'null' unless defined $v;
  return 'string' unless ref $v;
  return number($v) =~ /e-/ ? 'fraction' : 'integer' if ref $v eq 'Number';
  return { Bool => 'boolean', ARRAY => 'array', HASH => 'object' }->{ ref $v };
}
sub types_of { my ($s) = @_; my $t = $s->{type} // return @types; return map { @{ $type_names{$_} } } ref $t ? @$t : $t }

my $anything = {};
my $draft = 'https://json-schema.org/draft/2020-12/schema';
my %words = map { $_ => 1 } qw($schema $defs title description);
# Where each $ref leads, by the address of the schema that holds it. Schemas that were read stay in memory, so no address is used again.
my (%leads_to, @kept, %patterns);
my $direction = '';

# PATH is that below schemas/, which says whether an extension gets or gives the message.
sub direction_of { my ($path) = @_; return $path =~ m{^(.+)-[0-9]+/([^/]+)\.json$} ? ($messages{$1} // {})->{$2} // '' : 'gives' }
sub read_schema {
  my ($bytes, $path) = @_;
  $direction = direction_of($path);
  my $s = read_json($bytes);
  push @kept, $s;
  die "expected a schema with \$schema $draft\n" unless ref $s eq 'HASH' && ($s->{'$schema'} // '') eq $draft;
  vet($s, $s, 'the top', 0);
  return $s;
}
# Stops at everything that the functions below would not look at.
sub vet {
  my ($s, $top, $at, $in_not) = @_;
  return if ref $s eq 'Bool';
  my $stop = sub { die "$at: @_\n" };
  $stop->('expected a schema') unless ref $s eq 'HASH';
  my $inner = sub { my ($part, $name) = @_; vet($part, $top, $at eq 'the top' ? $name : "$at/$name", $in_not || $name eq 'not') };
  my $names = sub { ref $_[0] eq 'ARRAY' && !grep { !defined || ref } @{ $_[0] } };
  for my $key (sort keys %$s) {
    my $v = $s->{$key};
    my $kind = type_of($v);
    if ($key eq 'title' || $key eq 'description') { $stop->("$key: expected text") if $kind ne 'string' }
    elsif ($key eq '$schema') { $stop->('$schema: expected it at the top only') if $s != $top }
    elsif ($key eq '$defs') {
      $stop->('$defs: expected an object at the top') if $s != $top || $kind ne 'object';
      $inner->($v->{$_}, "\$defs/$_") for sort keys %$v;
    }
    elsif ($key eq '$ref') {
      my ($name) = $kind eq 'string' ? $v =~ m{^#/\$defs/([A-Za-z0-9_-]+)\z} : ();
      $stop->('$ref: expected #/$defs/NAME') unless defined $name;
      $stop->("\$ref: there is no $v") unless ref $top->{'$defs'} eq 'HASH' && exists $top->{'$defs'}{$name};
      $stop->('$ref: this tool does not follow one inside not') if $in_not;
      for (keys %$s) { $stop->("\$ref: this tool does not know it beside $_") unless $_ eq '$ref' || $words{$_} }
      $leads_to{ refaddr $s } = $top->{'$defs'}{$name};
    }
    elsif ($key eq 'type') {
      my $list = $kind eq 'string' ? [$v] : $v;
      $stop->('type: expected one or more names of types') unless $names->($list) && @$list && !grep { !$type_names{$_} } @$list;
    }
    elsif ($key eq 'required') { $stop->('required: expected a list of names') unless $names->($v) }
    elsif ($key eq 'properties') {
      $stop->('properties: expected an object') if $kind ne 'object';
      $inner->($v->{$_}, $_) for sort keys %$v;
    }
    elsif ($key eq 'oneOf' || $key eq 'anyOf' || $key eq 'prefixItems') {
      $stop->("$key: expected a list of schemas") unless $kind eq 'array' && @$v;
      $inner->($v->[$_], "$key/$_") for 0 .. $#$v;
      next if $key eq 'prefixItems';
      # With oneOf, a form that allows less can let a message through that fitted two forms before.
      $stop->('oneOf: this tool cannot compare it in what an extension gets; expected anyOf') if $key eq 'oneOf' && $direction eq 'gets';
      for (keys %$s) { $stop->("$key: this tool does not know it beside $_") unless $_ eq $key || $words{$_} || $_ eq 'type' || $_ eq 'required' }
    }
    elsif ($key eq 'additionalProperties' || $key eq 'items' || $key eq 'not') { $inner->($v, $key) }
    elsif ($key eq 'const') { }
    elsif ($key eq 'pattern') {
      $stop->('pattern: expected text') if $kind ne 'string';
      $patterns{$v} //= eval { pattern($v) } // $stop->("pattern: $@");
    }
    elsif ($key =~ /^(?:min|max)Length$|^minItems$/) { $stop->("$key: expected a whole number without a sign") unless $kind eq 'integer' && $v->{text} =~ /^[0-9]{1,9}$/ }
    elsif ($key eq 'uniqueItems') { $stop->('uniqueItems: expected true or false') if $kind ne 'boolean' }
    else { $stop->("this tool does not know '$key' of JSON Schema. Teach it the word, or the check would pass over it in silence") }
  }
  no_circle($s, $at, {});
}
# A schema that asks about the same value again and again has no meaning.
sub no_circle {
  my ($s, $at, $seen) = @_;
  return unless ref $s eq 'HASH';
  die "$at: this schema leads to itself\n" if $seen->{ refaddr $s };
  local $seen->{ refaddr $s } = 1;
  no_circle($_, $at, $seen) for $leads_to{ refaddr $s } // (), $s->{not} // (), @{ $s->{oneOf} // $s->{anyOf} // [] };
}

# The pattern as one of Perl. What differs is written anew: `$` of Perl also stands before a line break at the end, and sign by sign only what means the same passes.
sub pattern {
  my ($p) = @_;
  my $sign = sub { sprintf '\x{%x}', ord $_[0] };
  my $escaped = qr/\\(?:u([0-9a-fA-F]{4})|([.\\\/]))/;
  my ($out, $atom) = ('', 0); # $atom: whether something stands before that * + ? or {n,m} can repeat
  pos($p) = 0;
  while (pos($p) < length $p) {
    if ($p =~ /\G\^/gc) { $out .= '\A'; $atom = 0 }
    elsif ($p =~ /\G\$/gc) { $out .= '\z'; $atom = 0 }
    elsif ($p =~ /\G(\(\?!|\(|\|)/gc) { $out .= $1; $atom = 0 }
    elsif ($p =~ /\G\)/gc) { $out .= ')'; $atom = 1 }
    elsif ($p =~ /\G$escaped/gc) { $out .= $sign->(defined $1 ? chr hex $1 : $2); $atom = 1 }
    elsif ($p =~ /\G\[(\^?)/gc) {
      $out .= "[$1";
      my $count = 0;
      until ($p =~ /\G\]/gc) {
        # A hyphen stands for a range between two signs, and for itself elsewhere.
        my $one = $p =~ /\G$escaped/gc ? $sign->(defined $1 ? chr hex $1 : $2) : $p =~ /\G([^\\\[\]])/gc ? $sign->($1) : die "this tool cannot read it at character " . (pos($p) + 1) . "\n";
        $out .= $one;
        $out .= '-' if $p =~ /\G-(?!\])/gc;
        $count++;
      }
      die "this tool does not know a class without signs\n" unless $count;
      $out .= ']';
      $atom = 1;
    }
    elsif ($atom && $p =~ /\G([*+?]|\{[0-9]+(?:,[0-9]*)?\})/gc) { $out .= $1; $atom = 0 }
    elsif ($p =~ /\G([A-Za-z0-9 \/_:-])/gc) { $out .= $sign->($1); $atom = 1 }
    else { die "this tool cannot read it at character " . (pos($p) + 1) . "\n" }
  }
  return eval { qr/$out/ } // die "Perl cannot read it: $@\n";
}

# The schema that counts: behind each $ref, {} for true and undef for false.
sub target {
  my ($s) = @_;
  $s = $leads_to{ refaddr $s } while ref $s eq 'HASH' && $leads_to{ refaddr $s };
  return ref $s eq 'HASH' ? $s : $s->{true} ? $anything : undef;
}
sub at { my ($at, $name) = @_; return $at eq '' ? $name : $name =~ /^\[/ ? "$at$name" : "$at.$name" }
sub field { return $_[0] eq '' ? 'the message' : "`$_[0]`" }
sub property { my ($s, $name) = @_; return ($s->{properties} // {})->{$name} // $s->{additionalProperties} // $anything }
sub item { my ($s, $i) = @_; my $first = $s->{prefixItems} // []; return $i < @$first ? $first->[$i] : $s->{items} // $anything }

# Why the schema does not allow the value, or nothing.
sub problem {
  my ($v, $s, $at) = @_;
  $s = target($s) // return field($at) . ' is not allowed';
  my $type = type_of($v);
  return field($at) . " is of the type $type" unless grep { $_ eq $type } types_of($s);
  return field($at) . ' has another value than the one that is allowed' if exists $s->{const} && canonical($v) ne canonical($s->{const});
  return field($at) . ' has a value that is not allowed' if exists $s->{not} && !problem($v, $s->{not}, $at);
  if ($type eq 'string') {
    return field($at) . ' does not fit the pattern' if exists $s->{pattern} && $v !~ $patterns{ $s->{pattern} };
    return field($at) . ' is too short' if $s->{minLength} && length $v < $s->{minLength}{text};
    return field($at) . ' is too long' if $s->{maxLength} && length $v > $s->{maxLength}{text};
  }
  elsif ($type eq 'array') {
    return field($at) . ' has too few entries' if $s->{minItems} && @$v < $s->{minItems}{text};
    my %seen;
    return field($at) . ' has an entry twice' if $s->{uniqueItems} && $s->{uniqueItems}{true} && grep { $seen{ canonical($_) }++ } @$v;
    for my $i (0 .. $#$v) { my $why = problem($v->[$i], item($s, $i), at($at, "[$i]")); return $why if $why }
  }
  elsif ($type eq 'object') {
    for (@{ $s->{required} // [] }) { return field(at($at, $_)) . ' is missing' unless exists $v->{$_} }
    for (sort keys %$v) { my $why = problem($v->{$_}, property($s, $_), at($at, $_)); return $why if $why }
  }
  if (my $forms = $s->{anyOf} // $s->{oneOf}) {
    my @whys = map { problem($v, $_, $at) // '' } @$forms;
    my $fit = grep { !$_ } @whys;
    return field($at) . ' fits no form: ' . join('; ', @whys) unless $fit;
    return field($at) . ' fits more than one form' if $s->{oneOf} && $fit > 1;
  }
  return;
}

# --- What an extension gives: every message that was valid stays valid.
# The values that some schemas allow together, as cases: each has one type and a list of schemas without a choice. A case can hold no value at
# all, and a part that is not looked at makes it larger, so what holds for all cases holds for all values.
sub cases {
  my @cases = ([]);
  for my $s (@_) {
    my $t = target($s) // return;
    my $forms = $t->{anyOf} // $t->{oneOf};
    my @own = $forms ? map { map { [$t, @{ $_->{all} }] } cases($_) } @$forms : [$t];
    # One form is there for each of its types, and the types are counted below.
    my %seen;
    @own = grep { !$seen{ join ' ', map { refaddr $_ } @$_ }++ } @own;
    @cases = map { my $case = $_; map { [@$case, @$_] } @own } @cases;
  }
  my @out;
  for my $all (@cases) {
    my %count;
    for my $s (@$all) { my %of = map { $_ => 1 } types_of($s); $count{$_}++ for keys %of }
    # Each schema once, and none that says nothing: with these, the list would grow with each turn through a schema that leads to itself.
    my %once;
    my @short = grep { %$_ && !$once{ refaddr $_ }++ } @$all;
    push @out, map { { type => $_, all => \@short } } grep { ($count{$_} // 0) == @$all } @types;
  }
  return @out;
}
sub key_of { my ($case) = @_; return join ' ', $case->{type}, sort map { refaddr $_ } @{ $case->{all} } }
sub least { my ($case, $key) = @_; my $most = 0; for (@{ $case->{all} }) { $most = $_->{$key}{text} if $_->{$key} && $_->{$key}{text} > $most } return $most }
sub needed { my ($case) = @_; return map { $_ => 1 } map { @{ $_->{required} // [] } } @{ $case->{all} } }

# The reasons why a value of the old schemas may not be allowed by the new one. Pairs that are being compared count as proved: to come back to one, a
# value has to be inside another, and values are finite.
my %comparing;
sub unmet {
  my ($old, $new, $at) = @_;
  my %seen;
  return grep { !$seen{$_}++ } map { unmet_case($_, $new, $at) } cases(@$old);
}
sub unmet_case {
  my ($case, $new, $at) = @_;
  my @all = @{ $case->{all} };
  my $type = $case->{type};
  my $b = target($new) // return field($at) . ' is not allowed any more';
  for (grep { exists $_->{const} } @all) { my $why = problem($_->{const}, $b, $at); return $why ? "$why now" : () }
  my $key = key_of($case) . ' > ' . refaddr $b;
  return if $comparing{$key};
  local $comparing{$key} = 1;
  return field($at) . ' could be of the type ' . ($type eq 'fraction' ? 'number' : $type) . ' and no longer can' unless grep { $_ eq $type } types_of($b);

  my @why;
  my %needed = needed($case);
  if ($type eq 'object') { push @why, map { field(at($at, $_)) . ' is needed now' } grep { !$needed{$_} } @{ $b->{required} // [] } }
  if (my $forms = $b->{anyOf} // $b->{oneOf}) { return (@why, unmet_forms($case, $forms, !!$b->{oneOf}, $at)) }

  push @why, field($at) . ' could have other values than the only one that is allowed now' if exists $b->{const};
  if (exists $b->{not}) {
    my $same = canonical($b->{not});
    push @why, field($at) . ' could have a value that is not allowed any more' unless apart($case, $b->{not}) || grep { exists $_->{not} && canonical($_->{not}) eq $same } @all;
  }
  if ($type eq 'string') {
    push @why, field($at) . ' has another pattern, and nothing shows that each old value fits it' if exists $b->{pattern} && !grep { exists $_->{pattern} && $_->{pattern} eq $b->{pattern} } @all;
    push @why, field($at) . ' could be shorter' if $b->{minLength} && least($case, 'minLength') < $b->{minLength}{text};
    push @why, field($at) . ' could be longer' if $b->{maxLength} && !grep { $_->{maxLength} && $_->{maxLength}{text} <= $b->{maxLength}{text} } @all;
  }
  elsif ($type eq 'array') {
    push @why, field($at) . ' could have fewer entries' if $b->{minItems} && least($case, 'minItems') < $b->{minItems}{text};
    push @why, field($at) . ' could have an entry twice' if $b->{uniqueItems} && $b->{uniqueItems}{true} && !grep { $_->{uniqueItems} && $_->{uniqueItems}{true} } @all;
    my $first = 0;
    for (@all, $b) { my $count = @{ $_->{prefixItems} // [] }; $first = $count if $count > $first }
    # The entry after the first ones stands for all that follow.
    for my $i (0 .. $first) { push @why, unmet([map { item($_, $i) } @all], item($b, $i), at($at, $i < $first ? "[$i]" : '[]')) }
  }
  elsif ($type eq 'object') {
    # A field that the old schema names must keep its name, also where any other name is allowed: the program would pass over it in silence.
    my %named;
    for my $s (@all) { $named{$_} = 1 for grep { target($s->{properties}{$_}) } keys %{ $s->{properties} // {} } }
    my %names = (%named, map { $_ => 1 } keys %{ $b->{properties} // {} });
    for my $name (sort keys %names) {
      if ($named{$name} && !($b->{properties} && exists $b->{properties}{$name})) { push @why, field(at($at, $name)) . ' was removed' }
      else { push @why, unmet([map { property($_, $name) } @all], property($b, $name), at($at, $name)) }
    }
    push @why, unmet([map { $_->{additionalProperties} // $anything } @all], $b->{additionalProperties} // $anything, at($at, '*'));
  }
  return @why;
}
# A case has to fit one form as a whole, and with oneOf no second form may allow any of its values.
sub unmet_forms {
  my ($case, $forms, $only_one, $at) = @_;
  my ($overlap, @best);
  my %needed = needed($case);
  for my $i (0 .. $#$forms) {
    my @why = unmet_case($case, $forms->[$i], $at);
    my $alone = !$only_one || !grep { $_ != $i && !apart($case, $forms->[$_]) } 0 .. $#$forms;
    return if !@why && $alone;
    if (!@why) { $overlap = 1 }
    # The reasons of the form that was meant: one that can still hold the message, or that needs the same fields.
    elsif ((!@best || @why < @best) && (!apart($case, $forms->[$i]) || %needed && grep { my %its = needed($_); !grep { !$its{$_} } keys %needed } cases($forms->[$i]))) { @best = @why }
  }
  return field($at) . ' could fit more than one form now' if $overlap;
  return @best if @best;
  return field($at) . (%needed ? ' with ' . join(' and ', map { "`$_`" } sort keys %needed) : " of the type $case->{type}") . ' fits no form any more';
}
# Whether it is certain that no value of the case is allowed by the schema.
my %parting;
sub apart { my ($case, $s) = @_; return !grep { !apart_cases($case, $_) } cases($s) }
sub apart_cases {
  my ($x, $y) = @_;
  return 1 if $x->{type} ne $y->{type};
  for ([$x, $y], [$y, $x]) {
    my ($one, $other) = @$_;
    for my $s (grep { exists $_->{const} } @{ $one->{all} }) { return 1 if grep { problem($s->{const}, $_, '') } @{ $other->{all} } }
  }
  return 0 if $x->{type} ne 'object';
  my $key = key_of($x) . ' | ' . key_of($y);
  return 0 if $parting{$key};
  local $parting{$key} = 1;
  my %needed = (needed($x), needed($y));
  for my $name (sort keys %needed) {
    my @x = cases(map { property($_, $name) } @{ $x->{all} });
    my @y = cases(map { property($_, $name) } @{ $y->{all} });
    return 1 unless grep { my $one = $_; grep { !apart_cases($one, $_) } @y } @x;
  }
  return 0;
}

# --- What an extension gets: nothing differs but new fields, and fields that are always there now.
sub differs {
  my ($old, $new, $at) = @_;
  my ($a, $b) = (target($old), target($new));
  return if !$a && !$b;
  return field($at) . ' changed what it can be' if !$a || !$b;
  my $key = refaddr($a) . ' = ' . refaddr($b);
  return if $comparing{$key};
  local $comparing{$key} = 1;
  my @why;
  my %keys = map { $_ => 1 } grep { !$words{$_} } keys %$a, keys %$b;
  # Without the word, these two allow anything.
  for (['additionalProperties', '*'], ['items', '[]']) {
    my ($word, $name) = @$_;
    push @why, differs($a->{$word} // $anything, $b->{$word} // $anything, at($at, $name)) if delete $keys{$word};
  }
  if (delete $keys{properties}) {
    my ($was, $is) = ($a->{properties} // {}, $b->{properties} // {});
    push @why, map { exists $is->{$_} ? differs($was->{$_}, $is->{$_}, at($at, $_)) : field(at($at, $_)) . ' was removed' } sort keys %$was;
    # Where the old schema said what each further field is, a new one would be something else.
    my $more = target($a->{additionalProperties} // $anything);
    push @why, map { field(at($at, $_)) . ' is new where all fields were alike' } grep { !exists $was->{$_} } sort keys %$is if $more && %$more;
  }
  if (delete $keys{required}) {
    my %is = map { $_ => 1 } @{ $b->{required} // [] };
    push @why, map { field(at($at, $_)) . ' was always there and no longer is' } grep { !$is{$_} } @{ $a->{required} // [] };
  }
  if (delete $keys{type}) { push @why, field($at) . ' changed its type' if join(' ', sort(types_of($a))) ne join(' ', sort(types_of($b))) }
  for my $word (sort keys %keys) {
    if (!exists $a->{$word} || !exists $b->{$word}) { push @why, field($at) . " changed '$word'" }
    elsif ($word =~ /^(?:anyOf|prefixItems)$/ && @{ $a->{$word} } == @{ $b->{$word} }) { push @why, map { differs($a->{$word}[$_], $b->{$word}[$_], $word eq 'prefixItems' ? at($at, "[$_]") : $at) } 0 .. $#{ $a->{$word} } }
    elsif (canonical($a->{$word}) ne canonical($b->{$word})) { push @why, field($at) . " changed '$word'" }
  }
  return @why;
}

# --- The files. A set of schemas is a map from the path below schemas/ to what was read.
sub slurp { my ($path) = @_; open my $in, '<:raw', $path or die "$!\n"; local $/; my $text = <$in>; close $in or die "$!\n"; return $text // '' }
# The only value that a schema allows for a field, or nothing.
sub const_of { my ($s, $name) = @_; my $field = property(target($s) // return, $name); return ref $field eq 'HASH' ? $field->{const} : undef }
# The forms of extension.json by kind and version, such as content-source-1.
sub forms {
  my ($s) = @_;
  my %forms;
  for my $form (@{ $s->{oneOf} // [] }) {
    my ($kind, $version) = map { const_of($form, $_) } qw(kind interface);
    die "expected oneOf with forms that each have one kind and one whole number as interface\n" unless defined $kind && !ref $kind && ref $version eq 'Number' && $version->{text} =~ /^[1-9][0-9]*$/;
    die "the form of $kind-$version->{text} is there twice\n" if $forms{"$kind-$version->{text}"};
    $forms{"$kind-$version->{text}"} = $form;
  }
  return \%forms;
}

my (%now, %files);
stop("$root/schemas: expected a folder") unless -d "$root/schemas";
find({ no_chdir => 1, wanted => sub { return if -d $_ && !-l $_; $files{ substr $_, length "$root/schemas/" } = 1 } }, "$root/schemas");
my %examples;
for my $path (sort keys %files) {
  complain("schemas/$path: expected an ordinary file"), next if -l "$root/schemas/$path" || !-f _;
  next if $path eq 'README.md' || $path =~ m{^content-source-[1-9][0-9]*/environment\.json$};
  my ($schema, $folder) = ($path, '');
  if ($path =~ m{^(.+)/(valid|invalid|refused)/[^/]+\.(jsonl?)$}) {
    ($schema, $folder, my $ending) = ("$1.json", $2, $3);
    my $lines = $schema =~ m{/answer\.json$} ? 'jsonl' : 'json';
    complain("schemas/$path: expected an example with the ending .$lines") if $ending ne $lines;
  }
  my $known = $schema eq 'extension.json' || $schema =~ m{^(.+)-[1-9][0-9]*/([^/]+)\.json$} && $messages{$1} && $messages{$1}{$2};
  complain("schemas/$path: this tool does not know what it is"), next unless $known;
  if ($folder) { push @{ $examples{$schema}{$folder} }, $path; next }
  my $read = eval { read_schema(slurp("$root/schemas/$path"), $path) };
  if ($read) { $now{$path} = $read } else { complain("schemas/$path: $@" =~ s/\n\z//r) }
}
my %versions;
$versions{$_} = 1 for map { m{^([^/]+)/} } keys %files;
for my $version (grep { !$messages{ s/-[1-9][0-9]*$//r } } sort keys %versions) { delete $versions{$version} } # the folder of examples of extension.json, or one that was named above
for my $version (sort keys %versions) {
  for (sort keys %{ $messages{ $version =~ s/-[0-9]+$//r } }) { complain("schemas/$version/$_.json: expected this schema") unless $files{"$version/$_.json"} }
  # A folder with a new number is a new version only when its messages say so.
  my $request = $now{"$version/request.json"} or next;
  my ($number) = $version =~ /([0-9]+)$/;
  my $said = const_of($request, 'interface');
  complain("schemas/$version/request.json: `interface`: expected const $number, as the folder says") unless ref $said eq 'Number' && number($said) eq number({ text => $number });
}
complain('schemas/extension.json: expected this schema') unless $files{'extension.json'};
if ($now{'extension.json'}) {
  my $forms = eval { forms($now{'extension.json'}) };
  if (!$forms) { complain("schemas/extension.json: $@" =~ s/\n\z//r) }
  else {
    complain("schemas/extension.json: has no form for the folder schemas/$_") for grep { !$forms->{$_} } sort keys %versions;
    complain("schemas/extension.json: has a form for $_, and there is no folder schemas/$_") for grep { !$versions{$_} } sort keys %$forms;
  }
}

for my $path (sort keys %now) {
  my $schema = $now{$path};
  for my $folder ('valid', 'invalid') { complain('schemas/', $path =~ s/\.json$//r, "/$folder: expected at least one example") unless $examples{$path}{$folder} }
  for my $folder (sort keys %{ $examples{$path} // {} }) {
    EXAMPLE: for my $example (@{ $examples{$path}{$folder} }) {
      $examples++;
      my $text = eval { slurp("$root/schemas/$example") };
      complain("schemas/$example: cannot read it: $@" =~ s/\n\z//r), next unless defined $text;
      my $lines = $example =~ /\.jsonl$/;
      if ($text eq '' && $folder ne 'refused') { complain("schemas/$example: expected at least one line"); next }
      my ($number, @whys) = (0);
      for my $line ($lines ? split(/\n/, $text =~ s/\n\z//r, -1) : $text) {
        $number++;
        my ($value) = my @read = eval { read_json($line) };
        # Only a program can write a line that is no JSON. The other examples are written by us.
        if (!@read && !$lines) { complain("schemas/$example: $@" =~ s/\n\z//r); next EXAMPLE }
        my $why = @read ? problem($value, $schema, '') : $@ =~ s/\n\z//r;
        push @whys, $lines ? "line $number: $why" : $why if $why;
      }
      if ($folder eq 'invalid') { complain("schemas/$example: expected that schemas/$path does not allow it, and it does") unless @whys }
      else { complain("schemas/$example: expected that schemas/$path allows it: $_") for @whys }
    }
  }
}

# --- The last release.
# In a hook, Git names its repository in the environment, and would read that one in place of the one in FOLDER.
delete @ENV{ split /\n/, `git rev-parse --local-env-vars` // '' };
sub git {
  open my $out, '-|', 'git', '--no-replace-objects', '-C', $root, @_ or stop("cannot start git: $!");
  binmode $out;
  my $text = do { local $/; <$out> } // '';
  return close $out ? $text : undef;
}
# The entries of schemas/ in a release: none when it has no such folder.
sub schemas_of {
  my ($tag) = @_;
  my $commit = git('rev-parse', '--verify', "refs/tags/$tag^{commit}") // stop("cannot read the tag $tag, so the schemas cannot be compared with that release");
  chomp $commit;
  my $listed = git('ls-tree', '-r', '-z', $commit, '--', 'schemas') // stop("cannot read the files of $tag, so the schemas cannot be compared with that release");
  return ($commit, split /\0/, $listed);
}
# Names each promise of the release that is broken now, and returns the number of schemas that were compared.
sub compare {
  my ($tag, @entries) = @_;
  my %then;
  for (@entries) {
    my ($hash, $path) = m{^[0-9]+ [a-z]+ ([0-9a-f]+)\tschemas/((?:[^/]+/)?[^/]+\.json)$}s or next;
    next if $path =~ m{/environment\.json$};
    my $text = git('cat-file', 'blob', $hash) // stop("$tag: cannot read schemas/$path, so it cannot be compared");
    $then{$path} = eval { read_schema($text, $path) } // stop("$tag: schemas/$path: $@");
  }
  my $forms = eval { forms($then{'extension.json'} // die "expected this file\n") } // stop("$tag: schemas/extension.json: $@");

  # A version that is gone is right when a higher one of its kind took its place. While it is there, it keeps its promises.
  my (%gone, %before, %highest);
  $before{$_} = 1 for keys %$forms, map { m{^([^/]+)/} } keys %then;
  for my $version (sort keys %before) {
    my ($kind, $number) = $version =~ /^(.+)-([0-9]+)$/ or stop("$tag: schemas/$version: this tool does not know what it is");
    $highest{$kind} = $number if $number > ($highest{$kind} // 0);
    next if $versions{$version};
    my ($higher) = grep { /^\Q$kind\E-([0-9]+)$/ && $1 > $number } sort keys %versions;
    if ($higher) { print "schemas/$version is gone since $tag, and schemas/$higher is there\n"; $gone{$version} = 1 }
    else { complain("schemas/$version: was removed since $tag, and there is no higher version") }
  }
  # A lower number was an interface once, and extensions for it can still be around.
  for my $version (grep { !$before{$_} } sort keys %versions) {
    my ($kind, $number) = $version =~ /^(.+)-([0-9]+)$/;
    complain("schemas/$version: expected a higher number than $highest{$kind}, the highest of this kind in $tag") if $highest{$kind} && $number < $highest{$kind};
  }
  my $count = 0;
  for my $path (sort keys %then) {
    my ($version) = $path =~ m{^(.+)/};
    next if $version && !$versions{$version};
    if (!$files{$path}) { complain("schemas/$path: was removed since $tag; that needs a new version of the interface"); next }
    my $new = $now{$path} or next; # its error was named above
    my $old = $then{$path};
    # Forms of a version that is gone leave with it.
    if (!$version) {
      my @left = map { $forms->{$_} } grep { !$gone{$_} } sort keys %$forms;
      next unless @left;
      $old = { %$old, oneOf => \@left };
      push @kept, $old;
    }
    $count++;
    next if canonical($then{$path}) eq canonical($new);
    complain("schemas/$path: $_, compared with $tag; that needs a new version of the interface") for direction_of($path) eq 'gets' ? differs($old, $new, '') : unmet([$old], $new, '');
  }
  for my $path (sort keys %now) {
    my ($version) = $path =~ m{^(.+)/} or next;
    complain("schemas/$path: is a new message since $tag; that needs a new version of the interface") if $before{$version} && !$then{$path};
  }
  return $count;
}

# Without this, a copy of the project inside another repository would be compared with the tags of that one.
stop("$root: expected the top of a Git repository, where the tags of the releases are") if (git('rev-parse', '--show-prefix') // '-') ne "\n";
my $names = git('for-each-ref', '--format=%(refname:strip=2)', 'refs/tags') // stop('cannot read the tags of the repository');
my @tags = map { "v$_->[3]" } sort { $b->[0] <=> $a->[0] || $b->[1] <=> $a->[1] || $b->[2] <=> $a->[2] } map { /^v(([0-9]+)\.([0-9]+)\.([0-9]+))$/ ? [$2, $3, $4, $1] : () } split /\n/, $names;
stop('found no tag vX.Y.Z of a release, so there is nothing to compare the schemas with; `git fetch --tags` brings the tags') unless @tags;
my $head = git('rev-parse', '--verify', 'HEAD') // stop('cannot read the present commit');
chomp $head;
my ($last, $bare, @compared) = ($tags[0]);
for my $tag (@tags) {
  my ($commit, @entries) = schemas_of($tag);
  if (!@entries) { $bare //= $tag; next }
  # Only the first release with an interface has nothing to be compared with.
  stop("$bare has no schemas, and $tag before it has some") if $bare;
  push @compared, compare($tag, @entries) . " of them compared with $tag";
  last if $commit ne $head;
}
@compared = ("$last has no schemas, so there is nothing to compare them with") unless @compared;
print scalar(keys %now), " schemas and $examples examples; ", join(', ', @compared), "\n" unless $bad;
exit $bad;
