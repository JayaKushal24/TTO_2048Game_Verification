class game_subscriber extends uvm_subscriber #(game_seq_item);
    `uvm_component_utils(game_subscriber)
    game_seq_item item;

    bit prev_rst_n,prev_ena,prev_game_rst;
    bit [3:0]prev_dpad;
    bit [2:0]prev_ui_unused;
    bit [7:0]prev_uio_in;

    covergroup cg_in;
        cp_dpad: coverpoint item.dpad{
            bins idle={4'b0000};
            bins single[]={4'b0001,4'b0010,4'b0100,4'b1000};
            bins simultaneous[]={4'b0011,4'b0101,4'b0110,4'b0111,4'b1001,4'b1010,4'b1011,4'b1100,4'b1101,4'b1110,4'b1111};
        }
        cp_game_rst: coverpoint item.game_rst;

        cx_rst_dpad: cross cp_game_rst, cp_dpad;

        cp_dpad_trans: coverpoint item.dpad{
            bins press[]=(4'b0000=>4'b0001,4'b0010,4'b0100,4'b1000);
            bins release_t[]=(4'b0001,4'b0010,4'b0100,4'b1000=>4'b0000);
        }
        cp_rst_trans: coverpoint item.game_rst{
            bins press=(0=>1);
            bins release_t=(1=>0);
        }

        cp_rst_n: coverpoint item.rst_n;
        cp_rst_n_trans: coverpoint item.rst_n{
            bins hard_reset_assert=(1=>0);
            bins hard_reset_release=(0=>1);
        }

        cp_ena: coverpoint item.ena;
        cp_ui_unused: coverpoint item.ui_unused;//3 bits so 8 bins implicit
        cp_uio_in: coverpoint item.uio_in {
            bins zero    = {8'h00};
            bins nonzero = {[8'h01:8'hFF]};
        }
    endgroup

    function new(string name, uvm_component parent);
        super.new(name, parent);
        cg_in = new();
    endfunction

    function void write(game_seq_item t);
        item=t;
        if (t.rst_n!==prev_rst_n||t.ena!==prev_ena||t.game_rst!==prev_game_rst||t.dpad!==prev_dpad||t.ui_unused!==prev_ui_unused||t.uio_in!==prev_uio_in) begin
            cg_in.sample();
            prev_rst_n=t.rst_n;
            prev_ena=t.ena;
            prev_game_rst=t.game_rst;
            prev_dpad=t.dpad;
            prev_ui_unused=t.ui_unused;
            prev_uio_in=t.uio_in;
        end
    endfunction

    function void report_phase(uvm_phase phase);
        `uvm_info("COV", $sformatf("input coverage=%0.2f%%", cg_in.get_inst_coverage()), UVM_LOW)
    endfunction
endclass