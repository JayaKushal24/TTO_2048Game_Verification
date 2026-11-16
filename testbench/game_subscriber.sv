class game_subscriber extends uvm_subscriber #(game_seq_item);
    `uvm_component_utils(game_subscriber)
    game_seq_item item;
    covergroup cg;

    endgroup
    function new(string name,uvm_component parent);
        super.new(name,parent);
        cg=new();
    endfunction
    function void write(game_seq_item t);
        item=t;
        cg.sample();
    endfunction
    function void report_phase(uvm_phase phase);
        `uvm_info("COV",$sformatf("coverage=%0.2f%%",cg.get_inst_coverage()),UVM_LOW)
    endfunction
endclass

