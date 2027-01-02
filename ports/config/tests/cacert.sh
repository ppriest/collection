#!/bin/bash
# cacert.sh - which certificate list the downloads are checked with: update_all's, and Pinedra's where that one is
# missing or damaged (a player's was: no update check and no install, while update_all itself went on). Collection's
# own choice (install.c, pem_usable) and the engine script's (pinedra_engine.py, context). Status 0 when every case
# ends as expected.
set -u
cd "$(dirname "$0")/.." || exit 1
L=$(cd ../launcher && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/cacert.XXXXXX")
trap 'rm -rf "$T"' EXIT
fail=0
want() {                                # want EXPECTED GOT TEXT
    if [ "$1" = "$2" ]; then echo "ok      $3"; else echo "FAILED  $3: expected '$1', got '$2'"; fail=1; fi
}
cat > "$T/pem.c" << 'EOF'
#include "install.c"
int main(int argc, char **argv) { puts(argc > 1 && pem_usable(argv[1]) ? "usable" : "not"); return 0; }
EOF
${CC:-cc} -O1 -w -I. -o "$T/pem" "$T/pem.c" tr1psx.c -lpthread || { echo "cacert: pem.c does not build"; exit 1; }
D=$T/fat/Scripts/.config/downloader
mkdir -p "$D" "$T/fat/pinedra"
# the number of certificates the engine script's context holds
certs() { (cd "$L" && PND_FAT=$T/fat PYTHONDONTWRITEBYTECODE=1 python3 -c 'import pinedra_engine as e; print(len(e.context().get_ca_certs()))'); }
N=$(grep -c '^-----BEGIN CERTIFICATE-----' "$L/cacert.pem")
# update_all's stands for itself: the first certificate alone
sed -n '1,/^-----END CERTIFICATE-----/p' "$L/cacert.pem" > "$T/one.pem"
cp "$L/cacert.pem" "$T/fat/pinedra/cacert.pem"
all=$(certs)
want yes "$([ "$all" -gt 1 ] && echo yes || echo "$all of $N")" "without update_all's: Pinedra's"
want usable "$("$T/pem" "$L/cacert.pem")" "... which Collection takes"
want not "$("$T/pem" "$D/cacert.pem")" "a list that is not there"
cp "$T/one.pem" "$D/cacert.pem"
want "usable 1" "$("$T/pem" "$D/cacert.pem") $(certs)" "update_all's, where it is good"
sed 's/$/\r/' "$T/one.pem" > "$D/cacert.pem"
want "usable 1" "$("$T/pem" "$D/cacert.pem") $(certs)" "... with DOS line ends"
: > "$D/cacert.pem"
want "not $all" "$("$T/pem" "$D/cacert.pem") $(certs)" "empty: Pinedra's"
head -c 4096 /dev/zero > "$D/cacert.pem"
want "not $all" "$("$T/pem" "$D/cacert.pem") $(certs)" "zeros: Pinedra's"
echo "404: Not Found" > "$D/cacert.pem"
want "not $all" "$("$T/pem" "$D/cacert.pem") $(certs)" "some other text: Pinedra's"
head -n 12 "$T/one.pem" > "$D/cacert.pem"
want "not $all" "$("$T/pem" "$D/cacert.pem") $(certs)" "cut off in its first certificate: Pinedra's"
exit $fail
