#!/opt/homebrew/bin/bash
#
# тесты ppg: fzf и клиент БД подменяются стабами, проверяется итоговая строка подключения и пароль.
# запуск: tests/ppg_test.sh

set -uo pipefail

PPG="$(cd "$(dirname "$0")/../bin" && pwd)/ppg"
failures=0

setup() {
  WORK="$(mktemp -d)"
  mkdir -p "$WORK/stubs" "$WORK/cfg/env.d"

  # стаб fzf: отдаёт строку, первая колонка которой равна FZF_ENV / FZF_DB;
  # при --expect первой строкой печатает нажатую клавишу (FZF_KEY, пусто = Enter)
  cat > "$WORK/stubs/fzf" <<'STUB'
#!/opt/homebrew/bin/bash
want="" expect=0
for a in "$@"; do
  case "$a" in
    --prompt=env*) want="$FZF_ENV" ;;
    --prompt=*)    want="$FZF_DB" ;;
    --expect=*)    expect=1 ;;
  esac
done
[[ "$expect" == 1 ]] && printf '%s\n' "${FZF_KEY:-}"
while IFS= read -r line; do
  [[ "${line%%$'\t'*}" == "$want" ]] && { printf '%s\n' "$line"; exit 0; }
done
exit 1
STUB
  cat > "$WORK/stubs/fakeclient" <<'STUB'
#!/opt/homebrew/bin/bash
echo "CONN=$1"
echo "PASS=$PGPASSWORD"
STUB
  cat > "$WORK/stubs/psql" <<'STUB'
#!/opt/homebrew/bin/bash
echo "PSQL=$*"
echo "PASS=$PGPASSWORD"
STUB
  chmod +x "$WORK/stubs/fzf" "$WORK/stubs/fakeclient" "$WORK/stubs/psql"

  cat > "$WORK/cfg/defaults" <<'CFG'
login = me
client = fakeclient
CFG
  cat > "$WORK/cfg/env.d/prod" <<'CFG'
@password mypass
@url db-prod:5432
@svc prod_camunda camunda_mks secret1
@svc prod_report {db}_mks secret2
prod_camunda
prod_report
prod_config
CFG
}

# run_ppg <env> <db> [клавиша fzf] [аргументы ppg...]; потоки пишутся в $WORK/stdout и $WORK/stderr
run_ppg() {
  local env="$1" db="$2" key="${3:-}"
  shift $(( $# < 3 ? $# : 3 ))
  FZF_ENV="$env" FZF_DB="$db" FZF_KEY="$key" PPG_CONFIG_DIR="$WORK/cfg" \
    PPG_TTY="$WORK/tty" PATH="$WORK/stubs:$PATH" "$PPG" "$@" > "$WORK/stdout" 2> "$WORK/stderr"
  local rc=$?
  cat "$WORK/stderr" "$WORK/stdout"
  return "$rc"
}

# то же, но stdin — терминал (псевдотерминал от script)
run_ppg_in_terminal() {
  local env="$1" db="$2" key="${3:-}"
  shift 3
  script -q /dev/null env FZF_ENV="$env" FZF_DB="$db" FZF_KEY="$key" PPG_CONFIG_DIR="$WORK/cfg" \
    PPG_TTY="$WORK/tty" PATH="$WORK/stubs:$PATH" "$PPG" "$@" < /dev/null
}

check() {
  local name="$1" expected="$2" actual="$3"
  if grep -qF -- "$expected" <<< "$actual"; then
    echo "ok   - $name"
  else
    echo "FAIL - $name: ожидалось '$expected'"; sed 's/^/       /' <<< "$actual"
    failures=$((failures + 1))
  fi
}

# проверяет, что ppg завершился ошибкой с нужным текстом и не запустил клиента
check_refused() {
  local name="$1" expected="$2" rc="$3" actual="$4"
  check "$name: сообщение" "$expected" "$actual"
  [[ "$rc" != 0 ]] || { echo "FAIL - $name: код возврата 0"; failures=$((failures + 1)); }
  [[ "$actual" != *CONN=* && "$actual" != *PSQL=* ]] \
    || { echo "FAIL - $name: клиент запущен"; failures=$((failures + 1)); }
}

test_enter_connects_with_personal_account() {
  # given
  setup
  # when
  out="$(run_ppg prod prod_camunda)"
  # then
  check "enter: личная учётка" 'CONN=postgresql://me@db-prod:5432/prod_camunda' "$out"
  check "enter: личный пароль" 'PASS=mypass' "$out"
}

test_ctrl_s_connects_with_svc_account() {
  # given
  setup
  # when
  out="$(run_ppg prod prod_camunda ctrl-s)"
  # then
  check "ctrl-s: МКС-учётка" 'CONN=postgresql://camunda_mks@db-prod:5432/prod_camunda' "$out"
  check "ctrl-s: МКС-пароль" 'PASS=secret1' "$out"
  check "ctrl-s: режим в баннере" 'as=svc' "$out"
}

test_svc_login_expands_placeholders() {
  # given
  setup
  # when
  out="$(run_ppg prod prod_report ctrl-s)"
  # then
  check "ctrl-s: {db} в @svc" 'CONN=postgresql://prod_report_mks@db-prod:5432/prod_report' "$out"
}

test_ctrl_s_without_svc_fails() {
  # given
  setup
  # when
  out="$(run_ppg prod prod_config ctrl-s)"; rc=$?
  # then
  check "ctrl-s без @svc: ошибка" 'нет @svc-учётки' "$out"
  [[ "$rc" != 0 ]] || { echo "FAIL - ctrl-s без @svc: код возврата 0"; failures=$((failures + 1)); }
  [[ "$out" != *CONN=* ]] || { echo "FAIL - ctrl-s без @svc: клиент запущен"; failures=$((failures + 1)); }
}

test_psql_without_args_is_interactive() {
  # given
  setup
  # when
  out="$(run_ppg_in_terminal prod prod_camunda ctrl-s --psql)"
  # then: без -X, чтобы читался .psqlrc
  check "--psql: интерактивный запуск" 'PSQL=postgresql://camunda_mks@db-prod:5432/prod_camunda' "$out"
  check "--psql: пароль" 'PASS=secret1' "$out"
  check "--psql: клиент в баннере" 'client=psql' "$out"
}

test_psql_passes_args() {
  # given
  setup
  # when
  out="$(run_ppg prod prod_camunda '' --psql --csv -c 'select 1')"
  # then
  check "--psql с аргументами" \
    'PSQL=-X -v ON_ERROR_STOP=1 --csv -c select 1 postgresql://me@db-prod:5432/prod_camunda' "$out"
}

test_banner_goes_to_stderr() {
  # given
  setup
  # when
  run_ppg prod prod_camunda '' --psql --csv -c 'select 1' > /dev/null
  # then: в stdout только вывод клиента, иначе баннер попадёт в файл выгрузки
  check "баннер в stderr" '>>>>>>> env=prod' "$(cat "$WORK/stderr")"
  check "stdout начинается с вывода клиента" 'PSQL=' "$(head -1 "$WORK/stdout")"
}

test_unknown_arg_fails() {
  # given
  setup
  # when
  out="$(run_ppg prod prod_camunda '' --pslq)"; rc=$?
  # then
  check "неизвестный аргумент: ошибка" 'неизвестный аргумент: --pslq' "$out"
  [[ "$rc" != 0 ]] || { echo "FAIL - неизвестный аргумент: код возврата 0"; failures=$((failures + 1)); }
}

test_instance_placeholders_and_column_priority() {
  # given
  setup
  cat > "$WORK/cfg/env.d/dev" <<'CFG'
@login {db}
@password envpass
@url default-{n}
@instance dev01 host-a:10102
@instance dev02
plain
custom boss secret host-{n}
CFG
  # when / then
  check "@instance: endpoint и логин {db}" 'CONN=postgresql://plain@host-a:10102/plain' "$(run_ppg dev01 plain)"
  check "@url с {n} и порт по умолчанию" 'CONN=postgresql://plain@default-02:5432/plain' "$(run_ppg dev02 plain)"
  out="$(run_ppg dev01 custom)"
  check "колонки БД важнее директив" 'CONN=postgresql://boss@host-01:5432/custom' "$out"
  check "пароль из колонки" 'PASS=secret' "$out"
}

test_psql_stdin_script_is_protected() {
  # given
  setup
  # when
  out="$(echo 'select 1;' | run_ppg prod prod_camunda '' --psql)"
  # then
  check "--psql < файл: -X и ON_ERROR_STOP" 'PSQL=-X -v ON_ERROR_STOP=1 postgresql://' "$out"
}

test_confirm_requires_db_name() {
  # given
  setup
  echo '@confirm' >> "$WORK/cfg/env.d/prod"

  # when / then: верное имя
  echo prod_report > "$WORK/tty"
  check "@confirm: верное имя БД" 'PSQL=-X' "$(run_ppg prod prod_report '' --psql -f fix.sql)"

  # when / then: чужое имя и stdin
  echo prod_config > "$WORK/tty"
  out="$(run_ppg prod prod_report '' --psql -f fix.sql)"; rc=$?
  check_refused "@confirm: чужое имя" 'не подтверждено' "$rc" "$out"
  out="$(echo 'select 1;' | run_ppg prod prod_report '' --psql)"; rc=$?
  check_refused "@confirm: stdin" 'не подтверждено' "$rc" "$out"

  # when / then: терминала нет
  rm "$WORK/tty"
  out="$(run_ppg prod prod_report '' --psql -f fix.sql)"; rc=$?
  check_refused "@confirm: нет терминала" 'не подтверждено' "$rc" "$out"

  # when / then: интерактивный запуск не спрашивает
  check "@confirm: интерактивно без вопроса" 'PSQL=postgresql://' "$(run_ppg_in_terminal prod prod_report '' --psql)"
}

test_config_mistakes_are_reported() {
  local cfg
  # given / when / then: по одной ошибке в конфиге за раз
  setup; cfg="$WORK/cfg/env.d/bad"

  printf '@url h\nmydb ro\nmydb rw\n' > "$cfg"
  out="$(run_ppg bad mydb)"; rc=$?
  check_refused "повтор БД" 'БД mydb указана дважды' "$rc" "$out"

  printf '@url h\n@pasword topsecret\nmydb\n' > "$cfg"
  out="$(run_ppg bad mydb)"; rc=$?
  check_refused "неизвестная директива" 'неизвестная директива @pasword' "$rc" "$out"

  printf '@url h\n@svc mydb topsecret\nmydb\n' > "$cfg"
  out="$(run_ppg bad mydb)"; rc=$?
  check_refused "неполный @svc" '@svc требует' "$rc" "$out"
  [[ "$out" != *topsecret* ]] || { echo "FAIL - неполный @svc: пароль в сообщении"; failures=$((failures + 1)); }

  printf 'mydb\n' > "$cfg"
  out="$(run_ppg bad mydb)"; rc=$?
  check_refused "нет хоста" 'не задан хост' "$rc" "$out"

  printf '@instance i1 a:1\n@instance i1 b:2\nmydb\n' > "$cfg"
  out="$(run_ppg i1 mydb)"; rc=$?
  check_refused "повтор инстанса" 'окружение i1 указано дважды' "$rc" "$out"
}

test_trailing_comment_is_ignored() {
  # given
  setup
  printf '@url h\nmydb # основная\nother boss #pass\n' > "$WORK/cfg/env.d/dev"
  # when / then
  check "комментарий в строке БД" 'CONN=postgresql://me@h:5432/mydb' "$(run_ppg dev mydb)"
  check "пароль с # в начале не комментарий" 'PASS=#pass' "$(run_ppg dev other)"
}

test_connect_timeout() {
  # given
  setup
  echo 'echo "TIMEOUT=$PGCONNECT_TIMEOUT"' >> "$WORK/stubs/fakeclient"
  # when / then
  check "таймаут по умолчанию" 'TIMEOUT=5' "$(run_ppg prod prod_camunda)"
  check "таймаут из окружения" 'TIMEOUT=30' "$(PGCONNECT_TIMEOUT=30 run_ppg prod prod_camunda)"
}

test_help() {
  # given
  setup
  # when
  out="$(run_ppg prod prod_camunda '' --help)"; rc=$?
  # then
  check "--help: справка" 'ppg --psql -f fix.sql' "$out"
  [[ "$rc" == 0 ]] || { echo "FAIL - --help: код возврата $rc"; failures=$((failures + 1)); }
}

test_env_and_db_from_args() {
  # given: стаб fzf с пустыми FZF_ENV и FZF_DB завершается ошибкой, то есть вызывать его нельзя
  setup
  # when / then
  check "аргументы: без fzf" 'CONN=postgresql://me@db-prod:5432/prod_report' "$(run_ppg '' '' '' prod prod_report)"
  check "аргументы: с --psql" \
    'PSQL=-X -v ON_ERROR_STOP=1 -c select 1 postgresql://me@db-prod:5432/prod_report' \
    "$(run_ppg '' '' '' prod prod_report --psql -c 'select 1')"
  check "аргументы: только окружение, БД из fzf" 'CONN=postgresql://me@db-prod:5432/prod_config' \
    "$(run_ppg '' prod_config '' prod)"
  out="$(run_ppg '' '' '' prod prod_report --svc)"
  check "--svc: МКС-учётка" 'CONN=postgresql://prod_report_mks@db-prod:5432/prod_report' "$out"
  check "--svc: МКС-пароль" 'PASS=secret2' "$out"
}

test_wrong_env_or_db_in_args_fails() {
  # given
  setup
  # when / then
  out="$(run_ppg '' '' '' prdo prod_report)"; rc=$?
  check_refused "нет окружения" 'нет окружения prdo' "$rc" "$out"
  out="$(run_ppg '' '' '' prod prod_reprot)"; rc=$?
  check_refused "нет БД" 'в prod нет БД prod_reprot' "$rc" "$out"
  out="$(run_ppg '' '' '' prod prod_config --svc)"; rc=$?
  check_refused "--svc без @svc" 'нет @svc-учётки' "$rc" "$out"
  out="$(run_ppg '' '' '' prod prod_report extra)"; rc=$?
  check_refused "лишний аргумент" 'неизвестный аргумент: extra' "$rc" "$out"
}

test_confirm_applies_to_args() {
  # given
  setup
  echo '@confirm' >> "$WORK/cfg/env.d/prod"
  echo нет > "$WORK/tty"
  # when
  out="$(run_ppg '' '' '' prod prod_report --psql -f fix.sql)"; rc=$?
  # then
  check_refused "@confirm при выборе аргументами" 'не подтверждено' "$rc" "$out"
}

test_uri_prints_credentials() {
  # given
  setup
  printf '@url h\n@confirm\nmydb us@er p@s:s/%%#я\nnopass boss\n' > "$WORK/cfg/env.d/dev"

  # when / then: спецсимволы экранированы, в stdout только строка подключения, клиент не запущен
  run_ppg '' '' '' dev mydb --uri > /dev/null
  check "--uri: логин и пароль" '=postgresql://us%40er:p%40s%3As%2F%25%23%D1%8F@h:5432/mydb=' "=$(cat "$WORK/stdout")="
  check "--uri: пароль не задан" '=postgresql://boss@h:5432/nopass=' "=$(run_ppg '' '' '' dev nopass --uri)="
  check "--uri --svc" '=postgresql://camunda_mks:secret1@db-prod:5432/prod_camunda=' \
    "=$(run_ppg '' '' '' prod prod_camunda --svc --uri)="

  # when / then: вместе с --psql смысла нет
  out="$(run_ppg '' '' '' dev mydb --uri --psql)"; rc=$?
  check_refused "--uri с --psql" '--uri и --psql вместе не используются' "$rc" "$out"
}

test_login_is_escaped_for_client() {
  # given
  setup
  printf '@url h\nmydb us@er\n' > "$WORK/cfg/env.d/dev"
  # when / then
  check "спецсимволы в логине" 'CONN=postgresql://us%40er@h:5432/mydb' "$(run_ppg dev mydb)"
}

for t in $(declare -F | awk '{print $3}' | grep '^test_'); do
  "$t"
  rm -rf "$WORK"
done

[[ "$failures" == 0 ]] && echo "все тесты прошли" || { echo "провалов: $failures"; exit 1; }
