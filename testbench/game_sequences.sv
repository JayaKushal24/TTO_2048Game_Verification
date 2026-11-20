class game_base_seq extends uvm_sequence#(game_seq_item);
    `uvm_object_utils(game_base_seq)
//    UP       DOWN      LEFT      RIGHT..set the localparams in globals
//    4'b0001  4'b0010   4'b0100   4'b1000 
    function new(string name="game_base_seq");
        super.new(name);
    endfunction
    task drive(bit[3:0]dp,bit rs,int n);
        repeat(n)begin
            req=game_seq_item::type_id::create("req");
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
    task move(bit[3:0]dp,int hold=3,int gap=2);
        press(dp,hold);
        idle(gap);
    endtask
    task body();
    //will be overridden by child
    endtask
endclass

class game_hard_rst_seq extends game_base_seq;
    `uvm_object_utils(game_hard_rst_seq)
    function new(string name="game_hard_rst_seq");
        super.new(name);
    endfunction
    task body();
        idle(3);//rst from tb_top..not doing anything here
    endtask
endclass

class game_random_seq extends game_base_seq;
    `uvm_object_utils(game_random_seq)
    function new(string name="game_sanity_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        soft_reset();
        idle(3);
    	repeat(25)begin//need to increase this
   	    move(4'b1000);//RIGHT
            move(4'b0100);//LEFT
            move(4'b0010);//DOWN
            move(4'b0001);//UP
	end
        idle(3);
    endtask//output for 15 got frame 310:dut's gris: '{'{1, 5, 1, 1}, '{5, 3, 2, 3}, '{3, 4, 4, 2}, '{2, 1, 1, 1}}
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

class game_no_soft_reset_seq extends game_base_seq;
    `uvm_object_utils(game_no_soft_reset_seq)
    function new(string name="game_no_soft_reset_seq");
        super.new(name);
    endfunction
    task body();
        idle(2);
        move(4'b1000);//RIGHT
        move(4'b0100);//LEFT
        move(4'b0010);//DOWN
        move(4'b0001);//UP
        idle(3);
    endtask
endclass
