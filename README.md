# PPA-Lite Lab1 Starter

This starter package provides:

1. `rtl/apb_slave_if.sv`: APB slave + CSR + IRQ + PKT_MEM write path.
2. `rtl/packet_sram.sv`: 8x32 dual-port style SRAM (write + read port).
3. `rtl/lab1_dut.sv`: Lab1 integration wrapper for M1 + M2.
4. `tb/apb_tasks.svh`: reusable APB read/write tasks.
5. `tb/tb_ppa_lab1.sv`: smoke tests for defaults, PKT_MEM mapping, and RES read path.
6. `sim/filelist.f`: compile list.
7. `Makefile`: smoke/regress/cov entry points.

## Quick Start (Questa)

```bash
make smoke
make regress
make cov
```

## Testcases

- `smoke_defaults`
- `smoke_pktmem`
- `smoke_respath`

Run single testcase:

```bash
make run TEST=smoke_pktmem
```
