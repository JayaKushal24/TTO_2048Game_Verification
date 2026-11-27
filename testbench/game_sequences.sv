class game_base_seq extends uvm_sequence#(game_seq_item);
    `uvm_object_utils(game_base_seq)
//    UP       DOWN      LEFT      RIGHT
//    4'b0001  4'b0010   4'b0100   4'b1000 
    function new(string name="game_base_seq");
        super.new(name);
    endfunction
    task drive(bit[3:0]dp,bit rs,int n);
	        req=game_seq_item::type_id::create("req");
        repeat(n)begin
//             req=game_seq_item::type_id::create("req");
            start_item(req);
            if(!req.randomize()with{dpad==dp;game_rst==rs;})
                `uvm_fatal("SEQ","randomize failed")
            finish_item(req);
        end
    endtask
    task idle(int n);
        drive(4'b0000,1'b0,n);
    endtask
    task press(bit[3:0]dp,int n=3);
        drive(dp,1'b0,n);      
    endtask
    task soft_reset(int n=3);
        drive(4'b0000,1'b1,n);
    endtask
    task move(bit[3:0]dp,int hold=2,int gap=2);
        press(dp,hold);
        idle(gap);
    endtask
    task hard_reset(int hold=5);
        game_seq_item rst_req=game_seq_item::type_id::create("rst_req");
        start_item(rst_req);
        if(!rst_req.randomize()with{dpad==4'b0000;game_rst==1'b0;ena==1'b1;})
            `uvm_fatal("SEQ","randomize failed")
        rst_req.rst_n=1'b0;
        finish_item(rst_req);
    endtask
    task state_reset(game_fsm_state_e st,int hold=5);
        game_seq_item rst_req=game_seq_item::type_id::create("rst_req");
        start_item(rst_req);
        if(!rst_req.randomize())
            `uvm_fatal("SEQ","randomize failed")
        rst_req.fsm_rst=1;
        rst_req.t_state=st;
        finish_item(rst_req);
    endtask
    task body();
    //will be overridden by child
    endtask
endclass

class game_idle_seq extends game_base_seq;
    `uvm_object_utils(game_idle_seq)
    function new(string name="game_idle_seq");
        super.new(name);
    endfunction
    task body();
        idle(3);//rst from tb_top..not doing anything here
    endtask
endclass

class game_sanity_seq extends game_base_seq;
    `uvm_object_utils(game_sanity_seq)
    function new(string name="game_sanity_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        soft_reset();
        idle(3);
        repeat(1)begin
            move(4'b1000);//RIGHT
            move(4'b0100);//LEFT
            move(4'b0010);//DOWN
            move(4'b0001);//UP
        end
        idle(3);
    endtask
endclass


class game_debounce_seq extends game_base_seq;
    `uvm_object_utils(game_debounce_seq)
    function new(string name="game_debounce_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        soft_reset();
        idle(2);
        press(4'b1000,3);//RIGHT
        hard_reset();//to get coverage..s2 to s0
        idle(3);
        soft_reset();
        idle(2);
        press(4'b1000,1);//RIGHT
        idle(3);//IDLE
        press(4'b1000,1);//RIGHT
        idle(1);//IDLE
        press(4'b0100,1);//LEFT
        press(4'b0010,1);//DOWN
        press(4'b0001,1);//UP
        press(4'b1000,1);//RIGHT
        // idle(3);//IDLE
        press(4'b1000,1);//RIGHT
        press(4'b1000,1);//RIGHT
        idle(1);//IDLE
        press(4'b1000,1);//RIGHT
        idle(3);
    endtask
endclass

class game_no_soft_reset_seq extends game_base_seq;
    `uvm_object_utils(game_no_soft_reset_seq)
    function new(string name="game_no_soft_reset_seq");
        super.new(name);
    endfunction
    task body();
      idle(1);
        move(4'b0001);//UP
        move(4'b1000);//RIGHT
        move(4'b0100);//LEFT
        move(4'b0010);//DOWN
        idle(3);
    endtask
endclass


//game_win_test
class game_win_seq extends game_base_seq;
    `uvm_object_utils(game_win_seq)
    function new(string name="game_win_seq");
        super.new(name);
    endfunction
    task body();
      idle(1);
        move(4'b0001);//UP
        move(4'b1000);//RIGHT
        move(4'b0100);//LEFT
        move(4'b0010);//DOWN
        idle(3);
        soft_reset();
        idle(2);
    endtask
endclass


class game_lost_seq extends game_base_seq;
    `uvm_object_utils(game_lost_seq)
    function new(string name="game_lost_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        soft_reset();
        idle(3);
    	repeat(34)begin//need to increase this
   	        move(4'b1000);//RIGHT
            move(4'b0100);//LEFT
            move(4'b0010);//DOWN
            move(4'b0001);//UP
	    end//frame 474 (won=0 lost=1)
        idle(3);
        soft_reset();
        idle(2);
    endtask//output for 15 got frame 310:dut's gris: '{'{1, 5, 1, 1}, '{5, 3, 2, 3}, '{3, 4, 4, 2}, '{2, 1, 1, 1}}
endclass

class game_random_normal_seq extends game_base_seq;
    `uvm_object_utils(game_random_normal_seq)
    function new(string name="game_random_normal_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        soft_reset();
        idle(2);
      	repeat(20)begin
            repeat(2)begin//2 times for valid
                req=game_seq_item::type_id::create("req");
                start_item(req);
                if(!req.randomize()with{
                    dpad inside{4'b1000,4'b0100,4'b0010,4'b0001};
                    game_rst dist{0:=95,1:=5};
                    })
                    `uvm_fatal("SEQ","randomize failed")
                finish_item(req);
            end
            idle(2);
	    end
        idle(3);
    endtask
endclass

class game_priority_seq extends game_base_seq;
    `uvm_object_utils(game_priority_seq)
    function new(string name="game_priority_seq");
        super.new(name);
    endfunction
    task body();
	idle(2);
	soft_reset();
	idle(3);
        for(int c=0;c<32;c++)begin
            drive(c[3:0],c[4],3);
            idle(2);
        end
        idle(3);
    endtask
endclass

class game_corner_pri_seq extends game_base_seq;
    `uvm_object_utils(game_corner_pri_seq)
    function new(string name="game_corner_pri_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
	    soft_reset();
        idle(2);
        press(4'b0001);//UP
        press(4'b0001);//UP
        press(4'b1001);//RIGHT+UP
        press(4'b1001);//RIGHT+UP
        press(4'b1000);//RIGHT
        press(4'b1000);//RIGHT
        press(4'b1000);//RIGHT
        press(4'b1000);//RIGHT
        idle(3);
    endtask
endclass

class game_hard_reset_seq extends game_base_seq;
    `uvm_object_utils(game_hard_reset_seq)
    function new(string name="game_hard_reset_seq");
        super.new(name);
    endfunction
    task body();
        hard_reset();
    endtask
endclass


//for backkdoor tests...game_no_soft_reset_seq

//game_all_merging_test
class game_all_merging_seq extends game_base_seq;
    `uvm_object_utils(game_all_merging_seq)
    function new(string name="game_all_merging_seq");
        super.new(name);
    endfunction
    task body();
      idle(1);
        move(4'b1000);//RIGHT
        move(4'b1000);//RIGHT
        move(4'b1000);//RIGHT
        move(4'b0001);//UP
        move(4'b0100);//LEFT
        move(4'b0100);//LEFT
        move(4'b0100);//LEFT
        move(4'b0001);//UP
        move(4'b1000);//RIGHT
        move(4'b1000);//RIGHT
        move(4'b1000);//RIGHT
        move(4'b0001);//UP
        idle(3);
    endtask
endclass


//game_single_tile_merge_test
class game_single_tile_merge_seq extends game_base_seq;
    `uvm_object_utils(game_single_tile_merge_seq)
    function new(string name="game_single_tile_merge_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        move(4'b0100);//LEFT
        idle(3);
    endtask
endclass

//game_win_corner1_test
class game_win_corner1_seq extends game_base_seq;
    `uvm_object_utils(game_win_corner1_seq)
    function new(string name="game_win_corner1_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        move(4'b0010);//DOWN
        move(4'b1000);//RIGHT
        move(4'b0001);//UP
        move(4'b0100);//LEFT
        idle(2);
    endtask
endclass

//game_win_corner2_test
class game_win_corner2_seq extends game_base_seq;
    `uvm_object_utils(game_win_corner2_seq)
    function new(string name="game_win_corner2_seq");
        super.new(name);
    endfunction
    task body();
    bit a;
        idle(2);
        a=$urandom_range(0,1);
        // if(a)move(4'b0100);//LEFT
        // else move(4'b0010);//DOWN
        // if(a)move(4'b1000);//RIGHT
        // else move(4'b0001);//UP

        // if(a)move(4'b0100);//LEFT
        // else move(4'b1000);//RIGHT

        if(a)move(4'b1000);//RIGHT
        else move(4'b0100);//LEFT
        // if(a)move(4'b0010);//DOWN
        // else move(4'b0001);//UP
        idle(2);
    endtask
endclass

//game_win_corner3_test
class game_win_corner3_seq extends game_base_seq;
    `uvm_object_utils(game_win_corner3_seq)
    function new(string name="game_win_corner3_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        move(4'b0001);//UP
        move(4'b0010);//DOWN
        move(4'b0100);//LEFT
        move(4'b1000);//RIGHT
        move(4'b0100);//LEFT
        idle(3);
    endtask
endclass

// game_win_corner4_test
class game_win_corner4_seq extends game_base_seq;
    `uvm_object_utils(game_win_corner4_seq)
    function new(string name="game_win_corner4_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        move(4'b1000);//RIGHT
        move(4'b0001);//UP
        move(4'b0010);//DOWN
        move(4'b0100);//LEFT
        idle(3);
    endtask
endclass

//game_lost_test_full_grid
class game_lost_test_full_seq extends game_base_seq;
    `uvm_object_utils(game_lost_test_full_seq)
    function new(string name="game_lost_test_full_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        move(4'b0001);//UP
        move(4'b0010);//DOWN
        move(4'b0100);//LEFT
        move(4'b1000);//RIGHT..here game lost
        move(4'b0001);//UP
        move(4'b0010);//DOWN
        move(4'b0100);//LEFT
        move(4'b1000);//RIGHT
        idle(2);
        soft_reset();
        idle(2);
        move(4'b1000);//RIGHT
        idle(3);
    endtask
endclass


//normal game..hard reset in the middle..soft reset..normal again
class game_mid_reset_seq extends game_base_seq;
    `uvm_object_utils(game_mid_reset_seq)
    bit do_soft=1;
    function new(string name="game_mid_reset_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        soft_reset();
        idle(3);
        move(4'b1000);//RIGHT
        move(4'b0100);//LEFT
        move(4'b0010);//DOWN
        hard_reset();
        idle(2);
        if(do_soft)begin
            soft_reset();
            idle(3);
        end
        move(4'b0001);//UP
        move(4'b1000);//RIGHT
        move(4'b0100);//LEFT
        move(4'b0010);//DOWN
        idle(3);
    endtask
endclass

class game_fsm_rst_seq extends game_base_seq;
    `uvm_object_utils(game_fsm_rst_seq)
    game_fsm_state_e t_state;
    function new(string name="game_fsm_rst_seq");
        super.new(name);
    endfunction
    task body();
        state_reset(t_state);
        idle(2);
        soft_reset();
        idle(2);
        move(4'b0100,2);
        move(4'b1000,2);
        move(4'b0100,2);
        move(4'b1000,2);
        move(4'b0100,2);
        move(4'b1000,2);
        idle(3);
    endtask
endclass