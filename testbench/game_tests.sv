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
        phase.raise_objection(this);
        phase.phase_done.set_drain_time(this,1986ns);
        run_stimulus(phase);
        phase.drop_objection(this);
    endtask
endclass


class game_dpad_walk_test extends game_base_test;
    `uvm_component_utils(game_dpad_walk_test)
    function new(string name,uvm_component parent);
        super.new(name,parent);
    endfunction
    virtual task run_stimulus(uvm_phase phase);
        game_dpad_walk_seq seq = game_dpad_walk_seq::type_id::create("seq");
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
