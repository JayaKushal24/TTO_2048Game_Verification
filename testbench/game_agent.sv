class game_agent extends uvm_agent;
	`uvm_component_utils(game_agent)
	game_sequencer seqr;
	game_driver drv;
	game_monitor mon;
	function new(string name,uvm_component parent);
		super.new(name,parent);
	endfunction
	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		mon=game_monitor::type_id::create("mon",this);
		if (get_is_active()==UVM_ACTIVE) begin
			seqr=game_sequencer::type_id::create("seqr",this);
			drv=game_driver::type_id::create("drv",this);
		end
        `uvm_info(get_name(),"IN BUILD PHASE",UVM_MEDIUM)
	endfunction
	function void connect_phase(uvm_phase phase);
		super.connect_phase(phase);
		if (get_is_active()==UVM_ACTIVE)
			drv.seq_item_port.connect(seqr.seq_item_export);
      `uvm_info(get_name(),"IN CONNECT PHASE",UVM_MEDIUM)
    endfunction
endclass
