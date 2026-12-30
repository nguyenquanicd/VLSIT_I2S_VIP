# I2S · Behavioral fractional audio clock tracker and injected jitter

## API

Instantiate i2s_clock_if and run run_clock. Set ratio to slots times bits per slot. The filtered period tracks reference edges, with phase correction and seeded bounded jitter in ns. A stable reference for eight periods asserts locked. Select alpha, phase_gain and tolerance according to the integration.

## Integration limits

Supply a periodic trace with positive resulting delays. This is behavioral clock modeling. Transistor implementation and analog measurement require external inputs.

Use the updated sim/i2s_vip.f from the repository root with UVM compiled first. Additional standalone interfaces and modules require explicit instantiation. The default UVM agent does not automatically enable them. Run standalone tasks only while their pins have no other active driver. Provide external reset and timeout handling.

## Source map

- [hdl/i2s_advanced.sv](../hdl/i2s_advanced.sv)
- [hdl/i2s_responder_if.sv](../hdl/i2s_responder_if.sv)
- [hdl/i2s_if.sv](../hdl/i2s_if.sv)
- [hdl/i2s_block.svh](../hdl/i2s_block.svh)

## Reference and evidence

Design reference — NXP UM11732 plus integration clock model. Development source only. Simulation, conformance, coverage, mutation and independent RTL qualification are NOT_RUN. Never substitute these stimulus utilities for a separately sourced RTL DUT.


## Measured clock time-error replay

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.
