class game_seq_item extends uvm_sequence_item;
//inputs
	rand bit [2:0]ui_unused;//Ui_in[7..5]
	rand bit game_rst;//Ui_in[4]..soft reset
	rand bit [3:0]dpad;//{Ui_in[3,2,1,0]}
	rand bit [7:0]uio_in;
	rand bit ena;
	bit rst_n=1;	
//outputs
	logic [1:0]blue,green,red;//{Uo_out[6&2]},{Uo_out[5&1]},{Uo_out[4&0]}
	logic vsync,hsync;//{Uo_out[7]},{Uo_out[3]}
	logic [7:0]uio_out;
	logic [7:0]uio_oe;
//capturing frame wise data in monitor
	// logic [5:0]frame[480][640];
	game_fsm_state_e t_state;
	bit fsm_rst;
	
	constraint c_game_rst{soft game_rst==1'b0;}
	// constraint c_ui_unused{soft ui_unused==3'b000;}
	// constraint c_uio_in{soft uio_in==8'h00;}
	constraint c_ena{soft ena dist{1:=85,0:=15};}
	
	`uvm_object_utils(game_seq_item)
	function new(string name = "game_seq_item");
		super.new(name);
	endfunction
  function string convert2string();
    return $sformatf("dpad=%04b game_rst=%0b ui_unused=%03b uio_in=%08b ena=%0b | Red=%02b Green=%02b Blue=%02b VSync=%0b HSync=%0b uio_out=%08b uio_oe=%08b",dpad,game_rst,ui_unused,uio_in,ena,red,green,blue,vsync,hsync,uio_out,uio_oe);
  endfunction
endclass

