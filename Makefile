
VCS=vcs
SIMV=./simv

TOP=game_tb_top
TEST?=game_sanity_test

VCS_FLAGS=-full64 -sverilog -ntb_opts uvm-1.2 -debug_access+all -kdb -timescale=1ns/1ps

INC_DIRS=+incdir+./design \
         +incdir+./testbench

DESIGN_FILES=./design/design.sv

TB_FILES=./testbench/tb_top.sv

.PHONY: all compile run clean

all: compile

compile:
	$(VCS) $(VCS_FLAGS) $(INC_DIRS) $(DESIGN_FILES) $(TB_FILES) -top $(TOP) -o simv -l compile.log

run:	compile
	$(SIMV) +UVM_TESTNAME=$(TEST) +UVM_VERBOSITY=UVM_MEDIUM -l sim.log

collect:
	mkdir dut_frames
	mv frame_*.bin ./dut_frames
clean:
	rm -rf dut_frames frames frame_*.bin simv simv.daidir csrc *.log *.vpd *.vcd *.key DVEfiles *.vdb vc_hdrs.h  verdi_config_file


