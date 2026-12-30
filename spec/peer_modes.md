# I2S · Selectable slot alignment and active channel masks

## Usage

Configure slots, slot_bits and sample_bits. For right alignment enable right_justified and clear one_bit_delay. Set lsb_first for reversed serial sample order and invert_ws for the opposite frame polarity. active_slot_mask enables return and receive per slot. Inactive slots return zero while preserving channel positions.

## Integration

Use tdm_stream for multiword slots and masks. Supply matching slot geometry and sync timing to the external-clock peer.

Use sim/i2s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/i2s_responder_if.sv](../hdl/i2s_responder_if.sv)

See [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — NXP UM11732 plus integration clock model. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Wide stereo and TDM

See [sample packing, frame sync and multiword masks](multislot.md).

## Asymmetric audio streams

See [independent sample formats and full-width frame policies](duplex.md).

## BCLK and slot ownership

See [audio clock and shared return configuration](clock_slots.md) for edge selection, rational phase lengths and high-impedance slots.
