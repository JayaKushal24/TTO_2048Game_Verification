class game_rst_driver extends uvm_driver#(game_rst_item);
	`uvm_component_utils(game_rst_driver)
	virtual game_interface vif;
	function new(string name,uvm_component parent);
		super.new(name,parent);
	endfunction
	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if(!uvm_config_db#(virtual game_interface)::get(this,"","vif",vif))
			`uvm_fatal("NOVIF","virtual interface not found in config_db")
          `uvm_info(get_name(),"IN BUILD PHASE",UVM_MEDIUM)
	endfunction
	task run_phase(uvm_phase phase);
		uvm_hdl_data_t val;
		wait(vif.rst_n===1'b1);
		forever begin
			seq_item_port.get_next_item(req);
			do begin
				@(negedge vif.clk);
				uvm_hdl_read("game_tb_top.dut.u_grid_core.state",val);
			end while(val[2:0]!==req.target_state);
			vif.rst_n=1'b0;
			`uvm_info(get_name(),$sformatf("HARD RESET in %s held for 3",req.target_state.name()),UVM_LOW)
			repeat(3)@(posedge vif.clk);
			@(negedge vif.clk);
			vif.rst_n=1'b1;
			repeat(3)@(posedge vif.clk);
			seq_item_port.item_done();
		end
	endtask
endclass