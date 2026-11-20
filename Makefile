
VCS=vcs
SIMV=./simv
URG=urg

TOP=game_tb_top
TEST?=game_hard_reset_test
VERB?=UVM_MEDIUM
SEED?=1

# Regression configuration
TESTS?=game_sanity_test game_reset_test game_random_test game_priority_test game_no_soft_rst_test
SEEDS?=1  

# Coverage configuration
COV_METRICS=line+cond+branch+tgl+fsm+assert
COV_DIR=regression_cov
MERGED_COV=merged_cov/merged
COV_REPORT=coverage_report

VERDI_PLI=$(VERDI_HOME)/share/PLI/VCS/LINUX64
FSDB_FLAGS=-P $(VERDI_PLI)/novas.tab $(VERDI_PLI)/pli.a

VCS_FLAGS=-full64 -sverilog -ntb_opts uvm-1.2 \
          -debug_access+all -kdb -timescale=1ns/1ps

INC_DIRS=+incdir+./design \
         +incdir+./testbench

DESIGN_FILES=./design/design.sv
TB_FILES=./testbench/tb_top.sv

.PHONY: all compile run regression coverage collect clean

all: compile

# ------------------------------------------------
# Compilation
# ------------------------------------------------
compile:
	mkdir -p logs
	$(VCS) $(VCS_FLAGS) $(FSDB_FLAGS) \
	    $(INC_DIRS) $(DESIGN_FILES) $(TB_FILES) \
	    -top $(TOP) -o simv \
	    -cm $(COV_METRICS) \
	    -cm_dir ./compile_cov.vdb \
	    -l logs/TEST_compile.log

# ------------------------------------------------
# Single test
# ------------------------------------------------
run: compile
	mkdir -p $(COV_DIR) logs
	$(SIMV) +UVM_TESTNAME=$(TEST) \
	    +UVM_VERBOSITY=$(VERB) \
	    +ntb_random_seed=$(SEED) \
	    -cm $(COV_METRICS) \
	    -cm_dir ./$(COV_DIR)/$(TEST)_$(SEED).vdb \
	    -l logs/TEST_$(TEST)_$(SEED).log

# ------------------------------------------------
# Regression
# ------------------------------------------------
regression: compile
	mkdir -p $(COV_DIR) logs
	@failed=0; \
	for test in $(TESTS); do \
	    for seed in $(SEEDS); do \
	        echo "======================================"; \
	        echo "RUNNING $$test WITH SEED $$seed"; \
	        echo "======================================"; \
	        if $(SIMV) +UVM_TESTNAME=$$test \
	            +UVM_VERBOSITY=$(VERB) \
	            +ntb_random_seed=$$seed \
	            -cm $(COV_METRICS) \
	            -cm_dir ./$(COV_DIR)/$${test}_$${seed}.vdb \
	            -l logs/TEST_$${test}_$${seed}.log; then \
	            echo "PASS: $$test | SEED $$seed"; \
	        else \
	            echo "FAIL: $$test | SEED $$seed"; \
	            failed=$$((failed+1)); \
	        fi; \
	    done; \
	done; \
	echo "======================================"; \
	echo "REGRESSION SUMMARY"; \
	echo "Failed runs: $$failed"; \
	echo "======================================"; \
	exit $$failed

# ------------------------------------------------
# Cumulative coverage merge
# ------------------------------------------------
coverage:
	mkdir -p merged_cov
	$(URG) -full64 \
	    -dir ./compile_cov.vdb ./$(COV_DIR)/*.vdb \
	    -dbname $(MERGED_COV) \
	    -report $(COV_REPORT) \
	    -format both

# ------------------------------------------------
# Collect generated frames
# ------------------------------------------------
collect:
	mkdir -p dut_frames
	mv frame_*.bin ./dut_frames/

# ------------------------------------------------
# Clean
# ------------------------------------------------
clean:
	rm -rf dut_frames frames frame_*.bin
	rm -rf simv simv.daidir csrc
	rm -rf *.log 
	rm -rf *.vpd *.vcd *.fsdb *.key
	rm -rf DVEfiles vc_hdrs.h verdi_config_file
	rm -rf verdiLog novas.conf game.fsdb*
	rm -rf $(COV_DIR) compile_cov.vdb
	rm -rf merged_cov $(COV_REPORT)
	rm -rf merged_cov.vdb  novas.rc  

