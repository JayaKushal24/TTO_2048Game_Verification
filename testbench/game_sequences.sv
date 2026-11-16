class game_base_seq extends uvm_sequence#(game_seq_item);
    `uvm_object_utils(game_base_seq)
    localparam bit[3:0]UP=4'b0001;
    localparam bit[3:0]DOWN=4'b0010;
    localparam bit[3:0]LEFT=4'b0100;
    localparam bit[3:0]RIGHT=4'b1000;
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
    task move(bit[3:0]dp,int hold=3,int gap=3);
        press(dp,hold);
        idle(gap);
    endtask
    task body();
    //will be overridden by child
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
            move(RIGHT);
            move(DOWN);
            move(LEFT);
            move(UP);
        end
        idle(3);
    endtask
endclass

class game_dpad_walk_seq extends uvm_sequence #(game_seq_item);
    `uvm_object_utils(game_dpad_walk_seq)
    function new(string name="game_dpad_walk_seq");
        super.new(name);
    endfunction
    task body();
        for (int i=0;i<16;i++) begin
            req=game_seq_item::type_id::create("req");
            start_item(req);
            if (!req.randomize() with {dpad==local::i[3:0];game_rst==1'b0;ui_unused==3'b000;})
                `uvm_fatal("SEQ","randomize failed")
            finish_item(req);
        end
    endtask
endclass
