#!/usr/bin/env bash
# Builds and benchmarks the examples that have reference implementations.
#
#   bench.sh list                    algorithms with reference implementations
#   bench.sh build ALGO...           compile every implementation into ALGO/bin/
#   bench.sh check ALGO              run each one on args.txt/input.txt and compare to expected, then
#                                    once on the size of each table (as verify): failed, wrong
#                                    output, or slower than MAX_TIME
#   bench.sh bench ALGO [SIZE]       hyperfine over every implementation built for ALGO, in up to
#                                    three tables: multithreaded ones on the multi-thread size, the
#                                    single-threaded ones on a smaller size, the optimized ones on
#                                    their own size (bench-sizes.txt)
#   bench.sh verify [ALGO...]        run every program once on each benchmark size and compare its
#                                    output with the reference of ALGO/expected-sha256.txt (bench
#                                    does the same before measuring)
#   bench.sh calibrate [ALGO...]     recompute the sizes of bench-sizes.txt for this machine
#   bench.sh foreign [ALGO...]       profile every implementation with perf, on the sizes of bench,
#                                    and write into ALGO/bin/foreign.json the share of its CPU
#                                    time spent in libraries not written in its language
#                                    (foreign.py; report.py ranks none above FOREIGN_MAX = 50 %)
#
# The algorithms are the directories of algos/. Below, ALGO stands for algos/ALGO.
# Layout of an algorithm: ALGO/single/<lang>/ holds the program of the single-thread table in
# each language (the plain algorithm of ALGO/single/README.md, label <lang>-single), and
# ALGO/multi/<label>/ every other program (label = directory name, language = its first word:
# multi/rust-7 -> rust-7, multi/tenor-threads -> tenor), and ALGO/opt/<lang>/ the program of the
# optimized table (the same algorithm with the features of opt/README.md at the top of algos/:
# regions, standard parallelism, compile-time tables; label <lang>-opt). One directory per program, with its
# optional build files: build (C), libs (Zig), nimflags, require (Go), packages (C#), maven (Java).
#
# Every implementation compiled into ALGO/bin/ comes with ALGO/bin/LABEL.run, the command
# line that starts it (without arguments); bench and check only read those files.
#
# Environment: LANGS (languages to keep, e.g. 'tenor c rust'), FILTER (extended regex on
# labels, e.g. '^(tenor|rust-7)$'), HYPERFINE_OPTS, JAVA_OPTS, TENORC (default tenorc),
# BENCH_CPU (number of threads of every program, see below), BENCH_PIN (0: no pinning),
# TABLE (multi, single or opt: only that table), ARGS_SINGLE (size of the single-thread table),
# ARGS_OPT (size of the optimized table),
# MAX_TIME (seconds, default 10: slower implementations are left out of a table),
# CALIBRATE_MS (default 1000: wall time calibrate aims at for the fastest program of a table),
# TENOR_VT_STACK_RESERVE (default 512K, see below).
#
# BENCH_CPU=N: every multithreaded program reads BENCH_CPU in place of its processor count;
# the runtimes get the same number (OMP_NUM_THREADS, RAYON_NUM_THREADS, GOMAXPROCS,
# TOKIO_WORKER_THREADS, DOTNET_PROCESSOR_COUNT, -XX:ActiveProcessorCount), and bench/check run
# pinned to N physical cores (one logical CPU per core, core 0 left to the system when
# possible). Results then go to ALGO/bin/results-{multi,single,opt}-cpuN.{md,json}.
set -uo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ALGOS_DIR=$ROOT/algos
TENORC=${TENORC:-tenorc}
# Stack reserve of each Tenor virtual thread: 512K (the smallest accepted) in place of 1M. The
# runtime can make part of each stack resident; the RSS and timing effects depend on the target.
# Like GOMAXPROCS or -XX:ActiveProcessorCount, this setting is part of the measured configuration.
# Set it to 1M for the runtime's default.
export TENOR_VT_STACK_RESERVE=${TENOR_VT_STACK_RESERVE:-512K}
FILTER=${FILTER:-}
LANGS=${LANGS:-}
JAVA_OPTS=${JAVA_OPTS:-}
HYPERFINE_OPTS=${HYPERFINE_OPTS:---runs 5}   # runs of ~1 s (CALIBRATE_MS): 5 are enough
BENCH_CPU=${BENCH_CPU:-}
BENCH_PIN=${BENCH_PIN:-1}

if [[ -t 2 ]]; then RED=$'\e[31m' GRN=$'\e[32m' YEL=$'\e[33m' DIM=$'\e[2m' RST=$'\e[0m'
else RED= GRN= YEL= DIM= RST=; fi

log()  { printf '%s\n' "$*" >&2; }
ok()   { printf '  %s✓%s %-18s %s\n' "$GRN" "$RST" "$1" "${DIM}${2:-}${RST}" >&2; }
skip() { printf '  %s-%s %-18s %s\n' "$YEL" "$RST" "$1" "${YEL}$2${RST}" >&2; }
fail() { printf '  %s✗%s %-18s %s\n' "$RED" "$RST" "$1" "${RED}$2${RST}" >&2; FAILED+=("$ALGO/$1"); }
have() { command -v "$1" >/dev/null 2>&1; }

FAILED=()

list_algos() {
    local d
    for d in "$ALGOS_DIR"/*/; do
        d=${d%/}
        [[ -d $d/multi || -d $d/single || -d $d/opt ]] && basename "$d"
    done
}

# Runs a build step, keeping its output in ALGO/bin/LABEL.log; prints the log tail on failure.
run_logged() {
    local label=$1; shift
    local logf="$BIN/$label.log"
    if "$@" >"$logf" 2>&1; then
        write_cmd "$label" "$@"   # only a successful build: a failed one keeps the binary of an earlier build
        return 0
    fi
    report_failure "$label" "$logf"
    return 1
}

# A source written against the Win32 API (fibers, timers) cannot build here: not an error.
report_failure() { # label log
    if grep -q "windows.h.*\(No such file\|not found\)" "$2"; then
        skip "$1" "Windows only (Win32 API)"
    else
        fail "$1" "build failed (see ${2#"$ROOT"/})"
        tail -n 8 "$2" | sed 's/^/      /' >&2
    fi
}

# Writes ALGO/bin/LABEL.cmd: the build command of LABEL (for make report), paths relative to the
# examples directory. bash -c "script" is written as the script itself.
write_cmd() { # label command...
    local label=$1; shift
    local text
    if [[ $1 == bash && $2 == -c ]]; then
        text=$3
    else
        text=$(printf '%q ' "$@"); text=${text% }
    fi
    printf '%s\n' "${text//$ROOT\//}" >"$BIN/$label.cmd"
}

write_run() { # label command...
    local label=$1; shift
    printf '%s\n' "$*" >"$BIN/$label.run"
}

# Prints "directory<TAB>label" for every program of a language: single/LANG (label LANG-single),
# opt/LANG (label LANG-opt), then multi/LANG and multi/LANG-* (label = directory name).
programs_of() { # lang
    local d label
    for d in "$ALGO_DIR/single/$1" "$ALGO_DIR/opt/$1" "$ALGO_DIR/multi/$1" "$ALGO_DIR/multi/$1"-*; do
        [[ -d $d ]] || continue
        if [[ $d == "$ALGO_DIR/single/"* ]]; then label=$1-single
        elif [[ $d == "$ALGO_DIR/opt/"* ]]; then label=$1-opt
        else label=${d##*/}; fi
        [[ -z $FILTER || $label =~ $FILTER ]] || continue   # make build FILTER=-opt: only those
        printf '%s\t%s\n' "$d" "$label"
    done
}

# The source file of a one-file program: the only *.EXT of its directory.
source_in() { # dir ext
    local f=("$1"/*."$2")
    [[ -f ${f[0]} && ${#f[@]} -eq 1 ]] || return 1
    printf '%s' "${f[0]}"
}

# ---------------------------------------------------------------------------- Tenor
build_tenor() {
    have "$TENORC" || { skip tenor "tenorc not found"; return; }
    local dir label exe
    while IFS=$'\t' read -r dir label; do
        exe="$BIN/$label"
        if run_logged "$label" "$TENORC" --backend=llvm --opt-level=3 --target-cpu=native \
            --codegen-units=1 -o "$exe" "$dir"; then
            write_run "$label" "$exe"; ok "$label" "opt-level 3, target-cpu native"
        fi
    done < <(programs_of tenor)
}

# ---------------------------------------------------------------------------- C
# The .build files were written for MSYS2 on Windows: adapt them to this machine.
linux_c_command() { # build-file src exe
    local cmd
    cmd=$(head -n1 "$1" | sed -E "s#(^| |-I)examples/#\\1$ROOT/#g")
    cmd=${cmd//\{src\}/$2}
    cmd=${cmd//\{exe\}/$3}
    cmd=$(sed -E \
        -e 's/-march=[^ ]+/-march=native -ffp-contract=off/' \
        -e 's/ -I[A-Za-z]:[^ ]*//g' \
        -e 's/ -DAPR_DECLARE_STATIC//' \
        -e 's/ -l(ws2_32|rpcrt4|mswsock|psapi|omp)\b//g' \
        -e 's/ -static\b//' <<<"$cmd")
    # Every C program here comes from a "clang" page of the Benchmarks Game, measured there with
    # clang: its Windows recipe may name gcc, which vectorizes some of them much less (mandelbrot
    # #9: 2.8x slower).
    cmd=${cmd/#gcc /clang }
    if [[ $cmd == *-lapr-1* ]]; then
        cmd="$cmd $(pkg-config --cflags --libs apr-1 2>/dev/null)"
    fi
    printf '%s' "$cmd"
}

build_c() {
    local dir src build label exe cmd
    while IFS=$'\t' read -r dir label; do
        src=$(source_in "$dir" c) || { fail "$label" "expected one .c file in ${dir#"$ROOT"/}"; continue; }
        exe="$BIN/$label"
        build=$dir/build
        if [[ -f $build ]]; then
            cmd=$(linux_c_command "$build" "$src" "$exe")
        else
            cmd="clang -pipe -Wall -O3 -fomit-frame-pointer -march=native -ffp-contract=off -fopenmp -pthread $src -o $exe -lm"
        fi
        # <io.h> only serves _setmode(_fileno(stdout), _O_BINARY): a no-op outside Windows.
        if grep -q '#include <io.h>' "$src"; then
            mkdir -p "$BIN/.compat"
            printf '%s\n' '#include <unistd.h>' '#define _setmode(fd, mode) ((void)(fd), 0)' \
                '#define _fileno fileno' '#define _O_BINARY 0' >"$BIN/.compat/io.h"
            cmd="$cmd -I$BIN/.compat"
        fi
        if run_logged "$label" bash -c "$cmd"; then
            write_run "$label" "$exe"; ok "$label" "${cmd%% *} -O3 -march=native"
        fi
    done < <(programs_of c)
}

# ---------------------------------------------------------------------------- Rust
build_rust() {
    local crate label name toolchain
    while IFS=$'\t' read -r crate label; do
        [[ -f $crate/Cargo.toml ]] || { fail "$label" "no Cargo.toml in ${crate#"$ROOT"/}"; continue; }
        have cargo || { skip rust "cargo not found"; return; }
        name=$(sed -nE 's/^name *= *"([^"]+)".*/\1/p' "$crate/Cargo.toml" | head -n1)
        toolchain=()
        # A pinned toolchain (pidigits: windows-gnu) does not exist here: use the default one.
        if [[ -f $crate/rust-toolchain.toml || -f $crate/rust-toolchain ]]; then
            toolchain=(env "RUSTUP_TOOLCHAIN=$(cd / && rustc --version >/dev/null 2>&1 && rustup show active-toolchain 2>/dev/null | cut -d' ' -f1)")
            [[ ${toolchain[1]} == RUSTUP_TOOLCHAIN= ]] && toolchain=()
        fi
        if run_logged "$label" "${toolchain[@]}" env \
            RUSTFLAGS="-C target-cpu=native" \
            CARGO_PROFILE_RELEASE_LTO=fat \
            CARGO_PROFILE_RELEASE_CODEGEN_UNITS=1 \
            CARGO_PROFILE_RELEASE_OPT_LEVEL=3 \
            cargo build --release --quiet --manifest-path "$crate/Cargo.toml"; then
            cp "$crate/target/release/$name" "$BIN/$label"
            write_run "$label" "$BIN/$label"; ok "$label" "release, lto fat, target-cpu native"
        fi
    done < <(programs_of rust)
}

# ---------------------------------------------------------------------------- Go
build_go() {
    local dir src label req mod
    while IFS=$'\t' read -r dir label; do
        have go || { skip go "go not found"; return; }
        src=$(source_in "$dir" go) || { fail "$label" "expected one .go file in ${dir#"$ROOT"/}"; continue; }
        req=$dir/require
        mod="$BIN/.go-$label"
        rm -rf "$mod"; mkdir -p "$mod"
        cp "$src" "$mod/main.go"
        (
            cd "$mod" || exit 1
            go mod init bench >/dev/null 2>&1 || exit 1
            if [[ -f $req ]]; then
                while read -r path version; do
                    [[ -n $path ]] && { go get "$path@$version" || exit 1; }
                done <"$req"
            fi
            go mod tidy && GOAMD64=v3 go build -trimpath -buildvcs=false -o "$BIN/$label" .
        ) >"$BIN/$label.log" 2>&1
        if [[ $? -eq 0 ]]; then
            write_cmd "$label" env GOAMD64=v3 go build -trimpath -buildvcs=false -o "$BIN/$label" .
            write_run "$label" "$BIN/$label"; ok "$label" "GOAMD64=v3"
        else
            report_failure "$label" "$BIN/$label.log"
        fi
    done < <(programs_of go)
}

# ---------------------------------------------------------------------------- Zig
build_zig() {
    local dir src label libs
    while IFS=$'\t' read -r dir label; do
        have zig || { skip zig "zig not found"; return; }
        src=$(source_in "$dir" zig) || { fail "$label" "expected one .zig file in ${dir#"$ROOT"/}"; continue; }
        libs=(-lc)
        if [[ -f $dir/libs ]]; then
            while read -r l; do [[ -n $l ]] && libs+=("-l$l"); done <"$dir/libs"
        fi
        if run_logged "$label" zig build-exe -O ReleaseFast -mcpu=native "${libs[@]}" \
            --cache-dir "$BIN/.zig-cache" --global-cache-dir "$BIN/.zig-cache" \
            -femit-bin="$BIN/$label" "$src"; then
            rm -f "$BIN/$label.o"
            write_run "$label" "$BIN/$label"; ok "$label" "ReleaseFast, mcpu native"
        fi
    done < <(programs_of zig)
}

# ---------------------------------------------------------------------------- Nim
build_nim() {
    local dir src label flags
    while IFS=$'\t' read -r dir label; do
        have nim || { skip nim "nim not found"; return; }
        src=$(source_in "$dir" nim) || { fail "$label" "expected one .nim file in ${dir#"$ROOT"/}"; continue; }
        flags=()
        if [[ -f $dir/nimflags ]]; then
            while read -r f; do [[ -n $f ]] && flags+=("$f"); done <"$dir/nimflags"
        fi
        if run_logged "$label" nim c --hints:off --threads:on -d:danger --opt:speed \
            --passC:-march=native --passC:-ffp-contract=off --passC:-flto --passL:-flto \
            "${flags[@]}" --nimcache:"$BIN/.nim-$label" -o:"$BIN/$label" "$src"; then
            write_run "$label" "$BIN/$label"; ok "$label" "danger, march native, lto"
        fi
    done < <(programs_of nim)
}

# ---------------------------------------------------------------------------- C#
build_csharp() {
    local dir src label proj tfm refs
    while IFS=$'\t' read -r dir label; do
        have dotnet && dotnet --list-sdks 2>/dev/null | grep -q . || { skip csharp "no .NET SDK (runtime only)"; return; }
        src=$(source_in "$dir" cs) || { fail "$label" "expected one .cs file in ${dir#"$ROOT"/}"; continue; }
        proj="$BIN/.cs-$label"
        tfm="net$(dotnet --list-sdks | tail -n1 | cut -d. -f1)"; tfm="$tfm.0"
        refs=
        if [[ -f $dir/packages ]]; then
            while read -r p v; do
                [[ -n $p ]] && refs+="    <PackageReference Include=\"$p\" Version=\"$v\" />"$'\n'
            done <"$dir/packages"
        fi
        rm -rf "$proj"; mkdir -p "$proj"
        cp "$src" "$proj/Program.cs"
        cat >"$proj/bench.csproj" <<EOF
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <OutputType>Exe</OutputType>
    <TargetFramework>$tfm</TargetFramework>
    <AssemblyName>$label</AssemblyName>
    <ImplicitUsings>enable</ImplicitUsings>
    <Nullable>disable</Nullable>
    <AllowUnsafeBlocks>true</AllowUnsafeBlocks>
    <Optimize>true</Optimize>
    <TieredPGO>true</TieredPGO>
    <InvariantGlobalization>true</InvariantGlobalization>
    <ConcurrentGarbageCollection>false</ConcurrentGarbageCollection>
    <TreatWarningsAsErrors>false</TreatWarningsAsErrors>
    <NoWarn>\$(NoWarn);CS8981;SYSLIB5003</NoWarn>
  </PropertyGroup>
  <ItemGroup>
$refs  </ItemGroup>
</Project>
EOF
        if run_logged "$label" dotnet build "$proj/bench.csproj" -c Release -o "$proj/out" --nologo -v q; then
            write_run "$label" "$proj/out/$label"; ok "$label" "Release, TieredPGO"
        fi
    done < <(programs_of csharp)
}

# ---------------------------------------------------------------------------- Java
build_java() {
    local dir src label cls out cp
    while IFS=$'\t' read -r dir label; do
        have javac || { skip java "javac not found"; return; }
        src=$(source_in "$dir" java) || { fail "$label" "expected one .java file in ${dir#"$ROOT"/}"; continue; }
        cls=$(grep -m1 -oE '^\s*(public\s+)?(final\s+)?class\s+\w+' "$src" | awk '{print $NF}')
        out="$BIN/.java-$label"
        rm -rf "$out"; mkdir -p "$out/classes" "$out/lib"
        cp "$src" "$out/$cls.java"
        if [[ -f $dir/maven ]]; then
            while read -r art; do
                [[ -n $art ]] || continue
                run_logged "$label" mvn -q dependency:copy -Dartifact="$art" -DoutputDirectory="$out/lib" || continue 2
            done <"$dir/maven"
        fi
        cp="$out/classes"
        for j in "$out"/lib/*.jar; do [[ -f $j ]] && cp+=":$j"; done
        if run_logged "$label" javac -nowarn -cp "$cp" -d "$out/classes" "$out/$cls.java"; then
            write_run "$label" "java $JAVA_OPTS --sun-misc-unsafe-memory-access=allow -cp $cp $cls"
            ok "$label" "JIT (C2)"
        fi
    done < <(programs_of java)
}

# ---------------------------------------------------------------------------- Python
build_python() {
    local dir src label
    while IFS=$'\t' read -r dir label; do
        src=$(source_in "$dir" py) || { fail "$label" "expected one .py file in ${dir#"$ROOT"/}"; continue; }
        # Python 3.14 starts multiprocessing workers with forkserver on Linux; these programs
        # (Benchmarks Game) expect fork, the default until 3.13: their shared locks break otherwise.
        cat >"$BIN/.python-fork.py" <<'EOF'
import multiprocessing, runpy, sys
multiprocessing.set_start_method("fork")
sys.argv = sys.argv[1:]
runpy.run_path(sys.argv[0], run_name="__main__")
EOF
        write_run "$label" "python3 -I $BIN/.python-fork.py $src"; ok "$label" "interpreted, multiprocessing fork"
    done < <(programs_of python)
}

cmd_build() {
    local a lang
    for a in "$@"; do
        ALGO=$a ALGO_DIR="$ALGOS_DIR/$a" BIN="$ALGOS_DIR/$a/bin"
        [[ -d $ALGO_DIR ]] || { log "${RED}unknown algorithm: $a${RST}"; FAILED+=("$a"); continue; }
        mkdir -p "$BIN"
        # A filtered build (LANGS, FILTER) keeps the other programs built before.
        [[ -z $LANGS && -z $FILTER ]] && rm -f "$BIN"/*.run
        log "== $a"
        for lang in tenor c rust go zig nim csharp java python; do
            [[ -z $LANGS || " $LANGS " == *" $lang "* ]] && "build_$lang"
        done
    done
    if ((${#FAILED[@]})); then
        log ""; log "${RED}Failed: ${FAILED[*]}${RST}"
        return 1
    fi
}

# ---------------------------------------------------------------------------- run
runs_of() { # prints "label<TAB>command" for every built implementation, filtered by FILTER
    local f label
    for f in "$BIN"/*.run; do
        [[ -f $f ]] || continue
        label=${f##*/}; label=${label%.run}
        [[ -z $FILTER || $label =~ $FILTER ]] || continue
        # The language of a label is its first word: tenor-threads -> tenor, c-3 -> c.
        [[ -z $LANGS || " $LANGS " == *" ${label%%-*} "* ]] || continue
        printf '%s\t%s\n' "$label" "$(<"$f")"
    done | sort -t$'\t' -k1,1V
}

# ---------------------------------------------------------------------------- BENCH_CPU
# Logical CPUs to pin N threads to: one per physical core (lowest SMT sibling), skipping core 0
# when there are more cores than N; SMT siblings are added when N exceeds the cores.
pin_cpus() { # n
    local n=$1 allowed
    allowed=$(awk '/^Cpus_allowed_list:/ {print $2}' /proc/self/status) || return 1
    lscpu -p=CPU,CORE 2>/dev/null | grep -v '^#' | sort -t, -k2,2n -k1,1n | awk -F, -v n="$n" -v allowed="$allowed" '
        BEGIN {
            count = split(allowed, ranges, ",")
            for (i = 1; i <= count; i++) {
                parts = split(ranges[i], ends, "-")
                for (cpu = ends[1]+0; cpu <= ends[parts]+0; cpu++) usable[cpu] = 1
            }
        }
        !($1 in usable) { next }
        { if (!($2 in first)) { first[$2] = $1; cores[++nc] = $2 } else { extra[++ne] = $1 } }
        END {
            start = (nc > n) ? 2 : 1; k = 0
            for (i = start; i <= nc && k < n; i++) { out = out (k ? "," : "") first[cores[i]]; k++ }
            for (i = 1; i <= ne && k < n; i++) { out = out "," extra[i]; k++ }
            if (k != n) exit 1
            print out
        }'
}

# Sets RUN_PREFIX (taskset) and the runtime variables for BENCH_CPU; no-op when it is unset.
setup_cpu() {
    RUN_PREFIX=()
    [[ -z $BENCH_CPU ]] && return
    [[ $BENCH_CPU =~ ^[1-9][0-9]*$ ]] || { log "BENCH_CPU must be a positive number: $BENCH_CPU"; exit 2; }
    export BENCH_CPU OMP_NUM_THREADS=$BENCH_CPU RAYON_NUM_THREADS=$BENCH_CPU GOMAXPROCS=$BENCH_CPU \
        TOKIO_WORKER_THREADS=$BENCH_CPU DOTNET_PROCESSOR_COUNT=$BENCH_CPU \
        JAVA_TOOL_OPTIONS="${JAVA_TOOL_OPTIONS:+$JAVA_TOOL_OPTIONS }-XX:ActiveProcessorCount=$BENCH_CPU"
    if [[ $BENCH_PIN != 0 ]] && have taskset; then
        local cpus; cpus=$(pin_cpus "$BENCH_CPU") || { log "cannot pin $BENCH_CPU CPUs within the allowed affinity mask"; exit 2; }
        RUN_PREFIX=(taskset -c "$cpus")
        CPU_DESC=", BENCH_CPU=$BENCH_CPU on CPUs $cpus"
    else
        CPU_DESC=", BENCH_CPU=$BENCH_CPU, not pinned"
    fi
}

setup_algo() {
    ALGO=${1:?algorithm missing (make bench ALGO=fasta)}
    ALGO_DIR="$ALGOS_DIR/$ALGO" BIN="$ALGOS_DIR/$ALGO/bin"
    [[ -d $ALGO_DIR ]] || { log "unknown algorithm: $ALGO"; exit 2; }
    compgen -G "$BIN/*.run" >/dev/null || { log "nothing built for $ALGO: run make build ALGO=$ALGO"; exit 2; }
    INPUT=; [[ -f $ALGO_DIR/input.txt ]] && INPUT=$ALGO_DIR/input.txt
    DEFAULT_ARGS=; [[ -f $ALGO_DIR/args.txt ]] && DEFAULT_ARGS=$(tr -d '\r' <"$ALGO_DIR/args.txt")
    CPU_DESC=
    setup_cpu
}

cmd_check() {
    setup_algo "$1"
    local expected=$ALGO_DIR/expected.txt label cmd out rc bad=0 checked=0
    [[ -f $expected ]] || expected=$ALGO_DIR/expected.bin
    if (( $# == 3 )); then
        expected=$3
        [[ -f $expected && -r $expected ]] || { log "missing output oracle: $expected"; return 2; }
        use_size "$2"
        DEFAULT_ARGS=$RUN_ARGS INPUT=$RUN_INPUT
        log "checking benchmark workload: $SIZE_DESC (stdin: $INPUT)"
    fi
    out=$(mktemp)
    log "== check $ALGO (args: ${DEFAULT_ARGS:-none}${INPUT:+, stdin: $INPUT}$CPU_DESC)"
    while IFS=$'\t' read -r label cmd; do
        checked=1
        # shellcheck disable=SC2086
        "${RUN_PREFIX[@]}" timeout 120 $cmd $DEFAULT_ARGS <"${INPUT:-/dev/null}" >"$out" 2>/dev/null
        rc=$?
        if ((rc != 0)); then
            fail "$label" "exit code $rc"; bad=1
        elif cmp -s "$out" "$expected"; then
            ok "$label"
        else
            fail "$label" "output differs from ${expected##*/}"; bad=1
        fi
    done < <(runs_of)
    rm -f "$out"
    if (( ! checked )); then log "no matching program checked"; return 2; fi
    # Then the benchmark sizes, where a program may also be too slow or fail with more data.
    (( $# == 1 )) && { check_sizes || bad=1; }
    return $bad
}

# ---------------------------------------------------------------------------- sizes
SIZES_FILE="$ROOT/bench-sizes.txt"
MAX_TIME=${MAX_TIME:-10}   # seconds: implementations slower than this on a table's size are left out
# ms: calibrate keeps the smallest size on which the fastest program runs this long, so that
# process and runtime start-up (JVM, .NET, Python) stays small next to the measured work.
CALIBRATE_MS=${CALIBRATE_MS:-1000}
TABLE=${TABLE:-}          # multi, single or opt: only that table

# Ladder of sizes tried by calibrate, smallest first (stdin algorithms: N of the fasta input).
declare -A LADDER=(
    [binarytrees]="14 15 16 17 18 19 20 21"     [fannkuchredux]="9 10 11 12"
    [fasta]="250000 1000000 2500000 5000000 10000000 25000000 50000000 100000000"
    [jsonparse]="1000 2500 5000 10000 25000 50000 100000"
    [jsonserialize]="1000 2500 5000 10000 25000 50000 100000"
    [knucleotide]="250000 1000000 2500000 5000000 10000000"
    [mandelbrot]="1000 2000 4000 8000 16000"
    [nbody]="100000 250000 500000 1000000 2500000 5000000 10000000"
    [pidigits]="500 1000 2000 3000 5000 10000"
    [regexredux]="250000 1000000 2500000 5000000"
    [revcomp]="1000000 2500000 5000000 10000000 25000000"
    [spectralnorm]="500 1000 2000 3000 5500"
    [threadring]="1000000 5000000 10000000 50000000"
    [virtualthreads]="10000 30000 100000 300000 1000000"
    [zstd]="1|1 2|1 4|1 8|1"
)

# Sets SIZE_MULTI, SIZE_SINGLE, SINGLE_LIST and SIZE_OPT from the line of ALGO in bench-sizes.txt.
read_sizes() {
    local line
    line=$(grep -E "^${ALGO}[[:space:]]*\|" "$SIZES_FILE" 2>/dev/null | head -n1)
    [[ -n $line ]] || { log "no line for $ALGO in ${SIZES_FILE#"$ROOT"/}"; exit 2; }
    IFS='|' read -r _ SIZE_MULTI SIZE_SINGLE SINGLE_LIST SIZE_OPT <<<"$line"
    SIZE_MULTI=$(echo $SIZE_MULTI) SIZE_SINGLE=$(echo $SIZE_SINGLE) SINGLE_LIST=$(echo $SINGLE_LIST)
    SIZE_OPT=$(echo $SIZE_OPT); SIZE_OPT=${SIZE_OPT:--}
}

is_single() { [[ $1 == *-single || " $SINGLE_LIST " == *" $1 "* ]]; }
is_opt() { [[ $1 == *-opt ]]; }

# Prints the runs of one table: all (one table, no optimized program), multi, single or opt.
runs_of_table() {
    local label cmd
    while IFS=$'\t' read -r label cmd; do
        case $1 in
            all) is_opt "$label" && continue ;;
            opt) is_opt "$label" || continue ;;
            single) is_opt "$label" && continue; is_single "$label" || continue ;;
            multi) is_opt "$label" && continue; is_single "$label" && continue ;;
        esac
        printf '%s\t%s\n' "$label" "$cmd"
    done < <(runs_of)
}

# Writes (once) the output of fasta N into ALGO/bin/input-N.txt, with a built fasta program.
fasta_input() {
    local n=$1 file="$BIN/input-$1.txt" gen f
    if [[ ! -s $file ]]; then
        for f in "$ALGOS_DIR"/fasta/bin/{c-single,rust-single}.run "$ALGOS_DIR"/fasta/bin/*.run; do
            [[ -f $f ]] && { gen=$(<"$f"); break; }
        done
        [[ -n ${gen:-} ]] || { log "fasta is not built: make build ALGO=fasta"; exit 2; }
        log "${DIM}generating ${file#"$ROOT"/} (fasta $n)${RST}"
        # shellcheck disable=SC2086
        $gen "$n" >"$file.tmp" && mv "$file.tmp" "$file" || { rm -f "$file.tmp"; exit 2; }
    fi
    printf '%s' "$file"
}

# Sets RUN_ARGS, RUN_INPUT and SIZE_DESC for a size of ALGO.
use_size() {
    local size=$1
    [[ $size == none ]] && size=
    if [[ -f $ALGO_DIR/input.txt ]]; then
        RUN_INPUT=$(fasta_input "$size") || exit 2
        RUN_ARGS= SIZE_DESC="stdin: fasta $size"
    else
        RUN_INPUT=/dev/null RUN_ARGS=${size//|/ } SIZE_DESC="args: ${size:-none}"
    fi
}

# Wall time of one run in ms; on failure, returns the exit code of the program (124: it exceeded
# MAX_TIME). The standard output goes to the file TRIAL_OUT when it is set.
time_run() { # command...
    local t0 t1
    t0=$(date +%s%N)
    # shellcheck disable=SC2086
    "${RUN_PREFIX[@]}" timeout "$MAX_TIME" "$@" $RUN_ARGS <"$RUN_INPUT" >"${TRIAL_OUT:-/dev/null}" 2>/dev/null || return $?
    t1=$(date +%s%N)
    echo $(( (t1 - t0) / 1000000 ))
}

# ---------------------------------------------------------------------------- outputs
# ALGO/expected-sha256.txt: the SHA-256 of the standard output of ALGO at each benchmark size, one
# line "SIZE_DESC<tab>sha256". A missing size is recorded the first time most programs agree on
# an output; from then on every program of that size must print exactly it.
OUTPUTS_HEADER='# SHA-256 of the standard output at each benchmark size (bench.sh verify, bench): recorded
# the first time most programs of a size agree on an output; every program must then print it.'

ref_hash() {
    [[ -f $ALGO_DIR/expected-sha256.txt ]] || return 0
    awk -F'\t' -v k="$SIZE_DESC" '$1 == k { print $2; exit }' "$ALGO_DIR/expected-sha256.txt"
}

# One trial run of each program of a table on the size set by use_size, in the directory $tmp.
# Leaves out, in slow, what exceeds MAX_TIME, and in failed ("LABEL<tab>reason"), what exits with
# an error or prints another output than the reference of the size; adds the others to hf
# (Hyperfine arguments) and sets OUT_HASH to the reference. Without a reference, records the output
# most programs agree on (at least two, no tie).
trial_runs() { # table
    local label cmd ms rc h ref n tie labels=() out="$tmp/trial.out"
    local -A hash_of=() count=() cmd_of=()
    OUT_HASH=
    if [[ -n ${BENCH_EXPECTED:-} ]]; then
        [[ -f $BENCH_EXPECTED ]] || { log "missing output oracle: $BENCH_EXPECTED"; return 2; }
        ref=$(sha256sum <"$BENCH_EXPECTED" | cut -d' ' -f1)
    else
        ref=$(ref_hash)
    fi
    while IFS=$'\t' read -r label cmd; do
        # shellcheck disable=SC2086
        if ms=$(TRIAL_OUT=$out time_run $cmd); then
            h=$(sha256sum <"$out" | cut -d' ' -f1)
            hash_of[$label]=$h cmd_of[$label]=$cmd
            count[$h]=$(( ${count[$h]:-0} + 1 ))
            labels+=("$label")
        else
            rc=$?
            if ((rc == 124)); then slow+=("$label"); else failed+=("$label"$'\t'"exit code $rc"); fi
        fi
    done < <(runs_of_table "$1")
    rm -f "$out"
    ((${#labels[@]})) || return 0
    if [[ -z $ref ]]; then
        n=0 tie=0
        for h in "${!count[@]}"; do
            if ((count[$h] > n)); then ref=$h n=${count[$h]} tie=0
            elif ((count[$h] == n)); then tie=1; fi
        done
        if ((n >= 2 && ! tie)); then
            [[ -f $ALGO_DIR/expected-sha256.txt ]] || printf '%s\n' "$OUTPUTS_HEADER" >"$ALGO_DIR/expected-sha256.txt"
            printf '%s\t%s\n' "$SIZE_DESC" "$ref" >>"$ALGO_DIR/expected-sha256.txt"
            log "${DIM}reference output recorded for $SIZE_DESC ($n programs agree): ${ALGO_DIR#"$ROOT"/}/expected-sha256.txt${RST}"
        else
            log "${YEL}no reference output for $SIZE_DESC: the programs do not agree (${#count[@]} outputs); add it to ${ALGO_DIR#"$ROOT"/}/expected-sha256.txt by hand${RST}"
            for label in "${labels[@]}"; do hf+=(-n "$label" "${cmd_of[$label]}${RUN_ARGS:+ $RUN_ARGS}"); done
            return 0
        fi
    fi
    for label in "${labels[@]}"; do
        if [[ ${hash_of[$label]} == "$ref" ]]; then
            hf+=(-n "$label" "${cmd_of[$label]}${RUN_ARGS:+ $RUN_ARGS}")
        else
            failed+=("$label"$'\t'"output differs from the reference")
        fi
    done
    OUT_HASH=$ref
}

# Runs every program of ALGO once on the size of each of its tables and compares its output with
# the reference: ✓ same output, ✗ error or other output, - slower than MAX_TIME (not a failure).
check_sizes() { # algo (set up)
    local table size bad=0 entry
    read_sizes
    local -a tables=()
    if [[ $SINGLE_LIST == all ]]; then tables+=("all $SIZE_MULTI")
    else
        [[ $SIZE_MULTI != - ]] && tables+=("multi $SIZE_MULTI")
        [[ $SIZE_SINGLE != - ]] && tables+=("single $SIZE_SINGLE")
    fi
    [[ $SIZE_OPT != - ]] && tables+=("opt $SIZE_OPT")
    for table in "${tables[@]}"; do
        size=${table#* } table=${table%% *}
        [[ -z $TABLE || $TABLE == "$table" || ( $TABLE == multi && $table == all ) ]] || continue
        [[ -n $(runs_of_table "$table") ]] || continue
        (
            use_size "$size"
            log "== check $ALGO, $table on the benchmark size ($SIZE_DESC$CPU_DESC)"
            tmp=$(mktemp -d "$BIN/.verify.XXXXXX") || exit 1
            trap 'rm -rf "$tmp"' EXIT
            hf=() slow=() failed=()
            trial_runs "$table" || exit $?
            for ((i = 1; i < ${#hf[@]}; i += 3)); do   # hf: -n LABEL COMMAND, ...
                if [[ -n $OUT_HASH ]]; then ok "${hf[i]}"; else log "  ? ${hf[i]} (no reference output)"; fi
            done
            for entry in "${slow[@]}"; do log "  ${YEL}-${RST} $(printf '%-18s' "$entry") ${YEL}slower than ${MAX_TIME}s${RST}"; done
            for entry in "${failed[@]}"; do fail "${entry%%$'\t'*}" "${entry#*$'\t'} ($SIZE_DESC)"; done
            ((${#failed[@]} == 0))
        ) || bad=1
    done
    return $bad
}

cmd_verify() {
    local a bad=0
    for a in "$@"; do
        setup_algo "$a"
        check_sizes || bad=1
    done
    return $bad
}

# ---------------------------------------------------------------------------- bench
bench_table() ( # table size
    local table=$1 size=$2 label cmd ms hf=() slow=()
    use_size "$size"
    log ""
    log "== bench $ALGO, $table ($SIZE_DESC$CPU_DESC)"
    # Stage exports: Hyperfine may write a partial file before exiting nonzero.
    local tmp
    tmp=$(mktemp -d "$BIN/.results.XXXXXX") || return 1
    trap 'rm -rf "$tmp"' EXIT
    # One trial run each (hyperfine has no timeout): leaves out what fails or exceeds MAX_TIME, and
    # what prints another output than the reference of this size (ALGO/expected-sha256.txt, or
    # BENCH_EXPECTED when set); a wrong output counts as a failure.
    local failed=() OUT_HASH= entry
    trial_runs "$table" || return $?
    for entry in "${failed[@]}"; do log "${RED}left out (failed): ${entry%%$'\t'*}: ${entry#*$'\t'}${RST}"; done
    ((${#slow[@]})) && log "${YEL}left out (slower than ${MAX_TIME}s): ${slow[*]}${RST}"
    ((${#hf[@]})) || { log "no eligible program measured for $table"; return 2; }
    # The SHA-256 of the output every measured program printed (empty: no reference yet).
    printf '%s\n' "$OUT_HASH" >"$tmp/run.stdout-sha256" || return 1
    local res="$BIN/results-$table${BENCH_CPU:+-cpu$BENCH_CPU}"
    [[ $table == all ]] && res="$BIN/results${BENCH_CPU:+-cpu$BENCH_CPU}"
    # shellcheck disable=SC2086
    "${RUN_PREFIX[@]}" hyperfine -N --warmup 1 --input "$RUN_INPUT" \
        --export-markdown "$tmp/run.md" --export-json "$tmp/run.json" \
        $HYPERFINE_OPTS "${hf[@]}"
    local rc=$?
    ((rc == 0)) || return "$rc"
    printf '%s\n' "$SIZE_DESC" >"$tmp/run.size" || return 1
    printf '%s\n' "${slow[@]}" >"$tmp/run.slow" || return 1
    printf '%s\n' "${failed[@]}" >"$tmp/run.failed" || return 1
    # The runtime environment of the run: variables set for the programs, and the CPUs they are pinned to.
    {
        local v
        for v in BENCH_CPU OMP_NUM_THREADS RAYON_NUM_THREADS TOKIO_WORKER_THREADS GOMAXPROCS \
            DOTNET_PROCESSOR_COUNT JAVA_TOOL_OPTIONS TENOR_VT_STACK_RESERVE; do
            [[ -n ${!v-} ]] && printf '%s=%s\n' "$v" "${!v}"
        done
        if ((${#RUN_PREFIX[@]})); then printf 'PIN=%s\n' "${RUN_PREFIX[*]}"; fi
        printf 'MAX_TIME=%s\n' "$MAX_TIME"   # for the report: a left-out program counts as MAX_TIME
    } >"$tmp/run.env" || return 1
    : >"$tmp/run.model" || return 1
    if [[ -r /proc/cpuinfo ]]; then
        LC_ALL=C awk -F ': *' '/^model name[[:space:]]*:/ { print $2; exit }' /proc/cpuinfo >"$tmp/run.model" || return 1
    fi
    local ext
    for ext in md env size slow failed model stdout-sha256 json; do mv "$tmp/run.$ext" "$res.$ext" || return 1; done
    log "${DIM}results: ${res#"$ROOT"/}.md${RST}"
)

cmd_bench() {
    setup_algo "$1"; shift
    read_sizes
    local measured=0 multi=${*:-$SIZE_MULTI} single=${ARGS_SINGLE:-$SIZE_SINGLE} opt=${ARGS_OPT:-$SIZE_OPT}
    if [[ $SINGLE_LIST == all ]]; then
        if [[ -z $TABLE || $TABLE == multi ]]; then bench_table all "$multi" || return $?; measured=1; fi
    elif [[ ( -z $TABLE || $TABLE == multi ) && $multi != - ]] && [[ -n $(runs_of_table multi) ]]; then
        bench_table multi "$multi" || return $?
        measured=1
    fi
    if [[ $SINGLE_LIST != all && ( -z $TABLE || $TABLE == single ) && $single != - ]] && [[ -n $(runs_of_table single) ]]; then
        bench_table single "$single" || return $?
        measured=1
    fi
    if [[ ( -z $TABLE || $TABLE == opt ) && $opt != - ]] && [[ -n $(runs_of_table opt) ]]; then
        bench_table opt "$opt" || return $?
        measured=1
    fi
    ((measured)) || { log "no matching program measured for $ALGO"; return 2; }
}

# ---------------------------------------------------------------------------- calibrate
# Climbs the ladder, smallest first, until the fastest implementation of a table runs
# >= CALIBRATE_MS; of that size and the one before, keeps the one whose time is closer to
# CALIBRATE_MS (as a ratio), so that a coarse step (fannkuchredux: x12) does not overshoot.
# A program more than 3x (+300 ms of start-up) slower than the fastest on a size cannot become
# the fastest: it is no longer run on the larger sizes.
calibrate_table() { # table
    local size label cmd ms best prev= prev_best= last_valid= runs=() i
    declare -A out=() last=()
    mapfile -t runs < <(runs_of_table "$1")
    ((${#runs[@]})) || { echo -; return; }
    for size in ${LADDER[$ALGO]}; do
        use_size "$size"
        best=
        for i in "${!runs[@]}"; do
            [[ -n ${out[$i]:-} ]] && continue
            if [[ -n $prev_best && -n ${last[$i]:-} ]] && ((last[$i] > 3 * prev_best + 300)); then
                out[$i]=1; continue   # far behind the fastest: not tried on larger sizes
            fi
            IFS=$'\t' read -r label cmd <<<"${runs[$i]}"
            # shellcheck disable=SC2086
            ms=$(time_run $cmd) || { out[$i]=1; continue; }   # too slow: not tried on larger sizes
            if ((ms < 1000)); then   # best of three for short runs
                local m2 m3
                m2=$(time_run $cmd) && ((m2 < ms)) && ms=$m2
                m3=$(time_run $cmd) && ((m3 < ms)) && ms=$m3
            fi
            last[$i]=$ms
            [[ -z $best ]] || ((ms < best)) && best=$ms
        done
        log "  $1 $size: fastest ${best:-?} ms"
        [[ -n $best ]] || continue
        if ((best >= CALIBRATE_MS)); then
            if [[ -n $prev_best ]] && ((CALIBRATE_MS * CALIBRATE_MS < best * prev_best)); then
                log "  $1: $prev (${prev_best} ms) is closer to ${CALIBRATE_MS} ms than $size"
                echo "$prev"
            else
                echo "$size"
            fi
            return
        fi
        last_valid=$size prev=$size prev_best=$best
    done
    if [[ -z $last_valid ]]; then
        log "no eligible program at any calibration size for $ALGO/$1"
        return 2
    fi
    echo "$last_valid"
}

cmd_calibrate() {
    local a multi single opt
    # The sizes are for the whole machine, whatever BENCH_CPU (the default of the Makefile included).
    unset BENCH_CPU
    BENCH_CPU=
    for a in "$@"; do
        setup_algo "$a"
        read_sizes
        [[ -n ${LADDER[$ALGO]:-} ]] || { log "== $ALGO: no ladder (no argument), kept"; continue; }
        log "== calibrate $ALGO"
        if [[ $TABLE == opt ]]; then
            # Only the optimized table, which takes the size of the multi or single table (below).
            multi=$SIZE_MULTI single=$SIZE_SINGLE
        elif [[ $SINGLE_LIST == all ]]; then
            multi=$(calibrate_table all) || return $?
            single=-
        else
            multi=$(calibrate_table multi) || return $?
            single=$(calibrate_table single) || return $?
        fi
        # The optimized table is not calibrated: it runs on the size of the multi-thread table (of
        # the single-thread one when the algorithm has no multi-thread table), so that an optimized
        # program compares with the multi and single programs of its language on the same input.
        if [[ $SIZE_OPT == - ]]; then
            opt=-
        elif [[ $multi != - ]]; then
            opt=$multi
        else
            opt=$single
        fi
        multi=${multi//|/ } single=${single//|/ } opt=${opt//|/ }
        log "   -> multi: $multi, single: $single, opt: $opt"
        awk -v a="$ALGO" -v m="$multi" -v s="$single" -v l="$SINGLE_LIST" -v o="$opt" -F'|' '
            $1 ~ "^" a "[ \t]*$" { printf "%-14s | %-8s | %-8s | %-3s | %s\n", a, m, s, l, o; next } { print }' \
            "$SIZES_FILE" >"$SIZES_FILE.tmp" && mv "$SIZES_FILE.tmp" "$SIZES_FILE"
    done
}

# ---------------------------------------------------------------------------- foreign
# Profiles one table with perf (one run each, sampled at 2999 Hz) and prints one JSON line a program.
foreign_table() { # table size
    local label cmd exe data
    use_size "$2"
    log "== foreign $ALGO, $1 ($SIZE_DESC$CPU_DESC)"
    data=$(mktemp "$BIN/.perf.XXXXXX") || return 1
    while IFS=$'\t' read -r label cmd; do
        exe=${cmd%% *}; [[ $exe == */* ]] || exe=$(command -v "$exe" || echo "$exe")
        # shellcheck disable=SC2086
        if perf record -q -F 2999 -o "$data" -- "${RUN_PREFIX[@]}" timeout "$MAX_TIME" $cmd $RUN_ARGS \
            <"$RUN_INPUT" >/dev/null 2>&1; then
            python3 "$ROOT/foreign.py" "$label" "$data" "$exe" || log "$label: perf report failed"
        else
            log "${YEL}$label: left out (failed or slower than ${MAX_TIME}s)${RST}"
        fi
    done < <(runs_of_table "$1")
    rm -f "$data"
}

cmd_foreign() {
    have perf || { log "perf not found"; exit 2; }
    local a lines
    for a in "$@"; do
        setup_algo "$a"
        read_sizes
        lines=$(
            # TABLE (multi, single or opt): only that table, as cmd_bench.
            if [[ $SINGLE_LIST == all ]]; then
                [[ -z $TABLE || $TABLE == multi ]] && foreign_table all "$SIZE_MULTI"
            else
                [[ $SIZE_MULTI != - && ( -z $TABLE || $TABLE == multi ) ]] && foreign_table multi "$SIZE_MULTI"
                [[ $SIZE_SINGLE != - && ( -z $TABLE || $TABLE == single ) ]] && foreign_table single "$SIZE_SINGLE"
            fi
            [[ $SIZE_OPT != - && ( -z $TABLE || $TABLE == opt ) ]] && foreign_table opt "$SIZE_OPT"
            true
        )
        # One object {label: {lang, foreign, kernel, unknown, libs}} for the algorithm.
        python3 "$ROOT/foreign.py" merge "$BIN/foreign.json" <<<"$lines" || return 1
    done
}

case ${1:-} in
    list)  list_algos ;;
    build) shift; (($#)) || set -- $(list_algos); cmd_build "$@" ;;
    check) shift; (( $# == 1 )) || { log "usage: bench.sh check ALGO"; exit 2; }; cmd_check "$@" ;;
    check-size) shift; (( $# == 3 )) || { log "usage: bench.sh check-size ALGO SIZE EXPECTED"; exit 2; }; cmd_check "$@" ;;
    bench) shift; cmd_bench "$@" ;;
    verify) shift; (($#)) || set -- $(list_algos); cmd_verify "$@" ;;
    calibrate) shift; (($#)) || set -- $(list_algos); cmd_calibrate "$@" ;;
    foreign) shift; (($#)) || set -- $(list_algos); cmd_foreign "$@" ;;
    *) sed -n '2,/^set -uo/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
