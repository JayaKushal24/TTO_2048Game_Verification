`uvm_analysis_imp_decl(_act)
`uvm_analysis_imp_decl(_pas)
class game_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(game_scoreboard)
    uvm_analysis_imp_act #(game_seq_item, game_scoreboard)act_imp;
    uvm_analysis_imp_pas #(game_seq_item, game_scoreboard)pas_imp;

//colours
    localparam bit [5:0]COLOR_BLACK=6'b000000;
    localparam bit [5:0]COLOR_WHITE=6'b111111;
    localparam bit [5:0]COLOR_GREEN=6'b001001;
    localparam bit [5:0]COLOR_RED=6'b110000;
    localparam int H_ACTIVE=640;
    localparam int V_ACTIVE=480;
    localparam int BOARD_SIZE=256;
    localparam bit PRINT_ALL_FRAMES=1;
    localparam int HSYNC_TO_ACTIVE_CLKS=143;
    localparam int VSYNC_TO_ACTIVE_LINES=35;
//local variables
    int grid[4][4];
    int moved_grid[4][4];
    bit [3:0]dir_failed;
    bit game_won,game_lost;
    int lfsr_clks;
    bit prev_valid;
    bit [5:0]border_color;

//frame related(monitor logic)
    bit frame_started,line_active;
    logic [5:0]frame[480][640];
    logic vsync_prev,hsync_prev;
    int vpos,hpos,frame_num;

//queues
    mon_sample_t act_q[$];
    mon_sample_t pas_q[$];
//error counts
    int mon_diff_count,border_err_count;
    bit mon_diff_reported;

    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        act_imp=new("act_imp",this);
        pas_imp=new("pas_imp",this);
        if(PRINT_ALL_FRAMES)void'($system({"mkdir -p frames"}));//frames is the dir name
    endfunction

    function void reset_model();
        grid='{'{0,0,0,0},'{0,0,0,0},'{0,0,0,0},'{0,0,0,0}};
        moved_grid='{'{0,0,0,0},'{0,0,0,0},'{0,0,0,0},'{0,0,0,0}};
        dir_failed=0;
        game_won=0;
        game_lost=0;
        lfsr_clks=0;
        prev_valid=0;
        frame_started=0;
        line_active=0;
        border_color=COLOR_BLACK;
    endfunction

    function mon_sample_t pack_item(game_seq_item t);//creating seq_item type everytime,it is taking more time, so packing it into a struct and pushing it into queue
        return '{t.rst_n,t.ena,t.game_rst,t.ui_unused,t.dpad,t.uio_in,t.uio_out,t.uio_oe,t.red,t.green,t.blue,t.vsync,t.hsync};
    endfunction

    function void dump_frame();
        int fd;
        fd = $fopen($sformatf("frames/frame_%0d.bin", frame_num), "wb");
        if(fd == 0)begin
            `uvm_warning("SB", "cannot open frame dump file")
            return;
        end
        for(int y = 0; y < V_ACTIVE; y++)begin
            for(int x = 0; x < H_ACTIVE; x++)
                $fwrite(fd, "%c", {2'b00, frame[y][x]});
        end
        $fclose(fd);
    endfunction

    function void write_act(game_seq_item t);
        act_q.push_back(pack_item(t));
        compare_mon();
        if(t.rst_n!==1'b1)begin
            reset_model();
            return;
        end
        lfsr_clks++;
        if(prev_valid&&vsync_prev===1'b1&&t.vsync===1'b0)begin//vsync fall..new frame starts
            vpos=-VSYNC_TO_ACTIVE_LINES;
            frame_started=1;
            line_active=0;
        end
        if(frame_started)begin
            if(hsync_prev===1'b1&&t.hsync===1'b0)begin//hsync fall..new line starts
                vpos++;
                line_active=(vpos>=0&&vpos<V_ACTIVE);
                hpos=-HSYNC_TO_ACTIVE_CLKS;
            end
            else hpos++;
            if(line_active&&hpos>=0&&hpos<H_ACTIVE)begin
                frame[vpos][hpos]={t.red,t.green,t.blue};
                if(vpos==V_ACTIVE-1&&hpos==H_ACTIVE-1)begin
                    frame_started=0;
                    line_active=0;
                    frame_num++;
                    if(PRINT_ALL_FRAMES)dump_frame();
                end
            end
        end
        vsync_prev=t.vsync;
        hsync_prev=t.hsync;
        prev_valid=1;
    endfunction

    function void write_pas(game_seq_item t);
        pas_q.push_back(pack_item(t));
        compare_mon();
    endfunction

    function bit [5:0]exp_border();
        return game_won ? COLOR_GREEN:(game_lost ? COLOR_RED:COLOR_BLACK);
    endfunction

    function void compare_mon();

    endfunction
endclass

