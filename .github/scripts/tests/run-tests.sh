#!/usr/bin/env bash
# run-tests.sh — pruebas de los scripts y hooks de la plantilla.
# Se ejecutan en CI (workflow quality.yml) y localmente con:
#   bash .github/scripts/tests/run-tests.sh
#
# Requiere: git, perl. Sale con 1 si alguna prueba falla.
set -u

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
PRE_COMMIT="$REPO_ROOT/.githooks/pre-commit"
PRE_PUSH="$REPO_ROOT/.githooks/pre-push"
CHECK_PLACEHOLDERS="$REPO_ROOT/.github/scripts/check-placeholders.sh"
CHECK_LINKS="$REPO_ROOT/.github/scripts/check-links.sh"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

pass=0
fail=0

# check <descripción> <exit-esperado> <exit-obtenido>
check() {
  if [ "$2" -eq "$3" ]; then
    echo "  ✅ $1"
    pass=$((pass + 1))
  else
    echo "  ❌ $1 (esperado exit=$2, obtenido exit=$3)"
    fail=$((fail + 1))
  fi
}

# Repos git de utilería: en main, en develop y en una rama de feature.
git -C "$TMP" init -q -b main repo-main
git -C "$TMP" init -q -b develop repo-develop
git -C "$TMP" init -q -b feat/x repo-feat

# ── .githooks/pre-commit (protección de ramas) ────────────────────────────────
echo ".githooks/pre-commit:"
run_pre_commit() { (cd "$1" && bash "$PRE_COMMIT" 2>/dev/null); }

run_pre_commit "$TMP/repo-main"; check "commit en main → bloquea" 1 $?
run_pre_commit "$TMP/repo-develop"; check "commit en develop → bloquea" 1 $?
run_pre_commit "$TMP/repo-feat"; check "commit en rama feat → permite" 0 $?

# ── .githooks/pre-commit (secretos en stage) ──────────────────────────────────
# Solo si el hook ya trae el check de secretos (guard para commits antiguos).
if grep -q 'secret-guardrails' "$PRE_COMMIT"; then
  echo ".githooks/pre-commit (secretos):"
  # stage_and_check <ruta relativa> <descripción> <exit esperado>
  stage_and_check() {
    (cd "$TMP/repo-feat" && mkdir -p "$(dirname "$1")" && printf 'x\n' >"$1" && git add -f "$1")
    run_pre_commit "$TMP/repo-feat"; check "$2" "$3" $?
    (cd "$TMP/repo-feat" && git rm -q --cached -f "$1" >/dev/null && rm -f "$1")
  }

  stage_and_check ".env" "stage .env → bloquea" 1
  stage_and_check ".env.local" "stage .env.local → bloquea" 1
  stage_and_check ".env.example" "stage .env.example → permite" 0
  stage_and_check "certs/server.pem" "stage *.pem → bloquea" 1
  stage_and_check "certs/server.key" "stage *.key → bloquea" 1
  stage_and_check "id_rsa" "stage id_rsa → bloquea" 1
  stage_and_check "notas.md" "stage archivo normal → permite" 0
fi

# ── .githooks/pre-push (protección de ramas) ──────────────────────────────────
# El hook lee por stdin una línea por ref: <local ref> <local sha> <remote ref> <remote sha>
echo ".githooks/pre-push:"
run_pre_push() { (cd "$TMP/repo-feat" && printf '%s\n' "$1" | bash "$PRE_PUSH" 2>/dev/null); }

run_pre_push "refs/heads/main aaa refs/heads/main bbb"; check "push a main → bloquea" 1 $?
run_pre_push "refs/heads/x aaa refs/heads/develop bbb"; check "push a develop → bloquea" 1 $?
run_pre_push "refs/heads/feat/x aaa refs/heads/feat/x bbb"; check "push a rama feat → permite" 0 $?
(cd "$TMP/repo-feat" && printf '' | bash "$PRE_PUSH" 2>/dev/null); check "push sin refs → permite" 0 $?

# ── check-placeholders.sh ─────────────────────────────────────────────────────
echo "check-placeholders.sh:"
make_repo() { # $1 = nombre; crea un repo git en $TMP/$1
  mkdir -p "$TMP/$1" && git -C "$TMP/$1" init -q -b main
}
commit_all() { git -C "$1" add -A && git -C "$1" -c user.email=t@t -c user.name=t commit -qm t; }

# Modo plantilla: placeholder catalogado → pasa.
make_repo tpl-ok
printf '| `[NOMBRE_DEL_PROYECTO]` | nombre |\n' >"$TMP/tpl-ok/TEMPLATE-USAGE.md"
printf '# [NOMBRE_DEL_PROYECTO]\n' >"$TMP/tpl-ok/README.md"
commit_all "$TMP/tpl-ok"
(bash "$CHECK_PLACEHOLDERS" "$TMP/tpl-ok" >/dev/null); check "plantilla: catalogado → pasa" 0 $?

# Modo plantilla: placeholder sin catalogar → falla.
make_repo tpl-bad
printf '| `[NOMBRE_DEL_PROYECTO]` | nombre |\n' >"$TMP/tpl-bad/TEMPLATE-USAGE.md"
printf '# [SIN_CATALOGAR]\n' >"$TMP/tpl-bad/README.md"
commit_all "$TMP/tpl-bad"
(bash "$CHECK_PLACEHOLDERS" "$TMP/tpl-bad" >/dev/null); check "plantilla: sin catalogar → falla" 1 $?

# Modo plantilla: comodín `[COMANDO_*]` cubre COMANDO_TEST → pasa.
make_repo tpl-wild
printf '| `[COMANDO_*]` | comandos |\n' >"$TMP/tpl-wild/TEMPLATE-USAGE.md"
printf 'Corre [COMANDO_TEST]\n' >"$TMP/tpl-wild/README.md"
commit_all "$TMP/tpl-wild"
(bash "$CHECK_PLACEHOLDERS" "$TMP/tpl-wild" >/dev/null); check "plantilla: comodín cubre → pasa" 0 $?

# Modo instancia: queda un placeholder → falla.
make_repo inst-bad
printf '# Mi proyecto\nFalta [COMANDO_TEST]\n' >"$TMP/inst-bad/README.md"
commit_all "$TMP/inst-bad"
(bash "$CHECK_PLACEHOLDERS" "$TMP/inst-bad" >/dev/null); check "instancia: placeholder pendiente → falla" 1 $?

# Modo instancia: limpio (los enlaces markdown [X](y) no cuentan) → pasa.
make_repo inst-ok
printf '# Mi proyecto\nVer [MIT](LICENSE).\n' >"$TMP/inst-ok/README.md"
commit_all "$TMP/inst-ok"
(bash "$CHECK_PLACEHOLDERS" "$TMP/inst-ok" >/dev/null); check "instancia: limpio → pasa" 0 $?

# Placeholders con vocales acentuadas: el extractor debe verlos igual que a los
# ASCII. Sin `-Mutf8` en el perl, la clase [A-ZÁÉÍÓÚÑ…] no coincide nunca y el
# chequeo devuelve un falso ✅ — regresión que estas dos pruebas cubren.
make_repo tpl-acentos
printf '| `[NOMBRE_DEL_PROYECTO]` | nombre |\n' >"$TMP/tpl-acentos/TEMPLATE-USAGE.md"
printf '# [SOLUCIÓN]\n' >"$TMP/tpl-acentos/README.md"
commit_all "$TMP/tpl-acentos"
(bash "$CHECK_PLACEHOLDERS" "$TMP/tpl-acentos" >/dev/null); check "plantilla: acentuado sin catalogar → falla" 1 $?

make_repo inst-acentos
printf '# Mi proyecto\nFalta [TÉRMINO_1]\n' >"$TMP/inst-acentos/README.md"
commit_all "$TMP/inst-acentos"
(bash "$CHECK_PLACEHOLDERS" "$TMP/inst-acentos" >/dev/null); check "instancia: acentuado pendiente → falla" 1 $?

# El comodín del catálogo también debe cubrir prefijos acentuados.
make_repo tpl-wild-acento
printf '| `[TÉRMINO_*]` | términos |\n' >"$TMP/tpl-wild-acento/TEMPLATE-USAGE.md"
printf 'Ver [TÉRMINO_1]\n' >"$TMP/tpl-wild-acento/README.md"
commit_all "$TMP/tpl-wild-acento"
(bash "$CHECK_PLACEHOLDERS" "$TMP/tpl-wild-acento" >/dev/null); check "plantilla: comodín acentuado cubre → pasa" 0 $?

# Los .yml de .github/ son configuración que GitHub lee, no documentación: un
# placeholder ahí deja el botón "Sponsor" apuntando a la nada o invalida el
# selector de issues. Antes se saltaba `.github/` entero y no se veían.
make_repo inst-github-yml
printf '# Mi proyecto\n' >"$TMP/inst-github-yml/README.md"
mkdir -p "$TMP/inst-github-yml/.github"
printf 'github: [USUARIO_GITHUB]\n' >"$TMP/inst-github-yml/.github/FUNDING.yml"
commit_all "$TMP/inst-github-yml"
(bash "$CHECK_PLACEHOLDERS" "$TMP/inst-github-yml" >/dev/null); check "instancia: placeholder en .github/*.yml → falla" 1 $?

# …pero los prefijos de título de las plantillas de issue ("[BUG] ") NO son
# placeholders. Acotar el SKIP no debe reintroducir ese falso positivo.
make_repo inst-issue-title
printf '# Mi proyecto\n' >"$TMP/inst-issue-title/README.md"
mkdir -p "$TMP/inst-issue-title/.github/ISSUE_TEMPLATE"
printf -- '---\nname: Bug\ntitle: "[BUG] "\n---\n\nDescribe el bug.\n' \
  >"$TMP/inst-issue-title/.github/ISSUE_TEMPLATE/bug_report.md"
commit_all "$TMP/inst-issue-title"
(bash "$CHECK_PLACEHOLDERS" "$TMP/inst-issue-title" >/dev/null); check "instancia: título [BUG] no cuenta como placeholder" 0 $?

# LICENSE no tiene extensión: hay que escanearlo explícitamente o su línea de
# copyright queda sin rellenar con el CI en verde.
make_repo inst-license
printf '# Mi proyecto\n' >"$TMP/inst-license/README.md"
printf 'MIT License\n\nCopyright (c) [AÑO] [AUTOR]\n' >"$TMP/inst-license/LICENSE"
commit_all "$TMP/inst-license"
(bash "$CHECK_PLACEHOLDERS" "$TMP/inst-license" >/dev/null); check "instancia: LICENSE sin rellenar → falla" 1 $?

# ── check-links.sh ────────────────────────────────────────────────────────────
echo "check-links.sh:"
make_repo links-ok
printf 'Ver [docs](docs/guia.md) y [web](https://example.com) y [ancla](#uso).\n' >"$TMP/links-ok/README.md"
mkdir -p "$TMP/links-ok/docs" && printf 'hola\n' >"$TMP/links-ok/docs/guia.md"
commit_all "$TMP/links-ok"
(bash "$CHECK_LINKS" "$TMP/links-ok" >/dev/null); check "enlaces válidos → pasa" 0 $?

make_repo links-bad
printf 'Ver [docs](docs/no-existe.md).\n' >"$TMP/links-bad/README.md"
commit_all "$TMP/links-bad"
(bash "$CHECK_LINKS" "$TMP/links-bad" >/dev/null); check "enlace roto → falla" 1 $?

# Los enlaces se resuelven desde el directorio del archivo, como hace GitHub.
# `docs/guia.md` escrito DENTRO de docs/ apunta a docs/docs/guia.md → roto,
# aunque la ruta exista desde la raíz del repo.
make_repo links-raiz
mkdir -p "$TMP/links-raiz/docs"
printf 'Ver [guía](docs/guia.md).\n' >"$TMP/links-raiz/docs/indice.md"
printf 'hola\n' >"$TMP/links-raiz/docs/guia.md"
commit_all "$TMP/links-raiz"
(bash "$CHECK_LINKS" "$TMP/links-raiz" >/dev/null); check "enlace válido solo desde la raíz → falla" 1 $?

# ── Invariante de instanciación ───────────────────────────────────────────────
# TEMPLATE-USAGE.md se borra al instanciar la plantilla (lo pide su propio
# checklist). Si un documento que sobrevive lo enlaza, check-links.sh falla en el
# primer CI del proyecto instanciado — un fallo heredado por cada usuario.
# Mencionarlo en texto plano está bien; enlazarlo no.
echo "instanciación:"
enlaces_a_usage="$(
  cd "$REPO_ROOT" && git ls-files '*.md' \
    | grep -v '^TEMPLATE-USAGE\.md$' \
    | xargs -r grep -l ']([^)]*TEMPLATE-USAGE\.md)' 2>/dev/null || true
)"
[ -z "$enlaces_a_usage" ]
check "ningún doc que sobrevive enlaza a TEMPLATE-USAGE.md" 0 $?
[ -n "$enlaces_a_usage" ] && printf '     ↳ %s\n' $enlaces_a_usage

# ── Resumen ───────────────────────────────────────────────────────────────────
echo ""
echo "Resultado: $pass OK, $fail fallidas."
[ "$fail" -eq 0 ] || exit 1
