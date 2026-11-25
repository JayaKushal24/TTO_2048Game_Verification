class game_rst_agent extends uvm_agent;
	`uvm_component_utils(game_rst_agent)
	game_rst_sequencer seqr;
	game_rst_driver drv;
	function new(string name,uvm_component parent);
		super.new(name,parent);
	endfunction
	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if(get_is_active()==UVM_ACTIVE)begin
			seqr=game_rst_sequencer::type_id::create("seqr",this);
			drv=game_rst_driver::type_id::create("drv",this);
		end
	endfunction
	function void connect_phase(uvm_phase phase);
		super.connect_phase(phase);
		if(get_is_active()==UVM_ACTIVE)
			drv.seq_item_port.connect(seqr.seq_item_export);
	endfunction
endclass
