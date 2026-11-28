# Hardware Accelerated 2048 VGA Game: UVM Verification
<!-- preview: Ctrl + K then V -->

A UVM testbench that verifies `tt_um_2048`, a Tiny Tapeout design that plays the 2048 tile-merging puzzle on a 4 x 4 grid and drives a 640 x 480 VGA display in real time.

Detailed information (specification details, testbench description, coverage figures, bug report) is in the verification report: [Verification Report](https://docs.google.com/document/d/1oJxsflhGFGEDRjkz_i8Q3kvClf0tn7Wr/edit?usp=sharing&ouid=102944645648183980183&rtpof=true&sd=true).

The grid and the FSM are not visible on any port. The testbench therefore works as a black box: it recovers the board from the VGA stream (tile colour and glyph of each cell, plus the win/loss border colour) and compares every captured frame, pixel by pixel, against a reference model.

## Contents

- [How the game works](#how-the-game-works)
- [Design under test](#design-under-test)
- [Testbench architecture](#testbench-architecture)
- [Repository layout](#repository-layout)
- [Running a test](#running-a-test)
- [Testcases](#testcases)
- [Coverage and assertions](#coverage-and-assertions)
- [Challenges](#challenges)
- [Design bugs found and regression summary](#design-bugs-found-and-regression-summary)
- [Documents](#documents)
- [Team](#team)

## How the game works

![How the game works](docs/game_2048_how_it_works.gif)

- The board is a 4 x 4 grid. Press a direction and all tiles slide that way.
- Equal neighbouring tiles merge into one tile of double the value. A tile merges at most once per move.
- After every valid move one new tile (2 or 4) appears in a free cell.
- Creating a 2048 tile wins the game and the area outside the board turns green. If no direction can change the board, the game is over and the area turns red. In both cases moves are blocked until a soft reset.

## Design under test

| Item | Value |
|---|---|
| Top module | `tt_um_2048` |
| Clock | 25.175 MHz (about 39.722 ns) |
| Display | 640 x 480 VGA, 800 x 525 total, active-low hsync and vsync |
| Board | 256 x 256 at (192, 112), 4 x 4 cells of 64 x 64 pixels |
| Tile storage | 4-bit exponent per cell (0 = empty, 1 = 2, ... 11 = 2048) |
| Random tiles | free-running 7-bit LFSR (taps 1 and 6, seed `0000001`), 2 with 89.25% and 4 with 10.75% |
| Spec | Hardware Accelerated 2048 VGA Game DV Handoff Specification v1.7 |

**Inputs.** `ui_in[0]` up, `ui_in[1]` down, `ui_in[2]` left, `ui_in[3]` right, `ui_in[4]` soft reset, active-low `rst_n` hard reset. `ui_in[7:5]`, `uio_in` and `ena` are unused. `uio_out` and `uio_oe` are tied to zero.

**Behaviour covered by the testbench**

- Button synchronisation, priority (soft reset > right > left > down > up) and VSYNC-based debouncing (2 stable samples to accept, 2 to release)
- Directional movement, merging (at most once per tile per move) and random tile insertion
- Hard reset, soft reset and reset during play
- Win (a merge that produces 2048, green border) and game over (red border), with further moves blocked
- VGA timing, `uo_out` packing, board geometry, tile colours, scaled number glyphs and empty cells

**RTL blocks**

| Module | Instance | Role |
|---|---|---|
| `debounce_top` | `db` | Two-flop synchronisers, priority encoder and debouncer FSM |
| `update` | `u_grid_core` | Update FSM: moves and merges tiles, inserts the new tile, detects win and game over |
| `randomizer` | `random` | LFSR for tile position and value |
| `hvsync_generator` | `hvsync_gen` | 800 x 525 timing, hsync and vsync |
| `vga_controller` | `vga_contr` | Pixel colour from the grid: tiles, glyphs, empty cells, border |
| `reset_sync` | `rs1` | Asynchronous assertion, 2-cycle synchronised release of the hard reset |

## Testbench architecture

![Testbench architecture](docs/testbench_architecture.jpg)

### How the scoreboard compares the grids

The scoreboard does not predict the new tile that the design inserts after a move, because the position and value come from the free-running LFSR (see [Challenges](#challenges)). It still compares the full grid on every frame, as follows.

1. **Build the frame.** The monitor samples the VGA pins every clock. The scoreboard uses the VSYNC and HSYNC falling edges to find the 640 x 480 active region and stores each pixel of the frame.
2. **Model the move.** The scoreboard models the button priority and the VSYNC debouncer. When a move is accepted, it applies the move and the merges to its own grid (`moved_grid`) and updates the win and game-over flags. This grid does not contain the new tile.
3. **Read the DUT grid from the frame.** It samples one pixel in each of the 16 cells, converts the tile colour to a value, and builds `dut_replicated_grid`. A colour that is not a legal tile colour is an error.
4. **Compare the two grids cell by cell.** The only difference allowed depends on the situation:

   | Situation | Expected difference between model and DUT |
   |---|---|
   | After a soft reset | Model is cleared. The DUT must hold exactly one tile, with value 2 or 4 |
   | Valid move, game not won | Exactly one cell differs: it is empty in the model and holds 2 or 4 in the DUT |
   | Valid move that creates 2048 | No difference (no tile is inserted after a win) |
   | No move, invalid move, or moves blocked after a win or a loss | No difference |

5. **Resynchronise.** The model grid is then set to the DUT grid. The new tile therefore becomes part of the model, and the next move is computed from the board that is really on the screen.
6. **Check every pixel.** Using this grid, the scoreboard computes the expected colour of each pixel in the 256 x 256 board (tile colour, scaled glyph, grey empty cell with its white dot) and compares it with the captured frame. Every pixel outside the board is compared with the expected border colour (black, green after a win, red after a loss).

So the scoreboard checks that the inserted tile is legal (one tile, in a free cell, value 2 or 4) and that everything else on the board is exactly right. It does not check which free cell or which value the LFSR should have chosen.

For testcases that load a grid through the backdoor, the same grid is loaded into the model with `load_model()`.

## Repository layout

```
TTO_2048Game_Verification/
│
├── design/
│   ├── debounce_top.v
│   ├── design.sv
│   ├── hvsync_generator.v
│   ├── project.v
│   ├── randomizer.v
│   ├── reset_sync.v
│   ├── update.v
│   └── vga_controller.v
├── testbench/
│   ├── game_agent.sv
│   ├── game_assertions.sv
│   ├── game_driver.sv
│   ├── game_env.sv
│   ├── game_globals.sv
│   ├── game_interface.sv
│   ├── game_monitor.sv
│   ├── game_pkg.sv
│   ├── game_scoreboard.sv
│   ├── game_seq_item.sv
│   ├── game_sequencer.sv
│   ├── game_sequences.sv
│   ├── game_subscriber.sv
│   ├── game_tests.sv
│   └── tb_top.sv
├── docs/
│   ├── game_2048_how_it_works.gif
│   └── testbench_architecture.jpg
├── Makefile
├── coverage_exclude.cfg
├── create_2048_verification_structure.py
└── README.md
```

## Running a test

All commands are run from the repository root with the `Makefile`.

**Requirements:** Synopsys VCS (compiled with UVM 1.2), `urg` for the coverage merge, and Verdi with `VERDI_HOME` set, because the compile links the FSDB PLI (`tb_top.sv` writes `game.fsdb`).

| Command | What it does |
|---|---|
| `make compile` | Compiles `design/design.sv` and `testbench/tb_top.sv` with coverage enabled (line, cond, branch, toggle, FSM, assert). Log: `logs/TEST_compile.log` |
| `make run TEST=<testcase>` | Compiles and runs one testcase. Optional: `SEED=<n>` (default 1) and `VERB=<verbosity>` (default `UVM_LOW`) |
| `make regression` | Runs every testcase in `TESTS` for every seed in `SEEDS` and prints a summary of passed and failed runs |
| `make coverage` | Merges the coverage of all runs with `urg` into `merged_cov/merged` and writes the HTML and text report to `coverage_report/` |
| `make collect` | Moves `frame_*.bin` files into `dut_frames/` |
| `make clean` | Removes simulation, coverage and log files |

Examples:

```bash
# one testcase
make run TEST=game_win_test SEED=1

# full regression with several seeds, then the merged coverage report
make regression SEEDS="1 2 3"
make coverage

# a chosen set of testcases
make regression TESTS="game_hard_reset_test game_sanity_test"
```

Notes:

- `TESTS` in the `Makefile` is the default regression list.
- The `PASS` and `FAIL` lines of `make regression` come from the simulator exit status. Check the UVM report summary at the end of each log for `UVM_ERROR` and `UVM_FATAL` counts.
- Set `PRINT_ALL_FRAMES` to 1 in `game_globals.sv` to write every captured frame to a `.bin` file for offline viewing.
- One frame is 420,000 clocks and every input is held for a frame, so long testcases take a while to simulate.

### Tools and versions

| Tool | Version / Details |
|---|---|
| Simulator | Synopsys VCS Q-2020.03-SP2-8 |
| Verification methodology | UVM 1.2 |
| Coverage reporting | Synopsys URG Q-2020.03-SP2-8 |
| Waveform debugging | Synopsys Verdi |

## Testcases

The testcases, their stimulus and their pass/fail criteria are in the verification plan: [Verification Plan](https://docs.google.com/spreadsheets/d/1N_2cpYpeTQeNWEEbS3qr9TyT6nP1lAlX/edit?usp=sharing&ouid=102944645648183980183&rtpof=true&sd=true).

Every testcase is a UVM test in `game_tests.sv` that extends `game_base_test`. Use the class name as `TEST=` in the `Makefile`. Testcases that need a specific grid (a 1024 pair, a full board) load it through a verification-only backdoor deposit (`uvm_hdl_deposit` on `game_tb_top.dut.u_grid_core.grid`) and load the same grid into the scoreboard model.

### Why the grid is set through the backdoor

The board cannot be written from the ports, so a scenario can only be reached by playing, which is too slow:

- One frame is 420,000 clocks, and one valid move takes 4 frames (2 to hold the button through the debouncer, 2 to release it), which is 1,680,000 clocks.
- Reaching 2048 takes about 950 moves on average, even if the winning sequence is known. That is about 1.6 billion clocks (3,800 frames, about 63 seconds of simulated time), and the scoreboard checks every frame.
- Corner cases that need a particular board (a 1024 pair, a full board with no merge, equal tiles in a row) would depend on luck. To avoid this, backdoor testcases were written for these specific grids and run.

The backdoor deposits the required grid, loads the same grid into the scoreboard model, and plays only the moves the scenario needs. Movement, merging, win, game over and rendering are still checked on the real DUT and its VGA output.

## Coverage and assertions

**Functional coverage.** The covergroup `cg_in` in `game_subscriber` samples the inputs on the passive monitor: the direction buttons (idle, single and simultaneous), the soft reset, press and release transitions, `rst_n` assert and release, `ena`, the unused `ui_in[7:5]` bits, `uio_in`, and a cross of soft reset with the direction buttons.

**Code coverage.** Collected with VCS for line, condition, toggle, FSM, branch and assertion coverage, and merged over all runs. The DUT reaches 100% in every metric. Unreachable items (for example default branches of fully decoded `case` statements and tied-off `uio_out` and `uio_oe`) are excluded after review with the RTL team. They are listed in the verification report.

**Assertions** (`game_assertions.sv`, bound into the DUT):

| Assertion | Checks |
|---|---|
| `reset_assertion_test` | `uo_out` goes to `8'b1000_1000` after `rst_n` falls |
| `hsync_assertion_test` | hsync low for 96 clocks, then high for 704 |
| `rgb_assertion_test` | Every pixel is a legal tile, black, white, green or red colour |
| `uio_tied_low_assertion_test` | `uio_out` and `uio_oe` are always `8'h00` |
| `frame_length_assertion_test` | vsync timing over a 420,000-clock frame |
| `uo_out_known_assertion_test` | No X or Z on `uo_out`, `uio_out` and `uio_oe` after reset |

## Challenges

- **Free-running LFSR.** The LFSR runs from the hard-reset release and is not reset by the soft reset. The position and value of a new tile therefore depend on the exact clock count, on how many clocks the update FSM needs before it samples the LFSR (it depends on the grid and on the number of shifts and merges), and on one extra clock for every occupied cell that is retried. This cannot be predicted from the ports without a clock-exact model, so the scoreboard checks that the new tile is legal and resynchronises its grid from the frame (see the comparison steps above).
- **Building the VGA frame.** The grid is not visible on any port, so each frame has to be rebuilt from the VGA stream. The scoreboard finds the start of the active region from the VSYNC and HSYNC falling edges (35 lines after VSYNC, 143 clocks after HSYNC because HSYNC is registered). The three 2-bit colours are packed in separate bits of `uo_out`, so they have to be reassembled before each pixel is compared.
- **Debouncing at frame level.** A press is accepted only after two VSYNC falling edges, so a move appears one to two frames after the press. The scoreboard has to model the debouncer sample by sample, including the rule of specification v1.7 that no new input is accepted until all buttons are released.
- **Reaching win and game over.** A 2048 tile needs about 950 moves of 4 frames each (about 1.6 billion clocks), and the board cannot be written from the ports. Win, loss and full-board scenarios therefore use the backdoor grid deposit (see [Why the grid is set through the backdoor](#why-the-grid-is-set-through-the-backdoor)).
- **Simulation time.** One frame is 420,000 clocks and the scoreboard compares 65,536 board pixels per frame, so long testcases are slow. The frames can be dumped to files for offline debug.
- **Coverage closure.** Some branches are unreachable from the ports (default branches of fully decoded `case` statements, tied-off outputs, unused signals). These were reviewed with the RTL team and either excluded (`coverage_exclude.cfg`) or removed from the RTL.

## Design bugs found and regression summary

The verification plan was executed across three regression runs
using two versions of the design specification.

| Run | Specification | Result |
|---|---|---|
| Run 1 | v1.6 | 5 distinct bugs identified; 6 of 17 testcases failed |
| Run 2 | v1.7 | All testcases passed; no new bugs found |
| Run 3 | v1.7 | All testcases passed; 100% code coverage achieved |

Unreachable code and coverage exclusions were reviewed with the RTL team.

Detailed bug descriptions, test scenarios and RTL team responses
are documented in the verification report.

## Documents

- Verification report (testbench description, plans, coverage, bug report): [Verification Report](https://docs.google.com/document/d/1oJxsflhGFGEDRjkz_i8Q3kvClf0tn7Wr/edit?usp=sharing&ouid=102944645648183980183&rtpof=true&sd=true)

- Verification plan, coverage plan and assertion plan: [Verification Plan](https://docs.google.com/spreadsheets/d/1N_2cpYpeTQeNWEEbS3qr9TyT6nP1lAlX/edit?usp=sharing&ouid=102944645648183980183&rtpof=true&sd=true)

- Hardware Accelerated 2048 VGA Game DV Handoff Specification v1.7: [Design Specification](https://drive.google.com/file/d/1XD7cB240mjL-ID0wHkfaGzQ679vTB9-V/view?usp=sharing)

Any other information is in the verification report.

## Team

- Verification: Yandarapu Jaya Kushal, Balasanjeevi M
- Design (RTL, `project.v`): Tamil Selvan, Neti Udaya Karthikeya, Joshua Quinthino Albuquerque, Ayush Verma