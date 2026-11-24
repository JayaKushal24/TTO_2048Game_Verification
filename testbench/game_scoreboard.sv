`uvm_analysis_imp_decl(_act)
`uvm_analysis_imp_decl(_pas)
class game_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(game_scoreboard)
    uvm_analysis_imp_act #(game_seq_item, game_scoreboard)act_imp;
    uvm_analysis_imp_pas #(game_seq_item, game_scoreboard)pas_imp;
//local variables
    bit [3:0]grid[4][4];
    bit [3:0]moved_grid[4][4];//using this matrix to just move and merge the tiles and then again store in grid
    bit [3:0]dut_replicated_grid[4][4];
    bit [3:0]dir_failed;
    bit game_won,game_lost;
    int lfsr_clks;
    bit prev_valid,once;
    bit[6:0] lfsr;
    bit soft_rst_set;
    bit more_tiles_gen;//used to keep track whether a new tile will pop up or not
  	bit prev_soft_rst;

//debounce related varibales
    int deb_button;
    bit deb_pressed,deb_count;

//frame related(monitor logic)
    bit frame_started,line_active;
    logic [5:0]frame[480][640];
    logic vsync_prev,hsync_prev;
    int vpos,hpos,frame_num;

//queues
    // mon_sample_t act_q[$];
    // mon_sample_t pas_q[$];
//error counts
    int border_err_count,pixel_error;

    function new(string name, uvm_component parent);
        super.new(name,parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        act_imp=new("act_imp",this);
        pas_imp=new("pas_imp",this);
        if(PRINT_ALL_FRAMES)void'($system({"mkdir -p frames"}));//frames is the dir name
    endfunction

//to load the scoreboard model with a specific grid..to chnage the model state from test
    function void load_model(bit[3:0]g[4][4]);
        grid=g;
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
        lfsr=7'b0000_001;
        deb_button=-1;
        deb_pressed=0;
        deb_count=0;
        more_tiles_gen=0;
        soft_rst_set=0;
        pixel_error=0;
      prev_soft_rst=0;
    endfunction

    function int check_priority(game_seq_item t);
        if(t.game_rst) return 4;
        if(t.dpad[3]) return 3;
        if(t.dpad[2]) return 2;
        if(t.dpad[1]) return 1;
        if(t.dpad[0]) return 0;
        return -1;//no inputs
    endfunction

    function int debounce_step(game_seq_item t);
        int btn;
        bit level;
        debounce_step=-1;
        btn=check_priority(t);
        `uvm_info("SCO_VALID_MOVE",$sformatf("current input is %d..not valid yet",btn),UVM_LOW)
        if(deb_button<0)begin
            if(btn>=0)deb_button=btn;//storing initial button pressed..to check for the second tick
        end
        else begin
            level=(deb_button==SOFT_RST)?t.game_rst:t.dpad[deb_button];
            if(!deb_pressed)begin//second input decides the button pressed..if it is same as the first input,then it is a valid press
                if(level)begin
                    deb_pressed=1;
                    deb_count=0;
                    debounce_step=deb_button;
                end
                else deb_button=btn;
            end
            // else if(level)deb_count=0;//old value still held..it not supposed to consider the same old value again
            else if(btn>=0)deb_count=0;//old value still held..it not supposed to consider the same old value again
            else if(!deb_count)deb_count=1;//first released flag
            else begin//second released flag
                deb_pressed=0;
                deb_count=0;
                deb_button=-1;
            end
        end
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

//lfsr generation and random value generation
    function int lfsr_generation();
        lfsr={lfsr[5:0],lfsr[6]^lfsr[1]};
        return lfsr;
    endfunction

    function bit lfsr_rand_val();
        return  lfsr[6]&lfsr[3]&lfsr[0];
    endfunction

    function bit[3:0] lfsr_rand_pos();
        return  {lfsr[5],lfsr[4],lfsr[2],lfsr[1]};//need to chk this order..not mentioned in spec
    endfunction
    
    function void write_act(game_seq_item t);
        // act_q.push_back(pack_item(t));
        // compare_mon();
        if(t.rst_n!==1'b1)begin
            reset_model();
            `uvm_info("SCO_RESET",$sformatf("GOT RESET AT T=%t",$time),UVM_LOW)
            return;
        end
        lfsr_clks++;
        if(prev_valid&&vsync_prev===1'b1&&t.vsync===1'b0)begin//vsync fall..new frame starts
            vpos=-VSYNC_TO_ACTIVE_LINES;
            frame_started=1;
            line_active=0;
            debounced_and_moved(t);//once a frame is over,now comparing whether its correct or not
            //here need to figure out how to verify the free running lfsr
            once=1;
        end
        if(frame_started)begin
            if(hsync_prev===1'b1&&t.hsync===1'b0)begin//hsync fall..new line starts
                vpos++;
                line_active=(vpos>=0&&vpos<V_ACTIVE);
                hpos=-HSYNC_TO_ACTIVE_CLKS;
            end
            else hpos++;
            if(line_active&&hpos>=0&&hpos<H_ACTIVE)begin
                check_outside_grid(t);//only in active display region this is checked..this is compared pixel by pixel
                frame[vpos][hpos]={t.red,t.green,t.blue};
                if(vpos==V_ACTIVE-1&&hpos==H_ACTIVE-1)begin
                    frame_started=0;
                    line_active=0;
                    frame_num++;
                    if(PRINT_ALL_FRAMES)dump_frame();
                    check_frames();
                end
            end
        end
        vsync_prev=t.vsync;
        hsync_prev=t.hsync;
        prev_valid=1;
    endfunction

    function void write_pas(game_seq_item t);
        // pas_q.push_back(pack_item(t));
        // compare_mon();
    endfunction

    function bit [5:0]exp_border();
        return game_won ? COLOR_GREEN:(game_lost ? COLOR_RED:COLOR_BLACK);
    endfunction

    function void check_outside_grid(game_seq_item t);
        bit [5:0]px={t.red,t.green,t.blue};//each pixel is 6 bits
        bit outside_board=!(hpos>=BOARD_X && hpos< BOARD_X+BOARD_SIZE && vpos>=BOARD_Y && vpos<BOARD_Y+BOARD_SIZE);
        if (outside_board && px!==exp_border()) begin
            border_err_count++;
            `uvm_error("SCO_BORDER",$sformatf("frame %0d (x=%0d,y=%0d): border=%b exp=%b (won=%0b lost=%0b)",frame_num+1,hpos,vpos,px,exp_border(),game_won,game_lost))
        end
        if(outside_board && once)begin
          `uvm_info("SCO_GAME_STATUS",$sformatf("frame %0d (won=%0b lost=%0b)",frame_num+1,game_won,game_lost),UVM_LOW)
            once=0;
        end

    endfunction

    function void debounced_and_moved(game_seq_item t);//working..need to intergrate it
        bit moved;
        int final_step;
        final_step=debounce_step(t);
        `uvm_info("SCO_VALID_MOVE",$sformatf("valid input is %d..applying this move to sco's grid",final_step),UVM_LOW)
        moved_grid=grid;
        soft_rst_set=0;
        more_tiles_gen=0;
        if(final_step==SOFT_RST)begin
            game_won=0;
            dir_failed=0;
            soft_rst_set=1;
            game_lost=0;//..
          	prev_soft_rst=1;
            foreach(moved_grid[r,c])
                moved_grid[r][c]=0;
        end
        else if(final_step>=0&&!game_won&&!game_lost)begin//moves are blocked after a win or a loss
            moved=moving_and_merging(final_step);
            if(moved)begin 
                dir_failed=0;
                more_tiles_gen=!game_won;
            end
            else dir_failed[final_step]=1;
        end
    //   if(prev_soft_rst)
        game_lost=(dir_failed==4'hF);
    endfunction


    function bit [5:0]cell_pixel_scaling(int value, int cx, int cy);
        bit glyph_on;
        glyph_on = 0;
        if(value == 0)begin
            if(( cx == WHITE_LO || cx == WHITE_LO + 1) && ( cy == WHITE_LO || cy == WHITE_LO + 1 ))//2x2 white centre in an empty cell
                return COLOR_WHITE;
            return TILE_COLOR[0];//grey
        end
        if(value <= 6)begin//2 to 64: 2x2 scaling
            if(cx >= 16 && cx < 48 && cy >= 16 && cy < 48)//2x2 scaling, 32x32 block centred in the cell..other region is bg color
                glyph_on = GLYPH[value][(cy - 16)/2][15 - (cx - 16)/2];
        end
        else if(value <= 10)begin//128 to 1024: 4x width, 2x height
            if(cy >= 16 && cy < 48)
                glyph_on = GLYPH[value][(cy - 16)/2][15 - cx/4];
        end
        else begin//2048: 4x width, 2x height, shifted left by 2 pixels
            if(cy >= 16 && cy < 48 && cx < 62)
                glyph_on = GLYPH[value][(cy - 16)/2][15 - (cx + 2)/4];
        end
        return glyph_on ? COLOR_BLACK : TILE_COLOR[value];
    endfunction

    function bit [5:0]expected_pixel(int x,int y);//will integrate in check_frames func
        if(x>=BOARD_X && x<BOARD_X+BOARD_SIZE && y>=BOARD_Y && y<BOARD_Y+BOARD_SIZE)//active display region
            return cell_pixel_scaling(grid[(y-BOARD_Y)/CELL_SIZE][(x-BOARD_X)/CELL_SIZE],(x-BOARD_X)%CELL_SIZE,(y-BOARD_Y)%CELL_SIZE);
        return exp_border();
    endfunction

    
    function bit moving_and_merging(int move_direction);//working..need to intergrate it
        int arr[4];
        int arr2[$];
        int ptr1=0;
        foreach(moved_grid[i,j])
            moved_grid[i][j]=0;

        for(int i=0;i<4;i++)begin
            arr2.delete();
           for(int j=0;j<4;j++)begin
                // arr2.delete();
                case(move_direction)
                    UP:arr[j]=grid[j][i];
                    DOWN:arr[j]=grid[3-j][i];
                    LEFT:arr[j]=grid[i][j];
                    RIGHT:arr[j]=grid[i][3-j];
                endcase
                if(arr[j]!=0)begin
                    arr2.push_back(arr[j]);
                end
            end
            ptr1=0;
            while(arr2.size()>ptr1+1)begin//merging the same values
                if(arr2[ptr1]==arr2[ptr1+1])begin
                    arr2[ptr1]+=1;
                    arr2.delete(ptr1+1);
                    if(arr2[ptr1]==11)game_won=1;
                    ptr1++;
                end
                else begin
                    ptr1++;
                end
            end
            for(int j=0;j<4;j++)begin
                case(move_direction)
                    UP:moved_grid[j][i]=(j<arr2.size())?arr2[j]:0;
                    DOWN:moved_grid[3-j][i]=(j<arr2.size())?arr2[j]:0;
                    LEFT:moved_grid[i][j]=(j<arr2.size())?arr2[j]:0;
                    RIGHT:moved_grid[i][3-j]=(j<arr2.size())?arr2[j]:0;
                endcase
            end
        end 
        if(moved_grid!=grid)begin
            grid=moved_grid;
            return 1;
        end
        return 0;
    endfunction

    function int color_to_value(logic [5:0]c);
        for(int i=0;i<12;i++)
            if(c===TILE_COLOR[i])
                return i;
        return 12;
    endfunction

//need to compare board 256x256 pixels of expected frame(after fully generated) with dut frame 
    function void check_frames();
        //building the dut grid from the frame
        int diff_tiles;
        bit wrong_tile;
        bit[5:0]exp_pixel_clr;
        foreach(dut_replicated_grid[i,j])begin
            dut_replicated_grid[i][j]=color_to_value(frame[BOARD_Y+i*CELL_SIZE+1][BOARD_X+j*CELL_SIZE+1]);///....................
            if(dut_replicated_grid[i][j]>11)begin//color doesnt exist
                `uvm_error("SCO_BOARD",$sformatf("frame no:%d illegal color at pixel(%d,%d)",frame_num,i,j))
                dut_replicated_grid[i][j]=0;
            end
        end
        //after soft reset only one tile should be there in entire frame
        diff_tiles=0;
        wrong_tile=0;
        if(soft_rst_set)begin
            foreach(dut_replicated_grid[i,j])begin
                if(dut_replicated_grid[i][j]!=0)begin
                    diff_tiles++;
                    if(dut_replicated_grid[i][j]>2) wrong_tile=1;
                end
            end
            if(diff_tiles!=1||wrong_tile)
                `uvm_error("SCO_BOARD",$sformatf("frame:%d,after soft reset, there are %d tiles(shd be only 1)",frame_num,diff_tiles));
        end
        else begin
            foreach(moved_grid[i,j])begin
                    if(moved_grid[i][j]!=dut_replicated_grid[i][j])begin
                        diff_tiles++;
                        //pass cond:moved_gris tile is 0 and dut grid is 0,1,2 then pass..all other consitions fail
                        if(moved_grid[i][j]!=0||dut_replicated_grid[i][j]>2)
                            wrong_tile=1;
                    end
            end
            if(more_tiles_gen)begin
                if(diff_tiles!=1|| wrong_tile)//if game not won and valid move is made then a new tile must pop ip.here,im checking if diff_tiles is 1 means one tile popped up..if it doesnt then error
                    `uvm_error("SCO_BOARD",$sformatf("frame:%d,grid mismatched.",frame_num));
            end
            else if(diff_tiles!=0)//no new tile expected
                `uvm_error("SCO_BOARD",$sformatf("frame:%0d board differs from model, %0d cells",frame_num,diff_tiles))
        end
        grid=dut_replicated_grid;
        //comparing pixel wise inside the board now
        pixel_error=0;
        for(int x=BOARD_X;x<BOARD_X+BOARD_SIZE;x++)begin
            for(int y=BOARD_Y;y<BOARD_Y+BOARD_SIZE;y++)begin
                exp_pixel_clr=expected_pixel(x,y);//...................
                if(exp_pixel_clr!==frame[y][x])begin
		    `uvm_error("SCO_BOARD",$sformatf("frame:%d,color mismatch at pixel(%d,%d) color expected:%b got:%b",frame_num,x,y,exp_pixel_clr,frame[y][x]))
                    pixel_error++;
                end
		else
		    `uvm_info("SCO_BOARD",$sformatf("frame:%d,color match at pixel(%d,%d) color expected:%b got:%b",frame_num,x,y,exp_pixel_clr,frame[y][x]),UVM_MEDIUM)
            end
        end     
        if(pixel_error>1) 
            `uvm_error("SCO_BOARD",$sformatf("frame:%d,within board..pixel mismatches:%d",frame_num,pixel_error))
        else
	    `uvm_info("SCO_BOARD",$sformatf("Frame:%0d,within board..pixels exact match",frame_num),UVM_LOW)
	//both grids
        `uvm_info("SCO_BOARD",$sformatf("Frame:%0d\ndut's gris: %p\nsco's grid:%p",frame_num,dut_replicated_grid,moved_grid),UVM_LOW)
    endfunction

    // function void compare_mon();
    // endfunction

endclass


