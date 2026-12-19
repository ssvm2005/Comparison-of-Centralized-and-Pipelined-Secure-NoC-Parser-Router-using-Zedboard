# Comparison of Centralized and Pipelined Secure NoC Parser Routers

A Verilog HDL implementation and FPGA-based comparison of two 4-port secure Network-on-Chip (NoC) router architectures on the **Xilinx ZedBoard (Zynq-7000, xc7z020)**.

The project progresses from a centralized router architecture to a pipelined architecture, retaining packet routing and security functions while changing how parsing, route computation, arbitration and buffering are organized.

## Project highlights

- Four directional ports: **North, South, East and West**.
- 16-bit data path with input and output FIFO buffering.
- QoS-aware arbitration with round-robin tie-breaking.
- Header parsing and destination-port extraction.
- Access Control List (ACL) filtering.
- Parity generation and error detection.
- RTL verification and on-board debugging using Vivado, VIO and ILA.
- FPGA resource, timing and power comparison of the two architectures.

## 1. Centralized architecture

![Centralized secure NoC router architecture](images/centralized-architecture.png)

In the **centralized design**, the four directional inputs first enter their respective input FIFOs. Each input path exposes a request and its QoS information to a **shared QoS arbiter**. The arbiter selects one input at a time, applying strict priority (**High > Medium > Low**) and round-robin selection when requests have equal priority.

The selected packet is then handled by the centralized **header parser, ACL and parity logic**. This block extracts the destination port, identifies the source port, checks the configured access restrictions and performs running parity generation. The routing decision drives a centralized **4 × 4 crossbar**, which directs the accepted data to the selected North, South, East or West output FIFO. The output FIFOs buffer the data before it is presented at the corresponding output interface.

The parity-check path compares the calculated parity with the received data and raises `parity_error` when a mismatch is detected. ACL-rejected traffic is suppressed and indicated through the ACL-drop status.

**Architectural characteristic:** arbitration and packet parsing/security processing are centralized shared resources. This gives a straightforward baseline architecture, but the shared control path must coordinate traffic from all four inputs.

## 2. Pipelined architecture

![Pipelined secure NoC router architecture](images/pipelined-architecture.png)

The **pipelined design** reorganizes packet processing into explicitly separated stages. Each of the four input directions has its own processing path, allowing the work to be divided into stages rather than placing all parsing and route-control work in one centralized path.

| Stage | Block | Responsibility |
|---|---|---|
| **S0** | Input FIFO | Buffers incoming data for each direction. |
| **S1** | Packet Parser | Parses the packet header. |
| **S2** | Routing Computation Unit (RCU) | Performs destination and QoS computation, ACL checking and parity-related processing. |
| **S3** | Per-output arbiter in the 4 × 4 crossbar | Selects among requests targeting each output, using QoS and round-robin arbitration with packet-level locking. |
| **S4** | Output FIFO | Buffers the selected data before it leaves the router. |

Unlike the centralized version's single shared arbiter and parser/security block, the pipelined design shows **four input-side parser/RCU paths** and **an arbiter associated with each output direction**. The routing computation units produce control information for the crossbar arbiters. The arbiters resolve contention independently for North, South, East and West outputs.

The diagram also shows **backpressure** from an output FIFO to its corresponding arbiter. When an output FIFO is full, the arbiter stalls forwarding to that output rather than sending more data into a full buffer. Status events from the four routing computation units are combined into the router status flags, including `parity_error`, `acl_drop_flag` and `busy`.

**Architectural characteristic:** packet parsing and route/security computation are distributed across input-side paths, while output contention is resolved locally at each output arbiter. The staged structure changes the timing and resource distribution of the design; the measured results below show the cost of this reorganization.

## 3. FPGA implementation and verification

The designs were implemented for the **Xilinx Zynq-7000 `xc7z020`** device on a ZedBoard. The hardware demonstration uses Vivado Virtual I/O (VIO) to configure packet source, destination, QoS, payload length and parity corruption. Integrated Logic Analyzer (ILA) captures internal signals and data transfers.

The PPT documents a self-checking SystemVerilog testbench with **14 test cases**, including routing, QoS, round-robin fairness, payload boundaries, parity corruption and ACL restrictions. Hardware status counters include `pass_cnt`, `fail_cnt` and `pkt_cnt`.

![ZedBoard hardware setup](images/zedboard-hardware.png)

![Hardware ILA capture](images/hardware-ila-capture.png)

## 4. Results: centralized vs pipelined

The following figures are transcribed from the Vivado reports in the project presentation. Both implementations report **zero Total Negative Slack (TNS)** and **zero failing timing endpoints**.

### 4.1 FPGA resource utilization

| Resource | Centralized | Pipelined |
|---|---:|---:|
| Slice LUTs | 2,825 (5.31%) | 3,258 (6.12%) |
| LUT as Logic | 2,579 (4.85%) | 3,012 (5.66%) |
| LUT as Memory | 246 (1.41%) | 246 (1.41%) |
| Slice Registers (FF) | 4,989 (4.69%) | 5,256 (4.94%) |
| Slices | 1,556 (11.70%) | 1,688 (12.69%) |
| F7 Muxes | 168 (0.63%) | 168 (0.63%) |
| F8 Muxes | 8 (0.06%) | 8 (0.06%) |
| Block RAM Tiles | 4.5 (3.21%) | 4.5 (3.21%) |
| DSP48 | 0 (0.00%) | 0 (0.00%) |
| BUFGCTRL | 2 (6.25%) | 3 (9.38%) |
| BUFR | 1 (6.25%) | 0 (0.00%) |
| MMCME2_ADV | Not listed | 1 (25.00%) |

The pipelined implementation uses **433 more LUTs** and **267 more flip-flops**. Slice usage increases by 132. Both versions use the same reported number of BRAM tiles (4.5), and neither uses DSP48 blocks.

### 4.2 Timing results

| Timing metric | Centralized | Pipelined |
|---|---:|---:|
| Worst Negative Slack (WNS) | 5.507 ns | 0.447 ns |
| Total Negative Slack (TNS) | 0.000 ns | 0.000 ns |
| Worst Hold Slack (WHS) | 0.057 ns | 0.049 ns |
| Total Hold Slack (THS) | 0.000 ns | 0.000 ns |
| Setup failing endpoints | 0 | 0 |
| Hold failing endpoints | 0 | 0 |
| Worst Pulse Width Slack | 8.334 ns | 3.000 ns |

**Interpretation:** both reports indicate that the specified timing constraints were met. The centralized implementation has a larger positive WNS margin in the supplied reports. The pipelined implementation's WNS is positive but smaller, so these results do not support claiming a better clock-timing margin for the pipelined version.

<details>
<summary>Timing report screenshots</summary>

**Centralized**

![Centralized timing summary](images/centralized-timing.png)

**Pipelined**

![Pipelined timing summary](images/pipelined-timing.png)

</details>

### 4.3 Power results

| Power metric | Centralized | Pipelined |
|---|---:|---:|
| Total on-chip power | 0.119 W | 0.228 W |
| Dynamic power | 0.013 W | 0.120 W |
| Device static power | 0.106 W | 0.108 W |

The reported total on-chip power is **0.109 W higher** for the pipelined implementation. The pipelined report also lists an `MMCM` contribution of 0.106 W. These are the values shown in the supplied Vivado power reports; power comparisons depend on the implementation and activity assumptions used for each report.

<details>
<summary>Power report screenshots</summary>

**Centralized**

![Centralized power report](images/centralized-power.png)

**Pipelined**

![Pipelined power report](images/pipelined-power.png)

</details>

## 5. Functional validation highlights

The presentation documents the following hardware/verification scenarios:

- **Normal routing:** North-to-South packet forwarding; the output counter records five words on Port 1 for the illustrated test.
- **ACL enforcement:** North-to-West and East-to-South traffic is dropped according to the configured ACL rules.
- **Parity error injection:** corrupted parity is detected and reflected in the status flags.
- **Payload boundaries:** zero-payload and maximum-payload cases are exercised.
- **Automated route sweep:** a 12-pair sweep completes with `pkt_cnt = 12`, `pass_cnt = 12` and `fail_cnt = 0` in the illustrated result.
- **QoS arbitration:** simultaneous requests are resolved by strict priority; equal-priority Low requests are resolved using round-robin tie-breaking.

## 6. Overall comparison

The centralized design provides the lower reported LUT, register, slice and power usage, and it has the larger positive setup-slack margin in the supplied timing reports. The pipelined design introduces separate processing stages, per-input parser/routing-computation paths and per-output arbitration. In the reported implementation, this organization comes with increased resource use and higher reported on-chip power, while still meeting the listed timing constraints with positive WNS and no failing endpoints.

The comparison therefore highlights an architectural trade-off: **a more explicitly staged and distributed router datapath versus the additional FPGA resources and reported power associated with that organization**. The presentation does not provide a numerical throughput or end-to-end latency comparison, so no measured throughput/latency improvement is claimed here.

## Tools and platform

- Verilog HDL / SystemVerilog
- AMD Xilinx Vivado
- Xilinx ZedBoard — Zynq-7000 (`xc7z020`)
- Virtual I/O (VIO) and Integrated Logic Analyzer (ILA)
