// Code your testbench here
// or browse Examples
//`timescale 1ns/1ps


// compile
// -sverilog -timescale=1ns/1ps +vcs+flush+all -debug_access+w

// run
// +UVM_TESTNAME=game_hard_reset_test +UVM_TIMEOUT=900000000000000,YES +UVM_VERBOSITY=UVM_LOW +ntb_random_seed=1

`include "game_interface.sv"
`include "game_globals.sv"
`include "game_pkg.sv"

module game_tb_top;
    import uvm_pkg::*;
    import game_pkg::*;
    `include "uvm_macros.svh"
    localparam real CLK_PERIOD_NS=1000.0/25.175;
    logic clk;
    logic rst_n;

    initial begin 
        clk=1'b0;
        forever #(CLK_PERIOD_NS/2.0)clk=~clk;
    end

    initial begin 
        rst_n=1'b0;
        repeat(10)@(posedge clk);
        @(negedge clk);//async
        rst_n=1'b1;
    end
  
    game_interface vif(.clk(clk),.rst_n(rst_n));
    tt_um_2048 dut(
        .clk(clk),.rst_n(rst_n),
        .ui_in(vif.ui_in),.uo_out(vif.uo_out),.uio_in(vif.uio_in),
        .uio_out(vif.uio_out),.uio_oe(vif.uio_oe),.ena(vif.ena)
    );
    initial begin 
        uvm_config_db#(virtual game_interface)::set(null,"*","vif",vif);
        run_test();
    end
    initial begin
    	$fsdbDumpfile("game.fsdb");
    	$fsdbDumpvars(0,game_tb_top);
    end
endmodule
