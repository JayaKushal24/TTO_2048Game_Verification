class game_driver extends uvm_driver#(game_seq_item);
	`uvm_component_utils(game_driver)
	virtual game_interface vif;
	localparam int per_frame_clks=420000;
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
          
//mid-test hard reset: async assert at negedge, hold for 'hold' clocks, release at negedge
	task do_hard_reset(int unsigned hold);
		if(hold<2)hold=2;
		vif.drv_cb.ena<=1'b1;
		vif.drv_cb.ui_in<=8'h00;
		vif.drv_cb.uio_in<=8'h00;
		@(negedge vif.clk);
		vif.rst_n=1'b0;
		`uvm_info(get_name(),$sformatf("HARD RESET asserted for %0d clks",hold),UVM_LOW)
		repeat(hold)@(posedge vif.clk);
		@(negedge vif.clk);
		vif.rst_n=1'b1;
		repeat(3)@(vif.drv_cb);//reset synchronizer needs 2 clks to release
		`uvm_info(get_name(),"HARD RESET released",UVM_LOW)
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
		wait(vif.rst_n===1'b1);
// 		repeat(10)@(vif.drv_cb);
// 		vif.drv_cb.rst_n<=1'b1;
		@(vif.drv_cb);
		forever begin
			seq_item_port.get_next_item(req);
			if(req.rst_n==1'b0)begin
				do_hard_reset(req.hard_rst_hold);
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