CC = iverilog
SIM = vvp
VIEWER = gtkwave
CC_VPI = iverilog-vpi

CFLAGS = -m ./shortreals -g2012 -Wall

RTL_DIR = rtl
SIM_DIR	= sim
BUILD_DIR = build
VPI_DIR = vpi

SIM_INSTANCE ?= fp_exact_mac_sim

RTL_FILES = $(wildcard $(RTL_DIR)/*.v)
SIM_FILE = $(SIM_DIR)/$(SIM_INSTANCE).sv

OBJECT_FILES = $(wildcard *.o)
VPI_FILES = $(wildcard *.vpi)

CVPI_FILES = $(wildcard $(VPI_DIR)/*.c)

OUT = $(BUILD_DIR)/sim.vvp
WAVES = $(BUILD_DIR)/waves.vcd

all: compile run waves

compile:
	mkdir -p $(BUILD_DIR)
	$(CC_VPI) $(CVPI_FILES)
	$(CC) $(CFLAGS) -o $(OUT) $(RTL_FILES) $(SIM_FILE)

run: compile
	$(SIM) -M. -mshortreals $(OUT)

waves: run
	$(VIEWER) $(WAVES) &

clean:
	rm -rf $(BUILD_DIR)
	rm $(OBJECT_FILES) $(VPI_FILES)