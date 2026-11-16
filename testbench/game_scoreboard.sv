`uvm_analysis_imp_decl(_act)
`uvm_analysis_imp_decl(_pas)
class game_scoreboard extends uvm_scoreboard;
`uvm_component_utils(game_scoreboard)
uvm_analysis_imp_act #(game_seq_item, game_scoreboard)act_imp;
uvm_analysis_imp_pas #(game_seq_item, game_scoreboard)pas_imp;
function new(string name, uvm_component parent);
    super.new(name,parent);
endfunction
function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    act_imp=new("act_imp",this);
    pas_imp=new("pas_imp",this);
endfunction
function void write_act(game_seq_item t);

endfunction
function void write_pas(game_seq_item t);

endfunction
endclass
