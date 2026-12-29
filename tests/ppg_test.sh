#!/opt/homebrew/bin/bash
#
# тесты ppg: fzf и клиент БД подменяются стабами, проверяется итоговая строка подключения и пароль.
# запуск: tests/ppg_test.sh

set -uo pipefail

PPG="$(cd "$(dirname "$0")/../bin" && pwd)/ppg"
failures=0

# стабы общие для всех тестов: первый запуск каждого нового файла в macOS медленный
make_stubs() {

  # стаб fzf: отдаёт строку, первая колонка которой равна FZF_ENV / FZF_DB;
  # при --expect первой строкой печатает нажатую клавишу (FZF_KEY, пусто = Enter)
  cat > "$STUBS/fzf" <<'STUB'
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
  cat > "$STUBS/fakeclient" <<'STUB'
#!/opt/homebrew/bin/bash
echo "CONN=$1"
echo "PASS=$PGPASSWORD"
echo "TIMEOUT=$PGCONNECT_TIMEOUT"
STUB
  cat > "$STUBS/psql" <<'STUB'
#!/opt/homebrew/bin/bash
echo "PSQL=$*"
echo "PASS=$PGPASSWORD"
STUB
  # DBeaver: «запущен», если есть файл dbeaver-running
  cat > "$STUBS/pgrep" <<'STUB'
#!/opt/homebrew/bin/bash
[[ -f "$WORK/dbeaver-running" ]]
STUB
  local c
  for c in open dbeaver-app lazysql; do
    cat > "$STUBS/$c" <<'STUB'
#!/opt/homebrew/bin/bash
echo "CONN=${0##*/} $*"
echo "PASS=${PGPASSWORD-нет}"
echo "SSL=${PGSSLMODE-нет}"
STUB
  done
  cat > "$STUBS/pgenv" <<'STUB'
#!/opt/homebrew/bin/bash
echo "CONN=$PGUSER:$PGPASSWORD@$PGHOST:$PGPORT/$PGDATABASE args=$*"
STUB
  chmod +x "$STUBS/"*
  ln -s dbeaver-app "$STUBS/dbeaver"   # как у Homebrew
}

setup() {
  WORK="$(mktemp -d)"
  export WORK
  mkdir -p "$WORK/cfg/env.d" "$WORK/home"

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
  FZF_ENV="$env" FZF_DB="$db" FZF_KEY="$key" PPG_CONFIG_DIR="$WORK/cfg" HOME="$WORK/home" \
    PPG_TTY="$WORK/tty" PATH="$STUBS:$PATH" "$PPG" "$@" > "$WORK/stdout" 2> "$WORK/stderr"
  local rc=$?
  cat "$WORK/stderr" "$WORK/stdout"
  return "$rc"
}

# то же, но stdin — терминал (псевдотерминал от script)
run_ppg_in_terminal() {
  local env="$1" db="$2" key="${3:-}"
  shift 3
  script -q /dev/null env FZF_ENV="$env" FZF_DB="$db" FZF_KEY="$key" PPG_CONFIG_DIR="$WORK/cfg" HOME="$WORK/home" \
    PPG_TTY="$WORK/tty" PATH="$STUBS:$PATH" "$PPG" "$@" < /dev/null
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

test_env_list() {
  # given: одиночное окружение, явные инстансы и диапазон последней строкой без перевода строки
  setup
  printf '@instance dev01 host-a:1\n@instance dev02\nmydb\n' > "$WORK/cfg/env.d/dev"
  printf '@url h{n}\nmydb\n@instances 1-3' > "$WORK/cfg/env.d/stand"
  # when: в PATH только стаб fzf — каждая внешняя программа до списка задерживает его на десятки мс
  mkdir "$WORK/bin"
  printf '#!/bin/bash\necho "$(</dev/stdin)" > "$WORK/envs"\nexit 1\n' > "$WORK/bin/fzf"
  chmod +x "$WORK/bin/fzf"
  PPG_CONFIG_DIR="$WORK/cfg" PATH="$WORK/bin" "$PPG" 2> "$WORK/stderr"
  # then
  check "список окружений без внешних программ" '=dev01 dev02 prod stand1 stand2 stand3=' \
    "=$(paste -sd' ' "$WORK/envs")= $(cat "$WORK/stderr")"
  check "@instances: номер стенда в {n}" 'CONN=postgresql://me@h2:5432/mydb' "$(run_ppg stand2 mydb)"
}

test_values_inherit_from_defaults() {
  # given
  setup
  printf 'password = defpass\nurl = {db}-host\nport = 6432\n' >> "$WORK/cfg/defaults"
  printf 'mydb\nother - - own-host\n' > "$WORK/cfg/env.d/dev"
  # when / then
  out="$(run_ppg dev mydb)"
  check "defaults: логин, хост с {db} и порт" 'CONN=postgresql://me@mydb-host:6432/mydb' "$out"
  check "defaults: пароль" 'PASS=defpass' "$out"
  out="$(run_ppg dev other)"
  check "«-» в колонке: логин из defaults" 'CONN=postgresql://me@own-host:6432/other' "$out"
  check "«-» в колонке: пароль из defaults" 'PASS=defpass' "$out"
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

test_client_option_overrides_default() {
  # given
  setup
  # when / then
  check "--client: выбранный клиент" 'PSQL=postgresql://me@db-prod:5432/prod_report' \
    "$(run_ppg '' '' '' prod prod_report --client psql)"
  out="$(run_ppg '' '' '' prod prod_report --client)"; rc=$?
  check_refused "--client без имени" '--client требует имя' "$rc" "$out"
  out="$(run_ppg '' '' '' prod prod_report --client lazysql --psql)"; rc=$?
  check_refused "--client с --psql" 'вместе не используются' "$rc" "$out"
}

test_lazysql() {
  # given
  setup
  # when / then
  out="$(run_ppg '' '' '' prod prod_report --client lazysql)"
  check "lazysql: подключение" 'CONN=lazysql postgresql://me@db-prod:5432/prod_report' "$out"
  check "lazysql: пароль" 'PASS=mypass' "$out"
  check "lazysql: SSL по умолчанию выключен" 'SSL=disable' "$out"
  check "lazysql: PGSSLMODE из окружения" 'SSL=require' \
    "$(PGSSLMODE=require run_ppg '' '' '' prod prod_report --client lazysql)"
  echo '@confirm' >> "$WORK/cfg/env.d/prod"
  check "lazysql: @confirm — только чтение" 'CONN=lazysql -read-only postgresql://' \
    "$(run_ppg '' '' '' prod prod_report --client lazysql)"
}

test_dbeaver_cold_start() {
  # given
  setup
  # when
  out="$(run_ppg '' '' '' prod prod_report --client dbeaver)"
  # then
  check "dbeaver: закрыт — через open" 'CONN=open -a DBeaver --args -con driver=postgresql|host=db-prod|port=5432|database=prod_report|user=me|' "$out"
  check "dbeaver: временное подключение с консолью" '|name=ppg prod prod_report|openConsole=true|create=true|save=false|auth=postgres_pgpass' "$out"
  check "dbeaver: пароля нет в окружении" 'PASS=нет' "$out"
  [[ "$out" != *mypass* ]] || { echo "FAIL - dbeaver: пароль в аргументах или выводе"; failures=$((failures + 1)); }
  check "dbeaver: пароль в .pgpass" '=db-prod:5432:prod_report:me:mypass=' "=$(cat "$WORK/home/.pgpass")="
  check "dbeaver: права .pgpass" '=600=' "=$(stat -f %Lp "$WORK/home/.pgpass")="
}

test_dbeaver_already_running() {
  # given
  setup
  touch "$WORK/dbeaver-running"
  echo '@confirm' >> "$WORK/cfg/env.d/prod"
  # when
  out="$(run_ppg '' '' '' prod prod_report --svc --client dbeaver)"
  # then: open не передаёт аргументы запущенному приложению, а вызов через симлинк зависает
  check "dbeaver: открыт — напрямую, не через симлинк" 'CONN=dbeaver-app -con driver=postgresql|' "$out"
  check "dbeaver: МКС-учётка видна в имени" '|user=prod_report_mks|name=ppg prod prod_report svc|' "$out"
  check "dbeaver: @confirm — только чтение" '|prop.options=-c default_transaction_read_only=on' "$out"
  # с ручным коммитом SELECT держит транзакцию, и сервер рвёт соединение по таймауту
  [[ "$out" != *autoCommit=false* ]] || { echo "FAIL - dbeaver: ручной коммит"; failures=$((failures + 1)); }
}

test_dbeaver_from_fzf() {
  # given
  setup
  # when / then
  check "ctrl-g: DBeaver" 'CONN=open -a DBeaver' "$(run_ppg prod prod_report ctrl-g)"
  check "ctrl-g с --svc: МКС-учётка" '|user=prod_report_mks|' "$(run_ppg prod prod_report ctrl-g --svc)"
}

test_dbeaver_pgpass_keeps_other_entries() {
  # given: чужие строки, старый пароль той же учётки и похожая БД
  setup
  printf '# мои\n*:*:*:*:other\ndb-prod:5432:prod_report:me:old\ndb-prod:5432:prod_report2:me:keep\n' > "$WORK/home/.pgpass"
  printf '@url db-prod\nprod_report me n:e\\w\n' > "$WORK/cfg/env.d/prod"
  # when: дважды
  run_ppg '' '' '' prod prod_report --client dbeaver > /dev/null
  run_ppg '' '' '' prod prod_report --client dbeaver > /dev/null
  # then: своя строка первая (иначе сработает шаблон), одна, с экранированием
  expected="$(printf '%s\n' 'db-prod:5432:prod_report:me:n\:e\\w' '# мои' '*:*:*:*:other' 'db-prod:5432:prod_report2:me:keep')"
  [[ "$(cat "$WORK/home/.pgpass")" == "$expected" ]] && echo "ok   - .pgpass: чужие строки на месте" \
    || { echo "FAIL - .pgpass:"; cat "$WORK/home/.pgpass"; failures=$((failures + 1)); }
}

test_dbeaver_rejects_separator_in_values() {
  # given
  setup
  printf '@url h\nmydb us|er pw\n' > "$WORK/cfg/env.d/dev"
  # when
  out="$(run_ppg '' '' '' dev mydb --client dbeaver)"; rc=$?
  # then
  check_refused "dbeaver: | в логине" 'символ |' "$rc" "$out"
}

test_exec_passes_pg_environment() {
  # given
  setup
  # when / then
  check "--exec: PG* и аргументы команды" 'CONN=me:mypass@db-prod:5432/prod_report args=-t foo --svc' \
    "$(run_ppg '' '' '' prod prod_report --exec pgenv -t foo --svc)"
  out="$(run_ppg '' '' '' prod prod_report --exec)"; rc=$?
  check_refused "--exec без команды" '--exec требует команду' "$rc" "$out"

  # when / then: команда может писать в БД, поэтому @confirm действует и на неё
  echo '@confirm' >> "$WORK/cfg/env.d/prod"
  echo нет > "$WORK/tty"
  out="$(run_ppg '' '' '' prod prod_report --exec pgenv)"; rc=$?
  check_refused "@confirm с --exec" 'не подтверждено' "$rc" "$out"
}

# тесты независимы (у каждого свой $WORK), поэтому идут параллельно, до 8 сразу
RESULTS="$(mktemp -d)"
STUBS="$(mktemp -d)"
make_stubs
tests=($(declare -F | awk '{print $3}' | grep '^test_'))
for t in "${tests[@]}"; do
  while (( $(jobs -rp | wc -l) >= 8 )); do wait -n || true; done
  ( "$t"; rm -rf "$WORK"; echo "$failures" > "$RESULTS/$t.failures" ) > "$RESULTS/$t.out" 2>&1 < /dev/null &
done
wait
for t in "${tests[@]}"; do
  cat "$RESULTS/$t.out"
  # нет файла — тест оборвался
  failures=$((failures + $(cat "$RESULTS/$t.failures" 2>/dev/null || echo 1)))
done
rm -rf "$RESULTS" "$STUBS"

[[ "$failures" == 0 ]] && echo "все тесты прошли" || { echo "провалов: $failures"; exit 1; }
