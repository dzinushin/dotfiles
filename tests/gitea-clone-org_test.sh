#!/usr/bin/env bash
#
# тесты gitea-clone-org: список репозиториев отдаёт стаб gt, клонирование — настоящий git из локальных bare-репозиториев.
# запуск: tests/gitea-clone-org_test.sh

set -uo pipefail

SCRIPT="$(cd "$(dirname "$0")/../bin" && pwd)/gitea-clone-org"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
export HOME="$WORK/home" GIT_CONFIG_NOSYSTEM=1 REMOTES="$WORK/remotes"
mkdir -p "$HOME" "$WORK/stubs" "$REMOTES" "$WORK/target"
failures=0

check() {
  if [[ "$2" == "$3" ]]; then echo "ok   $1"; else
    echo "FAIL $1"; echo "  ожидалось: [$2]"; echo "  получено:  [$3]"; failures=$((failures + 1)); fi
}

cat > "$WORK/stubs/gt" <<'STUB'
#!/usr/bin/env bash
case "$*" in
  *orgs/demo/repos*) printf 'one|%s/one.git\ntwo|%s/two.git\ngone|%s/gone.git\n' "$REMOTES" "$REMOTES" "$REMOTES" ;;
  *orgs/empty/repos*) ;;
  *) echo "Error: HTTP 404" >&2; exit 1 ;;
esac
STUB
chmod +x "$WORK/stubs/gt"
run() { PATH="$WORK/stubs:$PATH" "$BASH" "$SCRIPT" "$@" 2>&1; }

# given: два репозитория на сервере, «two» уже склонирован, «gone» недоступен
git init -q --bare "$REMOTES/one.git"; git init -q --bare "$REMOTES/two.git"
git clone -q "$REMOTES/two.git" "$WORK/target/two" 2>/dev/null
# when
out=$(run demo "$WORK/target"); code=$?
# then
check "новый репозиторий склонирован" "$REMOTES/one.git" "$(git -C "$WORK/target/one" remote get-url origin)"
check "итог: склонировано, пропущено, упало" "Cloned : 1|Skipped: 1  (already exist)|Failed : 1" \
  "$(grep -E '^(Cloned|Skipped|Failed)' <<<"$out" | paste -sd'|' -)"
check "есть упавший — код 1" 1 "$code"

run none "$WORK/target" >/dev/null; check "сервер не отдал список — код 1" 1 $?
run empty "$WORK/target" >/dev/null; check "пустая организация — код 1" 1 $?

[[ "$failures" == 0 ]] && echo "все тесты прошли"
exit "$failures"
