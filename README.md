# Meep Meep: a five-stage RISC-V processor

We built a 32-bit RV32I pipeline in SystemVerilog, then tried to make it faster without extending its critical path. The most useful comparison was between programs: the same L2 cache served **99.14%** of accesses on one workload and **69.96%** on another.

## Follow an instruction

```text
Fetch → Decode → Execute → Memory → Writeback
  ↑        ↑         │         │        │
  │        └─────────┴─────────┴────────┘  Forwarding and stalls
  └────────── Branch prediction and redirection
```

- [Datapath](hdl/datapath.sv) connects the [five stages](hdl/stages) and [four register boundaries](hdl/stage_registers). Follow the program counter and control word alongside the instruction.
- [Forwarding logic](hdl/forwarding_unit.sv) determines when a result can bypass the register file and when the pipeline must wait.
- [Fetch](hdl/stages/IF.sv) chooses the next PC. The [branch history table](hdl/stage_components/bht.sv) uses 512 two-bit prediction entries. A wrong prediction forces a redirect.
- [Memory subsystem](hdl/mostly_given_cache/mem_subsystem.sv) connects the instruction and data caches to arbitration, an [eviction write buffer](hdl/mostly_given_cache/ewb.sv) and an [eight-way L2](hdl/mostly_given_cache/l2_cache.sv) with [pseudo-LRU replacement](hdl/mostly_given_cache/l2_cache_pseudo_lru.sv).

## What we measured

| Course workload | L2 accesses | Hits | Hit rate |
|---|---:|---:|---:|
| comp1 | 7,518 | 7,454 | 99.14% |
| comp2_i | 28,336 | 27,462 | 96.92% |
| comp3 | 47,593 | 33,298 | 69.96% |

These are measurements from our [final report](deliverables/Meep%20Meep%20Final%20Report.pdf), not a new benchmark. Hit rate alone does not tell us whether a design is faster. The report describes the timing cost of associativity and why we would start timing analysis earlier next time.

## Archive notes

This is the December 2021 ECE 411 design, from export `382ee65`. See the [working diagrams](work_docs) and [project reports](deliverables).

The course supplied a baseline cache, skeleton interfaces, lab infrastructure and tests. The handout, vendor material, provided L1 modules, reference testbench and course workloads are not included. This is a design archive, not a standalone synthesis project. The source has not been re-simulated for this publication.
