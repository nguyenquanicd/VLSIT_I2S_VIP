# I2S · Charge-pump PLL clock synthesis

## Usage

Run run_pll alone as the BCLK producer. Set ratio, free_mhz, gain_mhz_v, pump_ua, filter_pf, filter_ohm and supply_v before starting. Observe control_v and frequency_mhz. The phase detector compares reference edges against divided BCLK. The existing locked flag reports reference stability.

## Integration

Behavioral loop parameters require characterization. Use replay_vco for externally simulated transistor waveforms.

Use sim/i2s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/i2s_advanced.sv](../hdl/i2s_advanced.sv)

See [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — NXP UM11732 plus integration clock model. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.
