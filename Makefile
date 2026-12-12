# Benchmarks of the examples against their reference implementations.
#
#   make build                      compile every implementation of every algorithm (ALGO=x: one only)
#   make -j8 build                  same, several algorithms at a time
#   make check ALGO=fasta           compare each output with expected.txt
#   make bench ALGO=fasta           hyperfine over all implementations, in two tables: the
#                                   programs of ALGO/multi/, then those of ALGO/single/ on a
#                                   smaller size (sizes in bench-sizes.txt);
#                                   implementations slower than MAX_TIME (10 s) are left out
#   make bench-native ALGO=fasta    same, compiled languages only: $(NATIVE_LANGS)
#   make bench ALGO=fasta LANGS='tenor rust' ARGS=10000000 ARGS_SINGLE=1000000 TABLE=multi
#                                   ARGS: size of the multi-thread table (knucleotide/regexredux/
#                                   revcomp: size of the fasta input), ARGS_SINGLE: of the single one
#   make bench ALGO=fasta BENCH_CPU=4   every program on 4 threads, pinned to 4 physical cores
#                                   (default 8; BENCH_CPU= for no limit, all processors)
#                                   (BENCH_PIN=0: no pinning); results in bin/results-multi-cpu4.md
#   make calibrate [ALGO=fasta]     recompute the sizes of bench-sizes.txt on this machine
#   make clean                      remove the algos/*/bin/ directories
#
# Options: LANGS (languages: tenor c rust zig nim go java csharp python), FILTER (regex on
# labels, e.g. '^(tenor|rust-7)$'), HYPERFINE_OPTS (e.g. '--runs 20'), JAVA_OPTS, TABLE (multi or
# single), ARGS_SINGLE, MAX_TIME (seconds), CALIBRATE_MS (calibrate target, default 1000),
# HYPERFINE_OPTS default '--runs 5'.

SHELL := $(shell command -v bash)
ALGOS := $(shell ./bench.sh list)
ALGO  ?=
ARGS  ?=
# Threads of every program, pinned to as many physical cores; BENCH_CPU= on the command line: no limit.
BENCH_CPU ?= 8
NATIVE_LANGS := tenor c rust zig nim
export LANGS FILTER HYPERFINE_OPTS JAVA_OPTS BENCH_CPU BENCH_PIN TABLE ARGS_SINGLE MAX_TIME CALIBRATE_MS TENOR_VT_STACK_RESERVE

.PHONY: build check bench bench-native calibrate foreign report clean list $(addprefix build-,$(ALGOS))

ifeq ($(ALGO),)
build: $(addprefix build-,$(ALGOS))
else
build: build-$(ALGO)
endif

$(addprefix build-,$(ALGOS)):
	@./bench.sh build $(@:build-%=%)

check:
	@test -n "$(ALGO)" || { echo "usage: make check ALGO=<algo>   (algos: $(ALGOS))" >&2; exit 2; }
	@./bench.sh check $(ALGO)

bench:
	@test -n "$(ALGO)" || { echo "usage: make bench ALGO=<algo> [ARGS=...]   (algos: $(ALGOS))" >&2; exit 2; }
	@./bench.sh bench $(ALGO) $(ARGS)

bench-native:
	@$(MAKE) --no-print-directory bench LANGS="$(NATIVE_LANGS)"

calibrate:
	@./bench.sh calibrate $(ALGO)

# Share of the CPU time of every program spent in libraries of other languages (perf), for report.
foreign:
	@./bench.sh foreign $(ALGO)

# One HTML page of the last bench results of every algorithm (those of the current BENCH_CPU).
report:
	python3 report.py "$(BENCH_CPU)"

list:
	@echo $(ALGOS)

clean:
	rm -rf $(addprefix algos/,$(addsuffix /bin,$(ALGOS)))
