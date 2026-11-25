import game_globals::*;
module game_assertions(
	input clk,
	input rst_n,
    input ena,
	input [7:0]ui_in,
	input [7:0]uio_in,
	input [7:0]uo_out,
	input [7:0]uio_out,
	input [7:0]uio_oe
);
  
  function automatic bit check_color(bit[5:0] color);
    check_color=0;
    foreach(TILE_COLOR[i])
    if(TILE_COLOR[i]===color)
      check_color=1;
    if(color===COLOR_BLACK || color===COLOR_WHITE || color===COLOR_GREEN || color===COLOR_RED)
      check_color=1;
  endfunction

  property reset_assertion_test;
    @(posedge clk)
    $fell(rst_n) |=> ##1 (uo_out ==  8'b1000_1000);
  endproperty
  
  property hsync_assertion_test;
    @(posedge clk)
    disable iff(!rst_n)
    $fell(uo_out[7]) |-> !uo_out[7][*96]##1uo_out[7][*704] ;
  endproperty
  
  property rgb_assertion_test;
    @(posedge clk) disable iff(!rst_n)
    check_color({uo_out[0],uo_out[4],uo_out[1],uo_out[5],uo_out[2],uo_out[6]});//rgb
  endproperty
  
  property uio_tied_low_assertion_test;
    @(posedge clk)
    disable iff(!rst_n)
      (uio_out == 8'h00) && (uio_oe == 8'h00);
    endproperty
    
  property frame_length_assertion_test;
    @(posedge clk)
    disable iff(!rst_n)
      $fell(uo_out[3]) |-> ##1600 uo_out[3][*418400];
  endproperty
  
  property uo_out_known_assertion_test;
    @(posedge clk)
    disable iff(!rst_n)
    !$isunknown({uo_out,uio_out,uio_oe});
  endproperty
  
  assert property(reset_assertion_test);

  assert property(hsync_assertion_test);

  assert property(rgb_assertion_test);
  
  assert property(uio_tied_low_assertion_test);

  assert property(frame_length_assertion_test);

  assert property(uo_out_known_assertion_test); 

endmodule


