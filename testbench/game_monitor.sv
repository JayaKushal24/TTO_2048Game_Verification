class game_monitor extends uvm_monitor;
  `uvm_component_utils(game_monitor)
  virtual game_interface vif;
  uvm_analysis_port#(game_seq_item)ap;
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual game_interface)::get(this,"","vif",vif))
      `uvm_fatal("NOVIF","virtual interface not found in config_db")
    ap=new("ap",this);
  endfunction
  task run_phase(uvm_phase phase);
    game_seq_item item;
    item=game_seq_item::type_id::create("item");
    forever begin
      @(vif.mon_cb);
    // item=game_seq_item::type_id::create("item");
      item.rst_n=vif.mon_cb.rst_n;
      item.ena=vif.mon_cb.ena;
      item.ui_unused=vif.mon_cb.ui_in[7:5];
      item.game_rst=vif.mon_cb.ui_in[4];
      item.dpad=vif.mon_cb.ui_in[3:0];
      item.uio_in=vif.mon_cb.uio_in;
      item.red={vif.mon_cb.uo_out[0],vif.mon_cb.uo_out[4]};
      item.green={vif.mon_cb.uo_out[1],vif.mon_cb.uo_out[5]};
      item.blue={vif.mon_cb.uo_out[2],vif.mon_cb.uo_out[6]};
      item.vsync=vif.mon_cb.uo_out[3];
      item.hsync=vif.mon_cb.uo_out[7];
      item.uio_out=vif.mon_cb.uio_out;
      item.uio_oe=vif.mon_cb.uio_oe;
      ap.write(item);
      `uvm_info("MONITOR",$sformatf("rst_n:%0b|ena:%0b|ui_unused:%03b|game_rst:%0b|dpad:%04b|uio_in:%08b| vsync:%0b|hsync:%0b|RGB:%06b|uio_out:%08b|uio_oe:%08b",
		                    item.rst_n,item.ena,item.ui_unused,item.game_rst,item.dpad,item.uio_in,item.vsync,item.hsync,{item.red,item.green,item.blue},item.uio_out,item.uio_oe),UVM_FULL)
    end
  endtask
endclass

