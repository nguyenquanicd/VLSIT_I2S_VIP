# I2S stimulus and coverage

Payload entries alternate left and right. Set sample_width and slot_width in bits. Select the separate clocking interface for PLL operation.

The active agent supplies cfg to its sequencer. Use the block sequence for combinations or a named variant for a fixed constraint. The sequence randomizes at start if the caller has not randomized it. Each start consumes one configuration. Read last_item after completion. A window holds the sequencer until all slots complete or the watchdog aborts it. Set max_cycles for the entire request. Span counts decoded words.

The opt-in i2s_error_seq drives UNKNOWN_DATA for one sample and restores idle. Its exp_chk_id names i2s_chk_pkg::CHECK_ID. Use a four-state simulator for X injection. A peer can accept an invalid transfer or remain stalled. Isolate negative traffic and reset the peer before resuming normal operation. An expected ID does not suppress or confirm the assertion.

## Sequence classes

- i2s_block_seq
- i2s_stereo_seq
- i2s_delayed_seq
- i2s_left_justified_seq
- i2s_padded_seq
- i2s_error_seq

## Example inside a UVM task

```systemverilog
i2s_block_seq s = new();
if (!s.randomize() with { count == 2; }) $fatal;
s.start(agent.sequencer);
```

## Coverage

With en_cov enabled the monitor supplies the subscriber independently of external listeners. COV-I2S-OUTCOME samples malformed and reset-aborted records. COV-I2S-MODES excludes those records and crosses active_slots with span and each remaining field individually.

Observed fields include active_slots. These are coverage definitions. No coverage percentage or compliance result is available.

## Source files

- [hdl/i2s_checker.sv](../hdl/i2s_checker.sv)
- [uvm/i2s_agent.svh](../uvm/i2s_agent.svh)
- [uvm/i2s_coverage.svh](../uvm/i2s_coverage.svh)
- [uvm/i2s_driver.svh](../uvm/i2s_driver.svh)
- [uvm/i2s_item.svh](../uvm/i2s_item.svh)
- [uvm/i2s_monitor.svh](../uvm/i2s_monitor.svh)
- [uvm/i2s_vip_pkg.sv](../uvm/i2s_vip_pkg.sv)
- [uvm/seq/i2s_library.svh](../uvm/seq/i2s_library.svh)


## Sequenced operations

See [multi-step UVM operations](services.md) for command fields and an example.


## Wide stereo and TDM

See [sample packing, frame sync and multiword masks](multislot.md).
