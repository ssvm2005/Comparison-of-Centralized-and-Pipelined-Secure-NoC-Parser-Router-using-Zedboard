### **Programming the ZedBoard and Hardware Testing**

The router can be programmed and tested directly on the Xilinx ZedBoard using Vivado Hardware Manager, VIO and ILA.

**1. Program the FPGA**

1. Generate the bitstream in Vivado using **Generate Bitstream**.
2. Connect the ZedBoard to your laptop through the PROG USB port (J17) and switch on the board.
3. Open **Hardware Manager → Open Target → Auto Connect**.
4. Click **Program Device** and select the generated `.bit` file and corresponding `.ltx` debug probes file.
5. Click **Program** to configure the FPGA.

**2. Control the Router Using VIO**

VIO (Virtual Input/Output) provides a software-based interface in Vivado to control and monitor the router without using physical switches. Open the `hw_vio_1` dashboard in Hardware Manager. If the probes are not visible, right-click `hw_vio_1` and select **Add Probes to Dashboard → All Probes**.

Configure the following input probes (`probe_out`):

| Signal        | Function                                                  |
| ------------- | --------------------------------------------------------- |
| `vio_rst`     | Reset control (0 = Run, 1 = Reset)                        |
| `vio_src`     | Source port (0 = N, 1 = S, 2 = E, 3 = W)                  |
| `vio_dest`    | Destination port (0 = N, 1 = S, 2 = E, 3 = W)             |
| `vio_qos`     | Priority (0 = Low, 1 = Medium, 2 = High)                  |
| `vio_len`     | Number of payload words (0–15)                            |
| `vio_corrupt` | Inject parity error (0 = Normal, 1 = Corrupt)             |
| `vio_send`    | Trigger transmission of one packet                        |
| `vio_sweep`   | Automatically test all 12 source-destination combinations |

The output probes (`probe_in`) display:

- `pass_cnt`: Successfully verified packets.
- `fail_cnt`: Failed packet checks.
- `pkt_cnt`: Total packets transmitted.
- `out_cnt_flat`: Number of words received at each output port.
- `status`: Router status, including pass/fail, parity error, ACL drop and busy flags.

**3. Observe Router Activity Using ILA**

ILA (Integrated Logic Analyzer) captures internal FPGA signals in real time, allowing packet transfers to be inspected cycle by cycle.

1. Open the `hw_ila_1` waveform window.
2. Add `state[2:0]` to Trigger Setup and set the trigger condition to `1` (header state).
3. Click **Run Trigger** to arm the ILA.
4. Return to the VIO dashboard and trigger a packet using `vio_send`.
5. Return to ILA to inspect `data_in`, `data_out`, `valid_in`, `out_valid` and `status`, and verify the packet flow and output data.

**4. Example Hardware Tests**

| Test             | VIO Configuration               | Expected Result                                   |
| ---------------- | ------------------------------- | ------------------------------------------------- |
| Normal routing   | N → S, `len = 4`, `corrupt = 0` | Five words received at South (4 payload + parity) |
| ACL restriction  | N → W                           | Packet blocked; no output words                   |
| Parity detection | S → E, `corrupt = 1`            | `parity_error` asserted                           |
| Automated sweep  | Trigger `vio_sweep`             | 12 packets tested, `fail_cnt = 0`                 |

The physical LEDs provide additional feedback for system heartbeat, port activity, ACL drops, parity errors and successful transactions.

Pasted text(20261219-131709).txt
