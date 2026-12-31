#!/usr/bin/env bash
# Docs consistency gate for this repo. Each check below says what it guards.
# Run from the repo root: ./scripts/check-docs-consistency.sh
set -u

# Required commands must exist before anything runs. A missing tool (e.g. a
# stripped PATH) must fail loudly here, not let a later check pass without
# running. This guard catches a missing command; the perl and awk checks below
# also catch a command that exists but errors mid-run. The guard must stay above
# the `cd`: with dirname missing, `cd "$(dirname "$0")/.."` becomes `cd "/.."`
# and the checks would scan the whole disk.
for cmd in awk dirname find grep perl sed sort uniq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "FAIL: required command not found: $cmd" >&2
    exit 127
  fi
done

cd "$(dirname "$0")/.."

fail=0

err() { echo "FAIL: $1"; fail=1; }

# 1) No internal-intel patterns anywhere in the docs tree.
if out=$(grep -rniE 'PRIVATE_TEST|\.env::|arn:aws|i-0[0-9a-f]{8,}|100\.22\.[0-9]+\.[0-9]+' \
    --include='*.md' --include='*.sh' . --exclude-dir=.git --exclude-dir=node_modules \
    | grep -v 'scripts/check-docs-consistency.sh'); then
  err "internal-intel pattern found:"$'\n'"$out"
fi

# 2) Superseded PaybackV2 address must not appear outside the upgrade guide's
#    version-history table (where it is documented as superseded).
if out=$(grep -rniE '0xdEA4687FDBA2528d1b30222e199c90b63AF8c850' --include='*.md' . \
    --exclude-dir=.git | grep -v 'vinuchain-testnet/chain-upgrade-guide.md'); then
  err "superseded PaybackV2 address referenced as if current:"$'\n'"$out"
fi

# 3) The wrong-network-id regression. Tolerant of Markdown bold/emphasis
# markers (e.g. "Set the **network id** to **26**"): allow up to 30
# non-digit characters between "network id" and the bare number 26.
if out=$(grep -rniE 'network[ *_]*id[^0-9]{0,30}\b(26|0x1a)\b' --include='*.md' . --exclude-dir=.git); then
  err "wrong network id (26) found:"$'\n'"$out"
fi

# 4) Leftover paste-accident links.
if out=$(grep -rni 'emojiguide\.com' --include='*.md' . --exclude-dir=.git); then
  err "emojiguide paste-accident link found:"$'\n'"$out"
fi

# 5) Mojibake marker characters often appear when UTF-8 is decoded as a
#    Windows code page and then committed as UTF-8. Keep this script ASCII by
#    matching the UTF-8 byte sequences for U+00C2, U+00C3, U+00E2, U+00EF,
#    and U+FFFD through ANSI-C quoted octal escapes.
mojibake_pattern=$'\303\202|\303\203|\303\242|\303\257|\357\277\275'
if out=$(grep -rniE "$mojibake_pattern" --include='*.md' . --exclude-dir=.git); then
  err "mojibake marker found; re-save the affected text as UTF-8 or replace it with plain ASCII:"$'\n'"$out"
fi

# 6) vinuscan.com expired on 2026-07-06, was re-registered on 2026-09-23 and is
#    parked for sale. Never link it again, even though it resolves.
#    Explorer links belong on vinuexplorer.org / testnet.vinuexplorer.org; the
#    staking UI is https://vinuchain.org/staking.
if out=$(grep -rniE '[a-z0-9.-]*vinuscan\.com' --include='*.md' . --exclude-dir=.git); then
  err "vinuscan.com link found; that domain lapsed and is parked for sale. Use vinuexplorer.org / testnet.vinuexplorer.org for explorers, or https://vinuchain.org/staking for staking:"$'\n'"$out"
fi

# 7) Manual anchor IDs must be unique. Duplicate IDs can make GitBook route
#    section links to the wrong heading or fail on generated anchors.
duplicate_ids=$(grep -rhoE 'id="[^"]+"' --include='*.md' . --exclude-dir=.git \
  | sed 's/^id="//; s/"$//' \
  | sort \
  | uniq -d)
if [ -n "$duplicate_ids" ]; then
  out=""
  while IFS= read -r anchor_id; do
    [ -n "$anchor_id" ] || continue
    matches=$(grep -rniF "id=\"$anchor_id\"" --include='*.md' . --exclude-dir=.git)
    out="${out}${anchor_id}"$'\n'"${matches}"$'\n'
  done <<< "$duplicate_ids"
  err "duplicate manual anchor id found:"$'\n'"$out"
fi

# 8) Secret-bearing examples must ignore local credentials and avoid key-bearing output.
for pattern in '.env' '.env.*'; do
  grep -qxF -- "$pattern" .gitignore || err ".gitignore must ignore local credentials: $pattern"
done
secret_pattern="password[[:space:]]*=[[:space:]]*['\"][^$'\"]+['\"]|['\"\`](Decrypted Key:|Decrypted Wallet:|Encrypted Key:|Encrypted Wallet:|Create an account:|Create an account with a Private key:|Adding another account using private key:)"
for sample in "console.log('Decrypted Key:', key)" 'console.log(`Decrypted Key: ${key}`)'; do
  grep -qiE "$secret_pattern" <<<"$sample" || err "check 8 no longer catches a printed key: $sample"
done
if out=$(grep -rniE "$secret_pattern" --include='*.md' technical-docs/web3-methods); then
  err "unsafe wallet secret example found:"$'\n'"$out"
fi

# 9) Rollback guidance must cover every persisted SFC patch currently active.
upgrade_guide="technical-docs/vinuchain-testnet/chain-upgrade-guide.md"
rollback_section=$(sed -n '/^\*\*Per-version rollback deltas\./,/^{% endhint %}$/p' "$upgrade_guide")
bytecode_table=$(sed -n '/^| Sealed patch /,/^$/p' "$upgrade_guide")
for marker in SfcV2Patch7 SfcV2Patch8 SfcV2Patch9 SfcV2Patch10 v2.0.41 v2.0.43 v2.0.44 v2.0.47; do
  if ! grep -qF -- "$marker" <<<"$rollback_section"; then
    err "rollback section is missing current marker: $marker"
  fi
  if ! grep -qF -- "$marker" <<<"$bytecode_table"; then
    err "sealed-bytecode table is missing current marker: $marker"
  fi
done

# 10) Validate local files, heading links and images across the whole book.
# Read one NUL-delimited list so an image and its only reference cannot land
# in different xargs batches.
if out=$(set -o pipefail; find . -name '*.md' -not -path './.git/*' -print0 | perl -0 -MFile::Basename -e '
  my (%used, %anchors, @bad);

  sub read_page {
    my ($file) = @_;
    open my $fh, "<", $file or die "$file: $!";
    local $/;
    return <$fh>;
  }

  sub without_code {
    my ($text) = @_;
    $text =~ s/^[ \t]*```.*?^[ \t]*```[ \t]*\r?$//msg;
    return $text;
  }

  sub anchors {
    my ($file) = @_;
    return $anchors{$file} if exists $anchors{$file};
    my $text = without_code(read_page($file));
    my %ids = map { $_ => 1 } $text =~ /<a\b[^>]*\bid="([^"]+)"/gi;
    # GitBook uses explicit IDs where present. Numbered headings get an id- prefix.
    while ($text =~ /^#{1,6}[ \t]+(.+)$/mg) {
      my $id = lc $1;
      next if $id =~ /<a\b[^>]*\bid=/;
      $id =~ s/[^a-z0-9.]+/-/g;
      $id =~ s/^-|-$//g;
      $id =~ s/^(?=\d)/id-/;
      $ids{$id} = 1;
    }
    return $anchors{$file} = \%ids;
  }

  while (my $page = <STDIN>) {
    chomp $page;
    my $text = read_page($page);
    push @bad, "$page: zero-width space" if $text =~ /\xe2\x80\x8b|&#(?:x200b|8203);/i;
    $text = without_code($text);
    my @links = $text =~ /(?:src|href)="([^"]*)"/g;
    push @links, $+ while $text =~ /\]\((?:<([^>]*)>|((?:[^()\s]|\([^()\s]*\))+))(?:\s+"[^"]*")?\)/g;
    for my $link (@links) {
      next if $link =~ m{^(?:[a-z]+:|//|$)}i;
      my ($path, $fragment) = split /#/, $link, 2;
      $path =~ s/%([0-9a-f]{2})/chr hex $1/gie;
      $path =~ s/\\(.)/$1/g;
      my $target = length($path) ? dirname($page) . "/$path" : $page;
      $used{basename($path)} = 1 if $path =~ m{\.gitbook/assets/};
      if ($page eq "./SUMMARY.md" ? !-f $target : !-e $target) {
        push @bad, "$page: $link";
      } elsif (length($fragment) && $target =~ /\.md$/i) {
        $fragment =~ s/%([0-9a-f]{2})/chr hex $1/gie;
        push @bad, "$page: $link" unless anchors($target)->{$fragment};
      }
    }
  }
  for my $image (glob ".gitbook/assets/*") {
    push @bad, "$image: no page uses this image" unless $used{basename($image)};
  }
  print map { "$_\n" } @bad;
'); then
  [ -n "$out" ] && err "broken link, unused image or invisible space:"$'\n'"$out"
else
  err "relative-link/image check did not run (find or perl failed)"
fi

# 11) Code blocks must be closed, hold no hint boxes, and have nothing after a
#     line-continuation backslash.
if out=$(find . -name '*.md' -not -path './.git/*' -exec awk '
  function unclosed() { if (open) print file ":" start ": code block is never closed" }
  FNR == 1 { unclosed(); open = 0; file = FILENAME }
  { sub(/\r$/, "") }
  /^[ \t]*```/ {
    if (!open) { open = 1; start = FNR } else if ($0 ~ /^[ \t]*```+[ \t]*$/) open = 0
    next
  }
  open && index($0, "{% hint") { print FILENAME ":" FNR ": hint box inside a code block" }
  open && /\\[ \t]+$/ { print FILENAME ":" FNR ": space after a trailing backslash" }
  END { unclosed() }
' {} +); then
  [ -n "$out" ] && err "broken code block found:"$'\n'"$out"
else
  err "code-block check did not run (awk missing or errored)"
fi

if [ "$fail" -ne 0 ]; then
  echo "docs consistency check FAILED"
  exit 1
fi
echo "docs consistency check passed"
