class game_rst_sequencer extends uvm_sequencer#(game_rst_item);
	`uvm_component_utils(game_rst_sequencer)
	function new(string name,uvm_component parent);
		super.new(name,parent);
	endfunction
endclass
