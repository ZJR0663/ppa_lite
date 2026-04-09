SIM ?= questa
SIM_DIR := sim
FILELIST := filelist.f
TOP_TB := tb_ppa_lab1

SMOKE_TESTS := smoke_defaults smoke_pktmem smoke_respath
TEST ?= smoke_defaults

.PHONY: compile run smoke regress cov clean

compile:
ifeq ($(SIM),questa)
	cd $(SIM_DIR) && vlog -sv -f $(FILELIST)
else
	@echo "Unsupported SIM=$(SIM). Use SIM=questa."
	@exit 1
endif

run: compile
ifeq ($(SIM),questa)
	cd $(SIM_DIR) && vsim -c $(TOP_TB) +TESTNAME=$(TEST) -do "run -all; quit -f"
endif

smoke: compile
ifeq ($(SIM),questa)
	@for t in $(SMOKE_TESTS); do \
		echo "[SMOKE] $$t"; \
		cd $(SIM_DIR) && vsim -c $(TOP_TB) +TESTNAME=$$t -do "run -all; quit -f" || exit 1; \
		cd ..; \
	done
endif

regress: smoke
	@echo "[REGRESS] All smoke tests passed."

cov:
	@echo "[COV] Placeholder: integrate Questa coverage switches and ucdb merge in Lab4."

clean:
	@powershell -NoProfile -Command "if (Test-Path '$(SIM_DIR)/work') { Remove-Item -Recurse -Force '$(SIM_DIR)/work' }"
	@powershell -NoProfile -Command "Get-ChildItem '$(SIM_DIR)' -Filter '*.log' | Remove-Item -Force -ErrorAction SilentlyContinue"
	@powershell -NoProfile -Command "Get-ChildItem '$(SIM_DIR)' -Filter '*.wlf' | Remove-Item -Force -ErrorAction SilentlyContinue"
