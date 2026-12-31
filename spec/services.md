# I2S sequenced operations

Each element is a slot. The first bit of slot zero asserts WS. Returned slots are available in p_received.

## Example inside a UVM task

```systemverilog
i2s_tdm_frame_seq s = new();
s.command.p_width=24;
s.command.p_slots='{1,2,3,4};
s.start(agent.sequencer);
```

[Service commands](../uvm/i2s_services.svh)

| Sequence | Inputs | In/out | Outputs |
|---|---|---|---|
| i2s_tdm_frame_seq | p_width, p_slots | — | p_received |

## Dependent operations

Queue distinct i2s_item instances or the corresponding command classes (replace the final _seq with _cmd) in i2s_chain_seq.requests. The sequence locks the sequencer, clones each request and stores the completed copy in results. Override prepare_step to consume earlier results before sending the next request. first_error is zero based and defaults to −1. Set stop_on_error to zero to continue after a device error. Reset or watchdog abort always stops the chain.

Each service uses the existing active driver's hooks and watchdog. Configure all arguments explicitly. Use command.completion and command.status first. Output and in/out arguments may be stale after cancellation. Inspect protocol fields for device outcomes. Sequencer ownership does not imply a continuous chip select or a bus lock.


Runtime qualification remains deferred.


## Wide stereo and TDM

See [sample packing, frame sync and multiword masks](multislot.md).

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
