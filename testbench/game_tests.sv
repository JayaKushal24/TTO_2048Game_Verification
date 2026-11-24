class game_base_test extends uvm_test;
    `uvm_component_utils(game_base_test)
    game_env env;
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = game_env::type_id::create("env",this);
    endfunction
    function void end_of_elaboration_phase(uvm_phase phase);
        super.end_of_elaboration_phase(phase);
        uvm_top.print_topology();
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_base_seq seq = game_base_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
    task run_phase(uvm_phase phase);
//     task main_phase(uvm_phase phase);
        phase.raise_objection(this);
      phase.phase_done.set_drain_time(this,10000ns);
        run_stimulus(phase);
        phase.drop_objection(this);
    endtask
endclass

class game_hard_reset_test extends game_base_test;
    `uvm_component_utils(game_hard_reset_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_idle_seq seq=game_idle_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_sanity_test extends game_base_test;
    `uvm_component_utils(game_sanity_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_sanity_seq seq=game_sanity_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_no_soft_rst_test extends game_base_test;
    `uvm_component_utils(game_no_soft_rst_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_no_soft_reset_seq seq=game_no_soft_reset_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_debounce_test extends game_base_test;
    `uvm_component_utils(game_debounce_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_debounce_seq seq=game_debounce_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
endclass


class game_random_test extends game_base_test;
    `uvm_component_utils(game_random_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_random_normal_seq seq=game_random_normal_seq::type_id::create("seq");
        game_hard_reset_seq rst_seq=game_hard_reset_seq::type_id::create("rst_seq");
        seq.start(env.act_agent.seqr);
        rst_seq.start(env.act_agent.seqr);
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_priority_test  extends game_base_test;
    `uvm_component_utils(game_priority_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_priority_seq seq=game_priority_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_corner_pri_test extends game_base_test;
    `uvm_component_utils(game_corner_pri_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_corner_pri_seq seq=game_corner_pri_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_lost_test extends game_base_test;
    `uvm_component_utils(game_lost_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_lost_seq seq=game_lost_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
endclass

//backdoor tests
class game_all_merging_test extends game_base_test;
//to improve code coverage
    `uvm_component_utils(game_all_merging_test)
    bit [3:0] init_exp[4][4] = '{ '{1,2,3,4},'{8,9,10,1},'{7,6,5,4},'{1,1,2,3} };
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_all_merging_seq seq=game_all_merging_seq::type_id::create("seq");
//         game_hard_reset_seq rst_seq=game_hard_reset_seq::type_id::create("rst_seq");
//         #1;
//         rst_seq.start(env.act_agent.seqr);
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass


class game_win_test extends game_base_test;//fail
    `uvm_component_utils(game_win_test)
  bit [3:0] init_exp[4][4] = '{ '{1,2,3,4},'{0,10,10,0},'{1,2,0,0},'{0,0,0,3}};
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_win_seq seq=game_win_seq::type_id::create("seq");
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass


class game_dir_corner_test extends game_base_test;
    `uvm_component_utils(game_dir_corner_test)
    bit [3:0] init_exp[4][4] = '{ '{0,0,1,2},'{0,0,2,1},'{0,0,1,2},'{0,0,2,1} };
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_no_soft_reset_seq seq=game_no_soft_reset_seq::type_id::create("seq");
//         game_hard_reset_seq rst_seq=game_hard_reset_seq::type_id::create("rst_seq");
//         #1;
//         rst_seq.start(env.act_agent.seqr);
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_single_tile_merge_test extends game_base_test;
    `uvm_component_utils(game_single_tile_merge_test)
    bit [3:0] init_exp[4][4] = '{ '{2,2,2,2},'{3,0,0,0},'{1,0,0,0},'{2,2,1,1} };
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_single_tile_merge_seq seq=game_single_tile_merge_seq::type_id::create("seq");
//         game_hard_reset_seq rst_seq=game_hard_reset_seq::type_id::create("rst_seq");
//         #1;
//         rst_seq.start(env.act_agent.seqr);
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass


class game_win_corner1_test extends game_base_test;
    `uvm_component_utils(game_win_corner1_test)
    bit [3:0] init_exp[4][4] = '{ '{10,1,0,0},'{10,1,0,0},'{0,0,0,0},'{0,0,0,0} };
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_win_corner1_seq seq=game_win_corner1_seq::type_id::create("seq");
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_win_corner2_test extends game_base_test;
    `uvm_component_utils(game_win_corner2_test)
    bit [3:0] init_exp[4][4] = '{ '{10,10,0,0},'{1,1,1,1},'{0,0,0,0},'{0,0,0,0} };
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_win_corner2_seq seq=game_win_corner2_seq::type_id::create("seq");
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass


class game_win_corner3_test extends game_base_test;
    `uvm_component_utils(game_win_corner3_test)
    bit [3:0] init_exp[4][4] = '{ '{10,10,1,2},'{2,1,2,1},'{1,2,1,2},'{2,1,2,1}};
    //after win,cannot lose
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_win_corner3_seq seq=game_win_corner3_seq::type_id::create("seq");
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_win_corner4_test extends game_base_test;
    `uvm_component_utils(game_win_corner4_test)
    bit [3:0] init_exp[4][4] = '{ '{10,10,0,0},'{0,0,0,0},'{0,0,0,0},'{1,1,0,0} };
    //after win,cannot lose
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_win_corner4_seq seq=game_win_corner4_seq::type_id::create("seq");
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass

class game_lost_test_full_grid extends game_base_test;
    `uvm_component_utils(game_lost_test_full_grid)
    bit [3:0] init_exp[4][4] = '{ '{1,2,3,4},'{4,3,2,1},'{1,2,3,4},'{4,3,2,1} };
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    task poke_grid();
        for(int r=0;r<4;r++)
            for(int c=0;c<4;c++)
            //  $root.game_tb_top.dut.u_grid_core.grid[r][c] = init_exp[r][c];
                if(!uvm_hdl_deposit($sformatf("game_tb_top.dut.u_grid_core.grid[%0d][%0d]",r,c),init_exp[r][c]))
                    `uvm_fatal("BD",$sformatf("deposit failed r=%0d c=%0d",r,c))
    endtask
    task mod_grid();
        poke_grid();
        env.sco.load_model(init_exp);
    endtask
    virtual task run_stimulus(uvm_phase phase);
        game_lost_test_full_seq seq=game_lost_test_full_seq::type_id::create("seq");
        #500ns;
        mod_grid();
        #5ns;
        seq.start(env.act_agent.seqr);
    endtask
endclass


class game_mid_reset_test extends game_base_test;
    `uvm_component_utils(game_mid_reset_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_mid_reset_seq seq=game_mid_reset_seq::type_id::create("seq");
        seq.start(env.act_agent.seqr);
    endtask
endclass