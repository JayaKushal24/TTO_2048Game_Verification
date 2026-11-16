class game_sequencer extends uvm_sequencer #(game_seq_item);
	`uvm_component_utils(game_sequencer)
	function new(string name,uvm_component parent);
		super.new(name,parent);
	endfunction
endclass
