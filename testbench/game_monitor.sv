class game_monitor extends uvm_monitor;
  `uvm_component_utils(game_monitor)
  virtual game_interface vif;
  uvm_analysis_port#(game_seq_item)ap;
  localparam int H_ACTIVE=640;
  localparam int V_ACTIVE=480;
  localparam int HSYNC_TO_ACTIVE_CLKS=143;//h sync pulse 96 + h back porch 48 = 144 clocks, minus 1 because hsync is a registered output (arrives 1 clock late) while rgb is combinational
  localparam int VSYNC_TO_ACTIVE_LINES=35;//v sync pulse 2 lines + v back porch 33 lines = 35 hsync falling edges counted after the vsync falling edge
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db#(virtual game_interface)::get(this,"","vif",vif))
      `uvm_fatal("NOVIF","virtual interface not found in config_db")
    ap=new("ap",this);
    `uvm_info(get_name(),"IN BUILD PHASE",UVM_MEDIUM)
  endfunction
  task run_phase(uvm_phase phase);
    game_seq_item item;
    logic [7:0]uo_sample;
    bit vsync_prev,hsync_prev;
    bit frame_started,line_active;
    int hsync_count=0;
    int vpos,hpos;
    int frame_count=0;
    integer frame_fd;//py
    integer row,col;///py
    logic [7:0] pixel_data;//py
    string frame_filename;//py
    forever begin
      @(vif.mon_cb);
      uo_sample=vif.mon_cb.uo_out;//vsync
      if(vsync_prev==1'b1&&uo_sample[3]===1'b0)begin
        hsync_count=0;
        frame_started=1;
        line_active=0;
        item=game_seq_item::type_id::create("item");
        item.ui_unused=vif.mon_cb.ui_in[7:5];
        item.game_rst=vif.mon_cb.ui_in[4];
        item.dpad=vif.mon_cb.ui_in[3:0];
        item.uio_in=vif.mon_cb.uio_in;
        item.ena=vif.mon_cb.ena;
        // item.uio_out=vif.mon_cb.uio_out;
        // item.uio_oe=vif.mon_cb.uio_oe;
        item.uio_out=8'h00;
        item.uio_oe=8'h00;
        item.vsync=0;
        item.hsync=0;
      end
      if(frame_started)begin
        item.uio_out|=vif.mon_cb.uio_out;//it should be 0,at the end of frame,or else fail
        item.uio_oe|=vif.mon_cb.uio_oe;
        if(hsync_prev==1'b1&&uo_sample[7]===1'b0)begin
          hsync_count++;
          vpos=hsync_count-VSYNC_TO_ACTIVE_LINES;
          line_active=(vpos>=0&&vpos<V_ACTIVE);
          hpos=-HSYNC_TO_ACTIVE_CLKS;
        end
        else hpos++;
        if(line_active && hpos>=0 && hpos<H_ACTIVE)begin
          item.frame[vpos][hpos]={uo_sample[0],uo_sample[4],uo_sample[1],uo_sample[5],uo_sample[2],uo_sample[6]};//rgb
          item.vsync|=uo_sample[3];//it should be 0,at the end of frame,or else fail
          item.hsync|=uo_sample[7];
          if(vpos==V_ACTIVE-1 && hpos==H_ACTIVE-1)begin
            item.red={uo_sample[0],uo_sample[4]};
            item.green={uo_sample[1],uo_sample[5]};
            item.blue={uo_sample[2],uo_sample[6]};
            // item.vsync=uo_sample[3];
            // item.hsync=uo_sample[7];
            frame_count++;
	    frame_filename=$sformatf("frame_%0d.bin",frame_count);//py
	    frame_fd=$fopen(frame_filename,"wb");//py   
 	    if(frame_fd==0)begin
		     `uvm_error("FRAME_SAVE",$sformatf("Unable to open %s",frame_filename))
	    end
            else begin
        	for(row=0;row<V_ACTIVE;row++)begin
	      		for(col=0;col<H_ACTIVE;col++)begin
              			pixel_data={2'b00,item.frame[row][col]};
             			 $fwrite(frame_fd,"%c",pixel_data);
	            	end
	    	end
	        $fclose(frame_fd);
	       `uvm_info("FRAME_SAVE",$sformatf("Saved %s (%0d bytes)",frame_filename,H_ACTIVE*V_ACTIVE),UVM_MEDIUM)
	      end
	
	     ap.write(item);
            `uvm_info(get_name(),$sformatf("captured frame %0d and sent to scoreboard",frame_count),UVM_MEDIUM)
            frame_started=0;
            line_active=0;
          end
        end
        if(hpos>=H_ACTIVE)
          line_active=0;
      end
      vsync_prev=uo_sample[3];
      hsync_prev=uo_sample[7];
    end
  endtask
endclass
