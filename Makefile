
VCS=vcs
SIMV=./simv
URG=urg

TOP=game_tb_top
TEST?=game_hard_reset_test
VERB?=UVM_LOW
SEED?=1

# Regression configuration
# TESTS?=game_hard_reset_test  game_no_soft_rst_test game_single_tile_merge_test   game_win_test
# TESTS?=game_hard_reset_test game_no_soft_rst_test game_sanity_test game_debounce_test game_single_tile_merge_test game_random_test game_priority_test \
#       game_corner_pri_test game_lost_test game_all_merging_test game_win_test game_dir_corner_test game_win_corner1_test game_win_corner2_test \
# 	  game_win_corner3_test game_win_corner4_test game_lost_test_full_grid game_mid_reset_test
TESTS?=game_hard_reset_test game_no_soft_rst_test game_sanity_test game_debounce_test game_single_tile_merge_test game_random_test game_priority_test \
      game_corner_pri_test game_all_merging_test game_win_test game_dir_corner_test game_win_corner1_test game_win_corner2_test \
	  game_win_corner3_test game_win_corner4_test game_lost_test_full_grid game_fsm_rst_test
SEEDS?=1

# Coverage configuration
COV_METRICS=line+cond+branch+tgl+fsm+assert
COV_DIR=regression_cov
MERGED_COV=merged_cov/merged
COV_REPORT=coverage_report
COV_EXCLUDE=coverage_exclude.cfg

VERDI_PLI=$(VERDI_HOME)/share/PLI/VCS/LINUX64
FSDB_FLAGS=-P $(VERDI_PLI)/novas.tab $(VERDI_PLI)/pli.a

VCS_FLAGS=-full64 -sverilog -ntb_opts uvm-1.2 \
          -debug_access+all -kdb -timescale=1ns/1ps \
          -cm_hier $(COV_EXCLUDE)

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
		+vcs+lic+wait \
	    -l logs/TEST_$(TEST)_$(SEED).log


# ------------------------------------------------
# Regression
# ------------------------------------------------
regression: compile
	mkdir -p $(COV_DIR) logs
	@set -o pipefail; \
	failed=0; \
	regression_log="logs/TEST_regression.log"; \
	: > $$regression_log; \
	for test in $(TESTS); do \
	    test_log="logs/TEST_$${test}.log"; \
	    : > $$test_log; \
	    for seed in $(SEEDS); do \
	        echo "======================================" | tee -a $$test_log $$regression_log; \
	        echo "RUNNING $$test WITH SEED $$seed" | tee -a $$test_log $$regression_log; \
	        echo "======================================" | tee -a $$test_log $$regression_log; \
	        if $(SIMV) +UVM_TESTNAME=$$test \
	            +UVM_VERBOSITY=$(VERB) \
	            +ntb_random_seed=$$seed \
	            -cm $(COV_METRICS) \
	            -cm_dir ./$(COV_DIR)/$${test}_$${seed}.vdb \
	            +vcs+lic+wait \
	            2>&1 | tee -a $$test_log | tee -a $$regression_log; then \
	            echo "PASS: $$test | SEED $$seed" | tee -a $$test_log $$regression_log; \
	        else \
	            echo "FAIL: $$test | SEED $$seed" | tee -a $$test_log $$regression_log; \
	            failed=$$((failed+1)); \
	        fi; \
	    done; \
	done; \
	echo "======================================" | tee -a $$regression_log; \
	echo "REGRESSION SUMMARY" | tee -a $$regression_log; \
	echo "Total tests: $(words $(TESTS))" | tee -a $$regression_log; \
	echo "Total seeds: $(words $(SEEDS))" | tee -a $$regression_log; \
	echo "Total runs: $$(( $(words $(TESTS)) * $(words $(SEEDS)) ))" | tee -a $$regression_log; \
	echo "Failed runs: $$failed" | tee -a $$regression_log; \
	echo "Passed runs: $$(( $(words $(TESTS)) * $(words $(SEEDS)) - failed ))" | tee -a $$regression_log; \
	echo "======================================" | tee -a $$regression_log; \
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
	rm -rf merged_cov.vdb  novas.rc  


check:
	ps -eaf | grep -i vcs 
	ps -u jayakushal -o pid,etime,time,cmd | grep simv

	
