# I2S · Closed-loop PLL with measured tuning, jitter and time error

## Usage

Call load_tuning with increasing voltage and positive MHz pairs. At least two rows are needed. The PLL interpolates the measured VCO curve and clamps outside the measured range. load_tie and jitter_peak_ns also affect run_pll. A zero return from load_tuning leaves the previous curve unchanged.

## Integration

Supply measured tuning and timing data for a specific oscillator. Set jitter so every edge interval stays positive.

Use sim/i2s_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/i2s_advanced.sv](../hdl/i2s_advanced.sv)

See [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — NXP UM11732 plus integration clock model. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Selectable slot alignment and active channel masks

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## Asymmetric audio streams

See [independent sample formats and full-width frame policies](duplex.md).

## BCLK and slot ownership

See [audio clock and shared return configuration](clock_slots.md) for edge selection, rational phase lengths and high-impedance slots.

## Mixed return formats

See [shared slot decoding](shared_formats.md) for separate peer widths, alignment, bit order and per-slot line diagnostics.

## Independent channel buffering

See [slot FIFOs and WS recovery](channel_fifo.md) for playback underruns, capture overflow and optional synchronization checks.

## Continuous mixed formats

See [slot_stream](slot_stream.md) for independent TX and RX formats and enables per frame and slot. Qualification remains NOT_RUN.

## Mixed slot peers

See [Decode and respond to independent I2S and TDM slot formats per frame](mixed_peers.md). Runtime qualification remains NOT_RUN.

## Mixed slot FIFOs

See [Combine variable slot formats with per-channel I2S capture and playback](mixed_fifo.md). Runtime qualification remains NOT_RUN.

## Slot FIFO policies

See [Configure I2S slot FIFO policies and admit playback groups atomically](slot_fifo_policy.md). Runtime qualification remains NOT_RUN.

## Shared data direction

See [Drive shared TDM data only in configured forward bit windows](shared_data.md). Runtime qualification remains NOT_RUN.

## Atomic capture groups

See [Pop I2S capture samples atomically across selected slots](capture_groups.md). Runtime qualification remains NOT_RUN.

## Playback commit on frame completion

See [Commit I2S playback samples only after a completed frame](playback_commit.md). Runtime qualification remains NOT_RUN.

## Split-slot shared returns

See [Receive independent left and right I2S return windows in one slot](split_slot_returns.md). Runtime qualification remains NOT_RUN.

## Slot FIFO fallback samples

See [I2S and TDM slot FIFO fallback samples](stream_fallback.md). Runtime qualification remains NOT_RUN.
