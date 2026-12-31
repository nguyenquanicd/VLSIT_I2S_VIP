# I2S · Stereo and TDM frame extraction

## Usage

Align to WS, then collect paired words and returned samples per slot. Set monitor_slots, monitor_width, monitor_slot_bits, monitor_tdm, monitor_invert_ws, monitor_right, monitor_lsb, monitor_delay and monitor_mask. Inactive positions remain present as zero words.

Connect agent.monitor.transfers to a subscriber of i2s_transfer. The existing samples port continues to publish i2s_sample on the reference clock. Set cfg.en_monitor_ap to zero to suppress decoded publication. cfg.en_cov controls pin coverage construction and cfg.trace_en enables transaction logging.

The monitor holds an objection while a transfer is open. Its outstanding_ap publishes the current count, and in_reset records sampled reset state. cfg.drain_time_ns adds phase drain time. cfg.decode_limit defaults to 200000 sample clocks and zero disables expiration. Expiration flushes partial records with malformed set. Sampled reset publishes unfinished records with aborted_by_reset set before clearing the decoder.

For serial links choose a reference rate that resolves every protocol transition. Only the fields visible at sampled edges can be reconstructed.

The base driver calls item_done at completion, including cancellation. The completion enum distinguishes OK, ERROR, ABORTED_BY_RESET and TIMEOUT. The existing status is the BFM return code. Subclasses can override pre_drive, post_drive and post_observe. Payload comparison excludes timing, completion and diagnostic metadata. All scalar and queue payload fields retain physical positions. For a list of fields consult do_compare in the item and monitor sources.

Each published object is a new observation. Call clone() before retaining or modifying a received transaction.

## Integration

Default is delayed MSB-first stereo with two 16-bit slots. For justified data clear monitor_delay.

Use sim/i2s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [uvm/i2s_agent.svh](../uvm/i2s_agent.svh)
- [uvm/i2s_cfg.svh](../uvm/i2s_cfg.svh)
- [uvm/i2s_driver.svh](../uvm/i2s_driver.svh)
- [uvm/i2s_item.svh](../uvm/i2s_item.svh)
- [uvm/i2s_monitor.svh](../uvm/i2s_monitor.svh)

See [target behavior](peer_modes.md), [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — NXP UM11732 plus integration clock model. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Word-select alignment

The active slot mask is clipped to monitor_slots. Set strict_ws to check stereo or TDM framing. In stereo the level alternates by slot. In TDM monitor_sync_bits sets the sync pulse length and defaults to one clock. Both honor monitor_invert_ws. Delayed framing uses the existing edge decoder.


## Wide stereo and TDM

See [sample packing, frame sync and multiword masks](multislot.md).

## Asymmetric audio streams

See [independent sample formats and full-width frame policies](duplex.md).

## Mixed return formats

See [shared slot decoding](shared_formats.md) for separate peer widths, alignment, bit order and per-slot line diagnostics.

## Mixed slot peers

See [Decode and respond to independent I2S and TDM slot formats per frame](mixed_peers.md). Runtime qualification remains NOT_RUN.
