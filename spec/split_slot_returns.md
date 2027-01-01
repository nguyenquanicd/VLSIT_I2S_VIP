# Split-slot shared returns

Set `p_allow_split_slots` on the shared-return command when two responders return data during different portions of the same slot. Use one left-aligned peer and one right-aligned peer. Their sample widths must fit without overlap. Two peers with the same alignment in one slot or intersecting windows are rejected before clocking. Leave the option clear to retain the original one-owner-per-slot policy.

Connect both responders to the resolved return line and configure each one to release bits outside its assigned window. A responder still uses its own bit order. The controller captures the whole physical slot and decodes each window independently.

Results are arranged by slot, left window before right window. `p_result_slots` gives the physical slot for each entry in `p_owners`. A completely unused slot has one owner entry of -1. `p_offsets` contains word offsets for the compact window data. For each frame, flags follow the same entry order. X and Z flags refer to the selected window. A release fault in the gap between windows is recorded on the first entry for that physical slot.

Direct `tdm_shared` and `decode_slot_returns` calls accept the split-slot option after their existing arguments. Read `shared_result_slots` from the interface after either call. The passive monitor can continue capturing the entire return slot and pass its raw samples to the same decoder.


~~~systemverilog

  import i2s_vip_pkg::*;
  task automatic shared_slot(i2s_agent agent);
    i2s_tdm_shared_seq seq=new();
    seq.command.p_channels=2;
    seq.command.p_width=16;
    seq.command.p_slot_width=48;
    seq.command.p_sync_bits=1;
    seq.command.p_delayed=1;
    seq.command.p_masks='{32'h3};
    seq.command.p_samples='{32'h1,32'h2};
    seq.command.p_widths='{16,24};
    seq.command.p_rights='{0,1};
    seq.command.p_lsbs='{0,1};
    seq.command.p_routes='{32'h1,32'h1};
    seq.command.p_check_release=1;
    seq.command.p_allow_split_slots=1;
    seq.start(agent.sequencer);
  endtask

~~~


See [explicit return windows](return_windows.md) for three or more peers, interior windows and checks on multiple gaps.

Runtime qualification remains NOT_RUN.
