class game_driver extends uvm_driver#(game_seq_item);
	`uvm_component_utils(game_driver)
	virtual game_interface vif;
	localparam int per_frame_clks=420000;
	localparam string STATE_PATH="game_tb_top.dut.u_grid_core.state";
  	int frame_count=0;
	function new(string name,uvm_component parent);
		super.new(name,parent);
	endfunction
	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		if(!uvm_config_db#(virtual game_interface)::get(this,"","vif",vif))
			`uvm_fatal("NOVIF","virtual interface not found in config_db")
          `uvm_info(get_name(),"IN BUILD PHASE",UVM_MEDIUM)
	endfunction
          
	task do_hard_reset();
		@(negedge vif.clk);
		vif.rst_n=1'b0;
		`uvm_info(get_name(),$sformatf("HARD RESET asserted for 3 clks"),UVM_LOW)
		repeat(3)@(posedge vif.clk);
		@(negedge vif.clk);
		vif.rst_n=1'b1;
		repeat(3)@(vif.drv_cb);
		`uvm_info(get_name(),"HARD RESET released",UVM_LOW)
	endtask

//hard rst bassed on fsm...bg thread,so the main loop keeps driving the press while this waits
	task state_reset(game_fsm_state_e st);
		fork
			begin
				uvm_hdl_data_t val;
				do begin
					@(negedge vif.clk);
					void'(uvm_hdl_read(STATE_PATH,val));
				end while(val[2:0]!==st);
				vif.rst_n=1'b0;
				`uvm_info(get_name(),$sformatf("HARD RESET in %s hold for 3 clks",st.name()),UVM_LOW)
				repeat(3)@(posedge vif.clk);//rst sync
				@(negedge vif.clk);
				vif.rst_n=1'b1;
				repeat(3)@(posedge vif.clk);//rst sync
			end
		join_none
	endtask

//     task reset_phase(uvm_phase phase);
//       phase.raise_objection(this);
//       vif.drv_cb.ena<=1'b1;
//       vif.drv_cb.ui_in<=8'h00;
//       vif.drv_cb.uio_in<=8'h00;
//       vif.drv_cb.rst_n<=1'b0;
//       repeat(10)@(vif.drv_cb);
//       vif.drv_cb.rst_n<=1'b1;
//       @(vif.drv_cb);
//       phase.drop_objection(this);
// 	endtask

//     task main_phase(uvm_phase phase);
       task run_phase(uvm_phase phase);
		vif.drv_cb.ena<=1'b1;
		vif.drv_cb.ui_in<=8'h00;
		vif.drv_cb.uio_in<=8'h00;
// 		vif.drv_cb.rst_n<=1'b0;
// 		repeat(10)@(vif.drv_cb);
// 		vif.drv_cb.rst_n<=1'b1;
		wait(vif.rst_n===1'b1);
		@(vif.drv_cb);
		forever begin
			seq_item_port.get_next_item(req);
			if(req.fsm_rst)begin
				state_reset(req.t_state);
				seq_item_port.item_done();
				continue;
			end
			if(req.rst_n==1'b0)begin
				do_hard_reset();
				seq_item_port.item_done();
				continue;
			end
			vif.drv_cb.ena<=req.ena;
// 			vif.drv_cb.rst_n<=req.rst_n;
			vif.drv_cb.ui_in<={req.ui_unused,req.game_rst,req.dpad};
			vif.drv_cb.uio_in<=req.uio_in;
          	frame_count++;
          	`uvm_info(get_name(),$sformatf("Driving frame(%0d): ena=%0b ui_unused=%03b game_rst=%0b dpad=%04b uio_in=%08b",frame_count,req.ena,req.ui_unused,req.game_rst,req.dpad,req.uio_in),UVM_MEDIUM)
			repeat(per_frame_clks)@(vif.drv_cb);
			//hardcoded to wait for 420000 clocks,which is the number of clocks in a frame.need to confirm with design team about exact number of clks
			//or maybe vsync can be used to wait for the next frame
			seq_item_port.item_done();
		end
	endtask
endclass