//update.v FSM states (3'b encoding matches RTL localparams)
typedef enum bit [2:0] {
	ST_LATCH_ST     = 3'd0,
	ST_FINDZ        = 3'd1,
	ST_FINDCOMPANION= 3'd2,
	ST_UPDATENOW    = 3'd3,
	ST_UPDATETRAV   = 3'd4,
	ST_GATECHECK    = 3'd5,
	ST_RANDINS      = 3'd6,
	ST_WAITFORDOWN  = 3'd7
} game_fsm_state_e;

class game_rst_item extends uvm_sequence_item;
	`uvm_object_utils(game_rst_item)
	rand game_fsm_state_e target_state;
	function new(string name="game_rst_item");
		super.new(name);
	endfunction
endclass
