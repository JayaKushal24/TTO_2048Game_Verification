#!/usr/bin/env python3
import os

ROOT = "."

print("Creating 2048 game verification structure")
print("-" * 60)

def make_dir(path):
    os.makedirs(path, exist_ok=True)

def make_file(path):
    parent = os.path.dirname(path)
    if parent:
        os.makedirs(parent, exist_ok=True)
    if not os.path.exists(path):
        with open(path, "w"):
            pass

def make_files(paths):
    for path in paths:
        make_file(path)

# Create main directories
make_dir("docs")
make_dir("design")
make_dir("testbench")

# Create testbench files
make_files([
    "testbench/game_agent.sv",
    "testbench/game_driver.sv",
    "testbench/game_env.sv",
    "testbench/game_interface.sv",
    "testbench/game_monitor.sv",
    "testbench/game_pkg.sv",
    "testbench/game_scoreboard.sv",
    "testbench/game_seq_item.sv",
    "testbench/game_sequencer.sv",
    "testbench/game_sequences.sv",
    "testbench/game_subscriber.sv",
    "testbench/game_tests.sv",
    "testbench/tb_top.sv",
])

# Final summary
total_dirs = sum(len(dirs) for _, dirs, _ in os.walk(ROOT))
total_files = sum(len(files) for _, _, files in os.walk(ROOT))

print("\nDone creating 2048 game verification structure")
print(f"Root folder: {os.path.abspath(ROOT)}")
print("Existing files are preserved.")


print("\nProject Directory Structure:")
print("-" * 50)
for folder in ["docs","design","testbench"]:
    print(f"{folder}/")
    for root,dirs,files in os.walk(folder):
        level = root.replace(folder,"").count(os.sep) + 1
        indent = "    " * level
        for directory in sorted(dirs):
            print(f"{indent}{directory}/")
        for file in sorted(files):
            print(f"{indent}{file}")