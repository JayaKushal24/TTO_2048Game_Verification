class game_env extends uvm_env;
	`uvm_component_utils(game_env)
	game_agent act_agent;
	game_agent pas_agent;
	game_rst_agent rst_agent;
	game_scoreboard sco;
	game_subscriber sub;
	function new(string name,uvm_component parent);
		super.new(name,parent);
	endfunction
	function void build_phase(uvm_phase phase);
		super.build_phase(phase);
		act_agent=game_agent::type_id::create("act_agent",this);
		pas_agent=game_agent::type_id::create("pas_agent",this);
		rst_agent=game_rst_agent::type_id::create("rst_agent",this);
		act_agent.is_active=UVM_ACTIVE;
		pas_agent.is_active=UVM_PASSIVE;
		rst_agent.is_active=UVM_ACTIVE;
		sco=game_scoreboard::type_id::create("sco",this);
		sub=game_subscriber::type_id::create("sub",this);
        `uvm_info(get_name(),"IN BUILD PHASE",UVM_MEDIUM)
	endfunction
	function void connect_phase(uvm_phase phase);
		super.connect_phase(phase);
		act_agent.mon.ap.connect(sco.act_imp);
		pas_agent.mon.ap.connect(sco.pas_imp);
		pas_agent.mon.ap.connect(sub.analysis_export);
      `uvm_info(get_name(),"IN CONNECT PHASE",UVM_MEDIUM)

	endfunction
endclass
