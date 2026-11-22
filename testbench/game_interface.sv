interface game_interface(input logic clk,input logic rst_n);
	logic ena;
	logic [7:0]ui_in;
	logic [7:0]uio_in;
	logic [7:0]uo_out;
	logic [7:0]uio_out;
	logic [7:0]uio_oe;
// 	logic rst_n=0;
	clocking drv_cb @(posedge clk);
		default input #1step output #1;
		output ena,ui_in,uio_in;
	endclocking
	clocking mon_cb @(posedge clk);
		default input #1step;
		input rst_n,ena,ui_in,uio_in,uo_out,uio_out,uio_oe;
	endclocking
  modport DRV (clocking drv_cb,input clk,input rst_n);
    modport MON (clocking mon_cb,input clk,input rst_n);
endinterface
