# I2S · Measured clock time-error replay

## Usage

Before run_clock call load_tie with whitespace-separated time-interval errors in ns, one per half cycle. The loop applies the difference between consecutive samples and wraps to the first sample. Disable random jitter when replaying a measured trace alone. Alternatively run replay_vco(path,threshold,status) instead of run_clock. Provide increasing nonnegative time in ns and VCO voltage in volts from a scope or transistor simulation, one pair per sample.

## Integration

Supply a periodic trace with positive resulting delays. This is behavioral clock modeling. Transistor implementation and analog measurement require external inputs.

Use sim/i2s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/i2s_advanced.sv](../hdl/i2s_advanced.sv)

See [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — NXP UM11732 plus integration clock model. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.
